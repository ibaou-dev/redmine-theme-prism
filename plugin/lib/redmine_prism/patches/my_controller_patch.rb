module RedminePrism
  module Patches
    module MyControllerPatch
      def self.included(base)
        base.prepend InstanceMethods
      end

      module InstanceMethods
        def account
          super
          # Save prism user preferences if the form was submitted
          if request.put? && params[:prism_user].present?
            pref = PrismUserSetting.for_user(User.current)
            pref.dark_mode = params[:prism_user][:dark_mode].presence || 'auto'
            pref.compact_view = params[:prism_user][:compact_view] == '1'
            pref.font_size_scale = params[:prism_user][:font_size_scale].presence || 'default'
            pref.save
          end
        end
      end
    end
  end
end
