# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/domain/tag_entry'
require_relative '../tag_helper/domain/tag_catalog'
require_relative '../tag_helper/services/tag_folder_organizer_service'

class TagFolderOrganizerServiceTest < Minitest::Test
  class FakeGateway
    attr_reader :resolutions

    def initialize(tags)
      @tags = tags
    end

    def organize_tag_folders
      @resolutions = @tags.to_h do |tag|
        [tag[:name], yield(tag[:name], tag[:folder].to_s)]
      end
      { scanned: @tags.length, matched: 0, updated: 0, unchanged: 0, ambiguous: 0, failed: 0 }
    end
  end

  def test_resolves_exact_and_editable_codes_for_the_current_division
    gateway = FakeGateway.new([
      { name: 'F01F01_IS_WL', folder: nil },
      { name: 'B01F03_IP_RM_17', folder: nil },
      { name: 'F01F01_XX_UNKNOWN', folder: nil },
      { name: 'Unrelated Tag', folder: nil }
    ])
    catalog = catalog_with([
      category('지하철', '구조', 'IS', '벽', 'WL'),
      category('지하철', '중요시설', 'IP', '기계실', 'RM_01', editable: true)
    ])

    TagApplier::Services::TagFolderOrganizerService.new(gateway, catalog, '지하철').organize_all

    assert_equal({ status: :matched, folder: '지하철_구조' }, gateway.resolutions['F01F01_IS_WL'])
    assert_equal({ status: :matched, folder: '지하철_중요시설' }, gateway.resolutions['B01F03_IP_RM_17'])
    assert_nil gateway.resolutions['F01F01_XX_UNKNOWN']
    assert_nil gateway.resolutions['Unrelated Tag']
  end

  def test_preserves_a_valid_existing_folder_and_skips_an_ambiguous_missing_folder
    gateway = FakeGateway.new([
      { name: 'F01F01_IP_FC_01', folder: '지하철_이동시설' },
      { name: 'F02F02_IP_FC_01', folder: nil }
    ])
    catalog = catalog_with([
      category('지하철', '중요시설', 'IP', '매표시설', 'FC_01'),
      category('지하철', '이동시설', 'IP', '매표시설', 'FC_01')
    ])

    TagApplier::Services::TagFolderOrganizerService.new(gateway, catalog, '지하철').organize_all

    assert_equal({ status: :matched, folder: '지하철_이동시설' }, gateway.resolutions['F01F01_IP_FC_01'])
    assert_equal({ status: :ambiguous }, gateway.resolutions['F02F02_IP_FC_01'])
  end

  def test_global_category_uses_current_division_and_selection_override
    gateway = FakeGateway.new([{ name: 'F01F01_RM_DR', folder: nil }])
    catalog = catalog_with([
      category('공통', '공간', 'RM', '문(공간)', 'DR')
    ])

    TagApplier::Services::TagFolderOrganizerService.new(gateway, catalog, '지하철').organize_all

    assert_equal({ status: :matched, folder: '지하철_구조' }, gateway.resolutions['F01F01_RM_DR'])
  end

  private

  def catalog_with(categories)
    TagApplier::Domain::TagCatalog.new(categories: categories)
  end

  def category(division, major_category, major_code, minor_category, minor_code, editable: false)
    {
      division: division,
      major_category: major_category,
      major_code: major_code,
      minor_category: minor_category,
      minor_code: minor_code,
      editable_facility_code_suffix: editable
    }
  end
end
