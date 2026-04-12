# Plugin's routes
# See: http://guides.rubyonrails.org/routing.html
post 'cicd/builds',       to: 'cicd_api#create_build'
post 'cicd/deployments',  to: 'cicd_api#create_deployment'
get  'cicd/matrix_info',  to: 'cicd_api#matrix_info',  as: 'cicd_matrix_info'
get  'cicd/branches',     to: 'cicd_api#branches',     as: 'cicd_branches'
get  'cicd/versions',     to: 'cicd_api#versions',     as: 'cicd_versions'

# Routes for JS issue tabs
get 'issues/:id/cicd_builds', to: 'cicd_issues_tab#builds', as: 'plugin_redmine_pipeline_tracker_builds_tab'
get 'issues/:id/cicd_deployments', to: 'cicd_issues_tab#deployments', as: 'plugin_redmine_pipeline_tracker_deployments_tab'

# Admin routes
get 'cicd_admin', to: 'cicd_admin#index'
get 'cicd_admin/master_definitions', to: 'cicd_admin#master_definitions', as: 'cicd_admin_master_definitions'
get 'cicd_admin/topology_builder', to: 'cicd_admin#topology_builder', as: 'cicd_admin_topology_builder'

# CRUD for Global Registry
resources :cicd_product_types do
  get :confirm_destroy, on: :member
end
resources :cicd_component_types do
  get :confirm_destroy, on: :member
end
resources :cicd_environment_types do
  get :confirm_destroy, on: :member
end
resources :cicd_tenant_topologies do
  get :confirm_destroy, on: :member
end
resources :cicd_tenant_components do
  get :confirm_destroy, on: :member
end
resources :cicd_tenant_environments do
  get :confirm_destroy, on: :member
end
resources :cicd_deployment_matrices do
  get :confirm_destroy, on: :member
  get :history,         on: :member
end

# Build Server Registry
resources :cicd_build_servers do
  get  :confirm_destroy, on: :member
  post :test_connection, on: :member
  get  :browse_jobs,     on: :member
end

# Project Settings routes
get 'projects/:project_id/cicd_project_settings', to: 'cicd_project_settings#show'
post 'projects/:project_id/cicd_project_settings/update', to: 'cicd_project_settings#update'
