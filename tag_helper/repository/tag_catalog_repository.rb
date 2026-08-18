# encoding: UTF-8

require_relative '../infrastructure/user_catalog_store'

module TagApplier
  module Repository
    class TagCatalogRepository
      DATA_DIR = File.join(TagApplier::ROOT_PATH, 'tag_helper', 'data').freeze
      SHARED_FILE = 'shared.json'.freeze
      SHARED_PATH = File.join(DATA_DIR, SHARED_FILE).freeze
      DEFAULT_RULE_FILE = 'subway.json'.freeze
      DEFAULT_DATA_PATH = File.join(DATA_DIR, DEFAULT_RULE_FILE).freeze

      DIVISION_RULE_FILES = {
        '지하철' => 'subway.json',
        '공공시설건물' => 'public_building.json'
      }.freeze

      def initialize(path: nil, data_dir: DATA_DIR, user_catalog_store: Infrastructure::UserCatalogStore.new)
        @data_dir = data_dir
        @path = path
        @user_catalog_store = user_catalog_store
      end

      def load(rule_file: nil)
        user_data = load_user_data
        if @user_catalog_store.replace_base?
          return Domain::TagCatalog.new(folders: [], categories: adapt_categories(user_data))
        end

        division_data = JSON.parse(File.read(path_for_rule(rule_file), encoding: 'bom|utf-8'))
        shared_data = load_shared_data
        categories = merge_categories(adapt_categories(division_data) + adapt_categories(shared_data), adapt_categories(user_data))
        Domain::TagCatalog.new(folders: [], categories: categories)
      end

      def rule_files
        DIVISION_RULE_FILES.values
      end

      def division_to_rule_file(division)
        DIVISION_RULE_FILES[division.to_s] || DEFAULT_RULE_FILE
      end

      def rule_file_to_division(rule_file)
        basename = File.basename(rule_file.to_s)
        DIVISION_RULE_FILES.key(basename)
      end

      def available_divisions
        if @user_catalog_store.replace_base?
          return (@user_catalog_store.divisions + user_category_divisions).uniq
        end

        (DIVISION_RULE_FILES.keys + @user_catalog_store.divisions + user_category_divisions).uniq
      end

      def base_categories
        DIVISION_RULE_FILES.values.flat_map do |file|
          adapt_categories(JSON.parse(File.read(path_for_rule(file), encoding: 'bom|utf-8')))
        end + adapt_categories(load_shared_data)
      end

      def user_categories
        adapt_categories(load_user_data)
      end

      def user_catalog_store
        @user_catalog_store
      end

      def data_dir
        @data_dir
      end

      def read_rule(rule_file)
        File.read(path_for_rule(rule_file), encoding: 'bom|utf-8')
      end

      def rule_path(rule_file)
        path_for_rule(rule_file)
      end

      def write_rule(rule_file, content)
        path = path_for_rule(rule_file)
        JSON.parse(content.to_s)
        File.write(path, content.to_s, mode: 'w:UTF-8')
      end

      private

      def load_shared_data
        return {} unless File.exist?(SHARED_PATH)

        JSON.parse(File.read(SHARED_PATH, encoding: 'bom|utf-8'))
      rescue JSON::ParserError => e
        raise "Shared rule file is invalid JSON: #{SHARED_FILE}\n#{e.message}"
      end

      def load_user_data
        {
          'divisions' => @user_catalog_store.divisions,
          'categories' => @user_catalog_store.categories
        }
      end

      def user_category_divisions
        @user_catalog_store.categories.map { |category| category['division'].to_s }.reject(&:empty?)
      end

      def merge_categories(base_categories, user_categories)
        merged = {}
        order = []
        (base_categories + user_categories).each do |category|
          key = category_key(category)
          order << key unless merged.key?(key)
          merged[key] = category
        end
        order.map { |key| merged[key] }
      end

      def category_key(category)
        [
          category[:division].to_s,
          category[:major_code].to_s,
          category[:minor_category].to_s
        ].join("\u0000")
      end

      def adapt_categories(data)
        Array(data['categories']).map { |category| adapt_category(category) }
      end

      def path_for_rule(rule_file)
        return @path if @path

        value = rule_file.to_s.strip
        value = DEFAULT_RULE_FILE if value.empty?
        candidate = if absolute_path?(value)
                      File.expand_path(value)
                    else
                      File.expand_path(File.join(@data_dir, File.basename(value)))
                    end
        raise "Rule file must be JSON: #{value}" unless candidate.downcase.end_with?('.json')
        raise "Rule file not found: #{value}" unless File.exist?(candidate)

        candidate
      end

      def absolute_path?(value)
        value.match?(/\A[A-Za-z]:[\\\/]/) || value.start_with?('/', '\\')
      end

      def adapt_category(raw)
        hash = stringify_keys(raw)
        raw_floor_scope = hash['floor_scope'].to_s
        {
          division: hash['division'].to_s,
          major_category: hash['major_category'].to_s,
          minor_category: hash['minor_category'].to_s,
          major_code: hash['major_code'].to_s,
          minor_code: hash['minor_code'].to_s,
          floor_scope: normalize_floor_scope(raw_floor_scope, hash['major_code']),
          floor_scope_explicit: !raw_floor_scope.empty?,
          editable_facility_code_suffix: hash['editable_facility_code_suffix'] == true,
          fire_poi: hash['fire_poi'] == true,
          remarks: Array(hash['remarks']).map(&:to_s)
        }
      end

      def stringify_keys(raw)
        (raw || {}).each_with_object({}) { |(key, value), memo| memo[key.to_s] = value }
      end

      def normalize_floor_scope(value, major_code)
        normalized = value.to_s
        return Domain::TagCatalog::FLOOR_SCOPE_SPAN if normalized == Domain::TagCatalog::FLOOR_SCOPE_SPAN
        return Domain::TagCatalog::FLOOR_SCOPE_SINGLE unless normalized.empty?

        major_code.to_s == 'MV' ? Domain::TagCatalog::FLOOR_SCOPE_SPAN : Domain::TagCatalog::FLOOR_SCOPE_SINGLE
      end

    end
  end
end
