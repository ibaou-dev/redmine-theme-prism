class CicdTenantTopologiesController < ApplicationController
  layout 'admin'
  before_action :require_admin

  def new
    @record = CicdTenantTopology.new
    if params[:cicd_tenant_topology_id] && @record.respond_to?(:cicd_tenant_topology_id=)
      @record.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
    end
  end

  def create
    @record = CicdTenantTopology.new(allowed_params)
    if @record.save
      redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_create)
    else
      render :new
    end
  end

  def edit
    @record = CicdTenantTopology.find(params[:id])
  end

  def update
    @record = CicdTenantTopology.find(params[:id])
    if @record.update(allowed_params)
      respond_to do |format|
        format.html { redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_update) }
        format.json { render json: { ok: true, name: @record.name } }
      end
    else
      respond_to do |format|
        format.html { render :edit }
        format.json { render json: { ok: false, errors: @record.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    @record = CicdTenantTopology.find(params[:id])
    @record.destroy
    redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_delete)
  end


  def confirm_destroy
    @record = CicdTenantTopology.find(params[:id])
    @dependent_counts = {}
    @dependent_counts[:tenant_components] = @record.tenant_components.count if @record.respond_to?(:tenant_components)
    @dependent_counts[:tenant_environments] = @record.tenant_environments.count if @record.respond_to?(:tenant_environments)
    @dependent_counts[:project_links] = @record.project_links.count if @record.respond_to?(:project_links)
  end
  private

  def allowed_params
    params.require(:cicd_tenant_topology).permit(:name, :cicd_product_type_id, :cicd_build_server_id)
  end
end
