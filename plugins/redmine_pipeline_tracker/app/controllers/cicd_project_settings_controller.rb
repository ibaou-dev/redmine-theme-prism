class CicdProjectSettingsController < ApplicationController
  before_action :find_project_by_project_id
  before_action :authorize

  def show
    @topology_link = CicdProjectTopologyLink.find_or_initialize_by(project_id: @project.id)
    
    # Inheritance logic: If parent has a topology, use it and make it non-editable.
    parent_topology = find_inherited_topology(@project)
    if parent_topology
      @inherited_topology = parent_topology
      @topology_link.tenant_topology = @inherited_topology
      @inherited = true
    else
      @inherited = false
    end

    @topologies = CicdTenantTopology.order(:name)
    @selected_components = CicdProjectComponent.where(project_id: @project.id).pluck(:cicd_tenant_component_id)

    # Onchange navigation: user selected a topology but hasn't saved yet
    if params[:cicd_tenant_topology_id].present? && !@inherited
      @topology_link.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
    end

    active_topology = @topology_link.cicd_tenant_topology_id.present? &&
                      CicdTenantTopology.find_by(id: @topology_link.cicd_tenant_topology_id)
    @available_components = active_topology ? active_topology.tenant_components.order(:name) : []
  end

  def update
    @topology_link = CicdProjectTopologyLink.find_or_initialize_by(project_id: @project.id)
    
    # Forbidden to change topology if inherited
    unless find_inherited_topology(@project)
      @topology_link.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
      @topology_link.save if @topology_link.cicd_tenant_topology_id.present?
    end

    # Update component mappings
    CicdProjectComponent.where(project_id: @project.id).delete_all
    if params[:cicd_tenant_component_ids].present?
      params[:cicd_tenant_component_ids].each do |comp_id|
        CicdProjectComponent.create(project_id: @project.id, cicd_tenant_component_id: comp_id)
      end
    end

    flash[:notice] = l(:notice_successful_update)
    redirect_to settings_project_path(@project, tab: 'cicd_link')
  end

  private

  def find_inherited_topology(project)
    return nil unless project.parent
    
    link = CicdProjectTopologyLink.find_by(project_id: project.parent_id)
    return link.tenant_topology if link&.tenant_topology
    
    find_inherited_topology(project.parent)
  end
end
