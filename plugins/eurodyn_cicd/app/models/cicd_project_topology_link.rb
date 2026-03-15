class CicdProjectTopologyLink < ActiveRecord::Base
  self.table_name = 'cicd_project_topology_links'
  belongs_to :project
  belongs_to :tenant_topology, class_name: 'CicdTenantTopology', foreign_key: 'cicd_tenant_topology_id'

  validates :project_id, uniqueness: true
end
