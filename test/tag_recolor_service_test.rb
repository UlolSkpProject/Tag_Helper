# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/services/tag_recolor_service'

class TagRecolorServiceTest < Minitest::Test
  FakeCatalog = Struct.new(:categories)

  class FakeGateway
    attr_reader :resolved_colors

    def initialize(names)
      @names = names
    end

    def recolor_tags
      @resolved_colors = @names.to_h { |name| [name, yield(name)] }
      matched = @resolved_colors.values.count { |color| !color.nil? }
      { scanned: @names.length, matched: matched, updated: matched, unchanged: 0, failed: 0 }
    end
  end

  def setup
    @gateway = FakeGateway.new([
      'F01F01_IS_WL',
      'F02F02_IS_WL',
      'B01B01_IP_RM_01',
      'B01B01_IP_RM_17',
      'F01F01_IP_RM_23',
      'F01F01_XX_UNKNOWN',
      'Unrelated Tag'
    ])
    catalog = FakeCatalog.new([
      category('IS', 'WL'),
      category('IP', 'RM_01', editable: true),
      category('IP', 'RM_23', minor_category: '기타공간')
    ])
    @service = TagApplier::Services::TagRecolorService.new(@gateway, catalog)
  end

  def test_recolors_only_strict_catalog_backed_tag_names
    result = @service.recolor_all

    assert_equal 5, result[:matched]
    assert_match(/\A#[0-9A-F]{6}\z/, @gateway.resolved_colors['F01F01_IS_WL'])
    assert_nil @gateway.resolved_colors['F01F01_XX_UNKNOWN']
    assert_nil @gateway.resolved_colors['Unrelated Tag']
  end

  def test_same_classification_on_different_floors_uses_related_but_distinct_colors
    @service.recolor_all

    refute_equal(
      @gateway.resolved_colors['F01F01_IS_WL'],
      @gateway.resolved_colors['F02F02_IS_WL']
    )
  end

  def test_editable_facility_suffix_is_recognized_as_its_catalog_family
    @service.recolor_all

    assert_match(/\A#[0-9A-F]{6}\z/, @gateway.resolved_colors['B01B01_IP_RM_17'])
    assert_equal(
      @gateway.resolved_colors['B01B01_IP_RM_01'],
      @gateway.resolved_colors['B01B01_IP_RM_17']
    )
  end

  def test_other_space_is_recolored_to_gray
    @service.recolor_all

    assert_equal '#858585', @gateway.resolved_colors['F01F01_IP_RM_23']
  end

  private

  def category(major_code, minor_code, editable: false, minor_category: '')
    {
      major_code: major_code,
      minor_code: minor_code,
      minor_category: minor_category,
      editable_facility_code_suffix: editable
    }
  end
end
