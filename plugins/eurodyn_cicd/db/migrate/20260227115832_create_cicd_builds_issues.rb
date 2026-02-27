class CreateCicdBuildsIssues < ActiveRecord::Migration[7.2]
  def change
    create_table :cicd_builds_issues do |t|
      t.integer :build_id
      t.integer :issue_id
    end
  end
end
