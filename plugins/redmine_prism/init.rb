require 'redmine'

Redmine::Plugin.register :redmine_prism do
  name        'Redmine Prism'
  author      'ibaou'
  description 'Configuration companion for the Prism theme — colors, branding, per-user preferences'
  version     '0.1.0'
  url         'https://github.com/ibaou-dev/redmine-theme-prism'
  author_url  'https://github.com/ibaou-dev'

  requires_redmine version_or_higher: '5.0'

  settings default: {
    # Branding
    'primary_color'     => '#1a1f36',
    'accent_color'      => '#4c6ef5',
    'surface_color'     => '#ffffff',
    'bg_color'          => '#f1f3f5',
    'text_color'        => '#1e293b',
    'logo_url'          => '',
    'site_title'        => '',
    # Typography
    'font_family'       => 'Inter',
    'font_size_scale'   => 'default',
    # Layout
    'default_dark_mode'  => 'auto',
    'compact_view'       => '0',
    'sidebar_position'   => 'right',
    'sticky_headers'     => '0',
    # Priority colors — keyed by IssuePriority id
    'priority_colors'   => {},
    # Tracker colors — keyed by Tracker id
    'tracker_colors'    => {},
    # Status colors — keyed by IssueStatus id
    'status_colors'     => {},
    # Icons
    'use_lucide_icons'  => '0',
    # Advanced
    'custom_css'        => ''
  }, partial: 'settings/redmine_prism_settings'
end

require_relative 'lib/redmine_prism/hooks'

require_relative 'lib/redmine_prism/patches/my_controller_patch'
MyController.include RedminePrism::Patches::MyControllerPatch \
  unless MyController.include?(RedminePrism::Patches::MyControllerPatch)

Rails.application.config.to_prepare do
  require_dependency 'redmine_prism/patches/my_controller_patch'
  MyController.include RedminePrism::Patches::MyControllerPatch \
    unless MyController.include?(RedminePrism::Patches::MyControllerPatch)
end
