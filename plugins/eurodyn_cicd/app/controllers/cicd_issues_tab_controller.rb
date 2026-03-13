class CicdIssuesTabController < ApplicationController
  helper :repositories
  before_action :find_issue, :authorize

  def builds
    @builds = CicdBuild.joins(:issues)
                       .where(issues: { id: @issue.id })
                       .order('cicd_builds.created_at DESC')
    
    @limit = per_page_option
    @builds_count = @builds.count
    @builds_pages = Paginator.new @builds_count, @limit, params['page']
    @offset ||= @builds_pages.offset
    @builds = @builds.limit(@limit).offset(@offset).to_a

    render partial: 'cicd_issues_tab/builds', locals: { issue: @issue, builds: @builds }
  end

  def deployments
    builds = CicdBuild.joins(:issues).where(issues: { id: @issue.id })
    @deployments = CicdDeployment.where(build_id: builds.select(:id))
                                 .order('cicd_deployments.created_at DESC')
    
    @limit = per_page_option
    @deployments_count = @deployments.count
    @deployments_pages = Paginator.new @deployments_count, @limit, params['page']
    @offset ||= @deployments_pages.offset
    @deployments = @deployments.limit(@limit).offset(@offset).to_a

    render partial: 'cicd_issues_tab/deployments', locals: { issue: @issue, deployments: @deployments }
  end

  private

  def find_issue
    @issue = Issue.find(params[:id])
    @project = @issue.project
  rescue ActiveRecord::RecordNotFound
    render_404
  end
end
