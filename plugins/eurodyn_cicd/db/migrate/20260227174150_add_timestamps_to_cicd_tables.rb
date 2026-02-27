class AddTimestampsToCicdTables < ActiveRecord::Migration[7.2]
  def change
    add_timestamps :cicd_builds, null: true
    add_timestamps :cicd_deployments, null: true
    
    # Backfill timestamps for existing records
    now = Time.now
    execute "UPDATE cicd_builds SET created_at = '#{now.to_s(:db)}', updated_at = '#{now.to_s(:db)}' WHERE created_at IS NULL"
    execute "UPDATE cicd_deployments SET created_at = '#{now.to_s(:db)}', updated_at = '#{now.to_s(:db)}' WHERE created_at IS NULL"
    
    change_column_null :cicd_builds, :created_at, false
    change_column_null :cicd_builds, :updated_at, false
    change_column_null :cicd_deployments, :created_at, false
    change_column_null :cicd_deployments, :updated_at, false
  end
end
