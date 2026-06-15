# encoding: UTF-8

module TagApplier
  module Repository
    class TagCatalogRepository
      DATA_DIR = File.join(TagApplier::ROOT_PATH, 'tag_helper', 'data').freeze
      DEFAULT_RULE_FILE = 'structure_tags.json'.freeze
      DEFAULT_DATA_PATH = File.join(DATA_DIR, DEFAULT_RULE_FILE).freeze

      CODE_CLASSIFICATIONS = {
        'MVFC_01' => ['이동시설', '계단'],
        'MVFC_02' => ['이동시설', '에스컬레이터'],
        'MVFC_03' => ['이동시설', '엘리베이터'],
        'MVFC_04' => ['이동시설', '엘리베이터'],
        'AMNT_01' => ['편의시설', '화장실'],
        'FIRE_01' => ['방재시설', '소화전'],
        'SIGN_01' => ['안내시설', '안내표지'],
        'IMPT_01' => ['중요시설', '전기실'],
        'ETC_01' => ['기타', '기타'],
        'ISWL' => ['구조', '벽'],
        'ISCL' => ['구조', '기둥'],
        'ISSL' => ['구조', '슬래브'],
        'ISBM' => ['구조', '보']
      }.freeze

      def initialize(path: nil, data_dir: DATA_DIR)
        @data_dir = data_dir
        @path = path
      end

      def load(rule_file: nil)
        data = JSON.parse(File.read(path_for_rule(rule_file), encoding: 'bom|utf-8'))
        folders = Array(data['folders']).map { |folder| normalize_folder(folder) }.reject(&:empty?)
        categories = Array(data['categories']).map { |category| adapt_category(category) }
        entries = Array(data['tags']).map { |tag| Domain::TagEntry.new(adapt_tag(tag)) }
        Domain::TagCatalog.new(entries: entries, folders: folders, categories: categories)
      end

      def rule_files
        Dir.glob(File.join(@data_dir, '*.json')).map { |path| File.basename(path) }.sort
      end

      def data_dir
        @data_dir
      end

      def read_rule(rule_file)
        File.read(path_for_rule(rule_file), encoding: 'bom|utf-8')
      end

      def rule_path(rule_file)
        path_for_rule(rule_file)
      end

      def write_rule(rule_file, content)
        path = path_for_rule(rule_file)
        JSON.parse(content.to_s)
        File.write(path, content.to_s, mode: 'w:UTF-8')
      end

      private

      def path_for_rule(rule_file)
        return @path if @path

        value = rule_file.to_s.strip
        value = DEFAULT_RULE_FILE if value.empty?
        candidate = if absolute_path?(value)
                      File.expand_path(value)
                    else
                      File.expand_path(File.join(@data_dir, File.basename(value)))
                    end
        raise "Rule file must be JSON: #{value}" unless candidate.downcase.end_with?('.json')
        raise "Rule file not found: #{value}" unless File.exist?(candidate)

        candidate
      end

      def absolute_path?(value)
        value.match?(/\A[A-Za-z]:[\\\/]/) || value.start_with?('/', '\\')
      end

      def adapt_category(raw)
        hash = stringify_keys(raw)
        {
          division: hash['division'].to_s,
          major_category: hash['major_category'].to_s,
          minor_category: hash['minor_category'].to_s,
          major_code: hash['major_code'].to_s,
          minor_code: hash['minor_code'].to_s,
          editable_facility_code_suffix: hash['editable_facility_code_suffix'] == true,
          remarks: Array(hash['remarks']).map(&:to_s)
        }
      end

      def adapt_tag(raw)
        hash = stringify_keys(raw)
        name = hash['name'].to_s
        code = hash['code'].to_s.empty? ? code_from_name(name) : hash['code'].to_s
        inferred_major, inferred_minor = classification_for(code)
        folder_parts = folder_parts(hash['folder'])
        division = value_or(hash['division'], folder_parts[0], '지하철')
        major_category = value_or(hash['major_category'], inferred_major, folder_parts[1])
        minor_category = value_or(hash['minor_category'], inferred_minor, folder_parts[2])

        {
          name: name,
          folder: folder_name_for(division, major_category),
          color: hash['color'],
          visible: hash.key?('visible') ? hash['visible'] : true,
          used: hash.key?('used') ? hash['used'] : true,
          division: division,
          major_category: major_category,
          minor_category: minor_category,
          major_code: hash['major_code'],
          minor_code: hash['minor_code'],
          code: code,
          remarks: Array(hash['remarks']).map(&:to_s)
        }
      end

      def stringify_keys(raw)
        (raw || {}).each_with_object({}) { |(key, value), memo| memo[key.to_s] = value }
      end

      def normalize_folder(folder)
        return folder['name'].to_s if folder.is_a?(Hash)

        folder.to_s
      end

      def folder_parts(folder)
        folder.to_s.split(/[\/>]/).map(&:strip).reject(&:empty?)
      end

      def code_from_name(name)
        match = name.to_s.match(/\A[A-Z]\d{2}[A-Z]\d{2}_?(.+)\z/)
        match ? match[1].to_s : ''
      end

      def classification_for(code)
        CODE_CLASSIFICATIONS[code.to_s] || [nil, nil]
      end

      def value_or(*values)
        values.map { |value| value.to_s.strip }.find { |value| !value.empty? }.to_s
      end

      def folder_name_for(division, major_category)
        [division, major_category].map(&:to_s).map(&:strip).reject(&:empty?).join('_')
      end
    end
  end
end
