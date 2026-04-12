# Minimal test helper for redmine_pipeline_tracker.
#
# We bypass Redmine's test/test_helper.rb because:
#   1. It requires `mocha` which is not in this Redmine image's bundle.
#   2. It triggers `maintain_test_schema!` before we can disable it, which
#      forks a heavy Rake process and OOM-kills the dev container.
#
# Instead we boot Rails ourselves, disable the schema maintenance, then
# load only the Rails testing primitives we actually need.

# Use the development environment — the dev container's database.yml only
# contains a `development` section (no `test` section). Transactional tests
# ensure all changes are rolled back between test runs, so the dev DB remains
# unaffected.
ENV['RAILS_ENV'] = 'development'

# Boot the Rails application.
require File.expand_path('../../../../config/environment', __FILE__)

# Disable schema maintenance to avoid forking rake subprocesses.
ActiveRecord.maintain_test_schema = false

require 'rails/test_help'

# Disable parallel test workers.
# Forked workers try to reconstruct the test database schema which OOM-kills in the
# dev container. Single-process execution is sufficient for a plugin test suite.
ActiveSupport::TestCase.parallelize(workers: 1)

# Use transactional tests so every test is wrapped in a transaction that rolls
# back automatically — no data leaks between tests.
ActiveSupport::TestCase.use_transactional_tests = true

# Add Redmine's fixture path so `fixtures :projects, :users, …` works.
REDMINE_TEST_FIXTURES = File.expand_path('../../../../test/fixtures', __FILE__)
ActiveSupport::TestCase.fixture_paths << REDMINE_TEST_FIXTURES
ActionDispatch::IntegrationTest.fixture_paths << REDMINE_TEST_FIXTURES

# Load Redmine helpers used in tests (User#api_key, etc.)
require File.expand_path('../../../../test/object_helpers', __FILE__)
include ObjectHelpers

# ── Shared helper methods ────────────────────────────────────────────────────

# Shared helper methods for pipeline tracker tests.
# Include in any test class: include PipelineTrackerTestHelper
module PipelineTrackerTestHelper
  # Creates a complete topology wired to ecookbook (project id=1).
  #
  #   eCookbook Platform (WebApp)
  #     components: api (Backend), web (Frontend)
  #     environments: UAT (Staging), PROD (Production)
  #     matrices: api×UAT, api×PROD, web×UAT
  #
  # Returns a hash with symbolic keys for every created record.
  def create_test_topology(project: Project.find(1))
    # Clean up any leftover topology context for this project from previous runs
    # (only needed when running against the development DB without a separate test DB).
    CicdProjectComponent.where(project_id: project.id).delete_all
    CicdProjectTopologyLink.where(project_id: project.id).delete_all

    product_type   = CicdProductType.create!(name: "WebApp-#{SecureRandom.hex(4)}")
    backend_type   = CicdComponentType.create!(name: 'Backend',  cicd_product_type_id: product_type.id)
    frontend_type  = CicdComponentType.create!(name: 'Frontend', cicd_product_type_id: product_type.id)
    env_type_stg   = CicdEnvironmentType.create!(name: "Staging-#{SecureRandom.hex(4)}")
    env_type_prod  = CicdEnvironmentType.create!(name: "Production-#{SecureRandom.hex(4)}")

    topology = CicdTenantTopology.create!(
      name: "eCookbook-#{SecureRandom.hex(4)}",
      cicd_product_type_id: product_type.id
    )

    comp_api = CicdTenantComponent.create!(
      name: 'api', cicd_tenant_topology_id: topology.id,
      cicd_component_type_id: backend_type.id
    )
    comp_web = CicdTenantComponent.create!(
      name: 'web', cicd_tenant_topology_id: topology.id,
      cicd_component_type_id: frontend_type.id
    )

    env_uat  = CicdTenantEnvironment.create!(
      specific_name: 'UAT', cicd_tenant_topology_id: topology.id,
      cicd_environment_type_id: env_type_stg.id
    )
    env_prod = CicdTenantEnvironment.create!(
      specific_name: 'PROD', cicd_tenant_topology_id: topology.id,
      cicd_environment_type_id: env_type_prod.id
    )

    matrix_api_uat  = CicdDeploymentMatrix.create!(
      cicd_tenant_component_id: comp_api.id,
      cicd_tenant_environment_id: env_uat.id,
      pipeline_name: 'deploy-api-uat'
    )
    matrix_api_prod = CicdDeploymentMatrix.create!(
      cicd_tenant_component_id: comp_api.id,
      cicd_tenant_environment_id: env_prod.id,
      pipeline_name: 'deploy-api-prod'
    )
    matrix_web_uat  = CicdDeploymentMatrix.create!(
      cicd_tenant_component_id: comp_web.id,
      cicd_tenant_environment_id: env_uat.id,
      pipeline_name: 'deploy-web-uat'
    )

    link = CicdProjectTopologyLink.create!(
      project_id: project.id,
      cicd_tenant_topology_id: topology.id
    )
    pc_api = CicdProjectComponent.create!(
      project_id: project.id,
      cicd_tenant_component_id: comp_api.id
    )
    pc_web = CicdProjectComponent.create!(
      project_id: project.id,
      cicd_tenant_component_id: comp_web.id
    )

    {
      product_type: product_type,
      backend_type: backend_type, frontend_type: frontend_type,
      env_type_stg: env_type_stg, env_type_prod: env_type_prod,
      topology: topology,
      comp_api: comp_api, comp_web: comp_web,
      env_uat: env_uat, env_prod: env_prod,
      matrix_api_uat: matrix_api_uat,
      matrix_api_prod: matrix_api_prod,
      matrix_web_uat: matrix_web_uat,
      link: link,
      pc_api: pc_api, pc_web: pc_web
    }
  end

  # Returns the API key for a user (generates one if absent).
  def api_key_for(user)
    user.api_key
  end

  # JSON POST helper for API tests (integration style).
  def api_post(path, params, user: User.find(1))
    post path,
         params:  params,
         headers: { 'X-Redmine-API-Key' => api_key_for(user), 'Content-Type' => 'application/json' }
  end
end
