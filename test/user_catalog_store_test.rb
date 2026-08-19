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

  def test_new_store_starts_with_no_divisions_or_categories
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      path = File.join(directory, 'catalog.json')
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: path)

      assert_empty store.divisions
      assert_empty store.categories
    end
  end

  def test_deleting_last_category_also_removes_its_division
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))
      item = category('삭제', 'FC_01')
      store.merge_categories([item])

      store.delete_category(item)

      assert_empty store.divisions
      assert_empty store.categories
    end
  end

  def test_same_codes_and_minor_name_can_coexist_under_different_major_names
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))

      store.merge_categories([
        category('공통 항목', 'FC_01', major_category: '중요시설', major_code: 'IP'),
        category('공통 항목', 'FC_01', major_category: '이동시설', major_code: 'IP')
      ])

      assert_equal 2, store.categories.length
    end
  end

  def test_default_path_uses_sketchup_seoul_space_directory
    Dir.mktmpdir('tag-applier-appdata') do |directory|
      previous_appdata = ENV['APPDATA']
      ENV['APPDATA'] = directory

      store = TagApplier::Infrastructure::UserCatalogStore.new

      assert_equal File.join(
        directory,
        'SketchUp',
        'SketchUp 2026',
        'SketchUp',
        'SeoulSpace',
        'TagHelper',
        'catalog.json'
      ), store.path
      assert_empty store.categories
    ensure
      ENV['APPDATA'] = previous_appdata
    end
  end

  private

  def category(minor_category, minor_code, division: '지하철', major_category: '방재시설', major_code: 'FF')
    {
      division: division,
      major_category: major_category,
      major_code: major_code,
      minor_category: minor_category,
      minor_code: minor_code,
      floor_scope: 'single',
      editable_facility_code_suffix: false,
      fire_poi: false,
      remarks: []
    }
  end
end
