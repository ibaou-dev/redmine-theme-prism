class RenameBuildIdInCicdBuildsIssues < ActiveRecord::Migration[7.2]
  def change
    rename_column :cicd_builds_issues, :build_id, :cicd_build_id
  end
end
