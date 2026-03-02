# Plugin's routes
# See: http://guides.rubyonrails.org/routing.html
post 'cicd/builds', to: 'cicd_api#create_build'
post 'cicd/deployments', to: 'cicd_api#create_deployment'

# Routes for JS issue tabs
get 'issues/:id/cicd_builds', to: 'cicd_issues_tab#builds', as: 'plugin_eurodyn_cicd_builds_tab'
get 'issues/:id/cicd_deployments', to: 'cicd_issues_tab#deployments', as: 'plugin_eurodyn_cicd_deployments_tab'
