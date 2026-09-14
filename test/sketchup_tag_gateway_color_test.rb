# encoding: UTF-8

require 'minitest/autorun'

module Sketchup
  class Color
    attr_reader :red, :green, :blue

    def initialize(red, green, blue)
      @red = red
      @green = green
      @blue = blue
    end
  end
end

require_relative '../tag_helper/infrastructure/sketchup_tag_gateway'

class SketchupTagGatewayColorTest < Minitest::Test
  FakeTag = Struct.new(:name, :color)

  class FakeModel
    attr_reader :layers, :operations

    def initialize(layers)
      @layers = layers
      @operations = []
    end

    def start_operation(name, transparent)
      operations << [:start, name, transparent]
    end

    def commit_operation
      operations << [:commit]
    end

    def abort_operation
      operations << [:abort]
    end
  end

  def test_recolor_tags_updates_only_names_resolved_by_the_caller
    matching = FakeTag.new('F01F01_IS_WL', Sketchup::Color.new(1, 2, 3))
    unchanged = FakeTag.new('F02F02_IS_WL', Sketchup::Color.new(17, 34, 51))
    unrelated = FakeTag.new('Untagged', Sketchup::Color.new(4, 5, 6))
    model = FakeModel.new([matching, unchanged, unrelated])
    gateway = TagApplier::Infrastructure::SketchupTagGateway.new
    gateway.define_singleton_method(:model) { model }

    result = gateway.recolor_tags do |name|
      case name
      when 'F01F01_IS_WL' then '#AABBCC'
      when 'F02F02_IS_WL' then '#112233'
      end
    end

    assert_equal({ scanned: 3, matched: 2, updated: 1, unchanged: 1, failed: 0 }, result)
    assert_equal [170, 187, 204], [matching.color.red, matching.color.green, matching.color.blue]
    assert_equal [4, 5, 6], [unrelated.color.red, unrelated.color.green, unrelated.color.blue]
    assert_equal [[:start, 'Recolor TAGs', true], [:commit]], model.operations
  end
end
