module RedminePipelineTracker
  module Patches
    module ProjectPatch
      def self.included(base)
        base.class_eval do
          has_one :cicd_project_topology_link, class_name: 'CicdProjectTopologyLink', dependent: :destroy
          has_many :cicd_project_components, class_name: 'CicdProjectComponent', dependent: :destroy
          has_many :cicd_tenant_components, through: :cicd_project_components, source: :tenant_component
        end
      end
    end
  end
end
