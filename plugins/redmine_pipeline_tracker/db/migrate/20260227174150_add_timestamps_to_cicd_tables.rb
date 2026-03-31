class AddTimestampsToCicdTables < ActiveRecord::Migration[7.2]
  def change
    unless column_exists?(:cicd_builds, :created_at)
      add_timestamps :cicd_builds, null: true
    end
    unless column_exists?(:cicd_deployments, :created_at)
      add_timestamps :cicd_deployments, null: true
    end
    
    # Backfill timestamps for existing records
    now = Time.now
    execute "UPDATE cicd_builds SET created_at = '#{now.to_s(:db)}', updated_at = '#{now.to_s(:db)}' WHERE created_at IS NULL" rescue nil
    execute "UPDATE cicd_deployments SET created_at = '#{now.to_s(:db)}', updated_at = '#{now.to_s(:db)}' WHERE created_at IS NULL" rescue nil
    
    change_column_null :cicd_builds, :created_at, false rescue nil
    change_column_null :cicd_builds, :updated_at, false rescue nil
    change_column_null :cicd_deployments, :created_at, false rescue nil
    change_column_null :cicd_deployments, :updated_at, false rescue nil
  end
end
