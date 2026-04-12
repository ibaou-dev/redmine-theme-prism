require File.expand_path('../../test_helper', __FILE__)

class CicdDeploymentTest < ActiveSupport::TestCase
  include PipelineTrackerTestHelper

  fixtures :projects, :users, :issues, :trackers, :projects_trackers,
           :issue_statuses, :enumerations

  def setup
    @project  = Project.find(1)
    @topology = create_test_topology(project: @project)
    @build    = CicdBuild.create!(
      project:                  @project,
      build_number:             '100',
      status:                   'success',
      git_hash:                 'abc123',
      cicd_tenant_component_id: @topology[:comp_api].id
    )
  end

  # ── Validations ─────────────────────────────────────────────────────────────

  test "valid deployment with required fields" do
    dep = CicdDeployment.new(build: @build, environment_name: 'UAT', status: 'success')
    assert dep.valid?, dep.errors.full_messages.inspect
  end

  test "environment_name is required" do
    dep = CicdDeployment.new(build: @build, status: 'success')
    assert_not dep.valid?
    assert dep.errors[:environment_name].any?, "expected environment_name error"
  end

  test "status is required" do
    dep = CicdDeployment.new(build: @build, environment_name: 'UAT')
    assert_not dep.valid?
    assert dep.errors[:status].any?, "expected status error"
  end

  test "environment_name is unique per build" do
    CicdDeployment.create!(build: @build, environment_name: 'UAT', status: 'success')
    dup = CicdDeployment.new(build: @build, environment_name: 'UAT', status: 'running')
    assert_not dup.valid?
    assert dup.errors[:environment_name].any?, "expected uniqueness error on environment_name"
  end

  test "same environment_name on different builds is allowed" do
    build2 = CicdBuild.create!(project: @project, build_number: '101', status: 'success')
    CicdDeployment.create!(build: @build,  environment_name: 'UAT', status: 'success')
    dep2   = CicdDeployment.new(build: build2, environment_name: 'UAT', status: 'running')
    assert dep2.valid?, dep2.errors.full_messages.inspect
  end

  # ── Associations ─────────────────────────────────────────────────────────────

  test "belongs_to build" do
    dep = CicdDeployment.create!(build: @build, environment_name: 'PROD', status: 'success')
    assert_equal @build, dep.build
  end

  test "belongs_to cicd_tenant_environment (optional)" do
    dep = CicdDeployment.create!(
      build:                      @build,
      environment_name:           'UAT',
      status:                     'success',
      cicd_tenant_environment_id: @topology[:env_uat].id
    )
    assert_equal @topology[:env_uat], dep.cicd_tenant_environment
  end

  test "cicd_tenant_environment is optional — nil does not invalidate" do
    dep = CicdDeployment.new(build: @build, environment_name: 'PROD', status: 'running')
    assert_nil dep.cicd_tenant_environment_id
    assert dep.valid?
  end

  test "belongs_to cicd_deployment_matrix (optional)" do
    matrix = @topology[:matrix_api_uat]
    dep = CicdDeployment.create!(
      build:                     @build,
      environment_name:          'UAT',
      status:                    'success',
      cicd_deployment_matrix_id: matrix.id
    )
    assert_equal matrix, dep.cicd_deployment_matrix
  end

  test "cicd_deployment_matrix is optional — nil does not invalidate" do
    dep = CicdDeployment.new(build: @build, environment_name: 'UAT', status: 'running')
    assert_nil dep.cicd_deployment_matrix_id
    assert dep.valid?
  end

  test "belongs_to cicd_issue (optional)" do
    issue = Issue.find(1)
    dep = CicdDeployment.create!(
      build:            @build,
      environment_name: 'UAT',
      status:           'success',
      cicd_issue_id:    issue.id
    )
    assert_equal issue, dep.cicd_issue
  end

  test "cicd_issue is optional — nil does not invalidate" do
    dep = CicdDeployment.new(build: @build, environment_name: 'UAT', status: 'running')
    assert_nil dep.cicd_issue_id
    assert dep.valid?
  end

  # ── Helper methods ───────────────────────────────────────────────────────────

  test "matrix_resolved? returns true when matrix is set" do
    dep = CicdDeployment.new(cicd_deployment_matrix_id: @topology[:matrix_api_uat].id)
    assert dep.matrix_resolved?
  end

  test "matrix_resolved? returns false when matrix is absent" do
    dep = CicdDeployment.new
    assert_not dep.matrix_resolved?
  end

  # ── Full soft-link row ───────────────────────────────────────────────────────

  test "deployment can be saved with all soft-links populated" do
    dep = CicdDeployment.create!(
      build:                      @build,
      environment_name:           'UAT',
      status:                     'success',
      cicd_tenant_environment_id: @topology[:env_uat].id,
      cicd_deployment_matrix_id:  @topology[:matrix_api_uat].id,
      cicd_issue_id:              Issue.find(1).id
    )
    dep.reload
    assert_equal @topology[:env_uat],          dep.cicd_tenant_environment
    assert_equal @topology[:matrix_api_uat],   dep.cicd_deployment_matrix
    assert_equal Issue.find(1),                dep.cicd_issue
  end
end
