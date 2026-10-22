# frozen_string_literal: true
# encoding: UTF-8

require 'minitest/autorun'
require 'json'
require_relative '../tag_helper/domain/floor_catalog'
require_relative '../tag_helper/domain/floor_selection'
require_relative '../tag_helper/domain/floor_name_formatter'
require_relative '../tag_helper/infrastructure/settings_store'

class FloorSettingsTest < Minitest::Test
  class MemoryStore < TagApplier::Infrastructure::SettingsStore
    def initialize
      @data = {}
    end

    def put(key, value)
      @data[key] = value
    end

    private

    def read(key, default)
      @data.fetch(key, default)
    end

    def write(key, value)
      @data[key] = value
    end
  end

  def test_lobby_shifts_ground_and_roof_tag_codes
    store = MemoryStore.new
    store.save_settings(ground_count: 3, basement_count: 2, lobby_enabled: true, roof_enabled: true, floor: 'F01')

    assert_equal %w[B02 B01 F01 F02 F03 F04 F05], store.floors
    assert_equal 'F01', store.settings[:floor]
    catalog = TagApplier::Domain::FloorCatalog.new(store.floors)
    selection = TagApplier::Domain::FloorSelection.range('F05', 'F01', catalog)
    assert_equal 'F01F05', selection.prefix
    assert_equal 'F02F02', TagApplier::Domain::FloorSelection.single('F02', catalog).prefix
  end

  def test_roof_uses_top_ground_plus_one_without_lobby
    store = MemoryStore.new
    store.save_settings(ground_count: 3, basement_count: 0, lobby_enabled: false, roof_enabled: true)

    assert_equal %w[F01 F02 F03 F04], store.floors
  end

  def test_special_floors_work_when_no_regular_ground_floors_exist
    store = MemoryStore.new
    store.save_settings(ground_count: 0, basement_count: 0, lobby_enabled: true, roof_enabled: true)

    assert_equal %w[F01 F02], store.floors
  end

  def test_outliner_name_mapping_uses_physical_floor_index
    store = MemoryStore.new
    custom = {
      modeling_ground: { values: ['1F', 'F01'], selected: '1F' },
      modeling_basement: { values: ['B1'], selected: 'B1' },
      rm_ground: { values: ['1F RM'], selected: '1F RM' },
      rm_basement: { values: ['B1 RM'], selected: 'B1 RM' },
      modeling_lobby: { values: ['LB', '로비층'], selected: '로비층' },
      modeling_roof: { values: ['RF', '옥상'], selected: '옥상' },
      rm_lobby: { values: ['LB RM', '로비층 RM'], selected: 'LB RM' },
      rm_roof: { values: ['RF RM', '옥상 RM'], selected: 'RF RM' }
    }
    store.save_settings(ground_count: 3, basement_count: 1, lobby_enabled: true, roof_enabled: true, floor_names: custom)
    store.instance_variable_set(:@settings_snapshot, nil)
    values = store.settings
    modeling = formatter(values, :modeling)
    rm = formatter(values, :rm)

    assert_equal %w[B01 F01 F02 F03 F04 F05], values[:floors]
    assert_equal '로비층', modeling.call('F01')
    assert_equal '1F', modeling.call('F02')
    assert_equal '3F', modeling.call('F04')
    assert_equal '옥상', modeling.call('F05')
    assert_equal 'B1', modeling.call('B01')
    assert_equal 'LB RM', rm.call('F01')
    assert_equal '1F RM', rm.call('F02')
    assert_equal 'RF RM', rm.call('F05')
    assert_equal '옥상', JSON.parse(store.send(:read, 'floor_names', '')).dig('modeling_roof', 'selected')
  end

  def test_saved_special_names_survive_store_recreation
    store = MemoryStore.new
    store.save_settings(ground_count: 2, basement_count: 1, lobby_enabled: true, roof_enabled: true)
    store.instance_variable_set(:@settings_snapshot, nil)
    settings = store.settings
    assert_equal 'LB', settings[:floor_names][:modeling_lobby][:values].first
    assert_equal 'RF', settings[:floor_names][:modeling_roof][:values].first
    assert_equal 'LB RM', settings[:floor_names][:rm_lobby][:values].first
    assert_equal 'RF RM', settings[:floor_names][:rm_roof][:values].first
  end

  def test_floor_codes_must_fit_two_digits
    store = MemoryStore.new
    assert_raises(RuntimeError) do
      store.save_settings(ground_count: 99, basement_count: 0, lobby_enabled: true, roof_enabled: true)
    end
  end

  def test_legacy_format_and_suffix_are_preserved
    store = MemoryStore.new
    store.put('modeling_ground_floor_format', 'F0')
    store.put('rm_ground_floor_format', '지상0층')
    store.put('rm_floor_suffix_enabled', true)
    store.put('rm_floor_suffix', ' RM')

    settings = store.settings
    assert_equal 'F1', settings[:floor_names][:modeling_ground][:selected]
    assert_equal '지상1층 RM', settings[:floor_names][:rm_ground][:selected]
  end

  private

  def formatter(settings, scope)
    TagApplier::Domain::FloorNameFormatter.new(
      ground_format: '1F',
      basement_format: 'B1',
      floor_names: settings[:floor_names],
      scope: scope,
      lobby_enabled: settings[:lobby_enabled],
      roof_enabled: settings[:roof_enabled],
      ground_count: settings[:ground_count]
    )
  end
end
