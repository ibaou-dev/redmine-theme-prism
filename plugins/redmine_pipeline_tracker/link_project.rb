p = Project.find_by(identifier: 'theme-dev')
t = CicdTenantTopology.find_by(name: 'Jamaica E-Procurement')
c = t.tenant_components.find_by(name: 'epps-base-eproc')

link = CicdProjectTopologyLink.find_or_initialize_by(project_id: p.id)
link.cicd_tenant_topology_id = t.id
link.save!

pc = CicdProjectComponent.find_or_initialize_by(project_id: p.id, cicd_tenant_component_id: c.id)
pc.save!

puts "Project #{p.name} successfully linked to Topology #{t.name} and Component #{c.name}"
