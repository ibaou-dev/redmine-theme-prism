require File.expand_path('../../test_helper', __FILE__)
require 'net/http'
require 'uri'

# Functional tests for CicdApiController.
#
# These tests make real HTTP requests to the running Redmine server
# (localhost:3000 inside the container) instead of using the in-process
# ActionDispatch::IntegrationTest rack interface. This approach:
#   - Bypasses the Rails connection-sharing quirk in development mode that
#     causes ActionDispatch integration tests to always return 403.
#   - Tests the full real stack exactly as Jenkins/GitLab would call it.
#
# Requirements: the Redmine server must be running on localhost:3000.
# The API key below belongs to the admin user in the development DB.

class CicdApiControllerTest < Minitest::Test
  include PipelineTrackerTestHelper

  # Admin API key — must match a committed token in the development DB.
  API_KEY  = 'c405dc8fc0f6a06ff27a4bebcf7e411201777c2d'.freeze
  BASE_URL = 'http://localhost:3000'.freeze

  def setup
    # Use a per-run unique suffix so build numbers never collide across runs.
    @run = SecureRandom.hex(4)

    # Create a throw-away project so we never touch real project topology data.
    @project = Project.create!(
      identifier: "cicd-test-#{@run}",
      name:       "CICD Functional Test #{@run}",
      status:     Project::STATUS_ACTIVE
    )

    @topology = create_test_topology(project: @project)

    # IDs of records created during THIS test — cleaned up in teardown.
    @build_ids      = []
    @deployment_ids = []
  end

  def teardown
    CicdDeployment.where(id: @deployment_ids).delete_all if @deployment_ids.any?
    CicdBuild.where(id: @build_ids).delete_all           if @build_ids.any?
    # Topology records (matrices, components, environments, topology, links)
    # were created inside create_test_topology — delete in reverse FK order.
    CicdDeploymentMatrix.where(
      cicd_tenant_component_id: [@topology[:comp_api]&.id, @topology[:comp_web]&.id].compact
    ).delete_all
    CicdProjectComponent.where(project_id: @project.id).delete_all
    CicdProjectTopologyLink.where(project_id: @project.id).delete_all
    [@topology[:comp_api], @topology[:comp_web]].compact.each(&:destroy)
    [@topology[:env_uat],  @topology[:env_prod]].compact.each(&:destroy)
    @topology[:topology]&.destroy
    @topology[:product_type]&.destroy
    [@topology[:backend_type], @topology[:frontend_type]].compact.each(&:destroy)
    [@topology[:env_type_stg], @topology[:env_type_prod]].compact.each(&:destroy)
    @project.destroy
  rescue => e
    # Teardown errors must not mask test failures.
    warn "CicdApiControllerTest teardown error: #{e.message}"
  end

  # ── HTTP helpers ─────────────────────────────────────────────────────────────

  def http_post(path, params = {})
    uri = URI("#{BASE_URL}#{path}")
    req = Net::HTTP::Post.new(uri)
    req['X-Redmine-API-Key'] = API_KEY
    req['Content-Type']      = 'application/json'
    req.body                 = params.to_json
    @last_status, @last_body = nil, nil
    resp = Net::HTTP.start(uri.host, uri.port, open_timeout: 5, read_timeout: 10) { |h| h.request(req) }
    @last_status = resp.code.to_i
    @last_body   = resp.body
    resp
  end

  def post_build(params)
    resp = http_post('/cicd/builds', params)
    if @last_status == 200
      id = JSON.parse(@last_body)['id']
      @build_ids << id if id
    end
    resp
  end

  def post_deployment(params)
    resp = http_post('/cicd/deployments', params)
    if @last_status == 200
      id = JSON.parse(@last_body)['id']
      @deployment_ids << id if id
    end
    resp
  end

  def assert_status(expected)
    code = case expected
           when :ok                  then 200
           when :not_found           then 404
           when :unprocessable_entity then 422
           else expected
           end
    assert_equal code, @last_status,
      "Expected HTTP #{code} but got #{@last_status}. Body: #{@last_body&.first(300)}"
  end

  def response_json
    JSON.parse(@last_body)
  end

  # ── create_build ─────────────────────────────────────────────────────────────

  def test_create_build_returns_200_with_minimal_valid_params
    post_build(project_id: @project.identifier, build_number: "#{@run}-1", status: 'running')
    assert_status :ok
    assert response_json['id'].present?
    assert_equal 'success', response_json['status']
  end

  def test_create_build_returns_404_for_unknown_project
    post_build(project_id: 'no-such-project', build_number: "#{@run}-1", status: 'running')
    assert_status :not_found
  end

  def test_create_build_returns_422_when_required_params_missing
    post_build(project_id: @project.identifier, status: 'running')  # missing build_number
    assert_status :unprocessable_entity
  end

  def test_create_build_is_idempotent
    post_build(project_id: @project.identifier, build_number: "#{@run}-42", status: 'running')
    first_id = response_json['id']

    post_build(project_id: @project.identifier, build_number: "#{@run}-42", status: 'success')
    second_id = response_json['id']

    assert_equal first_id, second_id
    assert_equal 'success', CicdBuild.find(first_id).status
  end

  def test_create_build_resolves_component_by_name
    post_build(
      project_id:     @project.identifier,
      build_number:   "#{@run}-10",
      status:         'success',
      component_name: 'api'
    )
    assert_status :ok
    build = CicdBuild.find(response_json['id'])
    assert_equal @topology[:comp_api], build.cicd_tenant_component
  end

  def test_create_build_component_matching_is_case_insensitive
    post_build(
      project_id:     @project.identifier,
      build_number:   "#{@run}-11",
      status:         'success',
      component_name: 'API'
    )
    assert_status :ok
    build = CicdBuild.find(response_json['id'])
    assert_equal @topology[:comp_api], build.cicd_tenant_component
  end

  def test_create_build_unknown_component_leaves_fk_nil
    post_build(
      project_id:     @project.identifier,
      build_number:   "#{@run}-12",
      status:         'success',
      component_name: 'nonexistent'
    )
    assert_status :ok
    build = CicdBuild.find(response_json['id'])
    assert_nil build.cicd_tenant_component_id
  end

  def test_create_build_links_issues
    issue = Issue.where(project_id: @project.id).first ||
            Issue.first  # fall back to any issue if project has none
    post_build(
      project_id:   @project.identifier,
      build_number: "#{@run}-20",
      status:       'success',
      issue_ids:    [issue.id]
    )
    assert_status :ok
    build = CicdBuild.find(response_json['id'])
    assert_includes build.issues.pluck(:id), issue.id
  end

  # ── create_deployment ────────────────────────────────────────────────────────

  def create_resolved_build(build_number: nil, component: :comp_api)
    build_number ||= "#{@run}-50"
    build = CicdBuild.create!(
      project:                  @project,
      build_number:             build_number,
      status:                   'success',
      git_hash:                 "abc#{@run}",
      cicd_tenant_component_id: @topology[component].id
    )
    @build_ids << build.id
    build
  end

  def test_create_deployment_returns_200_with_build_id
    build = create_resolved_build
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'running')
    assert_status :ok
    assert response_json['id'].present?
  end

  def test_create_deployment_returns_200_using_git_hash_and_build_number
    build = create_resolved_build
    post_deployment(
      git_hash:         build.git_hash,
      build_number:     build.build_number,
      environment_name: 'UAT',
      status:           'success'
    )
    assert_status :ok
  end

  def test_create_deployment_returns_404_when_build_not_found
    post_deployment(build_id: 99999999, environment_name: 'UAT', status: 'running')
    assert_status :not_found
  end

  def test_create_deployment_is_idempotent
    build = create_resolved_build(build_number: "#{@run}-52")
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'running')
    first_id = response_json['id']

    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'success')
    second_id = response_json['id']

    assert_equal first_id, second_id
    assert_equal 'success', CicdDeployment.find(first_id).status
  end

  def test_create_deployment_soft_links_uat_environment_and_matrix
    build = create_resolved_build(build_number: "#{@run}-53")
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'success')
    assert_status :ok

    dep = CicdDeployment.find(response_json['id'])
    assert_equal @topology[:env_uat],        dep.cicd_tenant_environment
    assert_equal @topology[:matrix_api_uat], dep.cicd_deployment_matrix
  end

  def test_create_deployment_soft_links_prod_environment_and_matrix
    build = create_resolved_build(build_number: "#{@run}-54")
    post_deployment(build_id: build.id, environment_name: 'PROD', status: 'success')
    assert_status :ok

    dep = CicdDeployment.find(response_json['id'])
    assert_equal @topology[:env_prod],        dep.cicd_tenant_environment
    assert_equal @topology[:matrix_api_prod], dep.cicd_deployment_matrix
  end

  def test_create_deployment_leaves_fks_nil_for_unknown_environment
    build = create_resolved_build(build_number: "#{@run}-55")
    post_deployment(build_id: build.id, environment_name: 'UNKNOWN', status: 'success')
    assert_status :ok

    dep = CicdDeployment.find(response_json['id'])
    assert_nil dep.cicd_tenant_environment_id
    assert_nil dep.cicd_deployment_matrix_id
  end

  def test_create_deployment_links_deployment_issue_id
    build = create_resolved_build(build_number: "#{@run}-56")
    issue = Issue.first
    post_deployment(
      build_id:            build.id,
      environment_name:    'UAT',
      status:              'running',
      deployment_issue_id: issue.id
    )
    assert_status :ok
    dep = CicdDeployment.find(response_json['id'])
    assert_equal issue.id, dep.cicd_issue_id
  end

  def test_create_deployment_leaves_cicd_issue_nil_when_not_provided
    build = create_resolved_build(build_number: "#{@run}-57")
    post_deployment(build_id: build.id, environment_name: 'UAT', status: 'success')
    dep = CicdDeployment.find(response_json['id'])
    assert_nil dep.cicd_issue_id
  end

  def test_create_deployment_with_unresolved_build_leaves_env_fk_nil
    unresolved = CicdBuild.create!(
      project:      @project,
      build_number: "#{@run}-99",
      status:       'success'
      # no cicd_tenant_component_id
    )
    @build_ids << unresolved.id
    post_deployment(build_id: unresolved.id, environment_name: 'UAT', status: 'success')
    assert_status :ok

    dep = CicdDeployment.find(response_json['id'])
    assert_nil dep.cicd_tenant_environment_id
    assert_nil dep.cicd_deployment_matrix_id
  end
end
