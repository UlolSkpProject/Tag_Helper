# encoding: UTF-8

require 'sketchup.rb'
require 'json'

module TagApplier
  ROOT_PATH = File.expand_path('..', __dir__) unless const_defined?(:ROOT_PATH)

  require_relative 'domain/tag_entry'
  require_relative 'domain/floor_catalog'
  require_relative 'domain/floor_name_formatter'
  require_relative 'domain/floor_selection'
  require_relative 'domain/tag_query'
  require_relative 'domain/tag_catalog'
  require_relative 'infrastructure/user_catalog_store'
  require_relative 'repository/tag_catalog_repository'
  require_relative 'infrastructure/settings_store'
  require_relative 'infrastructure/sketchup_tag_gateway'
  require_relative 'services/tag_resolver'
  require_relative 'services/tag_apply_service'
  require_relative 'services/catalog_import_service'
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

    def register_context_menu
      return if @context_menu_registered

      ::UI.add_context_menu_handler do |menu|
        next unless selected_group_or_component?

        submenu = menu.add_submenu('TAG Helper')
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
TagApplier.register_context_menu
