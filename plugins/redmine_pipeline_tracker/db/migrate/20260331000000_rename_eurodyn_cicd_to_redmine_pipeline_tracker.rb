class RenameEurodynCicdToRedminePipelineTracker < ActiveRecord::Migration[7.2]
  def up
    # Rename the project module so existing projects keep their CI/CD settings
    EnabledModule.where(name: 'eurodyn_cicd').update_all(name: 'redmine_pipeline_tracker')
    # Rename the plugin settings row so deployment_tracker_ids etc. are preserved
    Setting.where(name: 'plugin_eurodyn_cicd').update_all(name: 'plugin_redmine_pipeline_tracker')
  end

  def down
    EnabledModule.where(name: 'redmine_pipeline_tracker').update_all(name: 'eurodyn_cicd')
    Setting.where(name: 'plugin_redmine_pipeline_tracker').update_all(name: 'plugin_eurodyn_cicd')
  end
end
