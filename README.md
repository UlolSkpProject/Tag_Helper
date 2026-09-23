# SeoulSpace Tag Helper
SketchUp에서 선택한 Group 또는 Component Instance에 객체코드표 기반 Tag를 적용하는 Ruby Extension입니다.

사용자는 객체를 선택한 뒤 `구분`, `대분류`, `중분류`, `층`을 선택하고, 확장이 계산한 Tag 후보를 적용합니다.

작성자: DKIM

버전: 1.0.12

## 주요 기능

- SketchUp `HtmlDialog` 기반 Tag 적용 UI
- SketchUp `SeoulSpace` 공용 툴바 버튼에서 실행
- 우클릭 컨텍스트 메뉴에서 실행
- 객체코드표 기반 Tag 후보 자동 계산
- 분류별 단일 층/층 범위 선택
- 경계구역 시설구분 번호 직접 입력 및 증감
- 비고 표시
- Settings 저장 및 복원
- 지상층/지하층 수 기반 층 목록 생성
- 라이트/다크/시스템 테마 설정
- Extension 전용 XLSX 템플릿 및 현재 객체코드표 내보내기
- XLSX 가져오기 전 전체 교체 내용과 오류 미리보기
- SketchUp Tag 및 Tag Folder 생성/재사용

## 실행

SketchUp의 `SeoulSpace` 공용 툴바에서 버튼을 누르면 Tag 적용 창이 열립니다.
툴바가 보이지 않으면 `보기 > 도구 모음 > SeoulSpace`에서 표시합니다.

SketchUp에서 Group 또는 Component Instance를 선택한 뒤 우클릭합니다.

```text
SeoulSpace Tag Helper > Tag 적용
```

`Extensions > SeoulSpace Plugins > SeoulSpace Tag Helper`에서도 실행할 수 있으며, 툴바와 같은 아이콘을 표시합니다.

## 파일 구조

```text
Tag_Helper/
  tag_helper.rb
  README.md

  tag_helper/
    core.rb
    app.rb
    seoul_space_toolbar.rb

    repository/
      tag_catalog_repository.rb

    domain/
      floor_catalog.rb
      floor_selection.rb
      tag_catalog.rb
      tag_entry.rb
      tag_query.rb

    services/
      catalog_import_service.rb
      tag_apply_service.rb
      tag_resolver.rb

    infrastructure/
      settings_store.rb
      user_catalog_store.rb
      sketchup_tag_gateway.rb

    ui/
      settings_dialog.rb
      tag_helper_dialog.rb
      vendor/
        xlsx.full.min.js

  test/
    catalog_import_service_test.rb
    user_catalog_store_test.rb
```

## 설치

### 개발 환경

이 저장소는 SketchUp 개발 폴더 아래에 배치하는 구조를 기준으로 합니다.

```text
C:\ProgramData\SketchUp\SketchUp 2026\SketchUp\Devs\Tag_Helper
```

`tag_helper.rb`가 Extension entry point입니다.

개발용 로더를 사용하는 경우 `dkim_dev_loader.rb`의 `DEV_EXTENSIONS`에 다음 형태로 등록합니다.

```ruby
{
  id:    :tag_helper,
  name:  "SeoulSpace Tag Helper",
  root:  "#{DEV_ROOT}/Tag_Helper",
  entry: "#{DEV_ROOT}/Tag_Helper/tag_helper.rb"
}
```

### 직접 로드

SketchUp Ruby Console에서 다음처럼 로드할 수 있습니다.

```ruby
load 'C:/ProgramData/SketchUp/SketchUp 2026/SketchUp/Devs/Tag_Helper/tag_helper.rb'
```

## 사용 방법

1. SketchUp에서 Group 또는 Component Instance를 선택합니다.
2. 우클릭 후 `SeoulSpace Tag Helper > Tag 적용`를 선택합니다.
3. Tag 적용 창의 `분류` 영역에서 `구분`, `대분류`, `중분류`를 선택합니다.
4. 표시되는 경우 `추가 속성` 영역에서 층 범위나 시설구분 번호를 지정합니다.
5. `결과` 영역에서 Tag와 Outliner Preview를 확인합니다.
6. `Tag 적용`을 누릅니다.

선택된 모든 Entity에 동일한 Tag가 적용됩니다.

## Tag 생성 규칙

Tag 이름은 다음 형식으로 생성됩니다.

```text
층prefix_구분코드_구조코드_시설구분
```

예:

```text
F01F01_FF_FC_01
B01B07_MV_FC_04
F01F01_IS_WL
F01F01_IP_RM_17
B01B07_IP_RM_05
```

Tag 색상은 분류 코드에 따라 결정되며 무작위로 생성되지 않습니다. 같은 분류는 같은 색상 계열을
사용하고, 층이 달라질 때는 채도만 조금씩 달라집니다.

### Ruby 공개 API

현재 모델의 태그 중 SeoulSpace Tag Helper 명명 규칙과 현재 객체코드표에 모두 일치하는 태그만 찾아
색상을 다시 지정할 수 있습니다. UI에는 이 기능을 노출하지 않습니다.

