# encoding: UTF-8

module TagApplier
  module Services
    class TagApplyService
      def initialize(tag_gateway)
        @tag_gateway = tag_gateway
      end

      def apply(tag_entry, organize_outliner: true)
        entities = @tag_gateway.selected_entities
        if entities.empty?
          @tag_gateway.messagebox('선택된 SketchUp 객체가 없습니다.')
          raise '선택된 SketchUp 객체가 없습니다.'
        end

        @tag_gateway.transaction('Apply TAG') do
          tag = @tag_gateway.find_or_create_tag(
            name: tag_entry.name,
            folder: tag_entry.folder,
            color: tag_entry.color,
            update_existing_color: false
          )
          force_container = entities.length > 1
          entities.each do |entity|
            if organize_outliner
              @tag_gateway.apply_outliner(
                entity,
                tag_entry,
                tag,
                force_container: force_container
              )
            else
              @tag_gateway.apply_tag(entity, tag)
            end
          end
        end
      end
    end
  end
end
