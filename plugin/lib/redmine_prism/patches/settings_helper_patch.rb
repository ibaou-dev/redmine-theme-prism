module RedminePrism
  module Patches
    module SettingsHelperPatch
      # Appends a "Prism Theme" tab to the global admin settings page.
      def administration_settings_tabs
        tabs = super
        tabs << {
          name:    'prism_theme',
          partial: 'settings/prism_theme',
          label:   :label_prism_theme_tab
        }
        tabs
      end
    end
  end
end
