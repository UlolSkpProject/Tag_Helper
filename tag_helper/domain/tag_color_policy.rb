# encoding: UTF-8

require 'digest'

module TagApplier
  module Domain
    class TagColorPolicy
      BASE_SATURATION = 64
      SATURATION_STEP = 3
      MIN_SATURATION = 46
      MAX_SATURATION = 82
      LIGHTNESS = 52
      ACHROMATIC_COLOR = '#858585'.freeze
      ARCHITECTURAL_HUES = {
        'WL' => 346,
        'PL' => 45,
        'FL' => 173,
        'WD' => 105,
        'DR' => 281,
        'CL' => 225
      }.freeze

      def self.achromatic_minor_category?(name)
        name.to_s.gsub(/\s+/, '') == '기타공간'
      end

      def color_for(classification_code:, floor_codes:, achromatic: false)
        return ACHROMATIC_COLOR if achromatic

        hue = hue_for(classification_code)
        saturation = saturation_for(floor_codes)
        rgb = hsl_to_rgb(hue, saturation, LIGHTNESS)
        format('#%02X%02X%02X', *rgb)
      end

      private

      def saturation_for(floor_codes)
        ranks = Array(floor_codes).filter_map { |floor| floor_rank(floor) }
        return BASE_SATURATION if ranks.empty?

        representative_rank = (ranks.sum.to_f / ranks.length).round
        saturation = BASE_SATURATION + (representative_rank * SATURATION_STEP)
        [[saturation, MIN_SATURATION].max, MAX_SATURATION].min
      end

      def floor_rank(value)
        match = value.to_s.match(/\A([FB])(\d{2})\z/)
        return nil unless match

        number = match[2].to_i
        match[1] == 'B' ? -number : number
      end

      def hue_for(classification_code)
        code = classification_code.to_s
        minor_code = code.split('_').last
        architectural_hue = ARCHITECTURAL_HUES[minor_code]
        return architectural_hue if architectural_hue

        bytes = Digest::SHA256.digest(code.encode('UTF-8'))
        bytes.byteslice(12, 4).unpack1('L>') % 360
      end

      def hsl_to_rgb(hue, saturation, lightness)
        saturation = saturation.to_f / 100
        lightness = lightness.to_f / 100
        chroma = (1 - ((2 * lightness) - 1).abs) * saturation
        hue_section = hue.to_f / 60
        intermediate = chroma * (1 - ((hue_section % 2) - 1).abs)
        red, green, blue = case hue_section
                           when 0...1 then [chroma, intermediate, 0]
                           when 1...2 then [intermediate, chroma, 0]
                           when 2...3 then [0, chroma, intermediate]
                           when 3...4 then [0, intermediate, chroma]
                           when 4...5 then [intermediate, 0, chroma]
                           else [chroma, 0, intermediate]
                           end
        offset = lightness - (chroma / 2)
        [red, green, blue].map { |channel| ((channel + offset) * 255).round }
      end
    end
  end
end
