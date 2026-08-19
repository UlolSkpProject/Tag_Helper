# encoding: UTF-8

require 'fileutils'

module TagApplier
  module Infrastructure
    class UserCatalogStore
      FILE_NAME = 'catalog_overrides.json'.freeze
      VERSION = 2

      def initialize(path: nil)
        @path = path || default_path
      end

      def path
        @path
      end

      def data
        ensure_file
        parsed = JSON.parse(File.read(@path, encoding: 'bom|utf-8'))
        normalize_data(parsed)
      rescue JSON::ParserError => e
        raise "User catalog file is invalid JSON: #{File.basename(@path)}\n#{e.message}"
      end

      def divisions
        data['divisions']
      end

      def categories
        data['categories']
      end

      def replace_base?
        data['replace_base'] == true
      end

      def save_division(name)
        value = utf8_string(name).strip
        raise '구분 이름을 입력하세요.' if value.empty?

        next_data = data
        next_data['divisions'] = (Array(next_data['divisions']) + [value]).map(&:to_s).map(&:strip).reject(&:empty?).uniq
        write_data(next_data)
        next_data
      end

      def delete_division(name)
        value = utf8_string(name).strip
        next_data = data
        next_data['divisions'] = Array(next_data['divisions']).reject { |division| division.to_s == value }
        next_data['categories'] = Array(next_data['categories']).reject { |category| category['division'].to_s == value }
        write_data(next_data)
        next_data
      end

      def save_category(raw)
        category = normalize_category(raw)
        next_data = data
        next_data['categories'] = Array(next_data['categories']).reject { |item| category_key(item) == category_key(category) }
        next_data['categories'] << category
        write_data(next_data)
        next_data
      end

      def merge_categories(raw_categories)
        categories = Array(raw_categories).map { |category| normalize_category(category) }
        next_data = data
        merged = {}
        order = []
        Array(next_data['categories']).each do |category|
          key = category_key(category)
          order << key unless merged.key?(key)
          merged[key] = category
        end
        categories.each do |category|
          key = category_key(category)
          order << key unless merged.key?(key)
          merged[key] = category
        end
        next_data['categories'] = order.map { |key| merged[key] }
        next_data['divisions'] = (
          Array(next_data['divisions']) + categories.map { |category| category['division'] }
        ).map(&:to_s).map(&:strip).reject(&:empty?).uniq
        write_data(next_data)
        next_data
      end

      def replace_categories(raw_categories)
        categories = Array(raw_categories).map { |category| normalize_category(category) }
        raise '전체 교체할 분류가 없습니다.' if categories.empty?

        backup_current_file
        next_data = {
          'version' => VERSION,
          'replace_base' => true,
          'divisions' => categories.map { |category| category['division'] }.uniq,
          'categories' => categories
        }
        write_data(next_data)
        next_data
      end

      def delete_category(raw)
        key = category_key(raw)
        next_data = data
        next_data['categories'] = Array(next_data['categories']).reject { |item| category_key(item) == key }
        write_data(next_data)
        next_data
      end

      private

      def default_path
        base = ENV['APPDATA'].to_s.strip
        base = File.join(Dir.home, 'AppData', 'Roaming') if base.empty?
        File.join(base, 'TAG Helper', FILE_NAME)
      end

      def ensure_file
        return if File.exist?(@path)

        FileUtils.mkdir_p(File.dirname(@path))
        write_data(empty_data)
      end

      def write_data(hash)
        FileUtils.mkdir_p(File.dirname(@path))
        tmp_path = "#{@path}.tmp"
        File.write(tmp_path, JSON.pretty_generate(normalize_data(hash)), mode: 'w:UTF-8')
        File.rename(tmp_path, @path)
      end

      def backup_current_file
        return unless File.exist?(@path)

        timestamp = Time.now.strftime('%Y%m%d-%H%M%S')
        backup_path = "#{@path}.backup-#{timestamp}"
        suffix = 1
        while File.exist?(backup_path)
          backup_path = "#{@path}.backup-#{timestamp}-#{suffix}"
          suffix += 1
        end
        FileUtils.cp(@path, backup_path)
      end

      def empty_data
        {
          'version' => VERSION,
          'replace_base' => false,
          'divisions' => [],
          'categories' => []
        }
      end

      def normalize_data(raw)
        hash = stringify_keys(raw)
        {
          'version' => VERSION,
          'replace_base' => hash['replace_base'] == true,
          'divisions' => Array(hash['divisions']).map { |division| utf8_string(division).strip }.reject(&:empty?).uniq,
          'categories' => Array(hash['categories']).map { |category| normalize_category(category) }
        }
      end

      def normalize_category(raw)
        hash = stringify_keys(raw)
        division = utf8_string(hash['division']).strip
        major = utf8_string(hash['major_category']).strip
        minor = utf8_string(hash['minor_category']).strip
        major_code = utf8_string(hash['major_code']).strip
        minor_code = utf8_string(hash['minor_code']).strip
        raise '구분을 입력하세요.' if division.empty?
        raise '대분류를 입력하세요.' if major.empty?
        raise '중분류를 입력하세요.' if minor.empty?
        raise '대분류 코드를 입력하세요.' if major_code.empty?
        raise '중분류 코드를 입력하세요.' if minor_code.empty?

        {
          'division' => division,
          'major_category' => major,
          'major_code' => major_code,
          'minor_category' => minor,
          'minor_code' => minor_code,
          'floor_scope' => normalize_floor_scope(hash['floor_scope'], major_code),
          'editable_facility_code_suffix' => truthy?(hash['editable_facility_code_suffix']),
          'fire_poi' => truthy?(hash['fire_poi']),
          'remarks' => normalize_remarks(hash['remarks'])
        }
      end

      def normalize_remarks(value)
        list = value.is_a?(String) ? value.split(/\r?\n/) : Array(value)
        list.map { |item| utf8_string(item).strip }.reject(&:empty?)
      end

      def category_key(raw)
        hash = stringify_keys(raw)
        [
          utf8_string(hash['division']).strip,
          utf8_string(hash['major_code']).strip,
          utf8_string(hash['minor_category']).strip
        ].join("\u0000")
      end

      def normalize_floor_scope(value, _major_code)
        normalized = value.to_s
        return Domain::TagCatalog::FLOOR_SCOPE_SPAN if normalized == Domain::TagCatalog::FLOOR_SCOPE_SPAN
        return Domain::TagCatalog::FLOOR_SCOPE_SINGLE unless normalized.empty?

        ''
      end

      def stringify_keys(raw)
        (raw || {}).each_with_object({}) { |(key, value), memo| memo[key.to_s] = value }
      end

      def utf8_string(value)
        value.to_s.encode('UTF-8', invalid: :replace, undef: :replace)
      rescue Encoding::UndefinedConversionError, Encoding::InvalidByteSequenceError
        value.to_s
      end

      def truthy?(value)
        return value if value == true || value == false

        %w[true 1 yes on].include?(value.to_s.strip.downcase)
      end
    end
  end
end
