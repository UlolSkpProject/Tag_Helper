RM_Color.md를 참고해서 읽기 좋은 형태로 colortable을 구성
(굳이 table 아니어도 됨. 근데 hashtable이 좋을 듯)

minor_code가 RM으로 시작하는 경우, 해당 Entity의 모든 Face를 지정된 색으로 칠한다.

minor_category가 RM_color.md에 있으면 그 색으로 칠하고 없으면 기본 재질로 칠한다.

설정에서 RM-Color-Conf라는 버튼을 만들어 각 카테고리에 해당하는 색을 수정할 수 있고, 이 상태는 저장되어야 한다.(RM달린 애들만)

(중요) 예외로 문과 창문은 RM이 아니지만 RM처럼 취급하자.

존재하는 태그이지만 colorTable에 항목이 없는 경우는 끼워맞추면 되지만,
ColorTable에는 존재하지만 Tag가 없는 RM은 어떻게 해야할까?

아니면 TAG는 그냥 참고용으로만 하고 별도의 기능으로 뺄까?

