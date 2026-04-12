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

    # ── Enhancements ──
    'use_typeahead_selects'  => '0',   # Replace <select> with typeahead inputs
    'use_modal_alerts'       => '0',   # Replace window.alert/confirm with modals

    # ── Advanced ──
    'custom_css'             => ''
  }
  # No partial: — settings UI is at /settings?tab=prism_theme (via SettingsHelperPatch)
end

require_relative 'lib/redmine_prism/hooks'
require_relative 'lib/redmine_prism/patches/my_controller_patch'
require_relative 'lib/redmine_prism/patches/settings_helper_patch'
require_relative 'lib/redmine_prism/patches/settings_controller_patch'

MyController.prepend RedminePrism::Patches::MyControllerPatch \
  unless MyController.ancestors.include?(RedminePrism::Patches::MyControllerPatch)

SettingsHelper.prepend RedminePrism::Patches::SettingsHelperPatch \
  unless SettingsHelper.ancestors.include?(RedminePrism::Patches::SettingsHelperPatch)

SettingsController.prepend RedminePrism::Patches::SettingsControllerPatch \
  unless SettingsController.ancestors.include?(RedminePrism::Patches::SettingsControllerPatch)
