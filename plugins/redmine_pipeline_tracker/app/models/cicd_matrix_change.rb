class CicdMatrixChange < ActiveRecord::Base
  self.table_name = 'cicd_matrix_changes'

  belongs_to :cicd_deployment_matrix, class_name: 'CicdDeploymentMatrix',
             foreign_key: 'cicd_deployment_matrix_id'
  belongs_to :user

  validates :field_name, presence: true,
            inclusion: { in: %w[target_branch target_version pipeline_name] }

  AUDITED_FIELDS = %w[target_branch target_version pipeline_name].freeze
end
