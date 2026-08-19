# encoding: UTF-8

module TagApplier
  module Services
    class TagResolver
      Result = Struct.new(:status, :candidates, :message, keyword_init: true) do
        def auto_selected?
          status == :single && candidates.length == 1
        end
      end

      def initialize(catalog)
        @catalog = catalog
      end

      def resolve(query)
        if @catalog.categories.empty?
          return Result.new(
            status: :none,
            candidates: [],
            message: '등록된 TAG 데이터가 없습니다. 설정에서 Excel 파일을 가져오세요.'
          )
        end

        candidates = @catalog.find(query)

        case candidates.length
        when 0
          Result.new(status: :none, candidates: [], message: '일치하는 TAG 없음')
        when 1
          Result.new(status: :single, candidates: candidates, message: candidates.first.name)
        else
          Result.new(status: :multiple, candidates: candidates, message: "#{candidates.length}개 TAG 후보")
        end
      end
    end
  end
end
