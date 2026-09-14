# encoding: UTF-8

module TagApplier
  module Domain
    class TagEntry
      FLOOR_PREFIX_PATTERN = /\A([A-Z]\d{2}[A-Z]\d{2})_?(.+)?\z/

      attr_reader :name, :folder, :color, :visible, :used, :division,
                  :major_category, :minor_category, :major_code, :minor_code,
                  :code, :fire_poi, :remarks, :raw

      def initialize(attributes)
        @raw = attributes.dup
        @name = attributes.fetch(:name).to_s
        @folder = attributes[:folder].to_s
        @color = attributes[:color].to_s
        @visible = attributes.key?(:visible) ? attributes[:visible] : true
        @used = attributes.key?(:used) ? attributes[:used] : true
        @division = attributes[:division].to_s
        @major_category = attributes[:major_category].to_s
        @minor_category = attributes[:minor_category].to_s
        @major_code = attributes[:major_code].to_s
        @minor_code = attributes[:minor_code].to_s
        @code = attributes[:code].to_s.empty? ? inferred_code : attributes[:code].to_s
        @fire_poi = attributes[:fire_poi] == true
        @remarks = Array(attributes[:remarks]).map(&:to_s)
      end

      def floor_prefix
        match = name.match(FLOOR_PREFIX_PATTERN)
        match ? match[1] : ''
      end

      def rm_space?
        minor_code.start_with?('RM') || major_code == 'RM'
      end

      def fire_poi?
        fire_poi == true
      end

      def matches?(query, ignore_division: false)
        major_matches = query.major_code.to_s.empty? ? major_category == query.major_category : major_code == query.major_code
        (ignore_division || division == query.division) &&
          major_matches &&
          minor_category == query.minor_category &&
          floor_prefix == query.floor_prefix
      end

      def outliner_level2_name
        fire_poi? ? '소방POI' : minor_category
      end

      def outliner_level3_name
        minor_category
      end

      def rm_outliner_name
        "#{minor_category.gsub('(공간)', '').strip} RM"
      end

      def outliner_floor_name
        floor = floor_code
        return '' unless floor

        human_floor_name(floor)
      end

      def floor_code
        floor_prefix.scan(/[FB]\d{2}/).first
      end

      def outliner_path(root_group_name = '모델링', floor_name: nil)
        parts = [root_group_name, floor_name || outliner_floor_name, outliner_level2_name, outliner_level3_name]
                .map { |part| utf8_string(part).strip }
                .reject(&:empty?)
        parts.each_with_object([]) do |part, path|
          path << part unless path.last == part
        end.join('/')
      end

      private

      def utf8_string(value)
        value.to_s.encode('UTF-8', invalid: :replace, undef: :replace)
      rescue Encoding::UndefinedConversionError, Encoding::InvalidByteSequenceError
        value.to_s
      end

      def human_floor_name(floor)
        match = floor.to_s.match(/\A([FB])(\d{2})\z/)
        return floor.to_s unless match

        prefix = match[1] == 'B' ? '지하' : '지상'
        "#{prefix} #{match[2].to_i}층"
      end

      def inferred_code
        match = name.match(FLOOR_PREFIX_PATTERN)
        match && match[2] ? match[2].to_s : ''
      end
    end
  end
end
