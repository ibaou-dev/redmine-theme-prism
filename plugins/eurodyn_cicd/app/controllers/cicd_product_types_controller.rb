class CicdProductTypesController < ApplicationController
  layout 'admin'
  before_action :require_admin

  def new
    @record = CicdProductType.new
    if params[:cicd_tenant_topology_id] && @record.respond_to?(:cicd_tenant_topology_id=)
      @record.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
    end
  end

  def create
    @record = CicdProductType.new(allowed_params)
    if @record.save
      redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_create)
    else
      render :new
    end
  end

  def edit
    @record = CicdProductType.find(params[:id])
  end

  def update
    @record = CicdProductType.find(params[:id])
    if @record.update(allowed_params)
      redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_update)
    else
      render :edit
    end
  end

  def destroy
    @record = CicdProductType.find(params[:id])
    @record.destroy
    redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_delete)
  end


  def confirm_destroy
    @record = CicdProductType.find(params[:id])
    @dependent_counts = {}
    @dependent_counts[:component_types] = @record.component_types.count if @record.respond_to?(:component_types)
    @dependent_counts[:tenant_topologies] = @record.tenant_topologies.count if @record.respond_to?(:tenant_topologies)
  end
  private

  def allowed_params
    params.require(:cicd_product_type).permit(:name)
  end
end
