# encoding: UTF-8

module TagApplier
  module Domain
    class FloorCatalog
      DEFAULT_FLOORS = %w[F01 B01 B02 B03 B04 B05 B06 B07 B08].freeze

      attr_reader :floors

      def initialize(floors = DEFAULT_FLOORS)
        @floors = normalize(floors)
      end

      def first
        floors.first
      end

      def valid?(floor)
        floors.include?(floor.to_s)
      end

      def sort_pair(a, b)
        a = a.to_s
        b = b.to_s
        return [first, first] unless valid?(a) && valid?(b)

        index(a) <= index(b) ? [a, b] : [b, a]
      end

      def index(floor)
        floors.index(floor.to_s) || floors.length
      end

      private

      def normalize(values)
        normalized = Array(values).map { |floor| floor.to_s.strip }.reject(&:empty?).uniq
        normalized.empty? ? DEFAULT_FLOORS.dup : normalized
      end
    end
  end
end
