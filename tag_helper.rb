# encoding: UTF-8

require 'sketchup.rb'
require 'extensions.rb'
require 'json'

module TagApplier
  ROOT_PATH = File.dirname(__FILE__) unless const_defined?(:ROOT_PATH)
  EXTENSION_NAME = 'Seoul IndoorGIS Tag Helper'.freeze unless const_defined?(:EXTENSION_NAME)
  EXTENSION_VERSION = '0.1.0'.freeze unless const_defined?(:EXTENSION_VERSION)
  EXTENSION_CREATOR = 'DKIM'.freeze unless const_defined?(:EXTENSION_CREATOR)
  EXTENSION_COPYRIGHT = 'Copyright 2026 DKIM. All rights reserved.'.freeze unless const_defined?(:EXTENSION_COPYRIGHT)
  EXTENSION_DESCRIPTION = '객체코드표 기반 SketchUp Tag 적용 도구입니다. 선택한 Group 또는 Component Instance에 구분, 대분류, 중분류, 층 조건으로 계산한 Tag를 적용합니다.'.freeze unless const_defined?(:EXTENSION_DESCRIPTION)

  unless const_defined?(:EXTENSION)
    EXTENSION = SketchupExtension.new(EXTENSION_NAME, __FILE__)
    EXTENSION.description = EXTENSION_DESCRIPTION
    EXTENSION.version = EXTENSION_VERSION
    EXTENSION.creator = EXTENSION_CREATOR
    EXTENSION.copyright = EXTENSION_COPYRIGHT
  end

  require_relative 'tag_helper/domain/tag_entry'
  require_relative 'tag_helper/domain/floor_catalog'
  require_relative 'tag_helper/domain/floor_selection'
  require_relative 'tag_helper/domain/tag_query'
  require_relative 'tag_helper/domain/tag_catalog'
  require_relative 'tag_helper/repository/tag_catalog_repository'
  require_relative 'tag_helper/infrastructure/settings_store'
  require_relative 'tag_helper/infrastructure/sketchup_tag_gateway'
  require_relative 'tag_helper/services/tag_resolver'
  require_relative 'tag_helper/services/tag_apply_service'
  require_relative 'tag_helper/ui/tag_helper_dialog'
  require_relative 'tag_helper/ui/settings_dialog'
  require_relative 'tag_helper/core'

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
TagApplier.register_context_menu
