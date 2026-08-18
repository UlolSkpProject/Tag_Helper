# encoding: UTF-8

require 'base64'
require 'securerandom'

module TagApplier
  class App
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
      @tag_gateway.rm_root_group_name = rm_root_group_name if @tag_gateway.respond_to?(:rm_root_group_name=)
      @modeling_floor_name_formatter = floor_name_formatter(:modeling)
      @rm_floor_name_formatter = floor_name_formatter(:rm)
      if @tag_gateway.respond_to?(:modeling_floor_name_formatter=)
        @tag_gateway.modeling_floor_name_formatter = @modeling_floor_name_formatter
      end
      @tag_gateway.rm_floor_name_formatter = @rm_floor_name_formatter if @tag_gateway.respond_to?(:rm_floor_name_formatter=)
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
        minor_categories: @catalog.minor_categories(current_division, selection[:major_code]),
        category_detail: category_detail(selection),
        floors: @floor_catalog.floors,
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

    def normalize_existing_tags
      settings = @settings_store.settings
      result = @tag_gateway.normalize_tag_names(
        order_policy: settings[:movement_floor_order],
        valid_codes: valid_tag_codes,
        movement_codes: valid_span_tag_codes
      )
      {
        ok: true,
        message: "TAG #{result[:updated]}개 수정, #{result[:skipped]}개 건너뜀",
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

    def preview_catalog_import(payload)
      hash = symbolize_keys(payload)
      preview = Services::CatalogImportService.new(effective_catalog_categories).preview(
        hash[:rows],
        source: hash[:source],
        filename: hash[:filename],
        mode: hash[:mode]
      )
      token = nil
      if preview[:can_apply]
        token = SecureRandom.hex(12)
        categories = preview[:mode] == 'replace' ? preview[:replacement_categories] : preview[:changes]
        @pending_catalog_imports = { token => { mode: preview[:mode], categories: categories } }
      else
        @pending_catalog_imports = {}
      end
      public_preview = preview.reject { |key, _value| %i[changes replacement_categories].include?(key) }
      public_preview[:token] = token
      { ok: true, preview: public_preview }
    rescue StandardError => e
      @pending_catalog_imports = {}
      { ok: false, message: e.message }
    end

    def apply_catalog_import(payload)
      hash = symbolize_keys(payload)
      pending = (@pending_catalog_imports || {}).delete(hash[:token].to_s)
      return { ok: false, message: '가져오기 미리보기가 만료되었습니다. 파일을 다시 선택하세요.' } unless pending

      categories = pending[:categories]
      if pending[:mode] == 'replace'
        @repository.user_catalog_store.replace_categories(categories)
      else
        @repository.user_catalog_store.merge_categories(categories)
      end
      ensure_current_division_available
      reload
      next_payload = settings_payload
      refresh_apply_dialog(apply_payload(use_last_selection: false))
      action = pending[:mode] == 'replace' ? '전체 교체했습니다' : '병합했습니다'
      { ok: true, message: "분류 #{categories.length}개를 #{action}.", payload: next_payload }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def save_catalog_workbook(payload)
      hash = symbolize_keys(payload)
      encoded = hash[:base64].to_s
      raise '저장할 Excel 데이터가 없습니다.' if encoded.empty?

      bytes = Base64.strict_decode64(encoded)
      raise 'Excel 파일이 너무 큽니다.' if bytes.bytesize > 20 * 1024 * 1024

      filename = File.basename(hash[:filename].to_s.strip)
      filename = 'TAG_Applier_객체코드표.xlsx' if filename.empty?
      filename = "#{filename}.xlsx" unless filename.downcase.end_with?('.xlsx')
      path = if defined?(::UI) && ::UI.respond_to?(:savepanel)
               ::UI.savepanel('Excel 파일 저장', nil, filename)
             end
      return { ok: false, canceled: true, message: '저장을 취소했습니다.' } if path.to_s.empty?

      File.binwrite(path, bytes)
      { ok: true, message: "Excel 저장 완료: #{File.basename(path)}" }
    rescue ArgumentError
      { ok: false, message: 'Excel 데이터 형식이 올바르지 않습니다.' }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def set_division(payload)
      hash = symbolize_keys(payload)
      @settings_store.save_division(hash[:division])
      reload
      next_payload = apply_payload(use_last_selection: false)
      refresh_apply_dialog(next_payload)
      { ok: true, payload: next_payload }
    rescue StandardError => e
      { ok: false, message: e.message }
    end

    def options_for(selection_hash)
      refresh_floor_catalog
      selection = normalize_selection(symbolize_keys(selection_hash))
      @settings_store.save_last_selection(selection)
      {
        settings: settings_payload,
        selection: selection,
        major_categories: @catalog.major_categories(current_division),
        minor_categories: @catalog.minor_categories(current_division, selection[:major_code]),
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

    def rm_root_group_name
      value = @settings_store.settings[:rm_root_group_name].to_s.strip
      value.empty? ? Infrastructure::SettingsStore::DEFAULTS[:rm_root_group_name] : value
    end

    def floor_name_formatter(scope)
      settings = @settings_store.settings
      suffix = if settings["#{scope}_floor_suffix_enabled".to_sym]
                 settings["#{scope}_floor_suffix".to_sym].to_s
               else
                 ''
               end
      Domain::FloorNameFormatter.new(
        ground_format: "#{settings["#{scope}_ground_floor_format".to_sym]}#{suffix}",
        basement_format: "#{settings["#{scope}_basement_floor_format".to_sym]}#{suffix}"
      )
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
      requested_major = @catalog.ui_major_code_for(division, selection[:major_code], selection[:minor_category])
      major = valid_or_first_major_code(requested_major, selection[:major_category], major_categories)
      minor_categories = @catalog.minor_categories(division, major)
      minor = valid_or_first(selection[:minor_category], minor_categories)
      default_floor = default_floor(selection[:floor])
      default_from_floor = default_floor(selection[:from_floor])
      default_to_floor = default_floor(selection[:to_floor])

      {
        division: division,
        major_code: major,
        major_category: @catalog.major_category_name(major),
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
        major_code: selection[:major_code],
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
      major_code = hash[:major_code].to_s
      major_code = @catalog.major_code_for_category(hash[:division], hash[:major_category]) if major_code.empty?
      major_category = @catalog.major_category_name(major_code)
      detail = @catalog.category_detail(hash[:division], major_code, hash[:minor_category])
      floor_selection = if detail[:floor_scope] == Domain::TagCatalog::FLOOR_SCOPE_SPAN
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
        major_code: major_code,
        major_category: major_category,
        minor_category: hash[:minor_category],
        floor_selection: floor_selection,
        facility_code_suffix: hash[:facility_code_suffix]
      )
    end

    def selection_from_query_hash(hash)
      {
        division: current_division,
        major_code: hash[:major_code],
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
        selection[:major_code],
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
      base_source = @repository.user_catalog_store.replace_base? ? [] : @repository.base_categories
      base_categories = base_source.map do |category|
        key = category_admin_key(category)
        base_keys[key] = true
        category.merge(source: 'base', editable: false)
      end
      user_categories = @repository.user_categories.map do |category|
        category.merge(source: base_keys[category_admin_key(category)] ? 'override' : 'user', editable: true)
      end
      {
        data_path: @repository.user_catalog_store.path,
        replace_base: @repository.user_catalog_store.replace_base?,
        user_divisions: @repository.user_catalog_store.divisions,
        categories: base_categories + user_categories
      }
    end

    def category_admin_key(category)
      [
        category[:division].to_s,
        category[:major_code].to_s,
        category[:minor_category].to_s
      ].join("\u0000")
    end

    def ensure_current_division_available
      divisions = @repository.available_divisions
      return if divisions.empty? || divisions.include?(current_division)

      @settings_store.save_division(divisions.first)
    end

    def effective_catalog_categories
      merged = {}
      order = []
      catalog_admin_payload[:categories].each do |category|
        key = category_admin_key(category)
        order << key unless merged.key?(key)
        merged[key] = category
      end
      order.map { |key| merged[key] }
    end

    def valid_or_first_major_code(value, legacy_value, candidates)
      codes = candidates.map { |candidate| major_option_code(candidate) }
      value = value.to_s
      return value if codes.include?(value)

      legacy_code = @catalog.major_code_for_category(current_division, legacy_value)
      return legacy_code if codes.include?(legacy_code)

      codes.first.to_s
    end

    def major_option_code(candidate)
      candidate.is_a?(Hash) ? candidate[:code].to_s : candidate.to_s
    end

    def valid_span_tag_codes
      @catalog.categories
              .select { |category| category[:floor_scope].to_s == Domain::TagCatalog::FLOOR_SCOPE_SPAN }
              .map { |category| "#{category[:major_code]}_#{category[:minor_code]}" }
              .uniq
    end

    def valid_tag_codes
      @catalog.categories
              .map { |category| "#{category[:major_code]}_#{category[:minor_code]}" }
              .uniq
    end

    def serialize_resolution(result)
      selection_preview = if @tag_gateway.respond_to?(:selected_entity_previews)
                            Array(@tag_gateway.selected_entity_previews)
                          else
                            []
                          end
      candidates = result.candidates.map do |entry|
        {
          name: entry.name,
          folder: entry.folder,
          color: entry.color,
          code: entry.code,
          outliner_path: outliner_path(entry),
          outliner_nodes: outliner_nodes(entry, selection_preview)
        }
      end

      {
        status: result.status.to_s,
        message: result.message,
        candidates: candidates,
        selected_tag_name: result.auto_selected? ? candidates.first && candidates.first[:name] : nil
      }
    end

    def outliner_path(entry)
      unless entry.rm_space?
        floor_name = @modeling_floor_name_formatter.call(entry.floor_code)
        return entry.outliner_path(root_group_name, floor_name: floor_name)
      end

      floor_label = @rm_floor_name_formatter.call(entry.floor_code)
      floor_label = '미분류' if floor_label.empty?
      [
        rm_root_group_name,
        floor_label,
        "#{entry.minor_category} RM"
      ].map { |part| part.to_s.strip }.reject(&:empty?).join('/')
    end

    def outliner_nodes(entry, selection_preview)
      parts = outliner_path(entry).split('/').map(&:strip).reject(&:empty?)
      final_index = parts.length - 1
      target_preview = if @tag_gateway.respond_to?(:outliner_target_preview)
                         @tag_gateway.outliner_target_preview(entry, entry.name)
                       elsif !entry.rm_space? && selection_preview.length == 1
                         selection_preview.first
                       else
                         { type: 'group', solid: false, container: true }
                       end
      tag_color = if @tag_gateway.respond_to?(:tag_preview_color)
                    @tag_gateway.tag_preview_color(entry.name, entry.color)
                  else
                    entry.color
                  end

      nodes = parts.each_with_index.map do |name, index|
        final_node = index == final_index
        {
          name: name,
          depth: index,
          type: final_node ? target_preview[:type].to_s : 'group',
          solid: final_node && target_preview[:solid] == true,
          tag: final_node ? { name: entry.name, color: tag_color.to_s } : nil
        }
      end

      if target_preview[:container] == true
        selection_preview.each do |preview|
          nodes << {
            name: preview[:name].to_s,
            depth: parts.length,
            type: preview[:type].to_s,
            solid: preview[:solid] == true,
            tag: nil
          }
        end
      end

      nodes
    end

    def symbolize_keys(hash)
      (hash || {}).each_with_object({}) { |(key, value), memo| memo[key.to_sym] = value }
    end
  end
end
