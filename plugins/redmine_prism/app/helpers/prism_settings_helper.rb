module PrismSettingsHelper
  FONT_FAMILIES = [
    ['Inter',       'Inter, sans-serif'],
    ['Roboto',      'Roboto, sans-serif'],
    ['Open Sans',   '"Open Sans", sans-serif'],
    ['Lato',        'Lato, sans-serif'],
    ['System',      '-apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif']
  ].freeze

  FONT_SIZE_SCALES = [
    [l(:label_prism_font_size_compact),     'compact'],
    [l(:label_prism_font_size_default),     'default'],
    [l(:label_prism_font_size_comfortable), 'comfortable'],
    [l(:label_prism_font_size_large),       'large']
  ].freeze

  DARK_MODE_OPTIONS = [
    [l(:label_prism_dark_mode_auto),  'auto'],
    [l(:label_prism_dark_mode_light), 'light'],
    [l(:label_prism_dark_mode_dark),  'dark']
  ].freeze
end