```ruby
TagApplier.recolor_all_tags
```

결과에는 탐색 수(`scanned`), 정책 일치 수(`matched`), 변경 수(`updated`), 유지 수(`unchanged`),
실패 수(`failed`)가 포함됩니다.

현재 `구분`과 객체코드표를 기준으로 SeoulSpace Tag Helper 규칙에 맞는 전체 태그를 태그 폴더에 다시
배치할 수도 있습니다. Settings의 `Tag 관리 > Tag 폴더 일괄 정리` 또는 Ruby API를 사용합니다.

```ruby
TagApplier.organize_all_tag_folders
```

태그명 하나가 여러 대분류 폴더에 대응하고 기존 폴더 정보도 없는 경우에는 잘못 이동하지 않고
`ambiguous`로 집계합니다. 이미 가능한 폴더 중 하나에 들어간 태그는 그대로 유지합니다.

### 층 prefix

`floor_scope`가 `single`인 분류는 단일 층을 사용합니다.

```text
F01 -> F01F01
B01 -> B01B01
```

`floor_scope`가 `span`인 분류는 층 범위를 사용합니다.

```text
B01 ~ B07 -> B01B07
```

층 범위 분류는 Settings의 층 순서 정책에 따라 prefix를 생성합니다.

Apply 화면은 모든 분류에 층 입력을 표시합니다. `floor_scope`가 `span`이면 층 범위를,
그 외에는 단일 층을 선택합니다.

## 분류 데이터

번들된 기본 분류 데이터는 없습니다. 새 설치에서는 구분과 분류가 모두 빈 상태이며,
Settings Modal의 `Tag 관리`에서 XLSX 파일을 가져와야 Apply 화면에 항목이 표시됩니다.

가져온 분류는 확장 폴더가 아닌 사용자 데이터 파일에 저장합니다.

```text
%APPDATA%/SketchUp/SketchUp 2026/SketchUp/SeoulSpace/tag_catalog.json
```

이 파일은 extension 업데이트 대상이 아니므로 가져온 분류가 업데이트 중 삭제되지 않습니다.
SeoulSpace 확장이 함께 사용하는 객체코드표입니다. 새 파일이 없으면 이전
`SeoulSpace/TagHelper/catalog.json`의 내용을 자동으로 승계하고, 이전 파일은 백업으로 유지합니다.
IndoorGML은 확장 로드 시 특수 타입 매핑만 캐시하므로 코드표 수정 후 SketchUp을 다시 시작해야 반영됩니다.

### Excel 객체코드 관리

Settings Modal의 `Tag 관리`에서 다음 작업을 할 수 있습니다.

- `빈 템플릿`: Extension 전용 XLSX 열과 작성 안내를 내보냅니다.
- `현재 목록 내보내기`: 현재 등록된 분류 목록을 내보냅니다.
- `Excel 가져오기`: 첫 번째 시트의 1행 형식을 확인하고 전체 교체할 분류와 오류를 먼저 보여줍니다.

가져오기는 전체 교체 방식입니다. 기존 분류는 모두 삭제되고 XLSX의 데이터 행만 새로 저장됩니다.
1행만 있는 빈 템플릿을 가져오면 등록된 분류도 모두 비워집니다. 올바른 형식은 첫 번째 시트의
1행이 `구분, 대분류, 대분류 코드, 중분류, 중분류 코드, 층 방식, 시설번호 편집, 소방 POI, 비고`
순서와 정확히 일치하는지로 판단합니다.
오류가 하나라도 있으면 적용 버튼이 비활성화됩니다.

XLSX는 편집·교환 형식으로만 사용합니다. 적용 화면에서 사용하는 내부 데이터는 계속
flat JSON이며, 가져오기 결과는 `%APPDATA%/SketchUp/SketchUp 2026/SketchUp/SeoulSpace/tag_catalog.json`에 저장됩니다.

구분과 대분류는 XLSX에 작성한 값으로 생성됩니다. `구조`와 `공통` 구분은 모든 구분에서
사용하는 공통 분류로 처리됩니다.

`구조`와 `공간`은 구분 목록에 별도로 표시하지 않고, 모든 구분의 대분류에 공통으로 표시됩니다.

중분류 코드가 `RM_번호`인 항목은 Apply 화면에서 모두 `공간` 대분류에 표시합니다.
이 UI 분류는 원본 태그 코드를 변경하지 않습니다.

```text
중요시설 / 화장실 / IP_RM_17 -> 공간 / 화장실 / IP_RM_17
방재시설 / 경계구역 / FF_RM_01 -> 공간 / 경계구역 / FF_RM_01
편의시설 / 카페 / CV_RM_02 -> 공간 / 카페 / CV_RM_02
```

## Settings

Tag 적용 창 우상단의 톱니바퀴 버튼으로 Settings Modal을 엽니다.
Modal 첫 화면의 `그룹명 설정`, `층 설정`, `Tag 관리` 버튼은 각각 전용 화면으로 이동하며,
상단 뒤로가기 버튼으로 기본 설정 화면에 돌아옵니다.

