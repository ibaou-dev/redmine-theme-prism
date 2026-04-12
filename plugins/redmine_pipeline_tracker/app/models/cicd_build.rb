class CicdBuild < ActiveRecord::Base
  belongs_to :project
  belongs_to :changeset, optional: true
  belongs_to :cicd_tenant_component,
             class_name:  'CicdTenantComponent',
             foreign_key: 'cicd_tenant_component_id',
             optional:    true

  has_many :deployments,
           class_name:   'CicdDeployment',
           foreign_key:  'build_id',
           dependent:    :destroy
  has_and_belongs_to_many :issues,
                           join_table:              'cicd_builds_issues',
                           foreign_key:             'cicd_build_id',
                           association_foreign_key: 'issue_id'

  # git_hash is optional: some CI events (scheduled, manual) lack git context.
  validates :status,       presence: true
  validates :build_number, presence: true

  # Returns true when this build has been matched to a topology component.
  def topology_resolved?
    cicd_tenant_component_id.present?
  end

  after_create :log_creation

  private

  def log_creation
    Rails.logger.info("PipelineTracker [Build]: Created build ##{build_number} — " \
                      "project=#{project_id} hash=#{git_hash.inspect} component=#{cicd_tenant_component_id.inspect}")
  end
end
