module RedminePipelineTracker
  module Hooks
    class ControllerIssuesHook < Redmine::Hook::ViewListener
      def controller_issues_new_after_save(context={})
        issue = context[:issue]
        params = context[:params]

        return unless deployment_tracker?(issue)
        return unless params[:issue]

        environment_id = params[:issue][:cicd_tenant_environment_id].presence

        # Save environment to the issue (always)
        issue.update_column(:cicd_tenant_environment_id, environment_id) if environment_id

        component_ids = Array(params[:issue][:cicd_tenant_component_ids])
                          .map(&:presence).compact

        if component_ids.size == 1
          # Single component: write directly on this issue — no subtask needed
          issue.update_column(:cicd_tenant_component_id, component_ids.first)
        elsif component_ids.size > 1
          # Multiple components: one subtask per component
          component_ids.each do |component_id|
            create_deployment_subtask(issue, component_id, environment_id)
          end
        end
      end

      def controller_issues_edit_after_save(context={})
        issue = context[:issue]
        params = context[:params]

        return unless deployment_tracker?(issue)
        return unless params[:issue]

        if params[:issue][:cicd_tenant_environment_id].present?
          issue.update_column(:cicd_tenant_environment_id, params[:issue][:cicd_tenant_environment_id])
        end
      end

      private

      def deployment_tracker?(issue)
        deployment_trackers = Setting.plugin_redmine_pipeline_tracker['deployment_tracker_ids'] || []
        deployment_trackers.include?(issue.tracker_id.to_s)
      end

      def create_deployment_subtask(parent_issue, component_id, environment_id)
        component = CicdTenantComponent.find_by(id: component_id)
        return unless component

        # Determine target project
        # Rule: Find sub-project mapping to this component. Else use parent project.
        target_project = find_target_project(parent_issue.project, component) || parent_issue.project

        subtask = Issue.new
        subtask.project = target_project
        subtask.subject = "Deploy #{component.name} to #{component.tenant_topology.name}"
        subtask.tracker_id = parent_issue.tracker_id
        subtask.author_id = parent_issue.author_id
        subtask.parent_issue_id = parent_issue.id
        subtask.description = "Automated subtask for component: #{component.name}"

        # Set CI/CD context
        subtask.cicd_tenant_component_id = component.id
        subtask.cicd_tenant_environment_id = environment_id

        subtask.save!
      end

      def find_target_project(parent_project, component)
        # Search in child projects that map to this component
        parent_project.children.active.joins(:cicd_project_components)
                      .where(cicd_project_components: { cicd_tenant_component_id: component.id })
                      .first
      end
    end
  end
end
