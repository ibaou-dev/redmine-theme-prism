class CicdTenantEnvironment < ActiveRecord::Base
  self.table_name = 'cicd_tenant_environments'
  belongs_to :tenant_topology, class_name: 'CicdTenantTopology', foreign_key: 'cicd_tenant_topology_id'
  belongs_to :environment_type, class_name: 'CicdEnvironmentType', foreign_key: 'cicd_environment_type_id'
  has_many :deployment_matrices, class_name: 'CicdDeploymentMatrix', foreign_key: 'cicd_tenant_environment_id', dependent: :destroy

  validates :specific_name, presence: true, uniqueness: { scope: :cicd_tenant_topology_id }
end
