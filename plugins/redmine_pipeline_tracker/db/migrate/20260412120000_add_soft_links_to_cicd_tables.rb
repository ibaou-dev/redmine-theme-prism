class AddSoftLinksToCicdTables < ActiveRecord::Migration[7.2]
  def up
    # ── cicd_builds: which component was this build for? ─────────────────────
    add_column :cicd_builds, :cicd_tenant_component_id, :integer
    add_index  :cicd_builds, :cicd_tenant_component_id,
               name: 'index_cicd_builds_on_component'

    # ── cicd_deployments: resolved registry links ─────────────────────────────
    add_column :cicd_deployments, :cicd_tenant_environment_id, :integer
    add_column :cicd_deployments, :cicd_deployment_matrix_id,  :integer
    add_column :cicd_deployments, :cicd_issue_id,              :integer

    add_index :cicd_deployments, :cicd_tenant_environment_id,
              name: 'index_cicd_deployments_on_env'
    add_index :cicd_deployments, :cicd_deployment_matrix_id,
              name: 'index_cicd_deployments_on_matrix'
    add_index :cicd_deployments, :cicd_issue_id,
              name: 'index_cicd_deployments_on_issue'

    # ── Uniqueness: one row per (build, environment_name) ────────────────────
    # Remove any duplicates first (keep the most-recently updated row per pair).
    execute <<-SQL
      DELETE FROM cicd_deployments
      WHERE id NOT IN (
        SELECT MAX(id)
        FROM cicd_deployments
        GROUP BY build_id, environment_name
      )
    SQL

    add_index :cicd_deployments, [:build_id, :environment_name],
              unique: true,
              name: 'index_cicd_deployments_unique_build_env'
  end

  def down
    remove_index :cicd_deployments, name: 'index_cicd_deployments_unique_build_env'
    remove_index :cicd_deployments, name: 'index_cicd_deployments_on_issue'
    remove_index :cicd_deployments, name: 'index_cicd_deployments_on_matrix'
    remove_index :cicd_deployments, name: 'index_cicd_deployments_on_env'
    remove_column :cicd_deployments, :cicd_issue_id
    remove_column :cicd_deployments, :cicd_deployment_matrix_id
    remove_column :cicd_deployments, :cicd_tenant_environment_id

    remove_index  :cicd_builds, name: 'index_cicd_builds_on_component'
    remove_column :cicd_builds, :cicd_tenant_component_id
  end
end
