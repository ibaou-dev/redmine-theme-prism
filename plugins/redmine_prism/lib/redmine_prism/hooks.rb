module RedminePrism
  class Hooks < Redmine::Hook::ViewListener

    SCALE_MAP = {
      'compact'     => '0.75rem',   # 12px
      'default'     => '0.875rem',  # 14px
      'comfortable' => '0.9375rem', # 15px
      'large'       => '1rem'       # 16px
    }.freeze

    FONT_STACKS = {
      'Inter'      => "'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif",
      'Roboto'     => "'Roboto', -apple-system, sans-serif",
      'Open Sans'  => "'Open Sans', -apple-system, sans-serif",
      'Lato'       => "'Lato', -apple-system, sans-serif",
      'IBM Plex'   => "'IBM Plex Sans', -apple-system, sans-serif",
      'System'     => "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif"
    }.freeze

    def view_layouts_base_html_head(context = {})
      s = Setting.plugin_redmine_prism
      ctrl = context[:controller]
      user = (ctrl.respond_to?(:current_user) ? ctrl.current_user : nil) rescue nil

      user_mode       = nil
      user_compact    = false
      user_font_scale = nil

      if user && user.logged?
        pref            = PrismUserSetting.find_by(user_id: user.id)
        user_mode       = pref&.dark_mode
        user_compact    = pref&.compact_view
        user_font_scale = pref&.font_size_scale
      end

      root_vars   = build_root_vars(s, user_font_scale)
      dark_vars   = build_dark_vars(s)
      dynamic_css = build_dynamic_color_css(s)
      font_link   = build_font_link(s)
      custom_css  = s['custom_css'].to_s.strip

      output = []

      # ── Google Fonts preload (if custom font selected) ─────
      output << font_link if font_link.present?

      # ── Main CSS variable block ────────────────────────────
      if root_vars.any? || dark_vars.any? || dynamic_css.present?
        output << '<style id="prism-vars">'

        if root_vars.any?
          output << ':root {'
          root_vars.each { |k, v| output << "  #{k}: #{v};" }
          output << '}'
        end

        if dark_vars.any?
          output << '[data-theme="dark"] {'
          dark_vars.each { |k, v| output << "  #{k}: #{v};" }
          output << '}'
        end

        output << dynamic_css if dynamic_css.present?
        output << '</style>'
      end

      # ── Synchronous class injections (no FOUC) ─────────────
      sync_classes = []
      sync_classes << 'prism-compact'        if user_compact
      sync_classes << 'prism-sidebar-left'   if s['sidebar_position'] == 'left'
      sync_classes << 'prism-sticky-headers' if s['sticky_headers'] == '1'
      unless sync_classes.empty?
        safe_classes = sync_classes.map { |c| c.gsub(/[^a-z0-9-]/, '') }.join(' ')
        output << "<script>(function(){var c=document.documentElement.classList;" \
                  "'#{safe_classes}'.split(' ').forEach(function(x){c.add(x);});})()</script>"
      end

      # ── Per-user dark mode ─────────────────────────────────
      if user_mode && user_mode != 'auto'
        safe_mode = user_mode.gsub(/[^a-z]/, '')
        output << "<script>localStorage.setItem('prism-theme','#{safe_mode}');</script>"
      end

      output << "<style id=\"prism-custom\">#{custom_css}</style>" unless custom_css.empty?

      output.join("\n").html_safe
    end

    def view_my_account_preferences(context = {})
      user = context[:user]
      pref = PrismUserSetting.for_user(user)
      context[:controller].render_to_string(
        partial: 'prism/user_preferences',
        locals: { pref: pref, user: user }
      )
    end

    private

    # ── Global :root CSS custom properties ──────────────────
    def build_root_vars(s, user_font_scale = nil)
      vars = {}

      # Core colors — only inject when non-empty (empty = use theme hardcoded default)
      vars['--prism-primary'] = s['primary_color']  if s['primary_color'].present?
      vars['--prism-accent']  = s['accent_color']   if s['accent_color'].present?
      vars['--prism-surface'] = s['surface_color']  if s['surface_color'].present?
      vars['--prism-bg']      = s['bg_color']       if s['bg_color'].present?
      vars['--prism-text']    = s['text_color']     if s['text_color'].present?

      # Extended colors
      vars['--prism-header-bg']       = s['header_bg_color']      if s['header_bg_color'].present?
      vars['--prism-border']          = s['border_color']         if s['border_color'].present?
      vars['--prism-text-secondary']  = s['text_secondary_color'] if s['text_secondary_color'].present?
      vars['--prism-success']         = s['success_color']        if s['success_color'].present?
      vars['--prism-error']           = s['error_color']          if s['error_color'].present?
      vars['--prism-warning']         = s['warning_color']        if s['warning_color'].present?

      # Font family — map UI name to full CSS font stack, set --prism-font
      font_family = s['font_family'].presence
      if font_family && font_family != 'Inter' # Inter is theme default, skip injection
        stack = FONT_STACKS[font_family] || font_family
        vars['--prism-font'] = stack
      end

      # Font size — per-user scale overrides global; set --prism-font-size-base
      effective_scale = user_font_scale.presence || s['font_size_scale']
      if effective_scale.present? && SCALE_MAP[effective_scale] && effective_scale != 'default'
        vars['--prism-font-size-base'] = SCALE_MAP[effective_scale]
      end

      # Logo URL for CSS background-image in header
      if s['logo_url'].present?
        safe_url = s['logo_url'].to_s.gsub(/["']/, '')
        vars['--prism-logo-url'] = "url('#{safe_url}')"
      end

      # Feature flags — read by theme.js via getComputedStyle (avoids extra JS injection)
      vars['--prism-feature-typeahead'] = s['use_typeahead_selects'] == '1' ? '1' : '0'
      vars['--prism-feature-alerts']    = s['use_modal_alerts']      == '1' ? '1' : '0'

      vars
    end

    # ── Dark mode color overrides ───────────────────────────
    # Only injected when dark_mode_strategy is 'manual' AND dark colors configured.
    # 'theme_default' uses the hardcoded [data-theme="dark"] block in application.css.
    def build_dark_vars(s)
      vars = {}
      return vars unless s['dark_mode_strategy'] == 'manual'

      vars['--prism-primary'] = s['dark_primary_color']  if s['dark_primary_color'].present?
      vars['--prism-accent']  = s['dark_accent_color']   if s['dark_accent_color'].present?
      vars['--prism-surface'] = s['dark_surface_color']  if s['dark_surface_color'].present?
      vars['--prism-bg']      = s['dark_bg_color']       if s['dark_bg_color'].present?
      vars['--prism-text']    = s['dark_text_color']     if s['dark_text_color'].present?

      vars
    end

    # ── Google Fonts link tag ────────────────────────────────
    def build_font_link(s)
      font = s['font_family'].presence
      return nil unless font && !['System', 'Inter'].include?(font)

      font_encoded = font.gsub(' ', '+')
      %(<link rel="preconnect" href="https://fonts.googleapis.com">) +
      %(<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>) +
      %(<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=#{font_encoded}:wght@400;500;600;700&display=swap">)
    end

    # ── Class-scoped vars for priority / tracker / status ───
    # Generates: .priority-N { --prism-priority-color: #hex; }
    # These cascade to child elements and are consumed by application.css section 11b.
    def build_dynamic_color_css(s)
      lines = []

      (s['priority_colors'] || {}).each do |id, color|
        next unless color.present?
        safe_id    = id.to_s.gsub(/[^0-9a-zA-Z_-]/, '')
        safe_color = sanitize_color(color)
        next unless safe_color
        lines << ".priority-#{safe_id} { --prism-priority-color: #{safe_color}; }"
      end

      (s['tracker_colors'] || {}).each do |id, color|
        next unless color.present?
        safe_id    = id.to_s.gsub(/[^0-9a-zA-Z_-]/, '')
        safe_color = sanitize_color(color)
        next unless safe_color
        lines << ".tracker-#{safe_id} { --prism-tracker-color: #{safe_color}; }"
      end

      (s['status_colors'] || {}).each do |id, color|
        next unless color.present?
        safe_id    = id.to_s.gsub(/[^0-9a-zA-Z_-]/, '')
        safe_color = sanitize_color(color)
        next unless safe_color
        lines << ".status-#{safe_id} { --prism-status-color: #{safe_color}; }"
      end

      lines.join("\n")
    end

    def sanitize_color(color)
      c = color.to_s.strip
      return c if c.match?(/\A#[0-9a-fA-F]{3,8}\z/)
      return c if c.match?(/\Argb\([\d,\s]+\)\z/)
      nil
    end
  end
end
