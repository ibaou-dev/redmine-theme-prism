module RedminePipelineTracker
  module Patches
    module ProjectsHelperPatch
      def self.included(base)
        base.send(:include, InstanceMethods)
        base.class_eval do
          alias_method :project_settings_tabs_without_cicd, :project_settings_tabs
          alias_method :project_settings_tabs, :project_settings_tabs_with_cicd
        end
      end

      module InstanceMethods
        def project_settings_tabs_with_cicd
          tabs = project_settings_tabs_without_cicd
          if @project.module_enabled?(:redmine_pipeline_tracker) && User.current.allowed_to?(:manage_cicd_link, @project)
            tabs << {
              name: 'cicd_link',
              controller: 'cicd_project_settings',
              action: 'show',
              partial: 'cicd_project_settings/show',
              label: :label_cicd_registry
            }
          end
          tabs
        end
      end
    end
  end
end
