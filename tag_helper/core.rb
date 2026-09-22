# encoding: UTF-8

require 'sketchup.rb'
require 'json'

module TagApplier
  ROOT_PATH = File.expand_path('..', __dir__) unless const_defined?(:ROOT_PATH)

  require_relative 'domain/tag_entry'
  require_relative 'domain/floor_catalog'
  require_relative 'domain/floor_selection'
  require_relative 'domain/tag_query'
  require_relative 'domain/tag_catalog'
  require_relative 'infrastructure/user_catalog_store'
  require_relative 'repository/tag_catalog_repository'
  require_relative 'infrastructure/settings_store'
  require_relative 'infrastructure/sketchup_tag_gateway'
  require_relative 'services/tag_resolver'
  require_relative 'services/tag_apply_service'
  require_relative 'ui/tag_helper_dialog'
  require_relative 'ui/settings_dialog'
  require_relative 'app'

  class << self
    def app
      @app ||= App.new
    end

    def reset_app!
      @app.close_dialogs if @app && @app.respond_to?(:close_dialogs)
      @app = App.new
    end

    def close_dialogs
      @app.close_dialogs if @app && @app.respond_to?(:close_dialogs)
    end

    def apply_tag_command
      @apply_tag_command ||= begin
        command = ::UI::Command.new('Apply Tag') { app.show_apply_dialog }
        command.tooltip = 'Apply Tag'
        command.status_bar_text = '선택한 Group 또는 Component에 TAG를 적용합니다.'

        icon_path = File.join(__dir__, 'icons', 'apply_tag.svg')
        if File.file?(icon_path)
          command.small_icon = icon_path
          command.large_icon = icon_path
        end

        command
      end
    end

    def register_ui
      return if @ui_registered

      command = apply_tag_command

      ::UI.add_context_menu_handler do |menu|
        next unless selected_group_or_component?

        submenu = menu.add_submenu('TAG Helper')
        submenu.add_item(command)
      end

      @toolbar = ::UI::Toolbar.new('TAG Helper')
      @toolbar.add_item(command)
      @toolbar.restore

      @ui_registered = true
    end

    def selected_group_or_component?
      return false unless defined?(Sketchup) && Sketchup.active_model

      Sketchup.active_model.selection.any? do |entity|
        entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
      end
    end
  end
end

TagApplier.reset_app!
TagApplier.register_ui
