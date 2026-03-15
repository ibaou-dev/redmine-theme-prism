class CicdDeploymentDependency < ActiveRecord::Base
  self.table_name = 'cicd_deployment_dependencies'
  belongs_to :deployment_matrix, class_name: 'CicdDeploymentMatrix', foreign_key: 'cicd_deployment_matrix_id'
  belongs_to :depends_on, class_name: 'CicdDeploymentMatrix', foreign_key: 'depends_on_matrix_id'

  validates :cicd_deployment_matrix_id, uniqueness: { scope: :depends_on_matrix_id }
end
