# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/domain/tag_entry'
require_relative '../tag_helper/domain/tag_catalog'

class TagCatalogMajorCategoryTest < Minitest::Test
  Query = Struct.new(
    :division,
    :major_code,
    :major_category,
    :minor_category,
    :floor_prefix,
    :facility_code_suffix,
    keyword_init: true
  )

  def setup
    @catalog = TagApplier::Domain::TagCatalog.new(
      categories: [
        category('지하철', '중요시설', 'IP', '기계실', 'RM_07'),
        category('지하철', '이동시설', 'IP', '엘리베이터(공간)', 'RM_01'),
        category('공통', '공간', 'RM', '문(공간)', 'DR'),
        category('공통', '공간', 'RM', '창문(공간)', 'WD'),
        category('공통', '중요시설', 'IP', '계단(공간)', 'RM_05')
      ]
    )
  end

  def test_rm_minor_codes_keep_their_source_major_categories
    options = @catalog.major_categories('지하철')

    assert_includes options, { code: 'IP', name: '중요시설', label: '중요시설', value: '중요시설' }
    assert_includes options, { code: 'IP', name: '이동시설', label: '이동시설', value: '이동시설' }
    assert_includes options, { code: 'IS', name: '구조', label: '구조', value: '구조' }
    assert_equal ['기계실'], @catalog.minor_categories('지하철', '중요시설')
    assert_equal ['엘리베이터(공간)', '계단(공간)'], @catalog.minor_categories('지하철', '이동시설')
    assert_equal ['문(공간)', '창문(공간)'], @catalog.minor_categories('지하철', '구조')
  end

  def test_generated_entry_uses_original_major_code_and_folder
    result = @catalog.find(
      Query.new(
        division: '지하철',
        major_code: 'IP',
        major_category: '중요시설',
        minor_category: '기계실',
        floor_prefix: 'B06B06',
        facility_code_suffix: ''
      )
    )

    assert_equal 1, result.length
    assert_equal 'B06B06_IP_RM_07', result.first.name
    assert_equal 'IP', result.first.major_code
    assert_equal '중요시설', result.first.major_category
    assert_equal '지하철_중요시설', result.first.folder
  end

  def test_stair_space_is_selected_under_movement_but_keeps_ip_tag_code
    result = @catalog.find(
      Query.new(
        division: '지하철',
        major_code: 'MV',
        major_category: '이동시설',
        minor_category: '계단(공간)',
        floor_prefix: 'B06B06',
        facility_code_suffix: ''
      )
    )

    assert_equal 1, result.length
    assert_equal 'B06B06_IP_RM_05', result.first.name
    assert_equal 'IP', result.first.major_code
    assert_equal '중요시설', result.first.major_category
    assert_equal '지하철_이동시설', result.first.folder
    assert_equal '계단 RM', result.first.rm_outliner_name
  end

  def test_door_space_is_selected_under_structure_but_keeps_rm_tag_code
    result = @catalog.find(
      Query.new(
        division: '지하철',
        major_code: 'IS',
        major_category: '구조',
        minor_category: '문(공간)',
        floor_prefix: 'B06B06',
        facility_code_suffix: ''
      )
    )

    assert_equal 1, result.length
    assert_equal 'B06B06_RM_DR', result.first.name
    assert_equal 'RM', result.first.major_code
    assert_equal '공간', result.first.major_category
    assert_equal '지하철_구조', result.first.folder
  end

  def test_same_codes_and_minor_name_are_resolved_by_category_names
    catalog = TagApplier::Domain::TagCatalog.new(
      categories: [
        category('지하철', '중요시설', 'IP', '매표시설', 'FC_01'),
        category('지하철', '이동시설', 'IP', '매표시설', 'FC_01')
      ]
    )

    important = catalog.find(
      Query.new(
        division: '지하철',
        major_category: '중요시설',
        minor_category: '매표시설',
        floor_prefix: 'F01',
        facility_code_suffix: ''
      )
    )
    movement = catalog.find(
      Query.new(
        division: '지하철',
        major_category: '이동시설',
        minor_category: '매표시설',
        floor_prefix: 'F01',
        facility_code_suffix: ''
      )
    )

    assert_equal ['지하철_중요시설'], important.map(&:folder)
    assert_equal ['지하철_이동시설'], movement.map(&:folder)
    assert_equal ['F01_IP_FC_01'], important.map(&:name)
    assert_equal ['F01_IP_FC_01'], movement.map(&:name)
  end

  private

  def category(division, major_category, major_code, minor_category, minor_code)
    {
      division: division,
      major_category: major_category,
      major_code: major_code,
      minor_category: minor_category,
      minor_code: minor_code,
      floor_scope: 'single',
      remarks: []
    }
  end
end
