# encoding: UTF-8

require_relative '../infrastructure/user_catalog_store'

module TagApplier
  module Repository
    class TagCatalogRepository
      def initialize(user_catalog_store: Infrastructure::UserCatalogStore.new, **_legacy_options)
        @user_catalog_store = user_catalog_store
      end

      def load(**_legacy_options)
        Domain::TagCatalog.new(folders: [], categories: user_categories)
      end

      def available_divisions
        (@user_catalog_store.divisions + user_category_divisions).uniq
      end

      def base_categories
        []
      end

      def user_categories
        adapt_categories('categories' => @user_catalog_store.categories)
      end

      attr_reader :user_catalog_store

      private

      def user_category_divisions
        @user_catalog_store.categories.map { |category| category['division'].to_s }.reject(&:empty?)
      end

      def adapt_categories(data)
        Array(data['categories']).map { |category| adapt_category(category) }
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
          floor_scope: normalize_floor_scope(raw_floor_scope),
          floor_scope_explicit: !raw_floor_scope.empty?,
          editable_facility_code_suffix: hash['editable_facility_code_suffix'] == true,
          fire_poi: hash['fire_poi'] == true,
          remarks: Array(hash['remarks']).map(&:to_s)
        }
      end

      def stringify_keys(raw)
        (raw || {}).each_with_object({}) { |(key, value), memo| memo[key.to_s] = value }
      end

      def normalize_floor_scope(value)
        value.to_s == Domain::TagCatalog::FLOOR_SCOPE_SPAN ?
          Domain::TagCatalog::FLOOR_SCOPE_SPAN :
          Domain::TagCatalog::FLOOR_SCOPE_SINGLE
      end
    end
  end
end
