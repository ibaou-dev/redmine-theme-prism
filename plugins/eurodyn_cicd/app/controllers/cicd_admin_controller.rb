class CicdAdminController < AdminController
  layout 'admin'

  def index
    redirect_to action: 'master_definitions'
  end

  def master_definitions
    @product_types = CicdProductType.order(:name)
    @component_types = CicdComponentType.includes(:product_type).order(:name)
    @environment_types = CicdEnvironmentType.order(:name)
  end

  def topology_builder
    @topologies = CicdTenantTopology.includes(:product_type).order(:name)
  end
end
