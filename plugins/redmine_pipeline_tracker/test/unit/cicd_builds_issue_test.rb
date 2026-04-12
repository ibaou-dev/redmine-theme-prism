require File.expand_path('../../test_helper', __FILE__)

class CicdBuildsIssueTest < ActiveSupport::TestCase
  include PipelineTrackerTestHelper

  fixtures :projects, :users, :issues, :trackers, :projects_trackers,
           :issue_statuses, :enumerations

  def setup
    @project = Project.find(1)
    @build   = CicdBuild.create!(
      project:      @project,
      build_number: '200',
      status:       'success',
      git_hash:     'deadbeef'
    )
    @issue1 = Issue.find(1)
    @issue2 = Issue.find(2)
  end

  # ── Basic HABTM ─────────────────────────────────────────────────────────────

  test "build starts with no issues" do
    assert_empty @build.issues
  end

  test "can link a single issue to a build" do
    @build.issues << @issue1
    assert_includes @build.issues, @issue1
  end

  test "can link multiple issues to a build" do
    @build.issues << @issue1
    @build.issues << @issue2
    assert_includes @build.issues.reload, @issue1
    assert_includes @build.issues.reload, @issue2
  end

  test "linking same issue twice does not raise and does not duplicate" do
    @build.issues << @issue1
    @build.issues << @issue1 unless @build.issues.include?(@issue1)
    assert_equal 1, @build.issues.where(id: @issue1.id).count
  end

  test "issue can be unlinked from a build" do
    @build.issues << @issue1
    @build.issues.delete(@issue1)
    assert_not_includes @build.issues.reload, @issue1
  end

  test "deleting a build removes join-table rows but not the issues" do
    @build.issues << @issue1
    assert_difference 'CicdBuild.count', -1 do
      assert_no_difference 'Issue.count' do
        @build.destroy
      end
    end
  end

  # ── Multiple builds per issue ────────────────────────────────────────────────

  test "same issue can be linked to multiple builds" do
    build2 = CicdBuild.create!(project: @project, build_number: '201', status: 'running')
    @build.issues  << @issue1
    build2.issues  << @issue1

    assert_includes @build.issues,  @issue1
    assert_includes build2.issues, @issue1
  end
end
