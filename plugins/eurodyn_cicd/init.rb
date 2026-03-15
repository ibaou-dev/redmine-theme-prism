require 'redmine'

Redmine::Plugin.register :eurodyn_cicd do
  name 'Eurodyn CI/CD Plugin'
  author 'Ioannis Baourdos'
  description 'Connects CI/CD builds and deployments with Redmine issues'
  version '0.0.1'
  url 'http://example.com/path/to/plugin'
  author_url 'http://example.com/about'

  project_module :eurodyn_cicd do
    permission :view_cicd_builds, { :cicd_issues_tab => [:builds] }, :read => true
    permission :view_cicd_deployments, { :cicd_issues_tab => [:deployments] }, :read => true
    permission :manage_cicd_link, { :cicd_project_settings => [:show, :update] }, :require => :member
  end

  menu :admin_menu, :eurodyn_cicd, { controller: 'cicd_admin', action: 'index' }, caption: 'CI/CD Registry', html: { class: 'icon icon-server' }

  settings default: { 'deployment_tracker_ids' => [] }, partial: 'settings/eurodyn_cicd_settings'
end

require_relative 'lib/eurodyn_cicd/hooks/view_issues_show_details_bottom_hook'
require_relative 'lib/eurodyn_cicd/hooks/view_issues_form_details_bottom_hook'
require_relative 'lib/eurodyn_cicd/hooks/controller_issues_hook'
require_relative 'lib/eurodyn_cicd/patches/projects_helper_patch'
require_relative 'lib/eurodyn_cicd/patches/project_patch'

# Apply patches
ProjectsHelper.send(:include, EurodynCicd::Patches::ProjectsHelperPatch)
Project.send(:include, EurodynCicd::Patches::ProjectPatch)

Rails.application.config.to_prepare do
  ProjectsHelper.send(:include, EurodynCicd::Patches::ProjectsHelperPatch)
  Project.send(:include, EurodynCicd::Patches::ProjectPatch)
end
