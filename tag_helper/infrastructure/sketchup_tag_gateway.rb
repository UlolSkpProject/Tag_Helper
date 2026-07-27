# encoding: UTF-8

module TagApplier
  module Infrastructure
    class SketchupTagGateway
      OUTLINER_ATTRIBUTE_DICTIONARY = 'TagApplier'.freeze
      OUTLINER_ROLE_KEY = 'outliner_role'.freeze
      OUTLINER_CATEGORY_ROLE = 'category'.freeze

      attr_writer :root_group_name, :rm_root_group_name

      def selected_entities
        model.selection.to_a
      end

      def messagebox(message)
        defined?(::UI) ? ::UI.messagebox(message) : nil
      end

      def transaction(name)
        model.start_operation(name, true)
        yield
        model.commit_operation
      rescue StandardError
        model.abort_operation if defined?(Sketchup) && Sketchup.active_model
        raise
      end

      def find_or_create_tag(name:, folder:, color:, update_existing_color: false)
        tag = layers[name.to_s]
        created = tag.nil?
        tag ||= layers.add(name.to_s)
        assign_folder(tag, folder)
        apply_color(tag, color) if update_existing_color || created
        tag
      end

      def apply_tag(entity, tag)
        if entity.respond_to?(:layer=)
          entity.layer = tag
        elsif entity.respond_to?(:tag=)
          entity.tag = tag
        end
      end

      def apply_outliner(entity, tag_entry, tag)
        source_world_transform = entity_world_transformation(entity)
        if tag_entry.rm_space?
          apply_outliner_rm(entity, tag_entry, tag, source_world_transform)
        else
          apply_outliner_modeling(entity, tag_entry, tag, source_world_transform)
        end
      end

      def normalize_tag_names(order_policy:, valid_codes: nil, movement_codes: nil)
        result = { updated: 0, skipped: 0 }
        valid_codes = Array(valid_codes).map(&:to_s).reject(&:empty?)
        movement_codes = Array(movement_codes).map(&:to_s).reject(&:empty?)

        transaction('Normalize TAG Names') do
          layers.to_a.each do |tag|
            current_name = tag.respond_to?(:name) ? tag.name.to_s : ''
            next_name = normalized_tag_name(
              current_name,
              order_policy,
              valid_codes: valid_codes,
              movement_codes: movement_codes
            )
            next if next_name == current_name

            if layers[next_name]
              result[:skipped] += 1
              next
            end

            tag.name = next_name
            result[:updated] += 1
          rescue StandardError
            result[:skipped] += 1
          end
        end

        result
      end

      private

      def root_group_name
        value = @root_group_name.to_s.strip
        value.empty? ? '모델링' : value
      end

      def rm_root_group_name
        value = @rm_root_group_name.to_s.strip
        value.empty? ? 'RM' : value
      end

      def model
        Sketchup.active_model
      end

      def layers
        model.layers
      end

      def apply_outliner_modeling(entity, tag_entry, tag, source_world_transform)
        level2, level2_world_transform = ensure_modeling_level2_group(tag_entry)

        if tag_entry.fire_poi?
          place_fire_poi_under(
            entity,
            level2,
            tag_entry,
            tag,
            level2_world_transform,
            source_world_transform
          )
        else
          apply_tag(level2, tag)
          untag(entity)
          solid = place_entity_under(
            entity,
            level2.entities,
            tag_entry.outliner_level3_name,
            level2_world_transform,
            source_world_transform
          )
          untag(solid)
          solid
        end
      end

      def place_fire_poi_under(
        entity,
        fire_poi_group,
        tag_entry,
        tag,
        fire_poi_world_transform,
        source_world_transform
      )
        untag(fire_poi_group)
        category_group = find_or_create_outliner_category_group(
          fire_poi_group.entities,
          tag_entry.outliner_level3_name,
          tag
        )
        return category_group if category_group == entity

        untag(entity)
        category_world_transform = fire_poi_world_transform * category_group.transformation
        solid_name = entity_name(entity).strip
        solid_name = tag_entry.outliner_level3_name if solid_name.empty?
        solid = place_entity_under(
          entity,
          category_group.entities,
          solid_name,
          category_world_transform,
          source_world_transform
        )
        untag(solid)
        solid
      end

      def apply_outliner_rm(entity, tag_entry, tag, source_world_transform)
        root = find_or_create_group(model.entities, rm_root_group_name)
        untag(root)

        floor_label = tag_entry.outliner_floor_name
        floor_label = '미분류' if floor_label.empty?
        floor_group = find_or_create_group(
          root.entities,
          "#{floor_label} RM"
        )
        untag(floor_group)

        space_group = find_or_create_group(
          floor_group.entities,
          "#{tag_entry.minor_category} RM"
        )
        untag(space_group)
        apply_tag(space_group, tag)
        space_world_transform = instance_path_transformation([root, floor_group, space_group])

        solid = place_entity_under(
          entity,
          space_group.entities,
          entity_name(entity),
          space_world_transform,
          source_world_transform
        )
        untag(solid)
        solid
      end

      def ensure_modeling_level2_group(tag_entry)
        root = find_or_create_group(model.entities, root_group_name)
        untag(root)

        floor = find_or_create_group(root.entities, tag_entry.outliner_floor_name)
        untag(floor)

        level2 = find_or_create_group(floor.entities, tag_entry.outliner_level2_name)
        level2_world_transform = instance_path_transformation([root, floor, level2])
        [level2, level2_world_transform]
      end

      def find_or_create_group(entities, name)
        group_name = name.to_s.strip
        existing = entities.grep(Sketchup::Group).find { |group| group.name.to_s == group_name }
        return existing if existing

        group = entities.add_group
        group.name = group_name
        group
      end

      def find_or_create_outliner_category_group(entities, name, tag)
        group_name = name.to_s.strip
        existing = entities.grep(Sketchup::Group).find do |group|
          group.name.to_s == group_name &&
            group.get_attribute(OUTLINER_ATTRIBUTE_DICTIONARY, OUTLINER_ROLE_KEY) == OUTLINER_CATEGORY_ROLE &&
            entity_tag(group) == tag
        end
        return existing if existing

        group = entities.add_group
        group.name = group_name
        apply_tag(group, tag)
        group.set_attribute(
          OUTLINER_ATTRIBUTE_DICTIONARY,
          OUTLINER_ROLE_KEY,
          OUTLINER_CATEGORY_ROLE
        )
        group
      end

      def entity_tag(entity)
        return entity.layer if entity.respond_to?(:layer)
        return entity.tag if entity.respond_to?(:tag)

        nil
      end

      def place_entity_under(
        entity,
        target_entities,
        name,
        target_world_transform,
        source_world_transform
      )
        return rename_entity(entity, name) if entity_parent_entities(entity) == target_entities

        target_local_transform = target_world_transform.inverse * source_world_transform
        copied = copy_instance_to(entity, target_entities, target_local_transform)
        erase_entity(entity)
        rename_entity(copied, name)
      end

      def copy_instance_to(entity, target_entities, transformation)
        if entity.respond_to?(:definition) && entity.respond_to?(:transformation)
          target_entities.add_instance(entity.definition, transformation)
        elsif entity.is_a?(Sketchup::Group)
          copy_group_geometry_to(entity, target_entities, transformation)
        else
          group = target_entities.add_group
          group.transformation = transformation if group.respond_to?(:transformation=)
          group.entities.add_instance(entity.definition, entity.transformation) if entity.respond_to?(:definition)
          group
        end
      end

      def copy_group_geometry_to(group, target_entities, transformation)
        copy = target_entities.add_group
        copy.transformation = transformation
        group.entities.to_a.each do |child|
          next unless child.respond_to?(:definition) && child.respond_to?(:transformation)

          copy.entities.add_instance(child.definition, child.transformation)
        end
        copy
      end

      def rename_entity(entity, name)
        entity.name = name.to_s if entity.respond_to?(:name=)
        entity
      end

      def erase_entity(entity)
        entity.erase! if entity.respond_to?(:erase!) && (!entity.respond_to?(:valid?) || entity.valid?)
      rescue StandardError
        nil
      end

      def entity_parent_entities(entity)
        parent = entity.respond_to?(:parent) ? entity.parent : nil
        return parent if parent.respond_to?(:add_group)

        parent.respond_to?(:entities) ? parent.entities : nil
      end

      def entity_world_transformation(entity)
        instance_path_transformation(entity_instance_path(entity))
      end

      def entity_instance_path(entity)
        active_path = model.respond_to?(:active_path) && model.active_path
        if entity_parent_entities(entity) == model.active_entities
          return Array(active_path && active_path.to_a) + [entity]
        end

        paths = instance_paths_for_entity(entity)
        return paths.first if paths.length == 1

        raise "선택 객체의 월드 경로를 하나로 확정할 수 없습니다: #{entity_name(entity)}"
      end

      def instance_paths_for_entity(entity)
        parent = entity.respond_to?(:parent) ? entity.parent : nil
        return [[entity]] if parent == model
        return [] unless parent.respond_to?(:instances)

        parent.instances.each_with_object([]) do |parent_instance, paths|
          instance_paths_for_entity(parent_instance).each do |parent_path|
            paths << (parent_path + [entity])
          end
        end
      end

      def instance_path_transformation(path)
        Sketchup::InstancePath.new(path).transformation
      end

      def untag(entity)
        untagged = layers[0] rescue nil
        apply_tag(entity, untagged) if untagged
      rescue StandardError
        nil
      end

      def entity_name(entity)
        entity.respond_to?(:name) ? entity.name.to_s : ''
      end

      def assign_folder(tag, folder_name)
        folder_name = folder_name.to_s.strip
        return if folder_name.empty?

        folder = find_or_create_folder(folder_name)
        return unless folder && tag.respond_to?(:folder=)

        tag.folder = folder
      rescue StandardError
        nil
      end

      def find_or_create_folder(folder_name)
        return nil unless layers.respond_to?(:folders)

        folders = layers.folders
        existing = folders.find { |folder| folder.respond_to?(:name) && folder.name == folder_name }
        return existing if existing

        if layers.respond_to?(:add_folder)
          layers.add_folder(folder_name)
        elsif folders.respond_to?(:add)
          folders.add(folder_name)
        end
      rescue StandardError
        nil
      end

      def apply_color(tag, color)
        rgb = parse_color(color)
        return unless rgb && tag.respond_to?(:color=)

        tag.color = Sketchup::Color.new(*rgb)
      rescue StandardError
        nil
      end

      def parse_color(color)
        value = color.to_s.strip
        match = value.match(/\A#?([0-9a-fA-F]{6})\z/)
        return nil unless match

        hex = match[1]
        [hex[0, 2], hex[2, 2], hex[4, 2]].map { |part| part.to_i(16) }
      end

      def normalized_tag_name(name, order_policy, valid_codes: [], movement_codes: [])
        match = name.to_s.match(/\A([FB]\d{2})([FB]\d{2})_?([A-Z]{2})_?(.+)\z/)
        return name unless match

        next_code = "#{match[3]}_#{match[4]}"
        return name unless valid_codes.empty? || valid_codes.include?(next_code)

        from_floor = match[1]
        to_floor = match[2]
        movement_code = movement_codes.include?(next_code)
        floors = if !movement_code || from_floor == to_floor || order_policy.to_s == Domain::FloorSelection::ORDER_NONE
                   [from_floor, to_floor]
                 else
                   ordered = [from_floor, to_floor].sort_by { |floor| floor_rank(floor) }
                   order_policy.to_s == Domain::FloorSelection::ORDER_DESCENDING ? ordered.reverse : ordered
                 end
        "#{floors.join}_#{next_code}"
      end

      def floor_rank(value)
        match = value.to_s.match(/\A([FB])(\d{2})\z/)
        return 0 unless match

        number = match[2].to_i
        match[1] == 'B' ? -number : number
      end
    end
  end
end
