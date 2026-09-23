# encoding: UTF-8

require 'json'
require 'minitest/autorun'
require 'tmpdir'

require_relative '../tag_helper/domain/tag_catalog'
require_relative '../tag_helper/infrastructure/user_catalog_store'
require_relative '../tag_helper/repository/tag_catalog_repository'

class TagCatalogRepositoryTest < Minitest::Test
  def test_empty_user_store_produces_completely_empty_catalog
    Dir.mktmpdir('tag-applier-repository') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))
      repository = TagApplier::Repository::TagCatalogRepository.new(user_catalog_store: store)

      assert_empty repository.available_divisions
      assert_empty repository.base_categories
      assert_empty repository.load.categories
    end
  end

  def test_repository_loads_only_user_imported_categories
    Dir.mktmpdir('tag-applier-repository') do |directory|
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))
      store.replace_categories([category])
      repository = TagApplier::Repository::TagCatalogRepository.new(user_catalog_store: store)

      assert_equal ['새 기준'], repository.available_divisions
      assert_equal ['교체 항목'], repository.load.categories.map { |item| item[:minor_category] }
    end
  end

  private

  def category
    {
      division: '새 기준',
      major_category: '교체 대분류',
      major_code: 'RP',
      minor_category: '교체 항목',
      minor_code: 'FC_09',
      floor_scope: 'single'
    }
  end
end
