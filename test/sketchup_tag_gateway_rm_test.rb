# encoding: UTF-8

require 'minitest/autorun'

module Sketchup
  class Group; end unless const_defined?(:Group)
  class ComponentInstance; end unless const_defined?(:ComponentInstance)
end

require_relative '../tag_helper/infrastructure/sketchup_tag_gateway'

class SketchupTagGatewayRmTest < Minitest::Test
  Entry = Struct.new(:minor_category, :rm, :fire_poi, keyword_init: true) do
    def rm_space?
      rm == true
    end

    def fire_poi?
      fire_poi == true
    end

    def rm_outliner_name
      "#{minor_category.gsub('(공간)', '').strip} RM"
    end
  end

  class FakeGroup < Sketchup::Group
    attr_accessor :name, :layer
    attr_reader :entities

    def initialize(name:, layer: nil, entities: [])
      @name = name
      @layer = layer
      @entities = entities
      @attributes = {}
    end

    def get_attribute(dictionary, key, default = nil)
      @attributes.fetch([dictionary, key], default)
    end

    def set_attribute(dictionary, key, value)
      @attributes[[dictionary, key]] = value
    end
  end

  class RoutingGateway < TagApplier::Infrastructure::SketchupTagGateway
    attr_reader :modeling_call, :rm_call

    def selected_entities
      []
    end

    private

    def entity_world_transformation(_entity)
      :source_transform
    end

    def apply_outliner_rm(entity, tag_entry, tag, source_world_transform, force_container: false)
      @rm_call = [entity, tag_entry, tag, source_world_transform, force_container]
    end

    def apply_outliner_modeling(entity, tag_entry, tag, source_world_transform, force_container: false)
      @modeling_call = [entity, tag_entry, tag, source_world_transform, force_container]
    end
  end

  class DirectBucketGateway < TagApplier::Infrastructure::SketchupTagGateway
    attr_reader :applied_tag, :placed_entity

    private

    def find_outliner_container(*)
      nil
    end

    def find_direct_bucket_entities(*)
      []
    end

    def place_entity_under(entity, *)
      @placed_entity = entity
    end

    def apply_tag(entity, tag)
      @applied_tag = [entity, tag]
    end

    def mark_outliner_role(entity, role)
      entity.instance_variable_set(:@outliner_role, role)
    end

    def create_outliner_container(*)
      raise 'single solid must not create a container'
    end
  end

  def test_rm_route_forwards_the_multi_solid_container_decision
    gateway = RoutingGateway.new
    entry = Entry.new(minor_category: '계단(공간)', rm: true)

    gateway.apply_outliner(:solid, entry, :tag, force_container: true)

    assert_equal [:solid, entry, :tag, :source_transform, true], gateway.rm_call
  end

  def test_fire_poi_stays_on_the_existing_modeling_route
    gateway = RoutingGateway.new
    entry = Entry.new(minor_category: '소화전', rm: false, fire_poi: true)

    gateway.apply_outliner(:solid, entry, :tag, force_container: false)

    assert_equal [:solid, entry, :tag, :source_transform, false], gateway.modeling_call
    assert_nil gateway.rm_call
  end

  def test_single_rm_solid_receives_the_tag_without_a_container
    gateway = DirectBucketGateway.new
    solid = Object.new
    parent = FakeGroup.new(name: '지하 1층 RM')

    result = gateway.send(
      :place_entity_in_tag_bucket,
      solid,
      parent,
      '계단 RM',
      :tag,
      :parent_transform,
      :source_transform,
      force_container: false
    )

    assert_same solid, result
    assert_same solid, gateway.placed_entity
    assert_equal [solid, :tag], gateway.applied_tag
    assert_equal(
      TagApplier::Infrastructure::SketchupTagGateway::OUTLINER_DIRECT_SOLID_ROLE,
      solid.instance_variable_get(:@outliner_role)
    )
  end

  def test_same_rm_bucket_name_keeps_containers_separate_by_tag
    gateway = TagApplier::Infrastructure::SketchupTagGateway.new
    first_tag = Object.new
    second_tag = Object.new
    first = tagged_container('계단 RM', first_tag)
    second = tagged_container('계단 RM', second_tag)

    found = gateway.send(
      :find_outliner_container,
      [first, second],
      '계단 RM',
      second_tag
    )

    assert_same second, found
  end

  def test_legacy_rm_group_is_marked_as_a_container_for_migration
    gateway = TagApplier::Infrastructure::SketchupTagGateway.new
    tag = Object.new
    legacy = FakeGroup.new(name: '엘리베이터 RM', layer: tag, entities: [:solid])

    gateway.send(
      :mark_legacy_rm_container,
      [legacy],
      '엘리베이터 RM',
      tag
    )

    assert_equal(
      TagApplier::Infrastructure::SketchupTagGateway::OUTLINER_CONTAINER_ROLE,
      legacy.get_attribute(
        TagApplier::Infrastructure::SketchupTagGateway::OUTLINER_ATTRIBUTE_DICTIONARY,
        TagApplier::Infrastructure::SketchupTagGateway::OUTLINER_ROLE_KEY
      )
    )
  end


  def test_legacy_rm_bucket_names_drop_the_space_suffix
    gateway = TagApplier::Infrastructure::SketchupTagGateway.new
    legacy = FakeGroup.new(name: '계단(공간) RM')
    other = FakeGroup.new(name: '기계실 RM')

    gateway.send(
      :migrate_rm_bucket_names,
      [legacy, other],
      '계단(공간) RM',
      '계단 RM'
    )

    assert_equal '계단 RM', legacy.name
    assert_equal '기계실 RM', other.name
  end

  private

  def tagged_container(name, tag)
    group = FakeGroup.new(name: name, layer: tag)
    group.set_attribute(
      TagApplier::Infrastructure::SketchupTagGateway::OUTLINER_ATTRIBUTE_DICTIONARY,
      TagApplier::Infrastructure::SketchupTagGateway::OUTLINER_ROLE_KEY,
      TagApplier::Infrastructure::SketchupTagGateway::OUTLINER_CONTAINER_ROLE
    )
    group
  end
end
