# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/domain/tag_color_policy'

class TagColorPolicyTest < Minitest::Test
  def setup
    @policy = TagApplier::Domain::TagColorPolicy.new
  end

  def test_same_classification_and_floor_always_has_same_color
    first = color('IS_WL', %w[F01 F01])
    second = color('IS_WL', %w[F01 F01])

    assert_equal first, second
    assert_match(/\A#[0-9A-F]{6}\z/, first)
  end

  def test_floor_changes_only_saturation_source
    first_floor = color('IS_WL', %w[F01 F01])
    second_floor = color('IS_WL', %w[F02 F02])

    refute_equal first_floor, second_floor
    assert_equal 67, @policy.send(:saturation_for, %w[F01 F01])
    assert_equal 70, @policy.send(:saturation_for, %w[F02 F02])
    assert_equal TagApplier::Domain::TagColorPolicy::LIGHTNESS, 52
  end

  def test_different_classifications_choose_their_own_base_color
    refute_equal color('IS_WL', %w[F01 F01]), color('IS_DR', %w[F01 F01])
  end

  def test_common_architectural_categories_are_visually_separated
    hues = %w[IS_WL IS_PL IS_FL IS_WD IS_DR IS_CL].map { |code| @policy.send(:hue_for, code) }
    distances = hues.combination(2).map do |first, second|
      difference = (first - second).abs
      [difference, 360 - difference].min
    end

    assert_operator distances.min, :>=, 50
  end

  def test_preferred_architectural_palette_is_stable
    assert_equal '#D73359', color('IS_WL', %w[F01 F01])
    assert_equal '#5CD733', color('IS_WD', %w[F01 F01])
    assert_equal '#A333D7', color('IS_DR', %w[F01 F01])
    assert_equal '#33D7C3', color('IS_FL', %w[F01 F01])
  end

  def test_same_minor_code_keeps_its_hue_across_major_codes
    assert_equal @policy.send(:hue_for, 'IS_DR'), @policy.send(:hue_for, 'RM_DR')
    assert_equal @policy.send(:hue_for, 'IS_WD'), @policy.send(:hue_for, 'RM_WD')
  end

  def test_other_space_is_fixed_to_achromatic_gray_on_every_floor
    ground = @policy.color_for(
      classification_code: 'IP_RM_23',
      floor_codes: %w[F01 F01],
      achromatic: true
    )
    basement = @policy.color_for(
      classification_code: 'IP_RM_23',
      floor_codes: %w[B06 B06],
      achromatic: true
    )

    assert_equal '#858585', ground
    assert_equal ground, basement
    assert TagApplier::Domain::TagColorPolicy.achromatic_minor_category?('기타공간')
    assert TagApplier::Domain::TagColorPolicy.achromatic_minor_category?('기타 공간')
    refute TagApplier::Domain::TagColorPolicy.achromatic_minor_category?('기타공간(진입불가 구역)')
  end

  private

  def color(classification_code, floor_codes)
    @policy.color_for(classification_code: classification_code, floor_codes: floor_codes)
  end
end
