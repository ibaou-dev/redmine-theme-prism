class CreateCicdMatrixChanges < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_matrix_changes do |t|
      t.integer :cicd_deployment_matrix_id, null: false
      t.integer :user_id,                   null: false
      t.string  :field_name,                null: false  # target_branch, target_version, pipeline_name
      t.text    :old_value
      t.text    :new_value
      t.timestamps
    end
    add_index :cicd_matrix_changes, :cicd_deployment_matrix_id
    add_index :cicd_matrix_changes, :created_at
  end
end
