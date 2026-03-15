class CicdEnvironmentTypesController < ApplicationController
  layout 'admin'
  before_action :require_admin

  def new
    @record = CicdEnvironmentType.new
    if params[:cicd_tenant_topology_id] && @record.respond_to?(:cicd_tenant_topology_id=)
      @record.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
    end
  end

  def create
    @record = CicdEnvironmentType.new(allowed_params)
    if @record.save
      redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_create)
    else
      render :new
    end
  end

  def edit
    @record = CicdEnvironmentType.find(params[:id])
  end

  def update
    @record = CicdEnvironmentType.find(params[:id])
    if @record.update(allowed_params)
      redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_update)
    else
      render :edit
    end
  end

  def destroy
    @record = CicdEnvironmentType.find(params[:id])
    @record.destroy
    redirect_to cicd_admin_master_definitions_path, notice: l(:notice_successful_delete)
  end


  def confirm_destroy
    @record = CicdEnvironmentType.find(params[:id])
    @dependent_counts = {}
    @dependent_counts[:tenant_environments] = @record.tenant_environments.count if @record.respond_to?(:tenant_environments)
  end
  private

  def allowed_params
    params.require(:cicd_environment_type).permit(:name)
  end
end
