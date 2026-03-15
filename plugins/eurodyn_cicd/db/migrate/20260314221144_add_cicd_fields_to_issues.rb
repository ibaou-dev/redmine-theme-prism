class AddCicdFieldsToIssues < ActiveRecord::Migration[7.2]
  def change
    add_column :issues, :cicd_tenant_environment_id, :integer
    add_column :issues, :cicd_tenant_component_id, :integer
    
    add_index :issues, :cicd_tenant_environment_id
    add_index :issues, :cicd_tenant_component_id
  end
end
