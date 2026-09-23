# frozen_string_literal: true
# encoding: UTF-8

require 'minitest/autorun'

class TagHelperDialogUiRegressionTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)
  MAIN_DIALOG = File.join(ROOT, 'tag_helper', 'ui', 'tag_helper_dialog.rb')
  SETTINGS_DIALOG = File.join(ROOT, 'tag_helper', 'ui', 'settings_dialog.rb')

  def test_main_dialog_has_every_dom_id_referenced_by_el_helper
    source = File.read(MAIN_DIALOG, encoding: 'UTF-8')
    ids = source.scan(/id="([^"]+)"/).flatten
    refs = source.scan(/el\("([^"]+)"\)/).flatten

    assert_empty refs.uniq - ids.uniq
  end

  def test_settings_dialog_has_every_dom_id_referenced_by_el_helper
    source = File.read(SETTINGS_DIALOG, encoding: 'UTF-8')
    ids = source.scan(/id="([^"]+)"/).flatten
    refs = source.scan(/el\("([^"]+)"\)/).flatten

    assert_empty refs.uniq - ids.uniq
  end

  def test_embedded_settings_bridge_uses_settings_ready_callback
    source = File.read(MAIN_DIALOG, encoding: 'UTF-8')

    assert_includes source, "add_action_callback('settingsReady')"
    refute_includes source, "add_action_callback('openSettings')"
  end

  def test_catalog_workbook_file_input_exists
    source = File.read(SETTINGS_DIALOG, encoding: 'UTF-8')

    assert_includes source, 'id="catalogWorkbookInput"'
  end

  def test_result_and_attribute_controls_exist
    source = File.read(MAIN_DIALOG, encoding: 'UTF-8')

    %w[
      attributeControls
      attributeEmpty
      candidateControl
      facilityCodePrefix
      facilityCodeSuffix
      facilityCodeWrap
      floor
      floorControl
      floorLabel
      fromFloor
      rangeFloorWrap
      remarks
      remarksWrap
      singleFloorWrap
      toFloor
    ].each do |id|
      assert_includes source, %(id="#{id}")
    end
  end
end
