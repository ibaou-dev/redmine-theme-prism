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
  end
end

require_relative 'lib/eurodyn_cicd/hooks/view_issues_show_details_bottom_hook'
