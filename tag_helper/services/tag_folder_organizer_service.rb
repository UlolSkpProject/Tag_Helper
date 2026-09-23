# encoding: UTF-8

module TagApplier
  module Services
    class TagFolderOrganizerService
      TAG_NAME_PATTERN = /\A(?:[FB]\d{2}){2}_([A-Z0-9]+(?:_[A-Z0-9]+)*)\z/.freeze

      def initialize(tag_gateway, catalog, division)
        @tag_gateway = tag_gateway
        @catalog = catalog
        @division = division.to_s
      end

      def organize_all
        @tag_gateway.organize_tag_folders do |tag_name, current_folder|
          resolve_folder(tag_name, current_folder)
        end
      end

      private

      def resolve_folder(tag_name, current_folder)
        match = tag_name.to_s.match(TAG_NAME_PATTERN)
        return nil unless match

        candidates = @catalog.folder_candidates_for_code(@division, match[1])
        return nil if candidates.empty?
        return { status: :matched, folder: current_folder } if candidates.include?(current_folder)
        return { status: :ambiguous } if candidates.length > 1

        { status: :matched, folder: candidates.first }
      end
    end
  end
end
