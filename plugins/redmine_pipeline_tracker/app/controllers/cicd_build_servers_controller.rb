class CicdBuildServersController < ::ApplicationController
  before_action :require_admin
  before_action :find_build_server, only: [:edit, :update, :destroy, :confirm_destroy,
                                           :test_connection, :browse_jobs]

  layout 'admin'

  def index
    @servers = CicdBuildServer.order(:name)
  end

  def new
    @server = CicdBuildServer.new(server_type: 'jenkins', active: true)
  end

  def create
    @server = CicdBuildServer.new(server_params)
    if @server.save
      flash[:notice] = l(:notice_successful_create)
      redirect_to cicd_build_servers_path
    else
      render :new
    end
  end

  def edit; end

  def update
    # Don't overwrite the stored token if the field was left blank.
    params[:cicd_build_server].delete(:auth_token) if params.dig(:cicd_build_server, :auth_token).blank?
    if @server.update(server_params)
      flash[:notice] = l(:notice_successful_update)
      redirect_to cicd_build_servers_path
    else
      render :edit
    end
  end

  def confirm_destroy; end

  def destroy
    @server.destroy
    flash[:notice] = l(:notice_successful_delete)
    redirect_to cicd_build_servers_path
  end

  # POST /cicd_build_servers/:id/test_connection  (JSON)
  def test_connection
    client = RedminePipelineTracker::Services::JenkinsClient.new(@server)
    client.test_connection
    render json: { ok: true, message: 'Connection successful' }
  rescue RedminePipelineTracker::Services::JenkinsClient::AuthError => e
    render json: { ok: false, message: e.message }, status: :unauthorized
  rescue RedminePipelineTracker::Services::JenkinsClient::ConnectionError => e
    render json: { ok: false, message: e.message }, status: :bad_gateway
  end

  # GET /cicd_build_servers/:id/browse_jobs?path=FOLDER/SUB  (JSON)
  def browse_jobs
    folder_path = params[:path].presence
    client      = RedminePipelineTracker::Services::JenkinsClient.new(@server)
    jobs        = client.list_jobs(folder_path)
    render json: jobs
  rescue RedminePipelineTracker::Services::JenkinsClient::AuthError => e
    render json: { error: e.message }, status: :unauthorized
  rescue RedminePipelineTracker::Services::JenkinsClient::ConnectionError => e
    render json: { error: e.message }, status: :bad_gateway
  end

  private

  def find_build_server
    @server = CicdBuildServer.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def server_params
    params.require(:cicd_build_server).permit(
      :name, :server_type, :base_url, :auth_user, :auth_token, :active
    )
  end
end
