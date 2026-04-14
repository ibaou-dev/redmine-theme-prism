class CicdAdminController < AdminController
  layout 'admin'

  def index
    redirect_to action: 'master_definitions'
  end

  def master_definitions
    @product_types    = CicdProductType.order(:name)
    @component_types  = CicdComponentType.includes(:product_type).order(:name)
    @environment_types = CicdEnvironmentType.order(:name)
  end

  def topology_builder
    @all_product_types   = CicdProductType.order(:name)
    @product_type_filter = params[:product_type_id].presence

    scope = CicdTenantTopology
      .includes(:product_type,
                :cicd_build_server,
                tenant_environments: :environment_type,
                tenant_components:   :component_type)
      .order(:name)
    scope = scope.where(cicd_product_type_id: @product_type_filter) if @product_type_filter
    @topologies = scope

    # ── Preload matrices (eliminates N+1 per cell) ────────────────────────────
    comp_ids = @topologies.flat_map { |t| t.tenant_components.map(&:id) }
    if comp_ids.any?
      matrices = CicdDeploymentMatrix.where(cicd_tenant_component_id: comp_ids)
      @matrix_map = matrices.index_by { |m| [m.cicd_tenant_component_id, m.cicd_tenant_environment_id] }

      matrix_ids = matrices.map(&:id)
      if matrix_ids.any?
        # Latest deployment per matrix — single query via DISTINCT ON (PostgreSQL)
        last_deps = CicdDeployment
          .where(cicd_deployment_matrix_id: matrix_ids)
          .select('DISTINCT ON (cicd_deployment_matrix_id) *')
          .order(:cicd_deployment_matrix_id, updated_at: :desc)
        @last_dep_map = last_deps.index_by(&:cicd_deployment_matrix_id)

        # Change counts per matrix — single GROUP BY query
        @change_count_map = CicdMatrixChange
          .where(cicd_deployment_matrix_id: matrix_ids)
          .group(:cicd_deployment_matrix_id)
          .count
      else
        @last_dep_map     = {}
        @change_count_map = {}
      end
    else
      @matrix_map       = {}
      @last_dep_map     = {}
      @change_count_map = {}
    end
  end
end
