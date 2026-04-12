class CreateCicdBuildServers < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_build_servers do |t|
      t.string  :name,        null: false
      t.string  :server_type, null: false, default: 'jenkins'  # 'jenkins' | 'gitlab'
      t.string  :base_url,    null: false
      t.string  :auth_user
      t.text    :auth_token   # stored as-is; protected by admin-only access
      t.boolean :active,      null: false, default: true
      t.timestamps
    end
    add_index :cicd_build_servers, :name, unique: true

    # Nullable FK: a topology has a default build server;
    # individual matrix cells may override it.
    add_column :cicd_tenant_topologies,  :cicd_build_server_id, :integer
    add_column :cicd_deployment_matrices, :cicd_build_server_id, :integer

    add_index :cicd_tenant_topologies,  :cicd_build_server_id
    add_index :cicd_deployment_matrices, :cicd_build_server_id
  end
end
