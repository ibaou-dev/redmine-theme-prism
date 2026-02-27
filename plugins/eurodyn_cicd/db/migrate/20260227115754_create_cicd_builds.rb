class CreateCicdBuilds < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_builds do |t|
      t.integer :project_id
      t.integer :changeset_id
      t.string :git_hash
      t.string :branch
      t.string :status
      t.string :build_number
      t.string :build_url
    end
  end
end
