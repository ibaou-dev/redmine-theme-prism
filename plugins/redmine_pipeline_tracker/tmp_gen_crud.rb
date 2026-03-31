require 'fileutils'

models = [
  { name: 'CicdProductType', fields: [:name] },
  { name: 'CicdComponentType', fields: [:name, :cicd_product_type_id] },
  { name: 'CicdEnvironmentType', fields: [:name] },
  { name: 'CicdTenantTopology', fields: [:name] },
  { name: 'CicdTenantComponent', fields: [:name, :cicd_tenant_topology_id, :cicd_component_type_id] },
  { name: 'CicdTenantEnvironment', fields: [:name, :cicd_tenant_topology_id, :cicd_environment_type_id] }
]

base_dir = '/usr/src/redmine/plugins/redmine_pipeline_tracker'

models.each do |model|
  class_name = model[:name]
  plural_name = class_name.underscore.pluralize
  controller_name = "#{class_name.pluralize}Controller"
  fields = model[:fields].map { |f| ":#{f}" }.join(', ')
  
  # Redirect logic
  redirect_path = class_name.include?('Tenant') ? 'cicd_admin_topology_builder_path' : 'cicd_admin_master_definitions_path'

  controller_content = <<-RUBY
class #{controller_name} < ApplicationController
  layout 'admin'
  before_action :require_admin

  def new
    @record = #{class_name}.new
    # prefill tenant if provided
    if params[:cicd_tenant_topology_id] && @record.respond_to?(:cicd_tenant_topology_id=)
      @record.cicd_tenant_topology_id = params[:cicd_tenant_topology_id]
    end
  end

  def create
    @record = #{class_name}.new(allowed_params)
    if @record.save
      redirect_to #{redirect_path}, notice: l(:notice_successful_create)
    else
      render :new
    end
  end

  def edit
    @record = #{class_name}.find(params[:id])
  end

  def update
    @record = #{class_name}.find(params[:id])
    if @record.update(allowed_params)
      redirect_to #{redirect_path}, notice: l(:notice_successful_update)
    else
      render :edit
    end
  end

  def destroy
    @record = #{class_name}.find(params[:id])
    @record.destroy
    redirect_to #{redirect_path}, notice: l(:notice_successful_delete)
  end

  private

  def allowed_params
    params.require(:#{class_name.underscore}).permit(#{fields})
  end
end
  RUBY

  File.write("#{base_dir}/app/controllers/#{plural_name}_controller.rb", controller_content)

  # Views
  view_dir = "#{base_dir}/app/views/#{plural_name}"
  FileUtils.mkdir_p(view_dir)

  form_fields = model[:fields].map do |f|
    if f.to_s.end_with?('_id')
      relation_class = f.to_s.sub('_id', '').camelize.constantize rescue nil
      if f.to_s == "cicd_product_type_id"
        "  <p><%= f.select :#{f}, CicdProductType.order(:name).map {|c| [c.name, c.id]} %></p>"
      elsif f.to_s == "cicd_component_type_id"
        "  <p><%= f.select :#{f}, CicdComponentType.order(:name).map {|c| [c.name, c.id]} %></p>"
      elsif f.to_s == "cicd_environment_type_id"
        "  <p><%= f.select :#{f}, CicdEnvironmentType.order(:name).map {|c| [c.name, c.id]} %></p>"
      elsif f.to_s == "cicd_tenant_topology_id"
        "  <p><%= f.select :#{f}, CicdTenantTopology.order(:name).map {|c| [c.name, c.id]} %></p>"
      else
        "  <p><%= f.text_field :#{f}, required: true %></p>"
      end
    else
      "  <p><%= f.text_field :#{f}, required: true %></p>"
    end
  end.join("\n")

  form_content = <<-ERB
<%= labelled_form_for @record, url: @record.new_record? ? #{plural_name}_path : #{class_name.underscore}_path(@record) do |f| %>
  <%= error_messages_for @record %>
  <div class="box tabular">
#{form_fields}
  </div>
  <%= submit_tag l(:button_save) %>
<% end %>
  ERB
  File.write("#{view_dir}/_form.html.erb", form_content)

  new_content = <<-ERB
<h2>New #{class_name.titleize.gsub('Cicd ', '')}</h2>
<%= render partial: 'form' %>
  ERB
  File.write("#{view_dir}/new.html.erb", new_content)

  edit_content = <<-ERB
<h2>Edit #{class_name.titleize.gsub('Cicd ', '')}</h2>
<%= render partial: 'form' %>
  ERB
  File.write("#{view_dir}/edit.html.erb", edit_content)
end

puts "Controllers and views generated successfully."
