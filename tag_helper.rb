# encoding: UTF-8

require 'sketchup.rb'
require 'extensions.rb'

module TagApplier
  %i[
    EXTENSION
    EXTENSION_NAME
    EXTENSION_VERSION
    EXTENSION_CREATOR
    EXTENSION_COPYRIGHT
    EXTENSION_DESCRIPTION
  ].each { |const_name| remove_const(const_name) if const_defined?(const_name, false) }

  EXTENSION_NAME = 'Tag Helper'.freeze
  EXTENSION_VERSION = '1.0.13'.freeze
  EXTENSION_CREATOR = 'DKIM'.freeze
  EXTENSION_COPYRIGHT = 'Copyright 2026 DKIM. All rights reserved.'.freeze
  EXTENSION_DESCRIPTION = '객체코드표 기반 Tag 적용 및 Outliner 정리 도구'.freeze

  EXTENSION = SketchupExtension.new(
    EXTENSION_NAME,
    File.join(__dir__, 'tag_helper', 'core')
  )
  EXTENSION.description = EXTENSION_DESCRIPTION
  EXTENSION.version = EXTENSION_VERSION
  EXTENSION.creator = EXTENSION_CREATOR
  EXTENSION.copyright = EXTENSION_COPYRIGHT

  Sketchup.register_extension(EXTENSION, true)
end
