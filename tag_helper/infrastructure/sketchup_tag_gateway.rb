# encoding: UTF-8

module TagApplier
  module Infrastructure
    class SketchupTagGateway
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

      def normalize_movement_tag_floor_order(order_policy:)
        result = { updated: 0, skipped: 0 }
        return result if order_policy.to_s == Domain::FloorSelection::ORDER_NONE

        transaction('Normalize Movement TAG Floor Order') do
          layers.to_a.each do |tag|
            current_name = tag.respond_to?(:name) ? tag.name.to_s : ''
            next_name = normalized_movement_tag_name(current_name, order_policy)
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

      def model
        Sketchup.active_model
      end

      def layers
        model.layers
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

      def normalized_movement_tag_name(name, order_policy)
        match = name.to_s.match(/\A([FB]\d{2})([FB]\d{2})(_?)(MV.+)\z/)
        return name unless match

        from_floor = match[1]
        to_floor = match[2]
        return name if from_floor == to_floor

        floors = [from_floor, to_floor].sort_by { |floor| floor_rank(floor) }
        floors.reverse! if order_policy.to_s == Domain::FloorSelection::ORDER_DESCENDING
        "#{floors.join}#{match[3]}#{match[4]}"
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
