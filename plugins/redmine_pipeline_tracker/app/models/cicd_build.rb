class CicdBuild < ActiveRecord::Base
  belongs_to :project
  belongs_to :changeset, optional: true
  has_many :deployments, class_name: 'CicdDeployment', foreign_key: 'build_id', dependent: :destroy
  has_and_belongs_to_many :issues, join_table: 'cicd_builds_issues', foreign_key: 'cicd_build_id', association_foreign_key: 'issue_id'

  validates :git_hash, presence: true
  validates :status, presence: true
  validates :build_number, presence: true

  after_create :log_creation

  private

  def log_creation
    Rails.logger.info("EurodynCICD [Build]: Created new build - Project: #{project_id}, Hash: #{git_hash}, Number: #{build_number}")
  end
end
