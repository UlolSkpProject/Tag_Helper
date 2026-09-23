# encoding: UTF-8

require_relative '../domain/tag_color_policy'

module TagApplier
  module Services
    class TagRecolorService
      TAG_NAME_PATTERN = /\A([FB]\d{2})([FB]\d{2})_([A-Z0-9]+(?:_[A-Z0-9]+)*)\z/.freeze

      def initialize(tag_gateway, catalog, color_policy: Domain::TagColorPolicy.new)
        @tag_gateway = tag_gateway
        @color_policy = color_policy
        @exact_rules, @variable_rules = build_rules(catalog.categories)
      end

      def recolor_all
        @tag_gateway.recolor_tags do |tag_name|
          color_for_tag(tag_name)
        end
      end

      private

      def color_for_tag(tag_name)
        match = tag_name.to_s.match(TAG_NAME_PATTERN)
        return nil unless match

        rule = classification_rule_for(match[3])
        return nil unless rule

        @color_policy.color_for(
          classification_code: rule[:key],
          floor_codes: [match[1], match[2]],
          achromatic: rule[:achromatic]
        )
      end

      def classification_rule_for(actual_code)
        exact = @exact_rules[actual_code]
        return exact if exact

        rule = @variable_rules.find { |candidate| candidate[:pattern].match?(actual_code) }
        rule
      end

      def build_rules(categories)
        exact = {}
        variable = []

        Array(categories).each do |category|
          major_code = category[:major_code].to_s.strip.upcase
          minor_code = category[:minor_code].to_s.strip.upcase
          next if major_code.empty? || minor_code.empty?

          code = "#{major_code}_#{minor_code}"
          achromatic = Domain::TagColorPolicy.achromatic_minor_category?(category[:minor_category])
          suffix_match = if category[:editable_facility_code_suffix] == true
                           code.match(/\A(.+?)(\d+)\z/)
                         end
          if suffix_match
            family = suffix_match[1]
            exact[code] ||= { key: family, achromatic: achromatic }
            variable << {
              pattern: /\A#{Regexp.escape(family)}\d{2}\z/,
              key: family,
              achromatic: achromatic
            }
          else
            exact[code] ||= { key: code, achromatic: achromatic }
          end
        end

        [exact, variable.uniq { |rule| [rule[:pattern].source, rule[:key]] }]
      end
    end
  end
end
