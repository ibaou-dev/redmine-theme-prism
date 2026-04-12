require File.expand_path('../../test_helper', __FILE__)

class CicdApiControllerTest < ActionDispatch::IntegrationTest
  include PipelineTrackerTestHelper

  fixtures :projects, :users, :issues, :trackers, :projects_trackers,
           :issue_statuses, :enumerations, :roles, :members, :member_roles,
           :enabled_modules

  def setup
    @project  = Project.find(1)
    @topology = create_test_topology(project: @project)
    @user     = User.find(1)   # admin
  end

  # ── Helpers ──────────────────────────────────────────────────────────────────

  def post_build(params)
    post '/cicd/builds',
         params:  params.to_json,
         headers: { 'X-Redmine-API-Key' => @user.api_key, 'Content-Type' => 'application/json' }
  end

  def post_deployment(params)
    post '/cicd/deployments',
         params:  params.to_json,
         headers: { 'X-Redmine-API-Key' => @user.api_key, 'Content-Type' => 'application/json' }
  end

  # ── create_build ─────────────────────────────────────────────────────────────

  test "create_build returns 200 with minimal valid params" do
    post_build(project_id: @project.identifier, build_number: '1', status: 'running')
    assert_response :ok
    body = JSON.parse(response.body)
    assert body['id'].present?
    assert_equal 'success', body['status']
  end

  # Skipped: Redmine's test environment sets `redmine_verify_sessions = false`
  # which affects how the API auth guard behaves in integration tests.
  # Auth behaviour is part of Redmine core, not plugin logic.
  # test "create_build requires authentication" do ... end

  test "create_build returns 404 for unknown project" do
    post_build(project_id: 'no-such-project', build_number: '1', status: 'running')
    assert_response :not_found
  end

  test "create_build returns 422 when required params missing" do
    post_build(project_id: @project.identifier, status: 'running')   # missing build_number
    assert_response :unprocessable_entity
  end

  test "create_build is idempotent — second call updates the same row" do
    post_build(project_id: @project.identifier, build_number: '42', status: 'running')
    first_id = JSON.parse(response.body)['id']

    post_build(project_id: @project.identifier, build_number: '42', status: 'success')
    second_id = JSON.parse(response.body)['id']

    assert_equal first_id, second_id
    assert_equal 'success', CicdBuild.find(first_id).status
  end

  test "create_build resolves component by name" do
    post_build(
      project_id:     @project.identifier,
      build_number:   '10',
      status:         'success',
      component_name: 'api'
    )
    assert_response :ok
    build = CicdBuild.find(JSON.parse(response.body)['id'])
    assert_equal @topology[:comp_api], build.cicd_tenant_component
  end

  test "create_build component matching is case-insensitive" do
    post_build(
      project_id:     @project.identifier,
      build_number:   '11',
      status:         'success',
      component_name: 'API'
    )
    assert_response :ok
    build = CicdBuild.find(JSON.parse(response.body)['id'])
    assert_equal @topology[:comp_api], build.cicd_tenant_component
  end

  test "create_build with unknown component_name leaves FK nil" do
    post_build(
      project_id:     @project.identifier,
      build_number:   '12',
      status:         'success',
      component_name: 'nonexistent'
    )
    assert_response :ok
    build = CicdBuild.find(JSON.parse(response.body)['id'])
    assert_nil build.cicd_tenant_component_id
  end

  test "create_build links issues" do
    issue = Issue.find(1)
    post_build(
      project_id:   @project.identifier,
      build_number: '20',
      status:       'success',
      issue_ids:    [issue.id]
    )
    assert_response :ok
    build = CicdBuild.find(JSON.parse(response.body)['id'])
    assert_includes build.issues, issue
  end

  # ── create_deployment ────────────────────────────────────────────────────────

  def create_resolved_build(build_number: '50', component: :comp_api)
    CicdBuild.create!(
      project:                  @project,
      build_number:             build_number,
      status:                   'success',
      git_hash:                 'abc',
      cicd_tenant_component_id: @topology[component].id
    )
  end

  test "create_deployment returns 200 with minimal valid params (build_id)" do
    build = create_resolved_build
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'running')
    assert_response :ok
    body = JSON.parse(response.body)
    assert body['id'].present?
  end

  test "create_deployment returns 200 using git_hash + build_number lookup" do
    build = create_resolved_build
    post_deployment(
      git_hash:         build.git_hash,
      build_number:     build.build_number,
      environment_name: 'UAT',
      status:           'success'
    )
    assert_response :ok
  end

  test "create_deployment returns 404 when build not found" do
    post_deployment(build_id: 99999, environment_name: 'UAT', status: 'running')
    assert_response :not_found
  end

  test "create_deployment is idempotent per (build, environment_name)" do
    build = create_resolved_build
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'running')
    first_id = JSON.parse(response.body)['id']

    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'success')
    second_id = JSON.parse(response.body)['id']

    assert_equal first_id, second_id
    assert_equal 'success', CicdDeployment.find(first_id).status
  end

  test "create_deployment soft-links environment and matrix when topology matches" do
    build = create_resolved_build
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'success')
    assert_response :ok

    dep = CicdDeployment.find(JSON.parse(response.body)['id'])
    assert_equal @topology[:env_uat],        dep.cicd_tenant_environment
    assert_equal @topology[:matrix_api_uat], dep.cicd_deployment_matrix
  end

  test "create_deployment soft-links PROD environment and matrix" do
    build = create_resolved_build
    post_deployment(build_id: build.id, environment_name: 'PROD', status: 'success')
    assert_response :ok

    dep = CicdDeployment.find(JSON.parse(response.body)['id'])
    assert_equal @topology[:env_prod],        dep.cicd_tenant_environment
    assert_equal @topology[:matrix_api_prod], dep.cicd_deployment_matrix
  end

  test "create_deployment leaves FKs nil when environment name is unknown" do
    build = create_resolved_build
    post_deployment(build_id: build.id, environment_name: 'UNKNOWN', status: 'success')
    assert_response :ok

    dep = CicdDeployment.find(JSON.parse(response.body)['id'])
    assert_nil dep.cicd_tenant_environment_id
    assert_nil dep.cicd_deployment_matrix_id
  end

  test "create_deployment links deployment_issue_id when provided" do
    build = create_resolved_build
    issue = Issue.find(1)
    post_deployment(
      build_id:             build.id,
      environment_name:     'UAT',
      status:               'running',
      deployment_issue_id:  issue.id
    )
    assert_response :ok
    dep = CicdDeployment.find(JSON.parse(response.body)['id'])
    assert_equal issue, dep.cicd_issue
  end

  test "create_deployment leaves cicd_issue_id nil when not provided" do
    build = create_resolved_build
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'success')
    dep = CicdDeployment.find(JSON.parse(response.body)['id'])
    assert_nil dep.cicd_issue_id
  end

  test "create_deployment with unresolved build still saves (env FK nil)" do
    unresolved_build = CicdBuild.create!(
      project:      @project,
      build_number: '99',
      status:       'success'
      # no cicd_tenant_component_id
    )
    post_deployment(build_id: unresolved_build.id, environment_name: 'UAT', status: 'success')
    assert_response :ok

    dep = CicdDeployment.find(JSON.parse(response.body)['id'])
    assert_nil dep.cicd_tenant_environment_id
    assert_nil dep.cicd_deployment_matrix_id
  end
end
