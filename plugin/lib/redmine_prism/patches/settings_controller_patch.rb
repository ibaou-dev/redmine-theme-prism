module RedminePrism
  module Patches
    module SettingsControllerPatch
      # Intercepts Prism-specific params submitted from the /settings?tab=prism_theme tab
      # and persists them into the plugin settings hash, then delegates to normal Redmine flow.
      def edit
        if request.post? && params[:prism_settings].present?
          incoming   = params[:prism_settings].permit!.to_h
          existing   = Setting.plugin_redmine_prism

          # Checkboxes are absent when unchecked — default them to '0'
          %w[compact_view sticky_headers use_lucide_icons use_typeahead_selects use_modal_alerts].each do |cb|
            incoming[cb] = '0' unless incoming.key?(cb)
          end

          # Merge nested hashes (priority_colors, tracker_colors, status_colors)
          %w[priority_colors tracker_colors status_colors].each do |key|
            if incoming[key].is_a?(Hash)
              existing[key] = incoming[key]
              incoming.delete(key)
            end
          end

          Setting.plugin_redmine_prism = existing.merge(incoming)

          flash[:notice] = l(:notice_successful_update)
          redirect_to settings_path(tab: 'prism_theme')
          return
        end

        super
      end
    end
  end
end
