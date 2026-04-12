class CicdTenantComponent < ActiveRecord::Base
  self.table_name = 'cicd_tenant_components'
  belongs_to :tenant_topology, class_name: 'CicdTenantTopology', foreign_key: 'cicd_tenant_topology_id'
  belongs_to :component_type, class_name: 'CicdComponentType', foreign_key: 'cicd_component_type_id'
  belongs_to :repository, optional: true
  has_many :deployment_matrices, class_name: 'CicdDeploymentMatrix', foreign_key: 'cicd_tenant_component_id', dependent: :destroy
  has_many :project_components, class_name: 'CicdProjectComponent', foreign_key: 'cicd_tenant_component_id', dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :cicd_tenant_topology_id }
end
