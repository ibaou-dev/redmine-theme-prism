class CicdBuildServer < ActiveRecord::Base
  SERVER_TYPES = %w[jenkins gitlab].freeze

  has_many :topology_defaults, class_name: 'CicdTenantTopology',
                               foreign_key: 'cicd_build_server_id', dependent: :nullify
  has_many :matrix_overrides, class_name: 'CicdDeploymentMatrix',
                              foreign_key: 'cicd_build_server_id', dependent: :nullify

  validates :name,        presence: true, uniqueness: true
  validates :server_type, presence: true, inclusion: { in: SERVER_TYPES }
  validates :base_url,    presence: true

  scope :active, -> { where(active: true) }

  def jenkins? = server_type == 'jenkins'
  def gitlab?  = server_type == 'gitlab'

  # Returns the display label shown in dropdowns.
  def display_label
    "#{name} (#{server_type})"
  end

  # Strips trailing slash from base_url for consistent path building.
  def base_url_clean
    base_url.to_s.chomp('/')
  end
end
