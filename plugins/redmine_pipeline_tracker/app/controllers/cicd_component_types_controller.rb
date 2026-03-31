class CicdComponentTypesController < ApplicationController
  layout 'admin'
  before_action :require_admin

  def new
    @record = CicdComponentType.new
    if params[:cicd_tenant_topology_id] && @record.respond_to?(:cicd_tenant_topology_id=)
      @record.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
    end
  end

  def create
    @record = CicdComponentType.new(allowed_params)
    if @record.save
      redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_create)
    else
      render :new
    end
  end

  def edit
    @record = CicdComponentType.find(params[:id])
  end

  def update
    @record = CicdComponentType.find(params[:id])
    if @record.update(allowed_params)
      redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_update)
    else
      render :edit
    end
  end

  def destroy
    @record = CicdComponentType.find(params[:id])
    @record.destroy
    redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_delete)
  end


  def confirm_destroy
    @record = CicdComponentType.find(params[:id])
    @dependent_counts = {}
    @dependent_counts[:tenant_components] = @record.tenant_components.count if @record.respond_to?(:tenant_components)
  end
  private

  def allowed_params
    params.require(:cicd_component_type).permit(:name, :cicd_product_type_id)
  end
end
