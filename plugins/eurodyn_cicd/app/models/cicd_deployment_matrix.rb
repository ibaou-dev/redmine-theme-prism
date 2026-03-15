class CicdDeploymentMatrix < ActiveRecord::Base
  self.table_name = 'cicd_deployment_matrices'
  belongs_to :tenant_environment, class_name: 'CicdTenantEnvironment', foreign_key: 'cicd_tenant_environment_id'
  belongs_to :tenant_component, class_name: 'CicdTenantComponent', foreign_key: 'cicd_tenant_component_id'
  
  has_many :deployment_dependencies, class_name: 'CicdDeploymentDependency', foreign_key: 'cicd_deployment_matrix_id', dependent: :destroy
  has_many :reverse_dependencies, class_name: 'CicdDeploymentDependency', foreign_key: 'depends_on_matrix_id', dependent: :destroy

  validates :cicd_tenant_environment_id, uniqueness: { scope: :cicd_tenant_component_id }
end
