module RedminePipelineTracker
  module Hooks
    class ControllerIssuesHook < Redmine::Hook::ViewListener
      def controller_issues_new_after_save(context={})
        issue = context[:issue]

        return unless deployment_tracker?(issue)

        # cicd_tenant_environment_id is already persisted via safe_attributes= + save.
        environment_id = issue.cicd_tenant_environment_id

        # cicd_tenant_component_ids is the virtual attr set from params via safe_attributes=.
        component_ids = Array(issue.cicd_tenant_component_ids).map(&:presence).compact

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

        # Look up the deployment matrix cell to enrich the subtask description
        matrix = CicdDeploymentMatrix.find_by(
          cicd_tenant_component_id:   component.id,
          cicd_tenant_environment_id: environment_id
        )

        subtask = Issue.new
        subtask.project = target_project
        subtask.subject = "Deploy #{component.name} to #{component.tenant_topology.name}"
        subtask.tracker_id = parent_issue.tracker_id
        subtask.author_id = parent_issue.author_id
        subtask.parent_issue_id = parent_issue.id
        subtask.description = build_subtask_description(component, matrix)

        # Set CI/CD context
        subtask.cicd_tenant_component_id = component.id
        subtask.cicd_tenant_environment_id = environment_id

        subtask.save!
      end

      # Build a structured subtask description that includes the deployment matrix
      # configuration so DevOps can immediately see what branch/version/pipeline to use.
      def build_subtask_description(component, matrix)
        lines = []

        if matrix && (matrix.target_branch.present? || matrix.target_version.present? || matrix.pipeline_name.present?)
          lines << "h4. Deployment Configuration"
          lines << ""
          lines << "| *Field* | *Value* |"
          lines << "| Target Branch  | @#{matrix.target_branch}@ |"   if matrix.target_branch.present?
          lines << "| Target Version | #{matrix.target_version} |"     if matrix.target_version.present?
          lines << "| Pipeline       | @#{matrix.pipeline_name}@ |"    if matrix.pipeline_name.present?
          lines << ""
          lines << "---"
          lines << ""
        elsif matrix.nil?
          lines << "_Warning: No deployment matrix configured for this component/environment combination._"
          lines << ""
          lines << "---"
          lines << ""
        end

        lines << "Automated subtask for component: *#{component.name}*"
        lines.join("\n")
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
