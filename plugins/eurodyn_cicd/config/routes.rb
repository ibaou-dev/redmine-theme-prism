# Plugin's routes
# See: http://guides.rubyonrails.org/routing.html
post 'cicd/builds', to: 'cicd_api#create_build'
post 'cicd/deployments', to: 'cicd_api#create_deployment'
