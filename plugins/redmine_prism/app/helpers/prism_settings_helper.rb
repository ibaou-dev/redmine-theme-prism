module PrismSettingsHelper
  FONT_FAMILIES = [
    ['Inter',       'Inter, sans-serif'],
    ['Roboto',      'Roboto, sans-serif'],
    ['Open Sans',   '"Open Sans", sans-serif'],
    ['Lato',        'Lato, sans-serif'],
    ['System',      '-apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif']
  ].freeze

  FONT_SIZE_SCALE_VALUES = %w[compact default comfortable large].freeze
  DARK_MODE_VALUES       = %w[auto light dark].freeze

  def prism_font_size_scales
    FONT_SIZE_SCALE_VALUES.map { |v| [l(:"label_prism_font_size_#{v}"), v] }
  end

  def prism_dark_mode_options
    DARK_MODE_VALUES.map { |v| [l(:"label_prism_dark_mode_#{v}"), v] }
  end
end
