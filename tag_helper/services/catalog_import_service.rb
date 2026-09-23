# encoding: UTF-8

module TagApplier
  module Services
    class CatalogImportService
      FLOOR_SCOPES = %w[single span].freeze

      def initialize(_legacy_current_categories = nil)
      end

      def preview(rows, source: 'template', filename: '')
        entries = Array(rows).each_with_index.map do |row, index|
          build_entry(row, index)
        end
        validate_duplicate_import_keys(entries)

        categories = []
        result_rows = entries.map do |entry|
          category = entry[:category]
          status = if entry[:errors].any?
                     'error'
                   else
                     categories << category
                     'ready'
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

        summary = result_rows.group_by { |row| row[:status] }.transform_values(&:length)
        %w[ready error].each { |status| summary[status] ||= 0 }
        {
          source: source.to_s,
          filename: filename.to_s,
          summary: summary,
          rows: result_rows,
          categories: categories,
          can_apply: summary['error'].zero?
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

      def category_key(category)
        [category[:division], category[:major_category], category[:minor_category]].join("\u0000")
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

      def utf8_string(value)
        value.to_s.encode('UTF-8', invalid: :replace, undef: :replace)
      rescue Encoding::UndefinedConversionError, Encoding::InvalidByteSequenceError
        value.to_s
      end
    end
  end
end
