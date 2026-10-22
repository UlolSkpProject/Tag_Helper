# encoding: UTF-8

module TagApplier
  module Domain
    class FloorNameFormatter
      DEFAULT_GROUND_FORMAT = '지상 1층'.freeze
      DEFAULT_BASEMENT_FORMAT = '지하 1층'.freeze

      def initialize(ground_format:, basement_format:, floor_names: nil, scope: :modeling,
                     lobby_enabled: false, roof_enabled: false, ground_count: 1)
        @ground_format = normalize_format(ground_format, DEFAULT_GROUND_FORMAT)
        @basement_format = normalize_format(basement_format, DEFAULT_BASEMENT_FORMAT)
        @floor_names = floor_names
        @scope = scope.to_sym
        @lobby_enabled = lobby_enabled == true
        @roof_enabled = roof_enabled == true
        @ground_count = ground_count.to_i
      end

      def call(floor)
        match = floor.to_s.match(/\A([FB])(\d{2})\z/)
        return floor.to_s unless match

        number = match[2].to_i
        return format_for(:basement, number) if match[1] == 'B'

        return selected_name(:lobby) if @lobby_enabled && number == 1
        roof_index = @ground_count + (@lobby_enabled ? 1 : 0) + 1
        return selected_name(:roof) if @roof_enabled && number == roof_index

        physical_number = number - (@lobby_enabled ? 1 : 0)
        format_for(:ground, physical_number)
      end

      private

      def selected_name(kind)
        value = @floor_names && (@floor_names["#{@scope}_#{kind}".to_sym] || @floor_names["#{@scope}_#{kind}"])
        value = value[:selected] || value['selected'] if value.respond_to?(:each_pair)
        name = value.to_s.strip
        return name unless name.empty?

        defaults = { modeling: { lobby: 'LB', roof: 'RF' }, rm: { lobby: 'LB RM', roof: 'RF RM' } }
        defaults.fetch(@scope, defaults[:modeling]).fetch(kind)
      end

      def format_for(kind, number)
        format = @floor_names && (@floor_names["#{@scope}_#{kind}".to_sym] || @floor_names["#{@scope}_#{kind}"])
        format = format[:selected] || format['selected'] if format.respond_to?(:each_pair)
        format = kind == :ground ? @ground_format : @basement_format if format.to_s.empty?
        substitute_number(format, number)
      end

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
