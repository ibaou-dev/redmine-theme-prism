class CreateCicdDeployments < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_deployments do |t|
      t.integer :build_id
      t.string :environment_name
      t.string :status
      t.string :job_url
    end
  end
end
