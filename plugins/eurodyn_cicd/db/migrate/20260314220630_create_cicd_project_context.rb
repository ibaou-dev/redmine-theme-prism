class CreateCicdProjectContext < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_project_topology_links do |t|
      t.references :project, null: false, foreign_key: true
      t.references :cicd_tenant_topology, null: false, foreign_key: true
      t.timestamps
    end

    create_table :cicd_project_components do |t|
      t.references :project, null: false, foreign_key: true
      t.references :cicd_tenant_component, null: false, foreign_key: true
      t.timestamps
    end
  end
end
