Redmine::Plugin.register :eurodyn_cicd do
  name 'Eurodyn CI/CD plugin'
  author 'Ioannis Baourdos'
  description 'CI/CD plugin for Redmine'
  version '0.0.1'
  url 'https://gitea-eproc.eurodyn.com/eurodyn/epps-base-eproc'
  author_url 'https://gitea-eproc.eurodyn.com/ibaou'

  project_module :eurodyn_cicd do
    permission :view_cicd_builds, public: true
  end
end

require_relative 'lib/eurodyn_cicd/hooks/view_issues_show_details_bottom_hook'
