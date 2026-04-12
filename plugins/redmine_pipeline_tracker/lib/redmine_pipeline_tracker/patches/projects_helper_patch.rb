module RedminePipelineTracker
  module Patches
    module ProjectsHelperPatch
      def self.included(base)
        base.prepend(InstanceMethods)
      end

      module InstanceMethods
        def project_settings_tabs
          tabs = super
          if @project.module_enabled?(:redmine_pipeline_tracker) && User.current.allowed_to?(:manage_cicd_link, @project)
            tabs << {
              name:    'cicd_link',
              action:  :manage_cicd_link,
              partial: 'cicd_project_settings/show',
              label:   :label_cicd_registry
            }
          end
          tabs
        end
      end
    end
  end
end
