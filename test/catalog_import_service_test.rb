# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/services/catalog_import_service'

class CatalogImportServiceTest < Minitest::Test
  def setup
    @current = [
      {
        division: '지하철',
        major_category: '이동시설',
        major_code: 'MV',
        minor_category: '에스컬레이터',
        minor_code: 'FC_03',
        floor_scope: 'span',
        editable_facility_code_suffix: false,
        fire_poi: false,
        remarks: []
      },
      {
        division: '지하철',
        major_category: '이동시설',
        major_code: 'MV',
        minor_category: '엘리베이터',
        minor_code: 'FC_04',
        floor_scope: 'span',
        editable_facility_code_suffix: false,
        fire_poi: false,
        remarks: []
      }
    ]
    @service = TagApplier::Services::CatalogImportService.new(@current)
  end

  def test_classifies_add_update_and_unchanged_rows
    rows = [
      base_row.merge('minor_code' => 'FC_13'),
      base_row.merge('minor_category' => '엘리베이터', 'minor_code' => 'FC_04'),
      base_row.merge('minor_category' => '계단', 'minor_code' => 'FC_02')
    ]

    result = @service.preview(rows, source: 'template', filename: 'catalog.xlsx')

    assert_equal({ 'add' => 1, 'update' => 1, 'unchanged' => 1, 'error' => 0 }, result[:summary])
    assert result[:can_apply]
    assert_equal 2, result[:changes].length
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

    assert_equal 'add', result[:rows][0][:status]
    assert result[:can_apply]
  end

  def test_allows_same_major_code_for_different_major_names
    row = base_row.merge('major_category' => '중요시설')
    result = @service.preview([row])

    assert_equal 'add', result[:rows][0][:status]
    assert result[:can_apply]
  end

  def test_allows_different_major_codes_under_the_same_major_name
    row = base_row.merge('major_code' => 'IP', 'minor_category' => '매표시설')
    result = @service.preview([row])

    assert_equal 'add', result[:rows][0][:status]
    assert result[:can_apply]
  end

  def test_unchanged_workbook_cannot_be_applied
    row = base_row.merge('minor_category' => '엘리베이터', 'minor_code' => 'FC_04')
    result = @service.preview([row])

    assert_equal 1, result[:summary]['unchanged']
    refute result[:can_apply]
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
