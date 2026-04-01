module RedminePipelineTracker
  module Patches
    module IssuePatch
      def self.included(base)
        # Register cicd_tenant_environment_id (real column) as safe so
        # IssuesController's safe_attributes= picks it up from params and
        # saves it automatically — no update_column needed in the hook.
        base.safe_attributes 'cicd_tenant_environment_id'

        # Register cicd_tenant_component_ids as a safe virtual attribute so
        # safe_attributes= sets it from params[issue][cicd_tenant_component_ids].
        base.attr_accessor :cicd_tenant_component_ids
        base.safe_attributes 'cicd_tenant_component_ids'

        base.validate :cicd_deployment_fields_valid, on: :create
        base.prepend(InstanceMethods)
      end

      module InstanceMethods
        private

        def cicd_deployment_fields_valid
          return unless cicd_deployment_tracker?

          if cicd_tenant_environment_id.blank?
            errors.add(:base, l(:error_cicd_environment_required))
          end

          ids = Array(cicd_tenant_component_ids).select(&:present?)
          if ids.empty?
            errors.add(:base, l(:error_cicd_component_required))
          end
        end

        def cicd_deployment_tracker?
          trackers = Setting.plugin_redmine_pipeline_tracker['deployment_tracker_ids'] || []
          trackers.include?(tracker_id.to_s)
        end
      end
    end
  end
end
