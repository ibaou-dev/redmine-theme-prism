require File.expand_path('../../../test_helper', __FILE__)

class SoftLinkResolverTest < ActiveSupport::TestCase
  include PipelineTrackerTestHelper

  Resolver = RedminePipelineTracker::Services::SoftLinkResolver

  fixtures :projects, :users

  def setup
    @project  = Project.find(1)
    @topology = create_test_topology(project: @project)
  end

  # ── resolve_component ────────────────────────────────────────────────────────

  test "returns nil when project has no topology link" do
    project_no_topo = Project.find(2)   # ecookbook sub-project — no topology in this test
    result = Resolver.resolve_component(project_no_topo, 'api')
    assert_nil result
  end

  test "matches component by name (case-insensitive)" do
    assert_equal @topology[:comp_api], Resolver.resolve_component(@project, 'api')
    assert_equal @topology[:comp_api], Resolver.resolve_component(@project, 'API')
    assert_equal @topology[:comp_api], Resolver.resolve_component(@project, 'Api')
  end

  test "matches web component by name" do
    assert_equal @topology[:comp_web], Resolver.resolve_component(@project, 'web')
  end

  test "returns nil for unknown component name" do
    result = Resolver.resolve_component(@project, 'database')
    assert_nil result
  end

  test "auto-detects when project has exactly one component" do
    # Set up a fresh project with a topology that has only one component
    single_project = Project.find(5)
    topo_link      = CicdProjectTopologyLink.find_by(project_id: single_project.id)
    if topo_link
      # Skip — project already has topology; create isolated one
      single_project = Project.find(6)
    end

    product_type  = CicdProductType.create!(name: "Solo-#{SecureRandom.hex(4)}")
    comp_type     = CicdComponentType.create!(name: 'Worker', cicd_product_type_id: product_type.id)
    topology      = CicdTenantTopology.create!(name: "Solo-#{SecureRandom.hex(4)}", cicd_product_type_id: product_type.id)
    comp_only     = CicdTenantComponent.create!(name: 'worker', cicd_tenant_topology_id: topology.id, cicd_component_type_id: comp_type.id)

    CicdProjectTopologyLink.create!(project_id: single_project.id, cicd_tenant_topology_id: topology.id)
    CicdProjectComponent.create!(project_id: single_project.id, cicd_tenant_component_id: comp_only.id)

    result = Resolver.resolve_component(single_project, nil)
    assert_equal comp_only, result
  end

  test "does not auto-detect when project has multiple components" do
    # @project has comp_api AND comp_web, so nil name should return nil
    result = Resolver.resolve_component(@project, nil)
    assert_nil result
  end

  test "does not auto-detect when component_name is empty string" do
    result = Resolver.resolve_component(@project, '')
    assert_nil result
  end

  # ── resolve_environment_and_matrix ──────────────────────────────────────────

  test "returns [nil, nil] when build has no resolved component" do
    build = CicdBuild.new(project: @project)  # no cicd_tenant_component_id
    env, matrix = Resolver.resolve_environment_and_matrix(build, 'UAT')
    assert_nil env
    assert_nil matrix
  end

  test "returns [nil, nil] when build's project has no topology link" do
    project_no_topo = Project.find(2)
    build = CicdBuild.new(project: project_no_topo, cicd_tenant_component_id: @topology[:comp_api].id)
    env, matrix = Resolver.resolve_environment_and_matrix(build, 'UAT')
    assert_nil env
    assert_nil matrix
  end

  test "returns [nil, nil] when environment name does not match" do
    build = CicdBuild.create!(project: @project, build_number: '300', status: 'success',
                               cicd_tenant_component_id: @topology[:comp_api].id)
    env, matrix = Resolver.resolve_environment_and_matrix(build, 'STAGING')
    assert_nil env
    assert_nil matrix
  end

  test "resolves environment (case-insensitive)" do
    build = CicdBuild.create!(project: @project, build_number: '301', status: 'success',
                               cicd_tenant_component_id: @topology[:comp_api].id)
    env, _matrix = Resolver.resolve_environment_and_matrix(build, 'uat')
    assert_equal @topology[:env_uat], env
  end

  test "resolves environment and matrix for api × UAT" do
    build = CicdBuild.create!(project: @project, build_number: '302', status: 'success',
                               cicd_tenant_component_id: @topology[:comp_api].id)
    env, matrix = Resolver.resolve_environment_and_matrix(build, 'UAT')
    assert_equal @topology[:env_uat],         env
    assert_equal @topology[:matrix_api_uat],  matrix
  end

  test "resolves environment and matrix for api × PROD" do
    build = CicdBuild.create!(project: @project, build_number: '303', status: 'success',
                               cicd_tenant_component_id: @topology[:comp_api].id)
    env, matrix = Resolver.resolve_environment_and_matrix(build, 'PROD')
    assert_equal @topology[:env_prod],        env
    assert_equal @topology[:matrix_api_prod], matrix
  end

  test "resolves environment but matrix is nil when no matrix cell exists" do
    # web × PROD has no matrix cell in the test topology
    build = CicdBuild.create!(project: @project, build_number: '304', status: 'success',
                               cicd_tenant_component_id: @topology[:comp_web].id)
    env, matrix = Resolver.resolve_environment_and_matrix(build, 'PROD')
    assert_equal @topology[:env_prod], env
    assert_nil matrix
  end

  test "resolves environment and matrix for web × UAT" do
    build = CicdBuild.create!(project: @project, build_number: '305', status: 'success',
                               cicd_tenant_component_id: @topology[:comp_web].id)
    env, matrix = Resolver.resolve_environment_and_matrix(build, 'UAT')
    assert_equal @topology[:env_uat],        env
    assert_equal @topology[:matrix_web_uat], matrix
  end
end
