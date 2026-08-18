# TAG Helper
SketchUp에서 선택한 Group 또는 Component Instance에 객체코드표 기반 Tag를 적용하는 Ruby Extension입니다.

사용자는 객체를 선택한 뒤 `구분`, `대분류`, `중분류`, `층`을 선택하고, 확장이 계산한 TAG 후보를 적용합니다.

작성자: DKIM

버전: 1.0.4

## 주요 기능

- SketchUp `HtmlDialog` 기반 Apply Tag UI
- 우클릭 컨텍스트 메뉴에서 실행
- 객체코드표 기반 TAG 후보 자동 계산
- 분류별 단일 층/층 범위 선택
- 경계구역 시설구분 번호 직접 입력 및 증감
- 비고 표시
- Settings 저장 및 복원
- 지상층/지하층 수 기반 층 목록 생성
- 라이트/다크/시스템 테마 설정
- Extension 전용 XLSX 템플릿 및 현재 객체코드표 내보내기
- XLSX 가져오기 전 추가·수정·오류 미리보기와 기존 데이터 병합
- 기존 배포 객체코드표의 원본 형식 변환
- SketchUp Tag 및 Tag Folder 생성/재사용

## 실행 메뉴

SketchUp에서 Group 또는 Component Instance를 선택한 뒤 우클릭합니다.

```text
TAG Applier > Apply Tag
```

현재 `Extensions` 메뉴에는 TAG Applier 항목을 등록하지 않습니다.

## 파일 구조

```text
TagMagician/
  tag_helper.rb
  README.md

  tag_helper/
    core.rb
    app.rb

    data/
      subway.json
      public_building.json
      shared.json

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
C:\ProgramData\SketchUp\SketchUp 2026\SketchUp\Devs\TagMagician
```

`tag_helper.rb`가 Extension entry point입니다.

개발용 로더를 사용하는 경우 `dkim_dev_loader.rb`의 `DEV_EXTENSIONS`에 다음 형태로 등록합니다.

```ruby
{
  id:    :tag_helper,
  name:  "TAG Applier",
  root:  "#{DEV_ROOT}/TagMagician/tag_helper",
  entry: "#{DEV_ROOT}/TagMagician/tag_helper.rb"
}
```

### 직접 로드

SketchUp Ruby Console에서 다음처럼 로드할 수 있습니다.

```ruby
load 'C:/ProgramData/SketchUp/SketchUp 2026/SketchUp/Devs/TagMagician/tag_helper.rb'
```

## 사용 방법

1. SketchUp에서 Group 또는 Component Instance를 선택합니다.
2. 우클릭 후 `TAG Applier > Apply Tag`를 선택합니다.
3. Apply Tag 창의 `분류` 영역에서 `구분`, `대분류`, `중분류`를 선택합니다.
4. 표시되는 경우 `추가 속성` 영역에서 층 범위나 시설구분 번호를 지정합니다.
5. `결과` 영역에서 TAG와 Outliner Preview를 확인합니다.
6. `TAG 적용`을 누릅니다.

선택된 모든 Entity에 동일한 Tag가 적용됩니다.

## TAG 생성 규칙

TAG 이름은 다음 형식으로 생성됩니다.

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

기준 데이터는 다음 파일에서 관리합니다.

```text
tag_helper/data/subway.json
tag_helper/data/public_building.json
tag_helper/data/shared.json
```

Settings Modal에서 구분을 선택하면 내부적으로 해당 구분 전용 JSON과 `shared.json`을 병합해 로드합니다.

사용자가 Settings에서 추가한 구분/분류는 확장 폴더가 아닌 사용자 데이터 파일에 저장합니다.

```text
%APPDATA%/TAG Helper/catalog_overrides.json
```

이 파일은 extension 업데이트 대상이 아니므로 사용자가 추가한 분류가 업데이트 중 삭제되지 않습니다.
사용자 분류가 기본 분류와 같은 `구분 + 대분류 코드 + 중분류 이름`을 가지면 사용자 분류가 우선 적용됩니다.

### Excel 객체코드 관리

Settings Modal의 `TAG 관리`에서 다음 작업을 할 수 있습니다.

- `빈 템플릿`: Extension 전용 XLSX 열과 작성 안내를 내보냅니다.
- `현재 목록 내보내기`: 기본 분류와 사용자 override가 반영된 현재 목록을 내보냅니다.
- `Excel 가져오기`: Extension 전용 XLSX를 읽고 추가·수정·변경 없음·삭제·오류를 먼저 보여줍니다.
- `원본 형식 변환`: 기존 객체코드표의 `3D 객체코드` 시트를 별도로 변환해 미리봅니다.

가져오기의 기본 동작은 병합입니다. `구분 + 대분류 코드 + 중분류 이름`이 같은 행은
사용자 override로 갱신하고, 새로운 행은 추가합니다. 가져오기 파일에 없는 기존 데이터는
삭제하지 않습니다. 오류가 하나라도 있으면 병합 버튼이 비활성화됩니다.

