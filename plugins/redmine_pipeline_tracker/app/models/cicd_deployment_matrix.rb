class CicdDeploymentMatrix < ActiveRecord::Base
  self.table_name = 'cicd_deployment_matrices'
  belongs_to :tenant_environment, class_name: 'CicdTenantEnvironment', foreign_key: 'cicd_tenant_environment_id'
  belongs_to :tenant_component,   class_name: 'CicdTenantComponent',   foreign_key: 'cicd_tenant_component_id'
  belongs_to :cicd_build_server,  optional: true

  has_many :deployment_dependencies, class_name: 'CicdDeploymentDependency',
           foreign_key: 'cicd_deployment_matrix_id', dependent: :destroy
  has_many :reverse_dependencies, class_name: 'CicdDeploymentDependency',
           foreign_key: 'depends_on_matrix_id', dependent: :destroy
  has_many :matrix_changes, class_name: 'CicdMatrixChange',
           foreign_key: 'cicd_deployment_matrix_id', dependent: :destroy

  validates :cicd_tenant_environment_id, uniqueness: { scope: :cicd_tenant_component_id }

  after_update :record_audit_changes

  private

  AUDITED_FIELDS = %w[target_branch target_version pipeline_name].freeze

  def record_audit_changes
    actor = User.current
    return unless actor&.id

    saved_changes.slice(*AUDITED_FIELDS).each do |field, (old_val, new_val)|
      CicdMatrixChange.create!(
        cicd_deployment_matrix_id: id,
        user_id:                   actor.id,
        field_name:                field,
        old_value:                 old_val.presence,
        new_value:                 new_val.presence
      )
    end
  end
end
