# encoding: UTF-8

module TagApplier
  module Services
    class CatalogImportService
      FLOOR_SCOPES = %w[single span].freeze
      COMPARISON_KEYS = %i[
        division
        major_category
        major_code
        minor_category
        minor_code
        floor_scope
        editable_facility_code_suffix
        fire_poi
        remarks
      ].freeze

      def initialize(current_categories)
        @current_categories = Array(current_categories).map { |category| normalize_existing(category) }
      end

      def preview(rows, source: 'template', filename: '', mode: 'merge')
        import_mode = mode.to_s == 'replace' ? 'replace' : 'merge'
        entries = Array(rows).each_with_index.map do |row, index|
          build_entry(row, index)
        end
        validate_duplicate_import_keys(entries)

        current_by_key = @current_categories.each_with_object({}) do |category, memo|
          memo[category_key(category)] = category
        end
        validate_resulting_catalog(entries, import_mode == 'replace' ? {} : current_by_key)

        changes = []
        result_rows = entries.map do |entry|
          category = entry[:category]
          existing = category && current_by_key[category_key(category)]
          status = if entry[:errors].any?
                     'error'
                   elsif existing.nil?
                     changes << category
                     'add'
                   elsif categories_equal?(existing, category)
                     'unchanged'
                   else
                     changes << category
                     'update'
                   end

          {
            row: entry[:row],
            status: status,
            division: category && category[:division],
            major_category: category && category[:major_category],
            major_code: category && category[:major_code],
            minor_category: category && category[:minor_category],
            minor_code: category && category[:minor_code],
            errors: entry[:errors],
            warnings: entry[:warnings]
          }
        end

        replacement_categories = entries.select { |entry| entry[:category] && entry[:errors].empty? }
                                        .map { |entry| entry[:category] }
        if import_mode == 'replace'
          imported_keys = entries.select { |entry| entry[:category] }.each_with_object({}) do |entry, memo|
            memo[category_key(entry[:category])] = true
          end
          @current_categories.each do |category|
            next if imported_keys[category_key(category)]

            result_rows << {
              row: nil,
              status: 'delete',
              division: category[:division],
              major_category: category[:major_category],
              major_code: category[:major_code],
              minor_category: category[:minor_category],
              minor_code: category[:minor_code],
              errors: [],
              warnings: []
            }
          end
        end

        summary = result_rows.group_by { |row| row[:status] }.transform_values(&:length)
        %w[add update unchanged delete error].each { |status| summary[status] ||= 0 }
        {
          source: source.to_s,
          filename: filename.to_s,
          mode: import_mode,
          summary: summary,
          rows: result_rows,
          changes: changes,
          replacement_categories: replacement_categories,
          can_apply: summary['error'].zero? && (
            import_mode == 'replace' ? replacement_categories.any? : changes.any?
          )
        }
      end

      private

      def build_entry(raw, index)
        hash = stringify_keys(raw)
        row_number = integer_or_default(hash['source_row'], index + 2)
        errors = []
        warnings = normalize_messages(hash['warnings'])
        category = {
          division: utf8_string(hash['division']).strip,
          major_category: utf8_string(hash['major_category']).strip,
          major_code: utf8_string(hash['major_code']).strip.upcase,
          minor_category: utf8_string(hash['minor_category']).strip,
          minor_code: utf8_string(hash['minor_code']).strip.upcase,
          floor_scope: utf8_string(hash['floor_scope']).strip.downcase,
          editable_facility_code_suffix: truthy?(hash['editable_facility_code_suffix']),
          fire_poi: truthy?(hash['fire_poi']),
          remarks: normalize_remarks(hash['remarks'])
        }

        errors << '구분이 비어 있습니다.' if category[:division].empty?
        errors << '대분류가 비어 있습니다.' if category[:major_category].empty?
        errors << '대분류 코드가 비어 있습니다.' if category[:major_code].empty?
        errors << '중분류가 비어 있습니다.' if category[:minor_category].empty?
        errors << '중분류 코드가 비어 있습니다.' if category[:minor_code].empty?
        unless category[:major_code].empty? || category[:major_code].match?(/\A[A-Z0-9]+(?:_[A-Z0-9]+)*\z/)
          errors << '대분류 코드는 영문 대문자, 숫자, 밑줄만 사용할 수 있습니다.'
        end
        unless category[:minor_code].empty? || category[:minor_code].match?(/\A[A-Z0-9]+(?:_[A-Z0-9]+)*\z/)
          errors << '중분류 코드는 영문 대문자, 숫자, 밑줄만 사용할 수 있습니다.'
        end
        errors << '층 방식은 single 또는 span이어야 합니다.' unless FLOOR_SCOPES.include?(category[:floor_scope])
        errors << '시설번호 편집은 TRUE 또는 FALSE여야 합니다.' unless boolean_like?(hash['editable_facility_code_suffix'])
        errors << '소방 POI는 TRUE 또는 FALSE여야 합니다.' unless boolean_like?(hash['fire_poi'])

        { row: row_number, category: category, errors: errors, warnings: warnings }
      rescue StandardError => e
        { row: index + 2, category: nil, errors: [e.message], warnings: [] }
      end

      def validate_duplicate_import_keys(entries)
        grouped = entries.select { |entry| entry[:category] }.group_by { |entry| category_key(entry[:category]) }
        grouped.each_value do |duplicates|
          next unless duplicates.length > 1

          rows = duplicates.map { |entry| entry[:row] }.join(', ')
          duplicates.each { |entry| entry[:errors] << "같은 항목이 여러 번 존재합니다. (행 #{rows})" }
        end
      end

      def validate_resulting_catalog(entries, current_by_key)
        resulting = current_by_key.dup
        entries.each do |entry|
          next unless entry[:category]

          resulting[category_key(entry[:category])] = entry[:category]
        end

        code_conflicts = resulting.values.group_by do |category|
          [category[:division], category[:major_code], category[:minor_code]]
        end.select { |_key, categories| categories.map { |category| category[:minor_category] }.uniq.length > 1 }

        major_name_conflicts = resulting.values.group_by do |category|
          [category[:division], category[:major_code]]
        end.select { |_key, categories| categories.map { |category| category[:major_category] }.uniq.length > 1 }

        entries.each do |entry|
          category = entry[:category]
          next unless category

          code_key = [category[:division], category[:major_code], category[:minor_code]]
          if code_conflicts.key?(code_key)
            names = code_conflicts[code_key].map { |item| item[:minor_category] }.uniq.join(', ')
            entry[:errors] << "같은 중분류 코드가 다른 이름에 사용됩니다. (#{names})"
          end

          major_key = [category[:division], category[:major_code]]
          if major_name_conflicts.key?(major_key)
            names = major_name_conflicts[major_key].map { |item| item[:major_category] }.uniq.join(', ')
            entry[:errors] << "같은 대분류 코드의 이름이 일치하지 않습니다. (#{names})"
          end
        end
      end

      def normalize_existing(raw)
        hash = symbolize_keys(raw)
        {
          division: utf8_string(hash[:division]).strip,
          major_category: utf8_string(hash[:major_category]).strip,
          major_code: utf8_string(hash[:major_code]).strip.upcase,
          minor_category: utf8_string(hash[:minor_category]).strip,
          minor_code: utf8_string(hash[:minor_code]).strip.upcase,
          floor_scope: FLOOR_SCOPES.include?(hash[:floor_scope].to_s) ? hash[:floor_scope].to_s : 'single',
          editable_facility_code_suffix: hash[:editable_facility_code_suffix] == true,
          fire_poi: hash[:fire_poi] == true,
          remarks: normalize_remarks(hash[:remarks])
        }
      end

      def categories_equal?(left, right)
        COMPARISON_KEYS.all? { |key| left[key] == right[key] }
      end

      def category_key(category)
        [category[:division], category[:major_code], category[:minor_category]].join("\u0000")
      end

      def normalize_remarks(value)
        list = if value.is_a?(String)
                 value.split(/\r?\n|\s*\|\s*/)
               else
                 Array(value)
               end
        list.map { |item| utf8_string(item).strip }.reject(&:empty?)
      end

      def normalize_messages(value)
        Array(value).flat_map { |message| message.to_s.split(/\r?\n/) }.map(&:strip).reject(&:empty?)
      end

      def truthy?(value)
        return value if value == true || value == false

        %w[true 1 yes y on 예].include?(value.to_s.strip.downcase)
      end

      def boolean_like?(value)
        return true if value == true || value == false || value.nil?

        %w[true false 1 0 yes no y n on off 예 아니오].include?(value.to_s.strip.downcase) || value.to_s.strip.empty?
      end

      def integer_or_default(value, default)
        number = value.to_i
        number.positive? ? number : default
      end

      def stringify_keys(hash)
        (hash || {}).each_with_object({}) { |(key, value), memo| memo[key.to_s] = value }
      end

      def symbolize_keys(hash)
        (hash || {}).each_with_object({}) { |(key, value), memo| memo[key.to_sym] = value }
      end

      def utf8_string(value)
        value.to_s.encode('UTF-8', invalid: :replace, undef: :replace)
      rescue Encoding::UndefinedConversionError, Encoding::InvalidByteSequenceError
        value.to_s
      end
    end
  end
end
