class CicdEnvironmentType < ActiveRecord::Base
  self.table_name = 'cicd_environment_types'
  has_many :tenant_environments, class_name: 'CicdTenantEnvironment', foreign_key: 'cicd_environment_type_id', dependent: :destroy

  validates :name, presence: true, uniqueness: true
end
