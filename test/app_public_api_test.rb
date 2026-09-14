# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/app'

class AppPublicApiTest < Minitest::Test
  class FakeRecolorService
    def recolor_all
      { scanned: 4, matched: 3, updated: 2, unchanged: 1, failed: 0 }
    end
  end

  def test_recolor_all_tags_is_public_and_returns_the_operation_summary
    app = TagApplier::App.allocate
    app.instance_variable_set(:@recolor_service, FakeRecolorService.new)

    result = app.recolor_all_tags

    assert result[:ok]
    assert_equal 2, result[:result][:updated]
    assert_includes app.public_methods, :recolor_all_tags
  end
end
