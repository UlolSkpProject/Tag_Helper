# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/services/catalog_import_service'

class CatalogImportServiceTest < Minitest::Test
  def setup
    @service = TagApplier::Services::CatalogImportService.new
  end

  def test_marks_all_valid_rows_ready_for_full_replacement
    rows = [
      base_row.merge('minor_code' => 'FC_13'),
      base_row.merge('minor_category' => '엘리베이터', 'minor_code' => 'FC_04'),
      base_row.merge('minor_category' => '계단', 'minor_code' => 'FC_02')
    ]

    result = @service.preview(rows, source: 'template', filename: 'catalog.xlsx')

    assert_equal({ 'ready' => 3, 'error' => 0 }, result[:summary])
    assert result[:can_apply]
    assert_equal 3, result[:categories].length
  end

  def test_rejects_duplicate_identity_and_invalid_values
    invalid = base_row.merge('major_code' => 'mv!', 'floor_scope' => 'all', 'fire_poi' => 'TURE')
    result = @service.preview([invalid, invalid])

    assert_equal 2, result[:summary]['error']
    refute result[:can_apply]
    assert result[:rows].all? { |row| row[:errors].any? { |message| message.include?('여러 번') } }
    assert result[:rows].all? { |row| row[:errors].any? { |message| message.include?('층 방식') } }
    assert result[:rows].all? { |row| row[:errors].any? { |message| message.include?('소방 POI') } }
  end

  def test_allows_same_minor_code_for_different_minor_names
    row = base_row.merge('minor_category' => '다른 이름')
    result = @service.preview([row])

    assert_equal 'ready', result[:rows][0][:status]
    assert result[:can_apply]
  end

  def test_allows_same_major_code_for_different_major_names
    row = base_row.merge('major_category' => '중요시설')
    result = @service.preview([row])

    assert_equal 'ready', result[:rows][0][:status]
    assert result[:can_apply]
  end

  def test_allows_different_major_codes_under_the_same_major_name
    row = base_row.merge('major_code' => 'IP', 'minor_category' => '매표시설')
    result = @service.preview([row])

    assert_equal 'ready', result[:rows][0][:status]
    assert result[:can_apply]
  end

  def test_existing_matching_row_is_still_ready_for_full_replacement
    row = base_row.merge('minor_category' => '엘리베이터', 'minor_code' => 'FC_04')
    result = @service.preview([row])

    assert_equal 1, result[:summary]['ready']
    assert result[:can_apply]
  end

  def test_empty_workbook_can_be_applied_to_clear_catalog
    result = @service.preview([])

    assert_equal({ 'ready' => 0, 'error' => 0 }, result[:summary])
    assert_empty result[:categories]
    assert result[:can_apply]
  end

  def test_legacy_constructor_argument_is_accepted_but_ignored
    service = TagApplier::Services::CatalogImportService.new([base_row])

    result = service.preview([])

    assert result[:can_apply]
    assert_empty result[:categories]
  end

  private

  def base_row
    {
      'division' => '지하철',
      'major_category' => '이동시설',
      'major_code' => 'MV',
      'minor_category' => '에스컬레이터',
      'minor_code' => 'FC_03',
      'floor_scope' => 'span',
      'editable_facility_code_suffix' => false,
      'fire_poi' => false,
      'remarks' => ''
    }
  end
end
