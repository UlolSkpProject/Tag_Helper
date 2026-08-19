# encoding: UTF-8

require 'minitest/autorun'

module Sketchup
  class Group; end unless const_defined?(:Group)
  class ComponentInstance; end unless const_defined?(:ComponentInstance)
end

require_relative '../tag_helper/app'
require_relative '../tag_helper/domain/floor_name_formatter'
require_relative '../tag_helper/infrastructure/sketchup_tag_gateway'

class OutlinerPreviewTest < Minitest::Test
  FakeSettingsStore = Struct.new(:settings)
  FakeEntry = Struct.new(:name, :color, :minor_category, :floor_code, :rm, keyword_init: true) do
    def rm_space?
      rm == true
    end
  end

  class FakeGateway
    def outliner_target_preview(_entry, _tag_name)
      { type: 'group', solid: false, container: true }
    end

    def tag_preview_color(_name, _fallback)
      '#7c3aed'
    end
  end

  class EmptyGroup < Sketchup::Group
    def name
      ''
    end

    def manifold?
      true
    end
  end

  def test_rm_preview_includes_every_selected_entity_below_tagged_category
    app = TagApplier::App.allocate
    app.instance_variable_set(:@tag_gateway, FakeGateway.new)
    app.instance_variable_set(:@settings_store, FakeSettingsStore.new({ root_group_name: '모델링', rm_root_group_name: 'RM' }))
    app.instance_variable_set(:@modeling_floor_name_formatter, ->(floor) { floor })
    app.instance_variable_set(:@rm_floor_name_formatter, ->(_floor) { '지하 6층 RM' })
    entry = FakeEntry.new(
      name: 'B06B06_ET_RM_02',
      color: '#7c3aed',
      minor_category: '철로',
      floor_code: 'B06',
      rm: true
    )
    selection = [
      { name: '그룹', type: 'group', solid: false },
      { name: '선로 구조물', type: 'group', solid: true }
    ]

    nodes = app.send(:outliner_nodes, entry, selection)

    assert_equal ['RM', '지하 6층 RM', '철로 RM', '그룹', '선로 구조물'], nodes.map { |node| node[:name] }
    assert_equal [0, 1, 2, 3, 3], nodes.map { |node| node[:depth] }
    assert_equal 'B06B06_ET_RM_02', nodes[2][:tag][:name]
    assert_nil nodes[3][:tag]
    assert nodes[4][:solid]
  end

  def test_empty_group_uses_visible_fallback_name
    preview = TagApplier::Infrastructure::SketchupTagGateway.new.send(:entity_preview, EmptyGroup.new)

    assert_equal '그룹', preview[:name]
    assert_equal 'group', preview[:type]
    assert preview[:solid]
  end

  def test_floor_suffix_is_added_only_when_enabled
    app = TagApplier::App.allocate
    app.instance_variable_set(
      :@settings_store,
      FakeSettingsStore.new({
        modeling_ground_floor_format: 'F0',
        modeling_basement_floor_format: 'B0',
        modeling_floor_suffix_enabled: false,
        modeling_floor_suffix: ' 모델링',
        rm_ground_floor_format: '지상0층',
        rm_basement_floor_format: '지하0층',
        rm_floor_suffix_enabled: true,
        rm_floor_suffix: ' RM'
      })
    )

    modeling = app.send(:floor_name_formatter, :modeling)
    rm = app.send(:floor_name_formatter, :rm)

    assert_equal 'F1', modeling.call('F01')
    assert_equal 'B6', modeling.call('B06')
    assert_equal '지상1층 RM', rm.call('F01')
    assert_equal '지하6층 RM', rm.call('B06')
  end
end
