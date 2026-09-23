# encoding: UTF-8

require 'minitest/autorun'
require_relative '../tag_helper/infrastructure/sketchup_tag_gateway'

class SketchupTagGatewayFolderTest < Minitest::Test
  FakeFolder = Struct.new(:name)
  FakeTag = Struct.new(:name, :folder)

  class FakeLayers
    attr_reader :folders

    def initialize(tags, folders = [])
      @tags = tags
      @folders = folders
    end

    def to_a
      @tags
    end

    def add_folder(name)
      folder = FakeFolder.new(name)
      @folders << folder
      folder
    end
  end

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

  def test_organizes_matched_tags_and_reports_unchanged_and_ambiguous_tags
    expected = FakeFolder.new('지하철_구조')
    move = FakeTag.new('F01F01_IS_WL', nil)
    unchanged = FakeTag.new('F02F02_IS_WL', expected)
    ambiguous = FakeTag.new('F03F03_IP_FC_01', nil)
    unrelated = FakeTag.new('Untagged', nil)
    model = FakeModel.new(FakeLayers.new([move, unchanged, ambiguous, unrelated], [expected]))
    gateway = TagApplier::Infrastructure::SketchupTagGateway.new
    gateway.define_singleton_method(:model) { model }

    result = gateway.organize_tag_folders do |name, _current_folder|
      case name
      when 'F01F01_IS_WL', 'F02F02_IS_WL'
        { status: :matched, folder: '지하철_구조' }
      when 'F03F03_IP_FC_01'
        { status: :ambiguous }
      end
    end

    assert_equal expected, move.folder
    assert_equal expected, unchanged.folder
    assert_nil ambiguous.folder
    assert_equal(
      { scanned: 4, matched: 2, updated: 1, unchanged: 1, ambiguous: 1, failed: 0 },
      result
    )
    assert_equal [[:start, 'Organize TAG Folders', true], [:commit]], model.operations
  end
end
