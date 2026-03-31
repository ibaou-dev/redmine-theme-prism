module RedminePipelineTracker
  module Hooks
    class ViewIssuesShowDetailsBottomHook < Redmine::Hook::ViewListener
      # Renders the partial _cicd_tab_content.html.erb at the bottom of issue details
      render_on :view_issues_show_details_bottom, partial: 'issues/cicd_tab_content'
    end
  end
end
