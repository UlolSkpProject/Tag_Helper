# encoding: UTF-8

require 'json'
require 'minitest/autorun'
require 'tmpdir'
require_relative '../tag_helper/domain/tag_catalog'
require_relative '../tag_helper/infrastructure/user_catalog_store'

class UserCatalogStoreTest < Minitest::Test
  def test_replace_discards_all_existing_rows
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))
      store.save_category(category('기존', 'FC_01'))
      store.save_category(category('유지', 'FC_02'))

      result = store.replace_categories([
        category('기존', 'FC_11'),
        category('추가', 'FC_03', division: '사용자 구분')
      ])

      assert_equal 2, result['categories'].length
      assert_equal 'FC_11', result['categories'].find { |item| item['minor_category'] == '기존' }['minor_code']
      refute result['categories'].any? { |item| item['minor_category'] == '유지' }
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
      store.replace_categories([item])

      store.delete_category(item)

      assert_empty store.divisions
      assert_empty store.categories
    end
  end

  def test_same_codes_and_minor_name_can_coexist_under_different_major_names
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))

      store.replace_categories([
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

  def test_replace_with_empty_list_clears_catalog_and_divisions
    Dir.mktmpdir('tag-applier-catalog') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))
      store.save_category(category('기존', 'FC_01'))

      result = store.replace_categories([])

      assert_empty result['categories']
      assert_empty result['divisions']
      assert_empty store.categories
      assert_empty store.divisions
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
