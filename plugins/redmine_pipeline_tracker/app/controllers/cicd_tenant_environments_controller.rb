class CicdTenantEnvironmentsController < ApplicationController
  layout 'admin'
  before_action :require_admin

  def new
    @record = CicdTenantEnvironment.new
    if params[:cicd_tenant_topology_id] && @record.respond_to?(:cicd_tenant_topology_id=)
      @record.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
    end
  end

  def create
    @record = CicdTenantEnvironment.new(allowed_params)
    if @record.save
      redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_create)
    else
      render :new
    end
  end

  def edit
    @record = CicdTenantEnvironment.find(params[:id])
  end

  def update
    @record = CicdTenantEnvironment.find(params[:id])
    if @record.update(allowed_params)
      redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_update)
    else
      render :edit
    end
  end

  def destroy
    @record = CicdTenantEnvironment.find(params[:id])
    @record.destroy
    redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_delete)
  end


  def confirm_destroy
    @record = CicdTenantEnvironment.find(params[:id])
    @dependent_counts = {}
    @dependent_counts[:deployment_matrices] = @record.deployment_matrices.count if @record.respond_to?(:deployment_matrices)
  end
  private

  def allowed_params
    params.require(:cicd_tenant_environment).permit(:specific_name, :cicd_tenant_topology_id, :cicd_environment_type_id)
  end
end
