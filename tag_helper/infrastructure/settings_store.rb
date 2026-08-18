# encoding: UTF-8

module TagApplier
  module Infrastructure
    class SettingsStore
      NAMESPACE = 'TagApplier'.freeze
      SETTINGS_KEY = 'settings_v2'.freeze

      DEFAULTS = {
        division: '지하철',
        floor: 'F01',
        from_floor: 'F01',
        to_floor: 'F01',
        ground_count: 1,
        basement_count: 8,
        floors: Domain::FloorCatalog::DEFAULT_FLOORS,
        theme: 'system',
        movement_floor_order: Domain::FloorSelection::ORDER_ASCENDING,
        root_group_name: '모델링',
        rm_root_group_name: 'RM',
        modeling_ground_floor_format: '지상 1층',
        modeling_basement_floor_format: '지하 1층',
        rm_ground_floor_format: '지상 1층 RM',
        rm_basement_floor_format: '지하 1층 RM',
        outliner_auto_organize: true,
        rule_file: 'subway.json'
      }.freeze
      DIVISIONS = Repository::TagCatalogRepository::DIVISION_RULE_FILES.keys.freeze
      THEMES = %w[system light dark].freeze
      MOVEMENT_FLOOR_ORDERS = [
        Domain::FloorSelection::ORDER_ASCENDING,
        Domain::FloorSelection::ORDER_DESCENDING,
        Domain::FloorSelection::ORDER_NONE
      ].freeze

      LAST_KEYS = %i[division major_code major_category minor_category floor from_floor to_floor].freeze

      def settings
        saved = @settings_snapshot || saved_settings
        ground_count = normalize_count(saved[:ground_count] || read('ground_count', DEFAULTS[:ground_count]), DEFAULTS[:ground_count])
        basement_count = normalize_count(saved[:basement_count] || read('basement_count', DEFAULTS[:basement_count]), DEFAULTS[:basement_count])
        floors = generate_floors(ground_count, basement_count)

        rule_file = normalize_rule_file(saved[:rule_file] || read_string('rule_file', DEFAULTS[:rule_file]))
        stored_division = saved[:division] || read_string('default_division', '')
        division = normalize_division(
          stored_division.to_s.empty? ? Repository::TagCatalogRepository::DIVISION_RULE_FILES.key(File.basename(rule_file.to_s)) : stored_division
        )

        {
          division: division,
          floor: normalize_floor(saved[:floor] || read_string('default_floor', DEFAULTS[:floor]), floors),
          from_floor: DEFAULTS[:from_floor],
          to_floor: DEFAULTS[:to_floor],
          ground_count: ground_count,
          basement_count: basement_count,
          floors: floors,
          theme: normalize_theme(saved[:theme] || read_string('theme', DEFAULTS[:theme])),
          movement_floor_order: normalize_movement_floor_order(
            saved[:movement_floor_order] || read_string('movement_floor_order', DEFAULTS[:movement_floor_order])
          ),
          root_group_name: normalize_root_group_name(
            saved[:root_group_name] || read_string('root_group_name', DEFAULTS[:root_group_name])
          ),
          rm_root_group_name: normalize_rm_root_group_name(
            saved[:rm_root_group_name] || read_string('rm_root_group_name', DEFAULTS[:rm_root_group_name])
          ),
          modeling_ground_floor_format: floor_name_format(saved, :modeling_ground_floor_format),
          modeling_basement_floor_format: floor_name_format(saved, :modeling_basement_floor_format),
          rm_ground_floor_format: floor_name_format(saved, :rm_ground_floor_format),
          rm_basement_floor_format: floor_name_format(saved, :rm_basement_floor_format),
          outliner_auto_organize: normalize_boolean(
            saved.key?(:outliner_auto_organize) ? saved[:outliner_auto_organize] : read('outliner_auto_organize', DEFAULTS[:outliner_auto_organize])
          ),
          rule_file: rule_file
        }
      end

      def save_settings(payload)
        hash = symbolize_keys(payload)
        if hash.key?(:division)
          synced_rule_file = Repository::TagCatalogRepository::DIVISION_RULE_FILES[hash[:division].to_s]
          hash[:rule_file] = synced_rule_file if synced_rule_file
        end
        ground_count = normalize_count(hash[:ground_count], DEFAULTS[:ground_count])
        basement_count = normalize_count(hash[:basement_count], DEFAULTS[:basement_count])
        raise '지상층과 지하층 수가 모두 0일 수 없습니다.' if ground_count.zero? && basement_count.zero?

        normalized_floors = generate_floors(ground_count, basement_count)
        snapshot = {
          division: normalize_division(hash.fetch(:division, settings[:division])),
          floor: normalize_floor(hash[:floor], normalized_floors),
          ground_count: ground_count,
          basement_count: basement_count,
          floors: normalized_floors,
          theme: normalize_theme(hash[:theme]),
          movement_floor_order: normalize_movement_floor_order(hash[:movement_floor_order]),
          root_group_name: normalize_root_group_name(hash.fetch(:root_group_name, settings[:root_group_name])),
          rm_root_group_name: normalize_rm_root_group_name(hash.fetch(:rm_root_group_name, settings[:rm_root_group_name])),
          modeling_ground_floor_format: normalize_floor_name_format(
            hash.fetch(:modeling_ground_floor_format, settings[:modeling_ground_floor_format]),
            DEFAULTS[:modeling_ground_floor_format]
          ),
          modeling_basement_floor_format: normalize_floor_name_format(
            hash.fetch(:modeling_basement_floor_format, settings[:modeling_basement_floor_format]),
            DEFAULTS[:modeling_basement_floor_format]
          ),
          rm_ground_floor_format: normalize_floor_name_format(
            hash.fetch(:rm_ground_floor_format, settings[:rm_ground_floor_format]),
            DEFAULTS[:rm_ground_floor_format]
          ),
          rm_basement_floor_format: normalize_floor_name_format(
            hash.fetch(:rm_basement_floor_format, settings[:rm_basement_floor_format]),
            DEFAULTS[:rm_basement_floor_format]
          ),
          outliner_auto_organize: normalize_boolean(hash.fetch(:outliner_auto_organize, settings[:outliner_auto_organize])),
          rule_file: normalize_rule_file(hash.fetch(:rule_file, settings[:rule_file]))
        }

        @settings_snapshot = snapshot
        write_legacy_settings(snapshot)
      end

      def save_division(value)
        division = normalize_division(value)
        rule_file = Repository::TagCatalogRepository::DIVISION_RULE_FILES[division] || settings[:rule_file]
        snapshot = settings.merge(
          division: division,
          rule_file: normalize_rule_file(rule_file)
        )
        @settings_snapshot = snapshot
        write('default_division', snapshot[:division])
        write('rule_file', snapshot[:rule_file])
      end

      def floors
        settings[:floors]
      end

      def save_outliner_auto_organize(value)
        snapshot = settings.merge(outliner_auto_organize: normalize_boolean(value))
        @settings_snapshot = snapshot
        write('outliner_auto_organize', snapshot[:outliner_auto_organize])
      end

      def last_selection
        LAST_KEYS.each_with_object({}) do |key, memo|
          value = read("last_#{key}", nil)
          memo[key] = value unless value.nil? || value.to_s.empty?
        end
      end

      def save_last_selection(selection)
        hash = symbolize_keys(selection)
        LAST_KEYS.each { |key| write("last_#{key}", hash[key]) if hash.key?(key) }
      end

      private

      def saved_settings
        {}
      end

      def legacy_floors
        raw = read('floors', JSON.generate(DEFAULTS[:floors]))
        JSON.parse(raw.to_s)
      rescue StandardError
        DEFAULTS[:floors].dup
      end

      def write_legacy_settings(snapshot)
        write('default_division', snapshot[:division])
        write('default_floor', snapshot[:floor])
        write('ground_count', snapshot[:ground_count])
        write('basement_count', snapshot[:basement_count])
        write('floors', JSON.generate(snapshot[:floors]))
        write('theme', snapshot[:theme])
        write('movement_floor_order', snapshot[:movement_floor_order])
        write('root_group_name', snapshot[:root_group_name])
        write('rm_root_group_name', snapshot[:rm_root_group_name])
        write('modeling_ground_floor_format', snapshot[:modeling_ground_floor_format])
        write('modeling_basement_floor_format', snapshot[:modeling_basement_floor_format])
        write('rm_ground_floor_format', snapshot[:rm_ground_floor_format])
        write('rm_basement_floor_format', snapshot[:rm_basement_floor_format])
        write('outliner_auto_organize', snapshot[:outliner_auto_organize])
        write('rule_file', snapshot[:rule_file])
      end

      def normalize_floors(value)
        list = value.is_a?(String) ? value.split(',') : Array(value)
        normalized = list.map { |floor| floor.to_s.strip }.reject(&:empty?).uniq
        normalized.empty? ? DEFAULTS[:floors].dup : normalized
      end

      def generate_floors(ground_count, basement_count)
        floors = []
        ground_count.downto(1) { |index| floors << format('F%02d', index) }
        1.upto(basement_count) { |index| floors << format('B%02d', index) }
        floors.empty? ? [DEFAULTS[:floor]] : floors
      end

      def read_string(key, default)
        fallback_string(read(key, default), default)
      end

      def read_integer(key, default)
        normalize_count(read(key, default), default)
      end

      def fallback_string(value, default)
        normalized = value.to_s.strip
        normalized.empty? ? default : normalized
      end

      def normalize_division(value)
        normalized = value.to_s.strip
        normalized.empty? ? DEFAULTS[:division] : normalized
      end

      def normalize_theme(value)
        normalized = value.to_s.strip
        THEMES.include?(normalized) ? normalized : DEFAULTS[:theme]
      end

      def normalize_movement_floor_order(value)
        normalized = value.to_s.strip
        MOVEMENT_FLOOR_ORDERS.include?(normalized) ? normalized : DEFAULTS[:movement_floor_order]
      end

      def normalize_rule_file(value)
        normalized = value.to_s.strip
        normalized.end_with?('.json') ? normalized : DEFAULTS[:rule_file]
      end

      def normalize_root_group_name(value)
        normalized = value.to_s.strip
        normalized.empty? ? DEFAULTS[:root_group_name] : normalized
      end

      def normalize_rm_root_group_name(value)
        normalized = value.to_s.strip
        normalized.empty? ? DEFAULTS[:rm_root_group_name] : normalized
      end

      def floor_name_format(saved, key)
        normalize_floor_name_format(
          saved[key] || read_string(key.to_s, DEFAULTS[key]),
          DEFAULTS[key]
        )
      end

      def normalize_floor_name_format(value, fallback)
        normalized = value.to_s.strip
        normalized.match?(/\{n\}|\d+/) ? normalized : fallback
      end

      def normalize_boolean(value)
        return value if value == true || value == false

        %w[true 1 yes on].include?(value.to_s.strip.downcase)
      end

      def normalize_floor(value, floors)
        normalized = value.to_s.strip
        floors.include?(normalized) ? normalized : floors.first
      end

      def normalize_count(value, default)
        parsed = value.to_i
        parsed = default if parsed.negative?
        [[parsed, 0].max, 99].min
      end

      def read(key, default)
        if defined?(Sketchup) && Sketchup.respond_to?(:read_default)
          Sketchup.read_default(NAMESPACE, key, default)
        else
          default
        end
      rescue ScriptError, StandardError
        default
      end

      def write(key, value)
        return unless defined?(Sketchup) && Sketchup.respond_to?(:write_default)

        Sketchup.write_default(NAMESPACE, key, value)
      end

      def symbolize_keys(hash)
        (hash || {}).each_with_object({}) { |(key, value), memo| memo[key.to_sym] = value }
      end
    end
  end
end
