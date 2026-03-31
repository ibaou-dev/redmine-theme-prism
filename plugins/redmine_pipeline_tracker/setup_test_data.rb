project = Project.find_by(identifier: 'theme-dev')
topology = CicdTenantTopology.find_by(name: 'Jamaica E-Procurement')
component = CicdTenantComponent.find_by(name: 'epps-base-eproc')

if project && topology && component
  link = CicdProjectTopologyLink.find_or_initialize_by(project_id: project.id)
  link.update!(cicd_tenant_topology_id: topology.id)
  
  pc = CicdProjectComponent.find_or_initialize_by(project_id: project.id, cicd_tenant_component_id: component.id)
  pc.save!
  
  puts "Successfully linked theme-dev to Jamaica E-Procurement and epps-base-eproc"
else
  puts "Failed to find project, topology or component"
  puts "Project: #{project.inspect}"
  puts "Topology: #{topology.inspect}"
  puts "Component: #{component.inspect}"
end
