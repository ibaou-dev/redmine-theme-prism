require File.expand_path('../../test_helper', __FILE__)

class CicdBuildTest < ActiveSupport::TestCase
  include PipelineTrackerTestHelper

  fixtures :projects, :users

  def setup
    @project  = Project.find(1)
    @topology = create_test_topology(project: @project)
  end

  # ── Validations ─────────────────────────────────────────────────────────────

  test "valid build with required fields" do
    build = CicdBuild.new(project: @project, build_number: '1', status: 'success', git_hash: 'abc')
    assert build.valid?, build.errors.full_messages.inspect
  end

  test "build_number is required" do
    build = CicdBuild.new(project: @project, status: 'success')
    assert_not build.valid?
    assert build.errors[:build_number].any?, "expected build_number error to be present"
  end

  test "status is required" do
    build = CicdBuild.new(project: @project, build_number: '1')
    assert_not build.valid?
    assert build.errors[:status].any?, "expected status error to be present"
  end

  test "git_hash is optional" do
    build = CicdBuild.new(project: @project, build_number: '2', status: 'pending')
    assert build.valid?, "git_hash should not be required — #{build.errors.full_messages}"
  end

  # ── Associations ─────────────────────────────────────────────────────────────

  test "belongs_to project" do
    build = CicdBuild.create!(project: @project, build_number: '10', status: 'success', git_hash: 'x1')
    assert_equal @project, build.project
  end

  test "belongs_to cicd_tenant_component (optional)" do
    comp  = @topology[:comp_api]
    build = CicdBuild.create!(
      project: @project, build_number: '11', status: 'success',
      git_hash: 'x2', cicd_tenant_component_id: comp.id
    )
    assert_equal comp, build.cicd_tenant_component
  end

  test "cicd_tenant_component is optional — nil does not invalidate" do
    build = CicdBuild.new(project: @project, build_number: '12', status: 'running')
    assert_nil build.cicd_tenant_component_id
    assert build.valid?
  end

  test "has_many deployments destroyed with build" do
    build = CicdBuild.create!(project: @project, build_number: '13', status: 'success', git_hash: 'x3')
    CicdDeployment.create!(build: build, environment_name: 'UAT', status: 'success')
    assert_difference 'CicdDeployment.count', -1 do
      build.destroy
    end
  end

  # ── Helper methods ───────────────────────────────────────────────────────────

  test "topology_resolved? returns true when component is set" do
    build = CicdBuild.new(cicd_tenant_component_id: @topology[:comp_api].id)
    assert build.topology_resolved?
  end

  test "topology_resolved? returns false when component is absent" do
    build = CicdBuild.new
    assert_not build.topology_resolved?
  end
end
