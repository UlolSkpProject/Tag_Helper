# encoding: UTF-8

module TagApplier
  class App
    MOVEMENT_MAJOR_CATEGORY = '이동시설'.freeze

    def initialize(
      repository: Repository::TagCatalogRepository.new,
      settings_store: Infrastructure::SettingsStore.new,
      tag_gateway: Infrastructure::SketchupTagGateway.new
    )
      @repository = repository
      @settings_store = settings_store
      @tag_gateway = tag_gateway
      reload
    end

    def reload
      @tag_gateway.root_group_name = root_group_name if @tag_gateway.respond_to?(:root_group_name=)
      @catalog = @repository.load(rule_file: selected_rule_file)
      @floor_catalog = Domain::FloorCatalog.new(@settings_store.floors)
      @resolver = Services::TagResolver.new(@catalog)
      @apply_service = Services::TagApplyService.new(@tag_gateway)
    end

    def show_apply_dialog
      @apply_dialog ||= UI::TagHelperDialog.new(self)
      @apply_dialog.show
    end

    def show_settings_dialog
      @settings_dialog ||= UI::SettingsDialog.new(self)
      @settings_dialog.show
    end

    def close_dialogs
      @apply_dialog.close if @apply_dialog && @apply_dialog.respond_to?(:close)
      @settings_dialog.close if @settings_dialog && @settings_dialog.respond_to?(:close)
      @apply_dialog = nil
      @settings_dialog = nil
    end

    def apply_payload(use_last_selection: true)
      refresh_floor_catalog
      selection = restored_selection(use_last_selection: use_last_selection)
      query_hash = query_hash_from_selection(selection)
      result = resolve_selection(query_hash)

      {
        settings: settings_payload,
        selection: selection,
        major_categories: @catalog.major_categories(current_division),
        minor_categories: @catalog.minor_categories(current_division, selection[:major_category]),
        category_detail: category_detail(selection),
        floors: @floor_catalog.floors,
        movement_major_category: MOVEMENT_MAJOR_CATEGORY,
        resolution: result
      }
    end

    def settings_payload
      settings = @settings_store.settings
      settings.merge(
        available_divisions: @repository.available_divisions,
        catalog_admin: catalog_admin_payload
      )
    rescue StandardError => e
      @settings_store.settings.merge(available_divisions: [], rule_error: e.message)
    end

    def save_settings(payload)
      puts "[TAG Applier] save_settings input: #{payload.inspect}"
      @settings_store.save_settings(payload)
      reload
      payload = apply_payload(use_last_selection: false)
      puts "[TAG Applier] save_settings result floors: #{payload[:floors].inspect}"
      refresh_apply_dialog(payload)
      { ok: true, payload: payload }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def normalize_existing_movement_tags
      settings = @settings_store.settings
      result = @tag_gateway.normalize_movement_tag_floor_order(
        order_policy: settings[:movement_floor_order]
      )
      {
        ok: true,
        message: "이동시설 TAG #{result[:updated]}개 수정, #{result[:skipped]}개 건너뜀",
        result: result
      }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def save_user_division(payload)
      hash = symbolize_keys(payload)
      @repository.user_catalog_store.save_division(hash[:division])
      reload
      refresh_apply_dialog(apply_payload(use_last_selection: false))
      { ok: true, payload: settings_payload }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def delete_user_division(payload)
      hash = symbolize_keys(payload)
      @repository.user_catalog_store.delete_division(hash[:division])
      @settings_store.save_settings(@settings_store.settings.merge(division: Infrastructure::SettingsStore::DEFAULTS[:division])) if current_division == hash[:division].to_s
      reload
      refresh_apply_dialog(apply_payload(use_last_selection: false))
      { ok: true, payload: settings_payload }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def save_user_category(payload)
      @repository.user_catalog_store.save_category(payload)
      reload
      refresh_apply_dialog(apply_payload(use_last_selection: false))
      { ok: true, payload: settings_payload }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def delete_user_category(payload)
      @repository.user_catalog_store.delete_category(payload)
      reload
      refresh_apply_dialog(apply_payload(use_last_selection: false))
      { ok: true, payload: settings_payload }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def set_outliner_auto_organize(value)
      @settings_store.save_outliner_auto_organize(value)
      { ok: true, outliner_auto_organize: @settings_store.settings[:outliner_auto_organize] }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def options_for(selection_hash)
      refresh_floor_catalog
      selection = normalize_selection(symbolize_keys(selection_hash))
      {
        settings: settings_payload,
        selection: selection,
        major_categories: @catalog.major_categories(current_division),
        minor_categories: @catalog.minor_categories(current_division, selection[:major_category]),
        category_detail: category_detail(selection),
        floors: @floor_catalog.floors,
        resolution: resolve_selection(query_hash_from_selection(selection))
      }
    end

    def resolve_selection(query_hash)
      query = build_query(symbolize_keys(query_hash))
      serialize_resolution(@resolver.resolve(query))
    rescue StandardError => e
      { status: 'none', message: e.message, candidates: [], selected_tag_name: nil }
    end

    def apply_from_ui(payload)
      hash = symbolize_keys(payload)
      query = build_query(hash)
      selected_tag_name = hash[:selected_tag_name].to_s
      result = @resolver.resolve(query)

      entry = if selected_tag_name.empty?
                result.candidates.first
              else
                result.candidates.find { |candidate| candidate.name == selected_tag_name }
              end

      return { ok: false, message: '적용할 TAG를 선택하세요.' } unless entry

      organize_outliner = hash.key?(:outliner_auto_organize) ? truthy?(hash[:outliner_auto_organize]) : @settings_store.settings[:outliner_auto_organize]
      @apply_service.apply(entry, organize_outliner: organize_outliner)
      @settings_store.save_last_selection(selection_from_query_hash(hash))
      { ok: true, message: "TAG 적용 완료: #{entry.name}" }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    private

    def current_division
      @settings_store.settings[:division].to_s
    end

    def root_group_name
      value = @settings_store.settings[:root_group_name].to_s.strip
      value.empty? ? Infrastructure::SettingsStore::DEFAULTS[:root_group_name] : value
    end

    def selected_rule_file
      valid_rule_file(@repository.division_to_rule_file(current_division))
    end

    def valid_rule_file(rule_file)
      files = @repository.rule_files
      value = rule_file.to_s.strip
      return value if rule_file_valid?(value)

      default = Repository::TagCatalogRepository::DEFAULT_RULE_FILE
      files.include?(default) ? default : files.first.to_s
    end

    def rule_file_valid?(rule_file)
      !rule_file.to_s.empty? && @repository.rule_path(rule_file)
    rescue StandardError
      false
    end

    def refresh_floor_catalog
      @floor_catalog = Domain::FloorCatalog.new(@settings_store.floors)
    end

    def refresh_apply_dialog(payload)
      return unless @apply_dialog

      @apply_dialog.show_with_payload(payload)
    end

    def restored_selection(use_last_selection: true)
      defaults = @settings_store.settings
      last = use_last_selection ? @settings_store.last_selection : {}
      normalize_selection(defaults.merge(last))
    end

    def normalize_selection(selection)
      division = current_division
      major_categories = @catalog.major_categories(division)
      major = valid_or_first(selection[:major_category], major_categories)
      minor_categories = @catalog.minor_categories(division, major)
      minor = valid_or_first(selection[:minor_category], minor_categories)
      default_floor = default_floor(selection[:floor])
      default_from_floor = default_floor(selection[:from_floor])
      default_to_floor = default_floor(selection[:to_floor])

      {
        division: division,
        major_category: major,
        minor_category: minor,
        floor: default_floor,
        from_floor: default_from_floor,
        to_floor: default_to_floor,
        facility_code_suffix: normalize_facility_code_suffix(selection[:facility_code_suffix])
      }
    end

    def default_floor(value)
      @floor_catalog.valid?(value) ? value.to_s : @floor_catalog.first
    end

    def valid_or_first(value, candidates)
      value = value.to_s
      return value if candidates.include?(value)

      candidates.first.to_s
    end

    def query_hash_from_selection(selection)
      {
        division: selection[:division],
        major_category: selection[:major_category],
        minor_category: selection[:minor_category],
        floor: selection[:floor],
        from_floor: selection[:from_floor],
        to_floor: selection[:to_floor],
        facility_code_suffix: selection[:facility_code_suffix]
      }
    end

    def build_query(hash)
      hash[:division] = current_division if hash[:division].to_s.empty?
      major = hash[:major_category].to_s
      floor_selection = if major == MOVEMENT_MAJOR_CATEGORY
                          Domain::FloorSelection.range(
                            hash[:from_floor],
                            hash[:to_floor],
                            @floor_catalog,
                            order_policy: @settings_store.settings[:movement_floor_order]
                          )
                        else
                          Domain::FloorSelection.single(hash[:floor], @floor_catalog)
                        end

      Domain::TagQuery.new(
        division: hash[:division],
        major_category: major,
        minor_category: hash[:minor_category],
        floor_selection: floor_selection,
        facility_code_suffix: hash[:facility_code_suffix]
      )
    end

    def selection_from_query_hash(hash)
      {
        division: current_division,
        major_category: hash[:major_category],
        minor_category: hash[:minor_category],
        floor: hash[:floor],
        from_floor: hash[:from_floor],
        to_floor: hash[:to_floor],
        facility_code_suffix: hash[:facility_code_suffix]
      }
    end

    def category_detail(selection)
      @catalog.category_detail(
        current_division,
        selection[:major_category],
        selection[:minor_category]
      )
    end

    def normalize_facility_code_suffix(value)
      digits = value.to_s.gsub(/\D/, '')
      return '' if digits.empty?

      [[digits.to_i, 0].max, 99].min.to_s.rjust(2, '0')
    end

    def truthy?(value)
      return value if value == true || value == false

      %w[true 1 yes on].include?(value.to_s.strip.downcase)
    end

    def catalog_admin_payload
      base_keys = {}
      base_categories = @repository.base_categories.map do |category|
        key = category_admin_key(category)
        base_keys[key] = true
        category.merge(source: 'base', editable: false)
      end
      user_categories = @repository.user_categories.map do |category|
        category.merge(source: base_keys[category_admin_key(category)] ? 'override' : 'user', editable: true)
      end
      {
        data_path: @repository.user_catalog_store.path,
        user_divisions: @repository.user_catalog_store.divisions,
        categories: base_categories + user_categories
      }
    end

    def category_admin_key(category)
      [
        category[:division].to_s,
        category[:major_category].to_s,
        category[:minor_category].to_s
      ].join("\u0000")
    end

    def serialize_resolution(result)
      candidates = result.candidates.map do |entry|
        {
          name: entry.name,
          folder: entry.folder,
          color: entry.color,
          code: entry.code,
          outliner_path: entry.outliner_path(root_group_name)
        }
      end

      {
        status: result.status.to_s,
        message: result.message,
        candidates: candidates,
        selected_tag_name: result.auto_selected? ? candidates.first && candidates.first[:name] : nil
      }
    end

    def symbolize_keys(hash)
      (hash || {}).each_with_object({}) { |(key, value), memo| memo[key.to_sym] = value }
    end
  end
end
