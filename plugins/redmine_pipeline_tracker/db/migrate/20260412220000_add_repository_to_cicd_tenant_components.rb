class AddRepositoryToCicdTenantComponents < ActiveRecord::Migration[7.2]
  def change
    add_column :cicd_tenant_components, :repository_id, :integer, null: true
    add_index  :cicd_tenant_components, :repository_id
  end
end
