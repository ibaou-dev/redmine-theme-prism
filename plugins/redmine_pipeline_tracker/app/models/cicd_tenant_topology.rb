class CicdTenantTopology < ActiveRecord::Base
  self.table_name = 'cicd_tenant_topologies'
  belongs_to :product_type,      class_name: 'CicdProductType', foreign_key: 'cicd_product_type_id'
  belongs_to :cicd_build_server, optional: true
  has_many :tenant_components, class_name: 'CicdTenantComponent', foreign_key: 'cicd_tenant_topology_id', dependent: :destroy
  has_many :tenant_environments, class_name: 'CicdTenantEnvironment', foreign_key: 'cicd_tenant_topology_id', dependent: :destroy
  has_many :project_links, class_name: 'CicdProjectTopologyLink', foreign_key: 'cicd_tenant_topology_id', dependent: :destroy

  validates :name, presence: true, uniqueness: true
end
