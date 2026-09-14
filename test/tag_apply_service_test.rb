# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/services/tag_apply_service'

class TagApplyServiceTest < Minitest::Test
  Entry = Struct.new(:name, :folder, :color)

  class FakeGateway
    attr_reader :create_options

    def selected_entities
      [:entity]
    end

    def transaction(_name)
      yield
    end

    def find_or_create_tag(**options)
      @create_options = options
      :tag
    end

    def apply_tag(_entity, _tag); end
  end

  def test_apply_refreshes_an_existing_tag_to_the_policy_color
    gateway = FakeGateway.new
    entry = Entry.new('F01F01_IS_WL', '구조', '#AABBCC')

    TagApplier::Services::TagApplyService.new(gateway).apply(entry, organize_outliner: false)

    assert_equal true, gateway.create_options[:update_existing_color]
    assert_equal '#AABBCC', gateway.create_options[:color]
  end
end
