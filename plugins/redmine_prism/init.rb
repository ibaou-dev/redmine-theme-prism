require 'redmine'

Redmine::Plugin.register :redmine_prism do
  name        'Redmine Prism'
  author      'ibaou'
  description 'Configuration companion for the Prism theme — colors, branding, per-user preferences'
  version     '0.2.0'
  url         'https://github.com/ibaou-dev/redmine-theme-prism'
  author_url  'https://github.com/ibaou-dev'

  requires_redmine version_or_higher: '5.0'

  settings default: {
    # ── Core brand colors (empty = use theme CSS hardcoded defaults) ──
    'primary_color'          => '',
    'accent_color'           => '',
    'surface_color'          => '',
    'bg_color'               => '',
    'text_color'             => '',

    # ── Extended colors ──
    'header_bg_color'        => '',   # --prism-header-bg (default: same as surface)
    'border_color'           => '',   # --prism-border
    'text_secondary_color'   => '',   # --prism-text-secondary
    'success_color'          => '',   # --prism-success
    'error_color'            => '',   # --prism-error
    'warning_color'          => '',   # --prism-warning

    # ── Dark mode ──
    'dark_mode_strategy'     => 'theme_default',  # 'theme_default' | 'manual'
    'dark_primary_color'     => '',
    'dark_accent_color'      => '',
    'dark_surface_color'     => '',
    'dark_bg_color'          => '',
    'dark_text_color'        => '',

    # ── Branding ──
    'logo_url'               => '',
    'site_title'             => '',

    # ── Typography ──
    'font_family'            => 'Inter',
    'font_size_scale'        => 'default',

    # ── Layout ──
    'default_dark_mode'      => 'auto',
    'compact_view'           => '0',
    'sidebar_position'       => 'right',
    'sticky_headers'         => '0',

    # ── Dynamic colors — sensible palette defaults ──
    # Priority: positions 1=lowest→5=highest (typical Redmine defaults)
    # Keys are seeded at first load in the settings view helper if empty.
    'priority_colors'        => {},
    'tracker_colors'         => {},
    'status_colors'          => {},

    # ── Icons ──
    'use_lucide_icons'       => '0',

    # ── Advanced ──
    'custom_css'             => ''
  }, partial: 'settings/redmine_prism_settings'
end

require_relative 'lib/redmine_prism/hooks'

Rails.application.config.to_prepare do
  require_dependency 'redmine_prism/patches/my_controller_patch'
  MyController.prepend RedminePrism::Patches::MyControllerPatch \
    unless MyController.ancestors.include?(RedminePrism::Patches::MyControllerPatch)

  require_dependency 'redmine_prism/patches/settings_helper_patch'
  SettingsHelper.prepend RedminePrism::Patches::SettingsHelperPatch \
    unless SettingsHelper.ancestors.include?(RedminePrism::Patches::SettingsHelperPatch)

  require_dependency 'redmine_prism/patches/settings_controller_patch'
  SettingsController.prepend RedminePrism::Patches::SettingsControllerPatch \
    unless SettingsController.ancestors.include?(RedminePrism::Patches::SettingsControllerPatch)
end
