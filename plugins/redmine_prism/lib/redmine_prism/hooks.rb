module RedminePrism
  class Hooks < Redmine::Hook::ViewListener
    SCALE_MAP = {
      'compact'     => '13px',
      'default'     => '14px',
      'comfortable' => '15px',
      'large'       => '16px'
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

      root_vars    = build_root_vars(s, user_font_scale)
      dynamic_css  = build_dynamic_color_css(s)
      custom_css   = s['custom_css'].to_s.strip

      output = []

      # ── Main CSS variable block ────────────────────────────
      if root_vars.any? || dynamic_css.present?
        output << '<style id="prism-vars">'
        if root_vars.any?
          output << ':root {'
          root_vars.each { |k, v| output << "  #{k}: #{v};" }
          output << '}'
        end
        output << dynamic_css if dynamic_css.present?
        output << '</style>'
      end

      # ── Synchronous class injections (no FOUC) ────────────────
      sync_classes = []
      sync_classes << 'prism-compact'        if user_compact
      sync_classes << 'prism-sidebar-left'   if s['sidebar_position'] == 'left'
      sync_classes << 'prism-sticky-headers' if s['sticky_headers'] == '1'
      unless sync_classes.empty?
        safe_classes = sync_classes.map { |c| c.gsub(/[^a-z0-9-]/, '') }.join(' ')
        output << "<script>(function(){var c=document.documentElement.classList;'#{safe_classes}'.split(' ').forEach(function(x){c.add(x);});})()</script>"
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
      vars['--prism-primary'] = s['primary_color'] if s['primary_color'].present?
      vars['--prism-accent']  = s['accent_color']  if s['accent_color'].present?
      vars['--prism-surface'] = s['surface_color'] if s['surface_color'].present?
      vars['--prism-bg']      = s['bg_color']      if s['bg_color'].present?
      vars['--prism-text']    = s['text_color']    if s['text_color'].present?

      vars['--prism-font-family'] = s['font_family'] if s['font_family'].present?

      # Per-user font scale takes precedence over global default
      effective_scale = user_font_scale.presence || s['font_size_scale']
      if effective_scale.present? && SCALE_MAP[effective_scale]
        vars['--prism-font-size-base'] = SCALE_MAP[effective_scale]
      end

      # Logo URL for CSS background-image in header
      if s['logo_url'].present?
        # Sanitise: allow only http/https/relative paths, no quotes
        safe_url = s['logo_url'].to_s.gsub(/["']/, '')
        vars['--prism-logo-url'] = "url('#{safe_url}')"
      end

      vars
    end

    # ── Class-scoped vars for priority / tracker / status ───
    # Generates rules like:
    #   .priority-3 { --prism-priority-color: #e03131; }
    # These cascade to all child elements (td, spans, etc.)
    # and are consumed by table.list.issues rules in application.css.
    def build_dynamic_color_css(s)
      lines = []

      (s['priority_colors'] || {}).each do |id, color|
        next unless color.present?
        safe_id    = id.to_s.gsub(/[^0-9a-zA-Z_-]/, '')
        safe_color = color.to_s.gsub(/[^#0-9a-fA-F]/, '')
        lines << ".priority-#{safe_id} { --prism-priority-color: #{safe_color}; }"
      end

      (s['tracker_colors'] || {}).each do |id, color|
        next unless color.present?
        safe_id    = id.to_s.gsub(/[^0-9a-zA-Z_-]/, '')
        safe_color = color.to_s.gsub(/[^#0-9a-fA-F]/, '')
        lines << ".tracker-#{safe_id} { --prism-tracker-color: #{safe_color}; }"
      end

      (s['status_colors'] || {}).each do |id, color|
        next unless color.present?
        safe_id    = id.to_s.gsub(/[^0-9a-zA-Z_-]/, '')
        safe_color = color.to_s.gsub(/[^#0-9a-fA-F]/, '')
        lines << ".status-#{safe_id} { --prism-status-color: #{safe_color}; }"
      end

      lines.join("\n")
    end
  end
end
