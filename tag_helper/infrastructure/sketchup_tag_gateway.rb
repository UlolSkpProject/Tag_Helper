# encoding: UTF-8

module TagApplier
  module Infrastructure
    class SketchupTagGateway
      OUTLINER_ATTRIBUTE_DICTIONARY = 'TagApplier'.freeze
      OUTLINER_ROLE_KEY = 'outliner_role'.freeze
      OUTLINER_CONTAINER_ROLE = 'container'.freeze
      OUTLINER_DIRECT_SOLID_ROLE = 'direct_solid'.freeze
      OUTLINER_CATEGORY_ROLE = 'category'.freeze

      attr_writer :root_group_name, :rm_root_group_name,
                  :modeling_floor_name_formatter, :rm_floor_name_formatter

      def selected_entities
        model.selection.to_a
      end

      def selected_entity_previews
        selected_entities.map { |entity| entity_preview(entity) }
      end

      def outliner_target_preview(tag_entry, tag_name)
        entities = selected_entities
        return { type: 'group', solid: false, container: true } if entities.length != 1

        entity = entities.first
        return { type: 'group', solid: false, container: true } unless direct_outliner_target?(entity, tag_entry, tag_name)

        entity_preview(entity).merge(container: false)
      rescue StandardError
        { type: 'group', solid: false, container: true }
      end

      def tag_preview_color(name, fallback_color = '')
        tag = layers[name.to_s]
        color = tag.color if tag && tag.respond_to?(:color)
        return "rgb(#{color.red},#{color.green},#{color.blue})" if color

        rgb = parse_color(fallback_color)
        rgb ? "rgb(#{rgb.join(',')})" : ''
      rescue StandardError
        ''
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

      def apply_outliner(entity, tag_entry, tag, force_container: false)
        source_world_transform = entity_world_transformation(entity)
        if tag_entry.rm_space?
          apply_outliner_rm(
            entity,
            tag_entry,
            tag,
            source_world_transform,
            force_container: force_container
          )
        else
          apply_outliner_modeling(
            entity,
            tag_entry,
            tag,
            source_world_transform,
            force_container: force_container
          )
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

      def recolor_tags
        result = { scanned: 0, matched: 0, updated: 0, unchanged: 0, failed: 0 }

        transaction('Recolor TAGs') do
          layers.to_a.each do |tag|
            result[:scanned] += 1
            name = tag.respond_to?(:name) ? tag.name.to_s : ''
            target_color = yield(name)
            next if target_color.to_s.empty?

            result[:matched] += 1
            if tag_color_hex(tag) == normalized_color_hex(target_color)
              result[:unchanged] += 1
              next
            end

            apply_color(tag, target_color)
            if tag_color_hex(tag) == normalized_color_hex(target_color)
              result[:updated] += 1
            else
              result[:failed] += 1
            end
          rescue StandardError
            result[:failed] += 1
          end
        end

        result
      end

      def organize_tag_folders
        result = { scanned: 0, matched: 0, updated: 0, unchanged: 0, ambiguous: 0, failed: 0 }

        transaction('Organize TAG Folders') do
          layers.to_a.each do |tag|
            result[:scanned] += 1
            name = tag.respond_to?(:name) ? tag.name.to_s : ''
            current_folder = tag_folder_name(tag)
            resolution = yield(name, current_folder)
            next unless resolution

            if resolution[:status] == :ambiguous
              result[:ambiguous] += 1
              next
            end

            target_folder = resolution[:folder].to_s.strip
            next if target_folder.empty?

            result[:matched] += 1
            if current_folder == target_folder
              result[:unchanged] += 1
              next
            end

            assign_folder(tag, target_folder)
            if tag_folder_name(tag) == target_folder
              result[:updated] += 1
            else
              result[:failed] += 1
            end
          rescue StandardError
            result[:failed] += 1
          end
        end

        result
      end

      private

      def entity_preview(entity)
        type = entity.is_a?(Sketchup::Group) ? 'group' : 'component'
        name = entity_name(entity).strip
        if name.empty? && type == 'component' && entity.respond_to?(:definition)
          name = entity.definition.name.to_s.strip
        end
        name = type == 'group' ? '그룹' : '컴포넌트' if name.empty?
        {
          name: name,
          type: type,
          solid: entity.respond_to?(:manifold?) ? entity.manifold? : false
        }
      rescue StandardError
        { name: '그룹', type: 'group', solid: false }
      end

      def direct_outliner_target?(entity, tag_entry, tag_name)
        parent_group = if tag_entry.rm_space?
                         find_rm_parent_group(tag_entry)
                       else
                         find_modeling_parent_group(tag_entry)
                       end
        return true unless parent_group

        tag = layers[tag_name.to_s]
        return true unless tag

        bucket_name = tag_entry.rm_space? ? rm_bucket_name(tag_entry) : tag_entry.outliner_level3_name
        container = find_outliner_container(parent_group.entities, bucket_name, tag)
        if container
          return false if container == entity

          return container_contains_only?(container, entity)
        end

        direct_entities = find_direct_bucket_entities(
          parent_group.entities,
          bucket_name,
          tag,
          entity
        )
        direct_entities.none? { |candidate| candidate != entity }
      end

      def find_modeling_parent_group(tag_entry)
        root = find_named_group(model.entities, root_group_name)
        return nil unless root

        floor = find_named_group(root.entities, modeling_floor_name(tag_entry))
        return nil unless floor
        return floor unless tag_entry.fire_poi?

        find_named_group(floor.entities, tag_entry.outliner_level2_name)
      end

      def find_rm_parent_group(tag_entry)
        root = find_named_group(model.entities, rm_root_group_name)
        return nil unless root

        floor_label = rm_floor_name(tag_entry)
        floor_label = '미분류' if floor_label.empty?
        find_named_group(root.entities, floor_label)
      end

      def find_named_group(entities, name)
        group_name = name.to_s.strip
        entities.grep(Sketchup::Group).find { |group| group.name.to_s == group_name }
      end

      def root_group_name
        value = @root_group_name.to_s.strip
        value.empty? ? '모델링' : value
      end

      def rm_root_group_name
        value = @rm_root_group_name.to_s.strip
        value.empty? ? 'RM' : value
      end

      def modeling_floor_name(tag_entry)
        return tag_entry.outliner_floor_name unless @modeling_floor_name_formatter

        @modeling_floor_name_formatter.call(tag_entry.floor_code)
      end

      def rm_floor_name(tag_entry)
        unless @rm_floor_name_formatter
          floor_name = tag_entry.outliner_floor_name.to_s.strip
          return floor_name.empty? ? '' : "#{floor_name} RM"
        end

        @rm_floor_name_formatter.call(tag_entry.floor_code)
      end

      def model
        Sketchup.active_model
      end

      def layers
        model.layers
      end

      def apply_outliner_modeling(
        entity,
        tag_entry,
        tag,
        source_world_transform,
        force_container: false
      )
        parent_group, parent_world_transform = ensure_modeling_parent_group(tag_entry)
        place_entity_in_tag_bucket(
          entity,
          parent_group,
          tag_entry.outliner_level3_name,
          tag,
          parent_world_transform,
          source_world_transform,
          force_container: force_container
        )
      end

      def place_entity_in_tag_bucket(
        entity,
        parent_group,
        bucket_name,
        tag,
        parent_world_transform,
        source_world_transform,
        force_container: false
      )
        container = find_outliner_container(parent_group.entities, bucket_name, tag)
        if container
          if !force_container && container_contains_only?(container, entity)
            return collapse_single_entity_container(
              entity,
              container,
              parent_group,
              bucket_name,
              tag,
              parent_world_transform,
              source_world_transform
            )
          end

          if container == entity
            apply_tag(container, tag)
            return container
          end

          return place_solid_in_container(
            entity,
            container,
            source_world_transform,
            parent_world_transform,
            bucket_name
          )
        end

        direct_entities = find_direct_bucket_entities(
          parent_group.entities,
          bucket_name,
          tag,
          entity
        )
        other_direct_entity = direct_entities.find { |candidate| candidate != entity }
        needs_container = force_container || !other_direct_entity.nil?

        unless needs_container
          solid = place_entity_under(
            entity,
            parent_group.entities,
            bucket_name,
            parent_world_transform,
            source_world_transform
          )
          apply_tag(solid, tag)
          mark_outliner_role(solid, OUTLINER_DIRECT_SOLID_ROLE)
          return solid
        end

        container = create_outliner_container(parent_group.entities, bucket_name, tag)
        container_world_transform = parent_world_transform * container.transformation
        entity_was_direct = direct_entities.include?(entity)

        direct_entities.each do |direct_entity|
          direct_world_transform = if direct_entity == entity
                                     source_world_transform
                                   else
                                     entity_world_transformation(direct_entity)
                                   end
          place_solid_in_container(
            direct_entity,
            container,
            direct_world_transform,
            parent_world_transform,
            bucket_name,
            container_world_transform: container_world_transform
          )
        end

        return container if entity_was_direct

        place_solid_in_container(
          entity,
          container,
          source_world_transform,
          parent_world_transform,
          bucket_name,
          container_world_transform: container_world_transform
        )
      end

      def container_contains_only?(container, entity)
        children = container.entities.to_a
        children.length == 1 && children.first == entity
      end

      def collapse_single_entity_container(
        entity,
        container,
        parent_group,
        bucket_name,
        tag,
        parent_world_transform,
        source_world_transform
      )
        solid = place_entity_under(
          entity,
          parent_group.entities,
          bucket_name,
          parent_world_transform,
          source_world_transform
        )
        apply_tag(solid, tag)
        mark_outliner_role(solid, OUTLINER_DIRECT_SOLID_ROLE)
        erase_entity(container)
        solid
      end

      def apply_outliner_rm(
        entity,
        tag_entry,
        tag,
        source_world_transform,
        force_container: false
      )
        root = find_or_create_group(model.entities, rm_root_group_name)
        untag(root)

        floor_label = rm_floor_name(tag_entry)
        floor_label = '미분류' if floor_label.empty?
        floor_group = find_or_create_group(
          root.entities,
          floor_label
        )
        untag(floor_group)

        bucket_name = rm_bucket_name(tag_entry)
        migrate_rm_bucket_names(
          floor_group.entities,
          "#{tag_entry.minor_category} RM",
          bucket_name
        )
        mark_legacy_rm_container(floor_group.entities, bucket_name, tag)
        floor_world_transform = instance_path_transformation([root, floor_group])
        place_entity_in_tag_bucket(
          entity,
          floor_group,
          bucket_name,
          tag,
          floor_world_transform,
          source_world_transform,
          force_container: force_container
        )
      end

      def rm_bucket_name(tag_entry)
        tag_entry.rm_outliner_name
      end

      def migrate_rm_bucket_names(entities, old_name, new_name)
        old_name = old_name.to_s.strip
        new_name = new_name.to_s.strip
        return if old_name == new_name

        outliner_instances(entities).each do |entity|
          rename_entity(entity, new_name) if entity_name(entity) == old_name
        end
      end

      def mark_legacy_rm_container(entities, bucket_name, tag)
        candidate = entities.grep(Sketchup::Group).find do |group|
          entity_name(group) == bucket_name.to_s.strip &&
            entity_tag(group) == tag &&
            outliner_role(group).empty?
        end
        return unless candidate

        if candidate.entities.to_a.empty?
          erase_entity(candidate)
        else
          mark_outliner_role(candidate, OUTLINER_CONTAINER_ROLE)
        end
      end

      def ensure_modeling_parent_group(tag_entry)
        root = find_or_create_group(model.entities, root_group_name)
        untag(root)

        floor = find_or_create_group(root.entities, modeling_floor_name(tag_entry))
        untag(floor)
        return [floor, instance_path_transformation([root, floor])] unless tag_entry.fire_poi?

        fire_poi_group = find_or_create_group(floor.entities, tag_entry.outliner_level2_name)
        untag(fire_poi_group)
        [
          fire_poi_group,
          instance_path_transformation([root, floor, fire_poi_group])
        ]
      end

      def find_or_create_group(entities, name)
        group_name = name.to_s.strip
        existing = entities.grep(Sketchup::Group).find { |group| group.name.to_s == group_name }
        return existing if existing

        group = entities.add_group
        group.name = group_name
        group
      end

      def create_outliner_container(entities, name, tag)
        group = entities.add_group
        group.name = name.to_s.strip
        apply_tag(group, tag)
        mark_outliner_role(group, OUTLINER_CONTAINER_ROLE)
        group
      end

      def find_outliner_container(entities, name, tag)
        outliner_instances(entities).find do |candidate|
          next false unless entity_name(candidate) == name.to_s.strip
          next false unless entity_tag(candidate) == tag

          role = outliner_role(candidate)
          role == OUTLINER_CONTAINER_ROLE ||
            role == OUTLINER_CATEGORY_ROLE ||
            (role.empty? && legacy_outliner_container?(candidate))
        end
      end

      def find_direct_bucket_entities(entities, name, tag, incoming_entity)
        bucket_name = name.to_s.strip
        outliner_instances(entities).select do |candidate|
          next false unless entity_name(candidate) == bucket_name
          next false if outliner_container?(candidate)

          tagged_direct = entity_tag(candidate) == tag &&
                          [OUTLINER_DIRECT_SOLID_ROLE, ''].include?(outliner_role(candidate))
          incoming_direct = candidate == incoming_entity
          tagged_direct || incoming_direct
        end
      end

      def outliner_instances(entities)
        entities.select do |entity|
          entity.is_a?(Sketchup::Group) ||
            entity.is_a?(Sketchup::ComponentInstance)
        end
      end

      def outliner_container?(entity)
        role = outliner_role(entity)
        role == OUTLINER_CONTAINER_ROLE ||
          role == OUTLINER_CATEGORY_ROLE ||
          (role.empty? && legacy_outliner_container?(entity))
      end

      def legacy_outliner_container?(entity)
        return false unless entity.is_a?(Sketchup::Group)

        entity.entities.any? do |child|
          outliner_instance?(child) && entity_name(child) == entity_name(entity)
        end
      end

      def outliner_instance?(entity)
        entity.is_a?(Sketchup::Group) ||
          entity.is_a?(Sketchup::ComponentInstance)
      end

      def outliner_role(entity)
        return '' unless entity.respond_to?(:get_attribute)

        entity.get_attribute(
          OUTLINER_ATTRIBUTE_DICTIONARY,
          OUTLINER_ROLE_KEY,
          ''
        ).to_s
      end

      def mark_outliner_role(entity, role)
        return entity unless entity.respond_to?(:set_attribute)

        entity.set_attribute(OUTLINER_ATTRIBUTE_DICTIONARY, OUTLINER_ROLE_KEY, role)
        entity
      end

      def clear_outliner_role(entity)
        return entity unless entity.respond_to?(:delete_attribute)

        entity.delete_attribute(OUTLINER_ATTRIBUTE_DICTIONARY, OUTLINER_ROLE_KEY)
        entity
      end

      def place_solid_in_container(
        entity,
        container,
        source_world_transform,
        parent_world_transform,
        bucket_name,
        container_world_transform: nil
      )
        container_world_transform ||= parent_world_transform * container.transformation
        solid_name = entity_name(entity).strip
        solid_name = bucket_name.to_s if solid_name.empty?
        solid = place_entity_under(
          entity,
          container.entities,
          solid_name,
          container_world_transform,
          source_world_transform
        )
        untag(solid)
        clear_outliner_role(solid)
        solid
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
        copied = if entity.respond_to?(:definition) && entity.respond_to?(:transformation)
                   # Reusing the same definition preserves face materials, textures,
                   # projected texture state, and per-face UV coordinates exactly.
                   target_entities.add_instance(entity.definition, transformation)
                 elsif entity.is_a?(Sketchup::Group)
                   copy_group_geometry_to(entity, target_entities, transformation)
                 else
                   group = target_entities.add_group
                   group.transformation = transformation if group.respond_to?(:transformation=)
                   group.entities.add_instance(entity.definition, entity.transformation) if entity.respond_to?(:definition)
                   group
                 end

        copy_rendering_properties(entity, copied)
        copied
      end

      def copy_rendering_properties(source, target)
        copy_effective_material(source, target)
        copy_property(source, target, :back_material, :back_material=)
        copy_property(source, target, :hidden?, :hidden=)
        copy_property(source, target, :casts_shadows?, :casts_shadows=)
        copy_property(source, target, :receives_shadows?, :receives_shadows=)
        target
      end

      def copy_effective_material(source, target)
        return unless source.respond_to?(:material) && target.respond_to?(:material=)

        material = source.material || inherited_material(source)
        target.material = material if material
      end

      def inherited_material(entity)
        path = entity_instance_path(entity)
        Array(path)[0...-1].reverse_each do |ancestor|
          next unless ancestor.respond_to?(:material)

          material = ancestor.material
          return material if material
        end
        nil
      end

      def copy_property(source, target, reader, writer)
        return unless source.respond_to?(reader) && target.respond_to?(writer)

        target.public_send(writer, source.public_send(reader))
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

      def normalized_color_hex(color)
        rgb = parse_color(color)
        rgb && format('#%02X%02X%02X', *rgb)
      end

      def tag_color_hex(tag)
        color = tag.respond_to?(:color) ? tag.color : nil
        return nil unless color

        format('#%02X%02X%02X', color.red, color.green, color.blue)
      rescue StandardError
        nil
      end

      def tag_folder_name(tag)
        folder = tag.respond_to?(:folder) ? tag.folder : nil
        folder && folder.respond_to?(:name) ? folder.name.to_s : ''
      rescue StandardError
        ''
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
