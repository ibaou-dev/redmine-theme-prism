class CicdApiController < ::ApplicationController
  skip_before_action :verify_authenticity_token
  accept_api_auth :create_build, :create_deployment

  # POST /cicd/builds
  #
  # Required params: project_id, build_number, status
  # Optional params: git_hash, branch, build_url, issue_ids[], component_name
  #
  # If the project has a topology configured, `component_name` (or auto-detect
  # when only one component is registered) is resolved to a CicdTenantComponent FK.
  def create_build
    Rails.logger.info("PipelineTracker [API]: create_build — #{safe_log_params}")

    project = find_project(params[:project_id])
    return render_not_found('Project') if project.nil?

    build = CicdBuild.find_or_initialize_by(
      project_id:   project.id,
      build_number: params[:build_number]
    )

    build.git_hash   = params[:git_hash]   if params[:git_hash].present?
    build.branch     = params[:branch]     if params[:branch].present?
    build.status     = params[:status]     if params[:status].present?
    build.build_url  = params[:build_url]  if params[:build_url].present?

    # Changeset lookup (best-effort, never fails the request)
    if params[:git_hash].present? && build.changeset.nil?
      build.changeset = find_changeset(project, params[:git_hash])
    end

    # Soft-link to topology component
    build.cicd_tenant_component_id =
      RedminePipelineTracker::Services::SoftLinkResolver
        .resolve_component(project, params[:component_name])
        &.id

    build.touch unless build.new_record?

    if build.save
      link_issues(build, params[:issue_ids])
      render json: { id: build.id, status: 'success' }, status: :ok
    else
      Rails.logger.error("PipelineTracker [API]: create_build failed — #{build.errors.full_messages}")
      render json: { errors: build.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # GET /cicd/matrix_info?component_id=X&environment_id=Y
  #
  # Used by the deployment issue form to show a live preview of what will be
  # deployed when a BA selects a component + environment combination.
  # Requires a logged-in Redmine session (not API key auth).
  def matrix_info
    return render json: { error: 'Unauthorized' }, status: :unauthorized unless User.current.logged?

    matrix = CicdDeploymentMatrix.find_by(
      cicd_tenant_component_id:  params[:component_id],
      cicd_tenant_environment_id: params[:environment_id]
    )

    unless matrix
      return render json: { configured: false }, status: :ok
    end

    last_dep = CicdDeployment.where(cicd_deployment_matrix_id: matrix.id)
                              .order(updated_at: :desc).first

    render json: {
      configured:              true,
      target_branch:           matrix.target_branch.presence,
      target_version:          matrix.target_version.presence,
      pipeline_name:           matrix.pipeline_name.presence,
      last_deployment_status:  last_dep&.status,
      last_deployment_date:    last_dep ? last_dep.updated_at.strftime('%Y-%m-%d %H:%M') : nil
    }, status: :ok
  end

  # GET /cicd/branches?component_id=X
  #
  # Returns branch names from the repository linked to the given CicdTenantComponent.
  # Priority: component.repository_id (direct link) > projects linked via CicdProjectComponent.
  # Returns { branches: [...], hint: "..." } — hint is non-null when branches are empty
  # due to missing configuration, so the form can display a helpful message.
  def branches
    return render json: { error: 'Unauthorized' }, status: :unauthorized unless User.current.logged?

    component = CicdTenantComponent.find_by(id: params[:component_id])
    return render json: { branches: [], hint: nil } unless component

    branch_names = collect_branches_for_component(component)
    hint = nil

    if branch_names.empty?
      project_ids = CicdProjectComponent.where(cicd_tenant_component_id: component.id).pluck(:project_id)
      if component.repository_id.blank? && project_ids.empty?
        hint = 'No repository configured for this component. Set a Git Repository on the component form, or link a project via Project Settings \u203a Pipeline Tracker.'
      end
    end

    render json: { branches: branch_names.map { |name| { name: name } }, hint: hint }, status: :ok
  end

  # GET /cicd/versions?component_id=X
  #
  # Returns Redmine versions from all projects that have this component linked,
  # excluding closed versions. Returns { versions: [...], hint: "..." } — hint is
  # non-null when versions are empty due to missing project links.
  def versions
    return render json: { error: 'Unauthorized' }, status: :unauthorized unless User.current.logged?

    component = CicdTenantComponent.find_by(id: params[:component_id])
    return render json: { versions: [], hint: nil } unless component

    project_ids = CicdProjectComponent
      .where(cicd_tenant_component_id: component.id)
      .pluck(:project_id)

    if project_ids.empty?
      hint = 'No project is linked to this component. Link a project via Project Settings \u203a Pipeline Tracker to enable version selection.'
      return render json: { versions: [], hint: hint }, status: :ok
    end

    version_list = Version
      .where(project_id: project_ids, status: %w[open locked])
      .order(:name)
      .map { |v| { id: v.id, name: v.name, status: v.status, project: v.project&.name } }
      .uniq { |v| v[:name] }

    render json: { versions: version_list, hint: nil }, status: :ok
  end

  # POST /cicd/deployments
  #
  # Required params: environment_name, status
  # Build lookup: build_id  OR  (git_hash + build_number)
  # Optional params: job_url, deployment_issue_id
  #
  # If the associated build has a resolved component AND the environment_name
  # matches a topology environment, the deployment is soft-linked to the matrix cell.
  def create_deployment
    Rails.logger.info("PipelineTracker [API]: create_deployment — #{safe_log_params}")

    build = find_build_for_deployment
    return render_not_found('Build') if build.nil?

    deployment = CicdDeployment.find_or_initialize_by(
      build:            build,
      environment_name: params[:environment_name]
    )

    deployment.status  = params[:status]  if params[:status].present?
    deployment.job_url = params[:job_url] if params[:job_url].present?

    # Soft-link to topology environment + matrix cell
    env, matrix = RedminePipelineTracker::Services::SoftLinkResolver
      .resolve_environment_and_matrix(build, params[:environment_name])

    deployment.cicd_tenant_environment_id = env&.id
    deployment.cicd_deployment_matrix_id  = matrix&.id

    # Optional: link to the deployment-request issue that triggered this deployment
    if params[:deployment_issue_id].present?
      deployment.cicd_issue_id = params[:deployment_issue_id].to_i
    end

    deployment.touch unless deployment.new_record?

    if deployment.save
      render json: { id: deployment.id, status: 'success' }, status: :ok
    else
      Rails.logger.error("PipelineTracker [API]: create_deployment failed — #{deployment.errors.full_messages}")
      render json: { errors: deployment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def find_project(id)
    Project.find(id)
  rescue ActiveRecord::RecordNotFound
    Project.find_by(identifier: id.to_s)
  end

  def find_build_for_deployment
    if params[:build_id].present?
      CicdBuild.find_by(id: params[:build_id])
    elsif params[:git_hash].present? && params[:build_number].present?
      CicdBuild.find_by(git_hash: params[:git_hash], build_number: params[:build_number])
    end
  end

  def find_changeset(project, git_hash)
    project.repositories.each do |repo|
      cs = Changeset.find_by(repository_id: repo.id, revision: git_hash) ||
           Changeset.find_by(repository_id: repo.id, scmid:    git_hash)
      return cs if cs
    end
    nil
  end

  def link_issues(build, issue_ids)
    return unless issue_ids.is_a?(Array)

    issue_ids.each do |id|
      issue = Issue.find_by(id: id)
      if issue
        build.issues << issue unless build.issues.include?(issue)
        Rails.logger.info("PipelineTracker [API]: Linked issue ##{issue.id} to build #{build.id}")
      else
        Rails.logger.warn("PipelineTracker [API]: Issue ##{id} not found during linking")
      end
    end
  end

  # Collects branch names for a component.
  # Priority: direct repository_id link (for monorepos) > indirect via linked projects.
  def collect_branches_for_component(component)
    # Direct repository link takes priority — handles monorepos and pre-linked configs
    if component.repository_id.present?
      repo = Repository.find_by(id: component.repository_id)
      if repo.is_a?(Repository::Git)
        begin
          return repo.branches.map(&:to_s).uniq.sort
        rescue => e
          Rails.logger.warn("PipelineTracker: could not read branches for repo #{repo.id}: #{e.message}")
          return []
        end
      end
    end

    # Fall back: discover repos via projects linked to this component
    project_ids = CicdProjectComponent
      .where(cicd_tenant_component_id: component.id)
      .pluck(:project_id)

    branches = []
    Project.where(id: project_ids).each do |project|
      project.repositories.select { |r| r.is_a?(Repository::Git) }.each do |repo|
        begin
          branches.concat(repo.branches.map(&:to_s))
        rescue => e
          Rails.logger.warn("PipelineTracker: could not read branches for repo #{repo.id}: #{e.message}")
        end
      end
    end
    branches.uniq.sort
  rescue => e
    Rails.logger.warn("PipelineTracker: collect_branches_for_component error: #{e.message}")
    []
  end

  def render_not_found(resource)
    render json: { error: "#{resource} not found" }, status: :not_found
  end

  # Exclude sensitive/noisy keys from log lines.
  def safe_log_params
    params.to_unsafe_h
          .except('controller', 'action', 'format')
          .to_s
          .truncate(300)
  end
end
