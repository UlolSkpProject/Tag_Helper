# encoding: UTF-8

module TagApplier
  module Domain
    class TagQuery
      attr_reader :division, :major_code, :major_category, :minor_category, :floor_selection,
                  :facility_code_suffix

      def initialize(division:, major_category:, minor_category:, floor_selection:, major_code: nil, facility_code_suffix: nil)
        @division = division.to_s
        @major_code = major_code.to_s
        @major_category = major_category.to_s
        @minor_category = minor_category.to_s
        @floor_selection = floor_selection
        @facility_code_suffix = facility_code_suffix.to_s.strip
      end

      def floor_prefix
        floor_selection.prefix
      end
    end
  end
end
