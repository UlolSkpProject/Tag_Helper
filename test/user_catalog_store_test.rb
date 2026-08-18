# encoding: UTF-8

require 'json'
require 'minitest/autorun'
require 'tmpdir'
require_relative '../tag_helper/domain/tag_catalog'
require_relative '../tag_helper/infrastructure/user_catalog_store'

class UserCatalogStoreTest < Minitest::Test
  def test_merge_preserves_existing_rows_and_replaces_matching_identity
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))
      store.save_category(category('기존', 'FC_01'))
      store.save_category(category('유지', 'FC_02'))

      result = store.merge_categories([
        category('기존', 'FC_11'),
        category('추가', 'FC_03', division: '사용자 구분')
      ])

      assert_equal 3, result['categories'].length
      assert_equal 'FC_11', result['categories'].find { |item| item['minor_category'] == '기존' }['minor_code']
      assert result['categories'].any? { |item| item['minor_category'] == '유지' }
      assert_includes result['divisions'], '사용자 구분'
    end
  end

  def test_replace_uses_only_workbook_rows_and_backs_up_previous_data
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      path = File.join(directory, 'catalog.json')
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: path)
      store.save_category(category('기존', 'FC_01'))

      result = store.replace_categories([category('교체', 'FC_09', division: '새 기준')])

      assert store.replace_base?
      assert_equal ['새 기준'], result['divisions']
      assert_equal ['교체'], result['categories'].map { |item| item['minor_category'] }
      backups = Dir.children(directory).select { |name| name.start_with?('catalog.json.backup-') }
      assert_equal 1, backups.length
    end
  end

  private

  def category(minor_category, minor_code, division: '지하철')
    {
      division: division,
      major_category: '방재시설',
      major_code: 'FF',
      minor_category: minor_category,
      minor_code: minor_code,
      floor_scope: 'single',
      editable_facility_code_suffix: false,
      fire_poi: false,
      remarks: []
    }
  end
end
