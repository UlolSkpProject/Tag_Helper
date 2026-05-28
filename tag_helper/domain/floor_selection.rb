# encoding: UTF-8

module TagApplier
  module Domain
    class FloorSelection
      attr_reader :mode, :floor, :from_floor, :to_floor

      def self.single(floor, floor_catalog)
        selected = floor_catalog.valid?(floor) ? floor.to_s : floor_catalog.first
        new(mode: :single, floor: selected)
      end

      def self.range(from_floor, to_floor, floor_catalog)
        normalized_from = floor_catalog.valid?(from_floor) ? from_floor.to_s : floor_catalog.first
        normalized_to = floor_catalog.valid?(to_floor) ? to_floor.to_s : floor_catalog.first
        new(mode: :range, from_floor: normalized_from, to_floor: normalized_to)
      end

      def initialize(mode:, floor: nil, from_floor: nil, to_floor: nil)
        @mode = mode
        @floor = floor
        @from_floor = from_floor
        @to_floor = to_floor
      end

      def prefix
        mode == :range ? "#{from_floor}#{to_floor}" : "#{floor}#{floor}"
      end
    end
  end
end
