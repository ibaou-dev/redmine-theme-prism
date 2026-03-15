class CreateCicdTenantLedger < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_tenant_topologies do |t|
      t.string :name, null: false
      t.references :cicd_product_type, null: false, foreign_key: true
      t.timestamps
    end

    create_table :cicd_tenant_components do |t|
      t.references :cicd_tenant_topology, null: false, foreign_key: true
      t.references :cicd_component_type, null: false, foreign_key: true
      t.string :name, null: false
      t.string :repository_url
      t.timestamps
    end

    create_table :cicd_tenant_environments do |t|
      t.references :cicd_tenant_topology, null: false, foreign_key: true
      t.references :cicd_environment_type, null: false, foreign_key: true
      t.string :specific_name, null: false
      t.timestamps
    end

    create_table :cicd_deployment_matrices do |t|
      t.references :cicd_tenant_environment, null: false, foreign_key: true
      t.references :cicd_tenant_component, null: false, foreign_key: true
      t.string :target_branch
      t.string :target_version
      t.string :pipeline_name
      t.timestamps
    end

    create_table :cicd_deployment_dependencies do |t|
      t.references :cicd_deployment_matrix, null: false, foreign_key: { to_table: :cicd_deployment_matrices }
      t.references :depends_on_matrix, null: false, foreign_key: { to_table: :cicd_deployment_matrices }
      t.timestamps
    end
  end
end
