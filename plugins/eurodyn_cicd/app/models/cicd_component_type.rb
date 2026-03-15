class CicdComponentType < ActiveRecord::Base
  self.table_name = 'cicd_component_types'
  belongs_to :product_type, class_name: 'CicdProductType', foreign_key: 'cicd_product_type_id'
  has_many :tenant_components, class_name: 'CicdTenantComponent', foreign_key: 'cicd_component_type_id', dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :cicd_product_type_id }
end
