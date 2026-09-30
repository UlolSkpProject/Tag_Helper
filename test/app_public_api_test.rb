# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/app'

module Sketchup
  class << self
    attr_accessor :active_model
  end
end

class AppPublicApiTest < Minitest::Test
  FakeModel = Struct.new(:path)

  class FakeRepository
    def available_divisions
      ['지하철', '공공시설건물']
    end
  end

  class FakeSettingsStore
    attr_reader :saved_divisions

    def initialize(division)
      @division = division
      @saved_divisions = []
    end

    def settings
      { division: @division }
    end

    def save_division(division)
      @division = division
      @saved_divisions << division
    end
  end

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

  def test_apply_dialog_default_division_follows_model_filename
    app = TagApplier::App.allocate
    settings = FakeSettingsStore.new('공공시설건물')
    app.instance_variable_set(:@repository, FakeRepository.new)
    app.instance_variable_set(:@settings_store, settings)

    Sketchup.active_model = FakeModel.new('C:\\models\\U_SB_260930_station.skp')
    app.send(:select_division_from_model_filename)
    assert_equal '지하철', settings.settings[:division]

    Sketchup.active_model = FakeModel.new('C:\\models\\U_SB_26093_station.skp')
    app.send(:select_division_from_model_filename)
    assert_equal '', settings.settings[:division]

    Sketchup.active_model = FakeModel.new('C:\\models\\P_AB_260930_library.skp')
    app.send(:select_division_from_model_filename)
    assert_equal '공공시설건물', settings.settings[:division]
  ensure
    Sketchup.active_model = nil
  end
end
