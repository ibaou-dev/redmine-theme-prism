module RedminePipelineTracker
  module Services
    # Resolves inbound webhook data to topology registry FK references.
    #
    # Resolution is always "soft": if the project has no topology configured,
    # or if the name cannot be matched, the method returns nil / [nil, nil]
    # and the caller carries on without the FK — the record is still saved.
    #
    # Public API:
    #
    #   component = SoftLinkResolver.resolve_component(project, component_name)
    #   # => CicdTenantComponent or nil
    #
    #   env, matrix = SoftLinkResolver.resolve_environment_and_matrix(build, environment_name)
    #   # => [CicdTenantEnvironment, CicdDeploymentMatrix] — either may be nil
    #
    module SoftLinkResolver
      module_function

      # Resolves a component for a build.
      #
      # @param project        [Project]       Redmine project the build belongs to
      # @param component_name [String, nil]   Value of the `component_name` webhook param
      # @return               [CicdTenantComponent, nil]
      def resolve_component(project, component_name)
        topology_link = project.cicd_project_topology_link
        return nil unless topology_link

        registered = CicdTenantComponent
          .joins(:project_components)
          .where(cicd_project_components: { project_id: project.id })

        if component_name.present?
          # Exact name match (case-insensitive) within the project's registered components.
          registered.find_by('LOWER(cicd_tenant_components.name) = ?', component_name.to_s.downcase)
        else
          # Auto-detect only when the project maps to exactly one component.
          registered.count == 1 ? registered.first : nil
        end
      end

      # Resolves the deployment environment and matrix cell.
      #
      # Requires the build to have a resolved component (cicd_tenant_component_id).
      # Returns [nil, nil] if the build is not yet resolved or the environment name
      # cannot be matched in the project's topology.
      #
      # @param build            [CicdBuild]  The build this deployment belongs to
      # @param environment_name [String]     Value of the `environment_name` webhook param
      # @return [Array(CicdTenantEnvironment|nil, CicdDeploymentMatrix|nil)]
      def resolve_environment_and_matrix(build, environment_name)
        return [nil, nil] unless build.cicd_tenant_component_id.present?

        topology_link = build.project.cicd_project_topology_link
        return [nil, nil] unless topology_link

        env = CicdTenantEnvironment
          .where(cicd_tenant_topology_id: topology_link.cicd_tenant_topology_id)
          .find_by('LOWER(specific_name) = ?', environment_name.to_s.downcase)
        return [nil, nil] unless env

        matrix = CicdDeploymentMatrix.find_by(
          cicd_tenant_component_id:  build.cicd_tenant_component_id,
          cicd_tenant_environment_id: env.id
        )

        [env, matrix]
      end
    end
  end
end
