class CicdDeployment < ActiveRecord::Base
  belongs_to :build,
             class_name:  'CicdBuild',
             foreign_key: 'build_id'
  belongs_to :cicd_tenant_environment,
             class_name:  'CicdTenantEnvironment',
             foreign_key: 'cicd_tenant_environment_id',
             optional:    true
  belongs_to :cicd_deployment_matrix,
             class_name:  'CicdDeploymentMatrix',
             foreign_key: 'cicd_deployment_matrix_id',
             optional:    true
  belongs_to :cicd_issue,
             class_name:  'Issue',
             foreign_key: 'cicd_issue_id',
             optional:    true

  validates :environment_name, presence: true
  validates :status,           presence: true
  validates :environment_name, uniqueness: { scope: :build_id }

  # Returns true when this deployment has been matched to a topology matrix cell.
  def matrix_resolved?
    cicd_deployment_matrix_id.present?
  end

  after_create :log_creation

  private

  def log_creation
    resolved = matrix_resolved? ? " matrix=#{cicd_deployment_matrix_id}" : ' (unresolved)'
    Rails.logger.info("PipelineTracker [Deployment]: Created deployment — " \
                      "build=#{build_id} env=#{environment_name} status=#{status}#{resolved}")
  end
end
