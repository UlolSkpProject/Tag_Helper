# encoding: UTF-8

require 'sketchup.rb'
require 'json'

module TagApplier
  ROOT_PATH = File.dirname(__FILE__) unless const_defined?(:ROOT_PATH)

  require_relative 'tag_applier/domain/tag_entry'
  require_relative 'tag_applier/domain/floor_catalog'
  require_relative 'tag_applier/domain/floor_selection'
  require_relative 'tag_applier/domain/tag_query'
  require_relative 'tag_applier/domain/tag_catalog'
  require_relative 'tag_applier/repository/tag_catalog_repository'
  require_relative 'tag_applier/infrastructure/settings_store'
  require_relative 'tag_applier/infrastructure/sketchup_tag_gateway'
  require_relative 'tag_applier/services/tag_resolver'
  require_relative 'tag_applier/services/tag_apply_service'
  require_relative 'tag_applier/ui/tag_applier_dialog'
  require_relative 'tag_applier/ui/settings_dialog'
  require_relative 'tag_applier/app'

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

    def register_menu
      return if @menu_registered

      menu = ::UI.menu('Extensions').add_submenu('TAG Applier')
      menu.add_item('Apply Tag') { app.show_apply_dialog }
      @menu_registered = true
    end

    def register_context_menu
      return if @context_menu_registered

      ::UI.add_context_menu_handler do |menu|
        next unless selected_group_or_component?

        submenu = menu.add_submenu('TAG Applier')
        submenu.add_item('Apply Tag') { app.show_apply_dialog }
      end

      @context_menu_registered = true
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
TagApplier.register_menu
TagApplier.register_context_menu
