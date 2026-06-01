# encoding: UTF-8

module TagApplier
  module Domain
    class FloorSelection
      ORDER_ASCENDING = 'ascending'.freeze
      ORDER_DESCENDING = 'descending'.freeze
      ORDER_NONE = 'none'.freeze

      attr_reader :mode, :floor, :from_floor, :to_floor, :order_policy

      def self.single(floor, floor_catalog)
        selected = floor_catalog.valid?(floor) ? floor.to_s : floor_catalog.first
        new(mode: :single, floor: selected)
      end

      def self.range(from_floor, to_floor, floor_catalog, order_policy: ORDER_ASCENDING)
        normalized_from = floor_catalog.valid?(from_floor) ? from_floor.to_s : floor_catalog.first
        normalized_to = floor_catalog.valid?(to_floor) ? to_floor.to_s : floor_catalog.first
        new(
          mode: :range,
          from_floor: normalized_from,
          to_floor: normalized_to,
          order_policy: order_policy
        )
      end

      def initialize(mode:, floor: nil, from_floor: nil, to_floor: nil, order_policy: ORDER_ASCENDING)
        @mode = mode
        @floor = floor
        @from_floor = from_floor
        @to_floor = to_floor
        @order_policy = order_policy.to_s
      end

      def prefix
        mode == :range ? ordered_range.join : "#{floor}#{floor}"
      end

      private

      def ordered_range
        floors = [from_floor, to_floor]
        return floors if order_policy == ORDER_NONE || from_floor == to_floor

        sorted = floors.sort_by { |value| floor_rank(value) }
        order_policy == ORDER_DESCENDING ? sorted.reverse : sorted
      end

      def floor_rank(value)
        match = value.to_s.match(/\A([FB])(\d{2})\z/)
        return 0 unless match

        number = match[2].to_i
        match[1] == 'B' ? -number : number
      end
    end
  end
end