설정 가능한 항목:

- 테마: 시스템, 라이트, 다크
- 구분: XLSX에서 가져온 구분
- 그룹명 설정: 모델링/RM 최상위 그룹 이름과 각각의 지상층·지하층 이름 형식
- 분류 관리: XLSX 가져오기, 현재 목록 내보내기, 기존 항목 수정/삭제
- Tag 폴더 일괄 정리: 현재 구분과 객체코드표에 맞는 전체 태그를 해당 태그 폴더로 이동
- 지상층 수
- 지하층 수
- 기본 층

층 목록은 지상층/지하층 수를 기준으로 자동 생성됩니다.

```text
지상층: 내림차순  F03, F02, F01
지하층: 오름차순  B01, B02, B03
```

예:

```text
지상층 1, 지하층 6
=> F01, B01, B02, B03, B04, B05, B06
```

설정은 `Sketchup.write_default`로 저장되며 SketchUp 세션이 끝나도 유지됩니다.
XLSX로 가져온 분류는 `%APPDATA%/SketchUp/SketchUp 2026/SketchUp/SeoulSpace/tag_catalog.json`에 별도로 저장됩니다.

## 비고, 소방 POI 및 시설구분

일부 중분류는 비고를 표시합니다.

예:

- 복수의 경계구역 존재 시 시설구분 01~ 넘버링

소방 POI 조사대상 여부는 비고 문구가 아니라 `fire_poi` 플래그로 관리합니다.
Apply UI의 비고 영역에는 `fire_poi`가 켜진 항목에 대해 `소방 POI 조사대상` 문구를 표시합니다.

Outliner Preview는 적용될 그룹 경로를 Tree 형태로 표시합니다. 실제 Solid로 배치되는
노드에만 작은 `(Solid)` 표기가 붙고, Tag가 적용되는 노드 우측에는 실제 Tag 이름이
컬러 배지로 표시됩니다. 자동 정리가 꺼져 있으면 경로 대신
`Outliner 자동 정리 사용하지 않음`을 표시합니다.

Outliner 자동 정리 시 같은 Tag의 솔리드가 하나뿐이면 별도 컨테이너를
만들지 않고 솔리드 자체에 Tag를 적용합니다. 두 번째 솔리드가 추가되거나
여러 솔리드를 동시에 적용하면 Tag 컨테이너를 만들고, 컨테이너에 Tag를
적용한 뒤 내부 솔리드는 Untagged로 유지합니다. 기존 컨테이너에 선택한
솔리드 하나만 남아 있으면 컨테이너를 제거하고 단일 솔리드 구조로 되돌립니다.

```text
단일: 모델링/지상 1층/계단(Tag)
복수: 모델링/지상 1층/계단(Tag)/솔리드(Untagged)

단일: 모델링/지상 1층/소방POI/소화전(Tag)
복수: 모델링/지상 1층/소방POI/소화전(Tag)/솔리드(Untagged)
```

같은 중분류라도 시설구분 등으로 Tag가 다르면 서로 독립된 직접 솔리드
또는 컨테이너로 분리합니다.

경계구역은 시설구분 번호를 수정할 수 있습니다.

```text
RM_00 ~ RM_99
```

## 개발 원칙

Extension entry point는 `tag_helper.rb`입니다.

`tag_helper.rb`는 `SketchupExtension` 메타데이터와 등록만 담당합니다.
실제 로딩과 메뉴 등록은 `tag_helper/core.rb`에서 처리하고, use case orchestration은 `tag_helper/app.rb`가 담당합니다.

SketchUp API 직접 호출은 주로 infrastructure/service 계층으로 제한합니다.

- `infrastructure/sketchup_tag_gateway.rb`
  - SketchUp model/layers/tag API 래핑
  - Tag 생성 및 조회
  - Tag Folder 생성
  - Entity Tag 적용

- `services/tag_apply_service.rb`
  - 선택 Entity에 Tag 적용
  - SketchUp operation 트랜잭션 관리

- `services/tag_folder_organizer_service.rb`
  - 현재 구분과 객체코드표에 맞는 기존 Tag의 대상 폴더 판별
  - 폴더가 모호한 Tag의 안전한 건너뛰기

도메인 계층은 SketchUp API 없이 테스트 가능한 구조를 유지합니다.

## 검증

Ruby 문법 검사는 다음 명령으로 수행할 수 있습니다.

```powershell
Get-ChildItem -Recurse -Filter *.rb | ForEach-Object { ruby -c $_.FullName }
```

## 참고

SketchUp에서 이미 등록된 메뉴 항목은 같은 세션 안에서 즉시 제거되지 않을 수 있습니다.

SeoulSpace Tag Helper는 툴바, 우클릭 컨텍스트 메뉴, `Extensions > SeoulSpace Plugins > SeoulSpace Tag Helper` 메뉴에 등록합니다. Extensions 메뉴 항목은 툴바와 같은 아이콘을 사용합니다.
