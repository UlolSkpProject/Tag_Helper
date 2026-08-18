# encoding: UTF-8

module TagApplier
  module Domain
    class FloorNameFormatter
      DEFAULT_GROUND_FORMAT = '지상 1층'.freeze
      DEFAULT_BASEMENT_FORMAT = '지하 1층'.freeze

      def initialize(ground_format:, basement_format:)
        @ground_format = normalize_format(ground_format, DEFAULT_GROUND_FORMAT)
        @basement_format = normalize_format(basement_format, DEFAULT_BASEMENT_FORMAT)
      end

      def call(floor)
        match = floor.to_s.match(/\A([FB])(\d{2})\z/)
        return floor.to_s unless match

        format = match[1] == 'B' ? @basement_format : @ground_format
        substitute_number(format, match[2].to_i)
      end

      private

      def normalize_format(value, fallback)
        format = value.to_s.strip
        format.match?(/\{n\}|\d+/) ? format : fallback
      end

      def substitute_number(format, number)
        return format.sub('{n}', number.to_s) if format.include?('{n}')

        format.sub(/\d+/) { |digits| number.to_s.rjust(digits.length, '0') }
      end
    end
  end
end
