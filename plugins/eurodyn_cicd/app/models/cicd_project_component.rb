class CicdProjectComponent < ActiveRecord::Base
  self.table_name = 'cicd_project_components'
  belongs_to :project
  belongs_to :tenant_component, class_name: 'CicdTenantComponent', foreign_key: 'cicd_tenant_component_id'

  validates :project_id, uniqueness: { scope: :cicd_tenant_component_id }
end