가져오기 방식을 `Excel 내용으로 전체 교체`로 선택하면 Excel에 없는 기존 분류를 삭제하고,
번들된 기본 JSON 대신 가져온 목록만 실행 데이터로 사용합니다. 미리보기에서 삭제될 항목을
따로 표시하며 적용 직전에 다시 확인합니다. 기존 사용자 데이터는 같은 폴더에
`catalog_overrides.json.backup-YYYYMMDD-HHMMSS` 형식으로 자동 백업됩니다.

XLSX는 편집·교환 형식으로만 사용합니다. 적용 화면에서 사용하는 내부 데이터는 계속
flat JSON이며, 병합 결과는 `%APPDATA%/TAG Helper/catalog_overrides.json`에 저장됩니다.

현재 지원 범위:

구분:

- 지하철
- 공공시설건물

공통 대분류:

- 구조
- 공간

`구조`와 `공간`은 구분 목록에 별도로 표시하지 않고, 모든 구분의 대분류에 공통으로 표시됩니다.

중분류 코드가 `RM_번호`인 항목은 Apply 화면에서 모두 `공간` 대분류에 표시합니다.
이 UI 분류는 원본 태그 코드를 변경하지 않습니다.

```text
중요시설 / 화장실 / IP_RM_17 -> 공간 / 화장실 / IP_RM_17
방재시설 / 경계구역 / FF_RM_01 -> 공간 / 경계구역 / FF_RM_01
편의시설 / 카페 / CV_RM_02 -> 공간 / 카페 / CV_RM_02
```

## Settings

Apply Tag 창 우상단의 톱니바퀴 버튼으로 Settings Modal을 엽니다.
Modal 첫 화면의 `그룹명 설정`, `층 설정`, `TAG 관리` 버튼은 각각 전용 화면으로 이동하며,
상단 뒤로가기 버튼으로 기본 설정 화면에 돌아옵니다.

설정 가능한 항목:

- 테마: 시스템, 라이트, 다크
- 구분: 지하철, 공공시설건물, 사용자 추가 구분
- 그룹명 설정: 모델링/RM 최상위 그룹 이름과 각각의 지상층·지하층 이름 형식
- 분류 관리: 사용자 구분 및 중분류 추가/수정/삭제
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
사용자 추가 분류는 `%APPDATA%/TAG Helper/catalog_overrides.json`에 별도로 저장됩니다.

## 비고, 소방 POI 및 시설구분

일부 중분류는 비고를 표시합니다.

예:

- 복수의 경계구역 존재 시 시설구분 01~ 넘버링

소방 POI 조사대상 여부는 비고 문구가 아니라 `fire_poi` 플래그로 관리합니다.
Apply UI의 비고 영역에는 `fire_poi`가 켜진 항목에 대해 `소방 POI 조사대상` 문구를 표시합니다.

Outliner Preview는 적용될 그룹 경로를 Tree 형태로 표시합니다. 실제 Solid로 배치되는
노드에만 작은 `(Solid)` 표기가 붙고, TAG가 적용되는 노드 우측에는 실제 TAG 이름이
컬러 배지로 표시됩니다. 자동 정리가 꺼져 있으면 경로 대신
`Outliner 자동 정리 사용하지 않음`을 표시합니다.

Outliner 자동 정리 시 같은 TAG의 솔리드가 하나뿐이면 별도 컨테이너를
만들지 않고 솔리드 자체에 TAG를 적용합니다. 두 번째 솔리드가 추가되거나
여러 솔리드를 동시에 적용하면 TAG 컨테이너를 만들고, 컨테이너에 TAG를
적용한 뒤 내부 솔리드는 Untagged로 유지합니다. 기존 컨테이너에 선택한
솔리드 하나만 남아 있으면 컨테이너를 제거하고 단일 솔리드 구조로 되돌립니다.

```text
단일: 모델링/지상 1층/계단(TAG)
복수: 모델링/지상 1층/계단(TAG)/솔리드(Untagged)

단일: 모델링/지상 1층/소방POI/소화전(TAG)
복수: 모델링/지상 1층/소방POI/소화전(TAG)/솔리드(Untagged)
```

같은 중분류라도 시설구분 등으로 TAG가 다르면 서로 독립된 직접 솔리드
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

도메인 계층은 SketchUp API 없이 테스트 가능한 구조를 유지합니다.

## 검증

Ruby 문법 검사는 다음 명령으로 수행할 수 있습니다.

```powershell
Get-ChildItem -Recurse -Filter *.rb | ForEach-Object { ruby -c $_.FullName }
```

## 참고

SketchUp에서 이미 등록된 메뉴 항목은 같은 세션 안에서 즉시 제거되지 않을 수 있습니다.

현재 코드 기준으로 TAG Applier는 `Extensions` 메뉴에 등록하지 않고, 우클릭 컨텍스트 메뉴만 등록합니다.
