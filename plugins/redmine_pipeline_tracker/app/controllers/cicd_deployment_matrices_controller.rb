class CicdDeploymentMatricesController < ApplicationController
  layout 'admin'
  before_action :require_admin

  def new
    @record = CicdDeploymentMatrix.new
    if params[:env_id] && params[:comp_id]
      @record.cicd_tenant_environment_id = params[:env_id]
      @record.cicd_tenant_component_id = params[:comp_id]
    end
  end

  def create
    @record = CicdDeploymentMatrix.new(allowed_params)
    if @record.save
      redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_create)
    else
      render :new
    end
  end

  def edit
    @record = CicdDeploymentMatrix.find(params[:id])
  end

  def update
    @record = CicdDeploymentMatrix.find(params[:id])
    if @record.update(allowed_params)
      redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_update)
    else
      render :edit
    end
  end

  def destroy
    @record = CicdDeploymentMatrix.find(params[:id])
    @record.destroy
    redirect_to cicd_admin_topology_builder_path, notice: l(:notice_successful_delete)
  end


  def confirm_destroy
    @record = CicdDeploymentMatrix.find(params[:id])
    @dependent_counts = {}
  end

  def history
    @record  = CicdDeploymentMatrix.find(params[:id])
    @changes = @record.matrix_changes.includes(:user).order(created_at: :desc).limit(50)
    render layout: false
  end
  private

  def allowed_params
    params.require(:cicd_deployment_matrix).permit(:cicd_tenant_environment_id, :cicd_tenant_component_id, :target_branch, :target_version, :pipeline_name, :cicd_build_server_id)
  end
end
