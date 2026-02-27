class CicdDeployment < ActiveRecord::Base
  belongs_to :build, class_name: 'CicdBuild'

  validates :environment_name, presence: true
  validates :status, presence: true

  after_create :log_creation

  private

  def log_creation
    Rails.logger.info("EurodynCICD [Deployment]: Created new deployment - Build: #{build_id}, Env: #{environment_name}, Status: #{status}")
  end
end
