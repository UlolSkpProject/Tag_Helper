# encoding: UTF-8

module TagApplier
  module Domain
    class TagCatalog
      GLOBAL_DIVISIONS = ['구조', '공통'].freeze
      FLOOR_SCOPE_SINGLE = 'single'.freeze
      FLOOR_SCOPE_SPAN = 'span'.freeze
      SPACE_MAJOR_CODE = 'RM'.freeze
      SPACE_MAJOR_CATEGORY = '공간'.freeze

      attr_reader :folders, :categories

      def initialize(folders: [], categories: [])
        @folders = folders
        @categories = categories
      end

      def divisions
        division_values = category_values(:division)
        unique_preserve(division_values.reject { |division| global_division?(division) })
      end

      def major_categories(division)
        selected_division = division.to_s
        scoped = categories
                 .select { |category| category[:division] == selected_division }
                 .map { |category| major_option(category) }

        global = categories
                 .select { |category| global_category?(category) }
                 .map { |category| major_option(category) }

        unique_major_options(scoped + global)
      end

      def major_category_name(major_code)
        code = major_code.to_s
        return SPACE_MAJOR_CATEGORY if code == SPACE_MAJOR_CODE

        category = categories.find { |item| display_major_code(item) == code }
        return display_major_category(category) if category

        ''
      end

      def major_code_for_category(division, major_category)
        selected_division = division.to_s
        selected_major = major_category.to_s
        category = categories.find do |item|
          display_major_category(item) == selected_major &&
            (global_category?(item) || item[:division].to_s == selected_division)
        end
        return display_major_code(category) if category

        ''
      end

      def minor_categories(division, major_code)
        selected_major_code = major_code.to_s
        selected_division = division.to_s

        scoped_categories = categories.select { |category| display_major_code(category) == selected_major_code }
        scoped_categories = scoped_categories.select { |category| category[:division] == selected_division || global_category?(category) }

        category_minors = scoped_categories.map { |category| category[:minor_category] }
        unique_preserve(category_minors)
      end

      def find(query)
        generated_entries(query)
      end

      def ui_major_code_for(division, tag_major_code, minor_category)
        selected_division = division.to_s
        selected_tag_major_code = tag_major_code.to_s
        selected_minor = minor_category.to_s
        category = categories.find do |item|
          item[:major_code].to_s == selected_tag_major_code &&
            item[:minor_category].to_s == selected_minor &&
            (global_category?(item) || item[:division].to_s == selected_division)
        end

        category ? display_major_code(category) : selected_tag_major_code
      end

      def category_detail(division, major_code, minor_category)
        category = matching_category(division, major_code, minor_category)
        return empty_category_detail unless category

        minor_code = category[:minor_code].to_s
        {
          major_code: category[:major_code].to_s,
          major_category: category[:major_category].to_s,
          minor_code: minor_code,
          floor_scope: normalized_floor_scope(category[:floor_scope]),
          floor_scope_explicit: category[:floor_scope_explicit] == true,
          editable_facility_code_suffix: category[:editable_facility_code_suffix] == true,
          fire_poi: category[:fire_poi] == true,
          default_facility_code_suffix: facility_code_suffix(minor_code),
          remarks: visible_remarks(category)
        }
      end

      private

      def generated_entries(query)
        matching_categories(query).map do |category|
          minor_code = resolved_minor_code(category, query)
          Domain::TagEntry.new(
            name: generated_tag_name(query, category, minor_code),
            folder: generated_folder(query, category),
            color: '',
            visible: true,
            used: true,
            division: query.division,
            major_category: category[:major_category],
            minor_category: query.minor_category,
            major_code: category[:major_code],
            minor_code: minor_code,
            code: "#{category[:major_code]}_#{minor_code}",
            fire_poi: category[:fire_poi] == true,
            remarks: category[:remarks]
          )
        end
      end

      def matching_categories(query)
        categories.select do |category|
          display_major_code(category) == query.major_code &&
            category[:minor_category] == query.minor_category &&
            !category[:major_code].to_s.empty? &&
            !category[:minor_code].to_s.empty? &&
            (global_category?(category) || category[:division] == query.division)
        end
      end

      def matching_category(division, major_code, minor_category)
        selected_division = division.to_s
        selected_major_code = major_code.to_s
        selected_minor = minor_category.to_s

        categories.find do |category|
          display_major_code(category) == selected_major_code &&
            category[:minor_category] == selected_minor &&
            (global_category?(category) || category[:division] == selected_division)
        end
      end

      ## 태그 명명 규칙
      def generated_tag_name(query, category, minor_code)
        "#{query.floor_prefix}_#{category[:major_code]}_#{minor_code}"
      end

      def generated_folder(query, category)
        [query.division, display_major_category(category)].map(&:to_s).map(&:strip).reject(&:empty?).join('_')
      end

      def global_category?(category)
        global_division?(category[:division])
      end

      def global_division?(division)
        GLOBAL_DIVISIONS.include?(division.to_s)
      end

      def major_option(category)
        code = display_major_code(category)
        name = display_major_category(category)
        { code: code, name: name, label: name, value: code }
      end

      def display_major_code(category)
        space_category?(category) ? SPACE_MAJOR_CODE : category[:major_code].to_s
      end

      def display_major_category(category)
        space_category?(category) ? SPACE_MAJOR_CATEGORY : category[:major_category].to_s
      end

      def space_category?(category)
        category[:major_code].to_s == SPACE_MAJOR_CODE || category[:minor_code].to_s.start_with?('RM_')
      end

      def unique_major_options(options)
        seen = {}
        options.select do |option|
          code = option[:code].to_s
          next false if code.empty? || seen[code]

          seen[code] = true
        end
      end

      def resolved_minor_code(category, query)
        minor_code = category[:minor_code].to_s
        return minor_code unless category[:editable_facility_code_suffix] == true

        suffix = normalized_suffix(query.facility_code_suffix)
        return minor_code if suffix.empty?

        minor_code.sub(/\d+\z/, suffix)
      end

      def normalized_suffix(value)
        digits = value.to_s.gsub(/\D/, '')
        return '' if digits.empty?

        [[digits.to_i, 0].max, 99].min.to_s.rjust(2, '0')
      end

      def facility_code_suffix(minor_code)
        match = minor_code.to_s.match(/(\d+)\z/)
        match ? match[1] : ''
      end

      def empty_category_detail
        {
          major_code: '',
          major_category: '',
          minor_code: '',
          floor_scope: FLOOR_SCOPE_SINGLE,
          floor_scope_explicit: false,
          editable_facility_code_suffix: false,
          fire_poi: false,
          default_facility_code_suffix: '',
          remarks: []
        }
      end

      def visible_remarks(category)
        remarks = Array(category[:remarks]).map(&:to_s).reject(&:empty?)
        category[:fire_poi] == true ? ['소방 POI 조사대상'] + remarks : remarks
      end

      def normalized_floor_scope(value)
        value.to_s == FLOOR_SCOPE_SPAN ? FLOOR_SCOPE_SPAN : FLOOR_SCOPE_SINGLE
      end

      def category_values(key)
        categories.map { |category| category[key] }
      end

      def unique_preserve(values)
        values.map(&:to_s).reject(&:empty?).uniq
      end
    end
  end
end
