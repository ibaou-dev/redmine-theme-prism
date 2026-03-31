class CicdProductType < ActiveRecord::Base
  self.table_name = 'cicd_product_types'
  has_many :component_types, class_name: 'CicdComponentType', foreign_key: 'cicd_product_type_id', dependent: :destroy
  has_many :tenant_topologies, class_name: 'CicdTenantTopology', foreign_key: 'cicd_product_type_id', dependent: :destroy

  validates :name, presence: true, uniqueness: true
end
