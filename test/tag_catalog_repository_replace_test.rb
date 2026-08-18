# encoding: UTF-8

require 'json'
require 'minitest/autorun'
require 'tmpdir'

module TagApplier
  ROOT_PATH = File.expand_path('..', __dir__) unless const_defined?(:ROOT_PATH)
end

require_relative '../tag_helper/domain/tag_catalog'
require_relative '../tag_helper/infrastructure/user_catalog_store'
require_relative '../tag_helper/repository/tag_catalog_repository'

class TagCatalogRepositoryReplaceTest < Minitest::Test
  def test_replace_mode_excludes_bundled_catalogs_at_runtime
    Dir.mktmpdir('tag-applier-repository') do |directory|
      write_catalog(File.join(directory, 'subway.json'), bundled_category)
      write_catalog(File.join(directory, 'public_building.json'), bundled_category.merge('division' => '공공시설건물'))
      write_catalog(File.join(directory, 'shared.json'), bundled_category.merge('division' => '구조'))
      store = TagApplier::Infrastructure::UserCatalogStore.new(path: File.join(directory, 'catalog.json'))
      store.replace_categories([replacement_category])
      repository = TagApplier::Repository::TagCatalogRepository.new(data_dir: directory, user_catalog_store: store)

      catalog = repository.load(rule_file: 'subway.json')

      assert_equal ['새 기준'], repository.available_divisions
      assert_equal ['교체 항목'], catalog.categories.map { |category| category[:minor_category] }
    end
  end

  private

  def write_catalog(path, category)
    File.write(path, JSON.generate('categories' => [category]), mode: 'w:UTF-8')
  end

  def bundled_category
    {
      'division' => '지하철',
      'major_category' => '기본 대분류',
      'major_code' => 'BS',
      'minor_category' => '기본 항목',
      'minor_code' => 'FC_01',
      'floor_scope' => 'single'
    }
  end

  def replacement_category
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
