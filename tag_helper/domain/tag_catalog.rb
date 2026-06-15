# encoding: UTF-8

module TagApplier
  module Domain
    class TagCatalog
      GLOBAL_MAJOR_CATEGORIES = ['구조'].freeze

      attr_reader :entries, :folders, :categories

      def initialize(entries:, folders: [], categories: [])
        @entries = entries
        @folders = folders
        @categories = categories
      end

      def divisions
        division_values = category_values(:division) + entries.map(&:division)
        unique_preserve(division_values.reject { |division| global_division?(division) })
      end

      def major_categories(division)
        selected_division = division.to_s
        scoped = categories
                 .select { |category| category[:division] == selected_division }
                 .map { |category| category[:major_category] }
        scoped += entries.select { |entry| entry.division == selected_division }.map(&:major_category) if scoped.empty?

        global = categories
                 .select { |category| GLOBAL_MAJOR_CATEGORIES.include?(category[:major_category]) }
                 .map { |category| category[:major_category] }
        if global.empty?
          global += entries.select { |entry| GLOBAL_MAJOR_CATEGORIES.include?(entry.major_category) }.map(&:major_category)
        end

        unique_preserve(scoped + global)
      end

      def minor_categories(division, major_category)
        selected_major = major_category.to_s
        selected_division = division.to_s

        scoped_categories = categories.select { |category| category[:major_category] == selected_major }
        scoped_entries = entries.select { |entry| entry.major_category == selected_major }

        unless global_major?(selected_major)
          scoped_categories = scoped_categories.select { |category| category[:division] == selected_division }
          scoped_entries = scoped_entries.select { |entry| entry.division == selected_division }
        end

        category_minors = scoped_categories.map { |category| category[:minor_category] }
        entry_minors = scoped_entries.map(&:minor_category)
        unique_preserve(category_minors.empty? ? entry_minors : category_minors)
      end

      def find(query)
        generated = generated_entries(query)
        return generated unless generated.empty?

        entries.select do |entry|
          entry.matches?(query, ignore_division: global_major?(query.major_category))
        end
      end

      def category_detail(division, major_category, minor_category)
        category = matching_category(division, major_category, minor_category)
        return empty_category_detail unless category

        minor_code = category[:minor_code].to_s
        {
          major_code: category[:major_code].to_s,
          minor_code: minor_code,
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
            major_category: query.major_category,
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
          category[:major_category] == query.major_category &&
            category[:minor_category] == query.minor_category &&
            !category[:major_code].to_s.empty? &&
            !category[:minor_code].to_s.empty? &&
            (global_major?(query.major_category) || category[:division] == query.division)
        end
      end

      def matching_category(division, major_category, minor_category)
        selected_division = division.to_s
        selected_major = major_category.to_s
        selected_minor = minor_category.to_s

        categories.find do |category|
          category[:major_category] == selected_major &&
            category[:minor_category] == selected_minor &&
            (global_major?(selected_major) || category[:division] == selected_division)
        end
      end

      def generated_tag_name(query, category, minor_code)
        "#{query.floor_prefix}_#{category[:major_code]}_#{minor_code}"
      end

      def generated_folder(query, category)
        [query.division, query.major_category].map(&:to_s).map(&:strip).reject(&:empty?).join('_')
      end

      def global_major?(major_category)
        GLOBAL_MAJOR_CATEGORIES.include?(major_category.to_s)
      end

      def global_division?(division)
        categories.any? do |category|
          category[:division].to_s == division.to_s && global_major?(category[:major_category])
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
          minor_code: '',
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

      def category_values(key)
        categories.map { |category| category[key] }
      end

      def unique_preserve(values)
        values.map(&:to_s).reject(&:empty?).uniq
      end
    end
  end
end
