# encoding: UTF-8

require 'sketchup.rb'
require 'json'
require_relative 'seoul_space_toolbar'

module SeoulSpacePluginsMenu
  desired_groups = %i[tag rm verify indoorgml obj manager].freeze
  if const_defined?(:EXPECTED_GROUPS, false) && const_get(:EXPECTED_GROUPS) != desired_groups
    remove_const(:EXPECTED_GROUPS)
  end
  const_set(:EXPECTED_GROUPS, desired_groups) unless const_defined?(:EXPECTED_GROUPS, false)
  const_set(:FALLBACK_DELAY, 0.25) unless const_defined?(:FALLBACK_DELAY, false)

  @groups ||= {}
  @timer_id = nil unless instance_variable_defined?(:@timer_id)
  @built = false unless instance_variable_defined?(:@built)
  @built_groups ||= if @built
                      @groups.keys.each_with_object({}) { |key, memo| memo[key] = true }
                    else
                      {}
                    end
  @group_registered = false unless instance_variable_defined?(:@group_registered)

  class << self
    def korean?
      return false unless defined?(::Sketchup) && ::Sketchup.respond_to?(:get_locale)

      ::Sketchup.get_locale.to_s.downcase.start_with?('ko')
    end

    def text(english, korean)
      korean? ? korean : english
    end

    # Compatibility for older extensions that still add a group directly.
    def add_group
      target_menu = menu
      target_menu.add_separator if @group_registered
      result = yield(target_menu)
      @group_registered = true
      result
    end

    def register(group, order:, &builder)
      raise ArgumentError, 'menu builder is required' unless builder

      key = group.to_sym
      @groups[key] = {
        order: Integer(order),
        builder: builder
      }

      if @built
        append_group(key)
      elsif ready?
        cancel_timer
        build
      else
        schedule_build
      end
    end

    private

    def menu
      @menu ||= ::UI.menu('Extensions').add_submenu(
        text('SeoulSpace Plugins', 'SeoulSpace 플러그인')
      )
    end

    def ready?
      (EXPECTED_GROUPS - @groups.keys).empty?
    end

    def schedule_build
      return if @built
      return unless ::UI.respond_to?(:start_timer)

      cancel_timer
      @timer_id = ::UI.start_timer(FALLBACK_DELAY, false) do
        @timer_id = nil
        build
      end
    end

    def cancel_timer
      return unless @timer_id

      ::UI.stop_timer(@timer_id)
      @timer_id = nil
    rescue StandardError
      @timer_id = nil
    end

    def build
      return if @built || @groups.empty?

      target_menu = menu
      @built_groups = {}

      @groups.sort_by { |_key, group| group[:order] }.each_with_index do |(key, group), index|
        target_menu.add_separator if index.positive?
        group[:builder].call(target_menu)
        @built_groups[key] = true
      end

      @built = true
    rescue StandardError => e
      puts "[SeoulSpacePluginsMenu] Build failed: #{e.class}: #{e.message}"
    end

    def append_group(key)
      return if @built_groups[key]

      group = @groups[key]
      return unless group

      target_menu = menu
      target_menu.add_separator unless @built_groups.empty?
      group[:builder].call(target_menu)
      @built_groups[key] = true
    rescue StandardError => e
      puts "[SeoulSpacePluginsMenu] Late group append failed (#{key}): #{e.class}: #{e.message}"
    end
  end
end

module TagApplier
  ROOT_PATH = File.expand_path('..', __dir__) unless const_defined?(:ROOT_PATH)

  require_relative 'domain/tag_entry'
  require_relative 'domain/floor_catalog'
  require_relative 'domain/floor_name_formatter'
  require_relative 'domain/floor_selection'
  require_relative 'domain/tag_query'
  require_relative 'domain/tag_catalog'
  require_relative 'domain/tag_color_policy'
  require_relative 'infrastructure/user_catalog_store'
  require_relative 'repository/tag_catalog_repository'
  require_relative 'infrastructure/settings_store'
  require_relative 'infrastructure/sketchup_tag_gateway'
  require_relative 'services/tag_resolver'
  require_relative 'services/tag_apply_service'
  require_relative 'services/tag_folder_organizer_service'
  require_relative 'services/tag_recolor_service'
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

        submenu = menu.add_submenu('SeoulSpace Tag Helper')
        submenu.add_item('Tag 적용') { app.show_apply_dialog }
      end

      @context_menu_registered = true
    end

    # Public Ruby API. Recolors only catalog-backed Tag Helper tags.
    def recolor_all_tags
      app.recolor_all_tags
    end

    # Public Ruby API. Moves catalog-backed Tag Helper tags into their expected folders.
    def organize_all_tag_folders
      app.organize_all_tag_folders
    end

    def register_menu
      return if @menu_registered

      SeoulSpacePluginsMenu.register(:tag, order: 10) do |menu|
        menu.add_item(apply_tag_command)
      end
      @menu_registered = true
    end

    def register_toolbar
      return if @toolbar_registered

      command = apply_tag_command
      SeoulSpaceToolbar.register(:tag, order: 10, items: [command])

      @toolbar_command = command
      @toolbar_registered = true
    end

    def apply_tag_command
      return @apply_tag_command if @apply_tag_command

      command = ::UI::Command.new('SeoulSpace Tag Helper') { app.show_apply_dialog }
      command.menu_text = SeoulSpacePluginsMenu.text('Tag Helper', 'Tag 적용')
      description = SeoulSpacePluginsMenu.text(
        'Apply Tags by rule and organize the Outliner.',
        '정해진 규칙에 따라 Tag를 적용하고 Outliner를 정리합니다.'
      )
      command.tooltip = SeoulSpacePluginsMenu.text('Tag Apply', 'Tag 적용')
      command.status_bar_text = description

      icon_path = File.join(__dir__, 'ui', 'assets', 'tag_helper.svg')
      if File.file?(icon_path)
        command.small_icon = icon_path
        command.large_icon = icon_path
      end

      @apply_tag_command = command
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
TagApplier.register_menu
TagApplier.register_toolbar
