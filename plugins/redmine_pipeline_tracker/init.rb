require 'redmine'

Redmine::Plugin.register :redmine_pipeline_tracker do
  name        'Redmine Pipeline Tracker'
  author      'ibaou'
  description 'Connects CI/CD builds and deployments with Redmine issues via a deployment topology registry'
  version     '0.3.0'
  url         'https://github.com/ibaou-dev/redmine_pipeline_tracker'
  author_url  'https://github.com/ibaou-dev'

  requires_redmine version_or_higher: '5.0'

  project_module :redmine_pipeline_tracker do
    permission :view_cicd_builds,       { cicd_issues_tab:       [:builds] },          read: true
    permission :view_cicd_deployments,  { cicd_issues_tab:       [:deployments] },      read: true
    permission :manage_cicd_link,       { cicd_project_settings: [:show, :update] },    require: :member
  end

  menu :admin_menu, :redmine_pipeline_tracker,
       { controller: 'cicd_admin', action: 'index' },
       caption: 'Pipeline Registry',
       html:    { class: 'icon icon-server' }

  settings default: { 'deployment_tracker_ids' => [] },
           partial: 'settings/redmine_pipeline_tracker_settings'
end

# Services (must load before controllers that use them)
require_relative 'lib/redmine_pipeline_tracker/services/soft_link_resolver'
require_relative 'lib/redmine_pipeline_tracker/services/jenkins_client'

# Hooks (self-register on load)
require_relative 'lib/redmine_pipeline_tracker/hooks/view_layouts_base_html_head_hook'
require_relative 'lib/redmine_pipeline_tracker/hooks/view_issues_show_details_bottom_hook'
require_relative 'lib/redmine_pipeline_tracker/hooks/view_issues_form_details_bottom_hook'
require_relative 'lib/redmine_pipeline_tracker/hooks/controller_issues_hook'

# Patches
require_relative 'lib/redmine_pipeline_tracker/patches/projects_helper_patch'
require_relative 'lib/redmine_pipeline_tracker/patches/project_patch'
require_relative 'lib/redmine_pipeline_tracker/patches/issue_patch'

# Apply patches immediately (initial request cycle)
ProjectsHelper.send(:include, RedminePipelineTracker::Patches::ProjectsHelperPatch)
Project.send(:include,        RedminePipelineTracker::Patches::ProjectPatch)
Issue.send(:include,          RedminePipelineTracker::Patches::IssuePatch)

# Re-apply after each code reload in development
Rails.application.config.to_prepare do
  ProjectsHelper.send(:include, RedminePipelineTracker::Patches::ProjectsHelperPatch)
  Project.send(:include,        RedminePipelineTracker::Patches::ProjectPatch)
  Issue.send(:include,          RedminePipelineTracker::Patches::IssuePatch)
end
