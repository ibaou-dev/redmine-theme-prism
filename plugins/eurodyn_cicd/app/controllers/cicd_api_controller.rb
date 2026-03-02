class CicdApiController < ::ApplicationController
  skip_before_action :verify_authenticity_token
  accept_api_auth :create_build, :create_deployment

  def create_build
    Rails.logger.info("EurodynCICD [API]: Received create_build request with payload: #{params.to_unsafe_h.except(:controller, :action)}")
    
    project = begin
      Project.find(params[:project_id])
    rescue ActiveRecord::RecordNotFound
      Project.find_by_identifier(params[:project_id])
    end

    if project.nil?
      Rails.logger.error("EurodynCICD [API]: Project not found: #{params[:project_id]}")
      render json: { error: 'Project not found' }, status: :not_found
      return
    end

    # Handle optional changeset
    changeset = nil
    if params[:git_hash].present?
      # We try to naively match by scmid/revision across project repos
      project.repositories.each do |repo|
        changeset = Changeset.find_by(repository_id: repo.id, revision: params[:git_hash]) || 
                    Changeset.find_by(repository_id: repo.id, scmid: params[:git_hash])
        break if changeset
      end
    end

    build = CicdBuild.find_or_initialize_by(
      project_id: project.id,
      build_number: params[:build_number]
    )
    
    build.git_hash = params[:git_hash] if params[:git_hash].present?
    build.branch = params[:branch] if params[:branch].present?
    build.status = params[:status] if params[:status].present?
    build.build_url = params[:build_url] if params[:build_url].present?
    build.changeset = changeset if changeset
    build.touch if !build.new_record? # Force updated_at to refresh

    if build.save
      link_issues(build, params[:issue_ids])
      render json: { id: build.id, status: 'success' }, status: :ok
    else
      Rails.logger.error("EurodynCICD [API]: Failed to save build: #{build.errors.full_messages}")
      render json: { errors: build.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def create_deployment
    Rails.logger.info("EurodynCICD [API]: Received create_deployment request with payload: #{params.to_unsafe_h.except(:controller, :action)}")

    if params[:build_id].present?
      build = CicdBuild.find_by(id: params[:build_id])
    elsif params[:git_hash].present? && params[:build_number].present?
      build = CicdBuild.find_by(git_hash: params[:git_hash], build_number: params[:build_number])
    end

    if build.nil?
      Rails.logger.error("EurodynCICD [API]: Associated build not found for deployment.")
      render json: { error: 'Associated build not found' }, status: :not_found
      return
    end

    deployment = CicdDeployment.find_or_initialize_by(
      build: build,
      environment_name: params[:environment_name]
    )
    deployment.status = params[:status] if params[:status].present?
    deployment.job_url = params[:job_url] if params[:job_url].present?
    deployment.touch if !deployment.new_record? # Force updated_at refresh

    if deployment.save
      render json: { id: deployment.id, status: 'success' }, status: :ok
    else
      Rails.logger.error("EurodynCICD [API]: Failed to save deployment: #{deployment.errors.full_messages}")
      render json: { errors: deployment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def link_issues(build, issue_ids)
    return unless issue_ids.is_a?(Array)

    issue_ids.each do |id|
      if issue = Issue.find_by(id: id)
        build.issues << issue unless build.issues.include?(issue)
        Rails.logger.info("EurodynCICD [API]: Linked issue \##{issue.id} to build #{build.id}")
      else
        Rails.logger.warn("EurodynCICD [API]: Requested issue \##{id} not found during linking")
      end
    end
  end
end
