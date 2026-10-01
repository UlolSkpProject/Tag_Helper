# encoding: UTF-8

require 'sketchup.rb'
require 'extensions.rb'

module TagApplier
  set_constant = lambda do |name, value|
    remove_const(name) if const_defined?(name, false)
    const_set(name, value)
  end

  set_constant.call(:EXTENSION_NAME, 'Tag Helper'.freeze)
  set_constant.call(:EXTENSION_VERSION, '1.0.13'.freeze)
  set_constant.call(:EXTENSION_CREATOR, 'DKIM'.freeze)
  set_constant.call(:EXTENSION_COPYRIGHT, 'Copyright 2026 DKIM. All rights reserved.'.freeze)
  set_constant.call(:EXTENSION_DESCRIPTION, '객체코드표 기반 Tag 적용 및 Outliner 정리 도구'.freeze)
  set_constant.call(
    :EXTENSION,
    SketchupExtension.new(
      EXTENSION_NAME,
      File.join(__dir__, 'tag_helper', 'core')
    )
  )
  EXTENSION.description = EXTENSION_DESCRIPTION
  EXTENSION.version = EXTENSION_VERSION
  EXTENSION.creator = EXTENSION_CREATOR
  EXTENSION.copyright = EXTENSION_COPYRIGHT

  Sketchup.register_extension(EXTENSION, true)
end
