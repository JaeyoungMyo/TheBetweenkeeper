# v0.19.0 수동 QA 실행 근거

기준 master `c93f24f433bbf4916a8fda955277a4a196457196`, 공식 Godot 4.7.2. 자동 테스트는 기준 372/0, 추가 후 전체 380/0, 증강 67/0이다. 증강 67개 및 새 8개는 전체 380개에 포함된다. 기존 테스트나 기대값을 삭제·완화하지 않았다.

[원문 ID별 전체 매핑](manual-v019-mapping.md)은 열린 227개와 기존 사용자 완료 37개를 포함한다. 210개는 숨긴 도감 6개와 과거 결정 11개를 제외한 수다. B-12의 133개는 과거 결정 11개를 포함한 원문 개수다. 평가표와 회차 기록의 빈 칸은 별도다.

## 재실행

Linux에서 개인 프로필과 XDG 경로를 분리한다. 각 실행을 독립 비교할 때는 경로를 새로 만든다. QA 씬 스크립트는 경로가 `/tmp/manual019/` 아래이고 실제 `user://`가 그 안에 있는 경우에만 실행한다.

```bash
mkdir -p /tmp/manual019
qa_data=$(mktemp -d /tmp/manual019/run.XXXXXX)
XDG_DATA_HOME="$qa_data" XDG_CONFIG_HOME="$qa_data" godot --headless --editor --import --path . --quit
XDG_DATA_HOME="$qa_data" XDG_CONFIG_HOME="$qa_data" godot --headless --path . -s res://tests/run_tests.gd
TEST_ONLY=augment_v22 XDG_DATA_HOME="$qa_data" XDG_CONFIG_HOME="$qa_data" godot --headless --path . -s res://tests/run_tests.gd
TEST_ONLY=augment_v22_manual_qa XDG_DATA_HOME="$qa_data" XDG_CONFIG_HOME="$qa_data" godot --headless --path . -s res://tests/run_tests.gd
XDG_DATA_HOME="$qa_data" XDG_CONFIG_HOME="$qa_data" godot --headless --path . -s res://tests/support/manual_qa_augment_actions.gd
XDG_DATA_HOME="$qa_data" XDG_CONFIG_HOME="$qa_data" godot --headless --path . -s res://tests/support/manual_qa_augment_ranges.gd
mkdir -p "$qa_data/png"
MANUAL_QA_OUTPUT="$qa_data/png" XDG_DATA_HOME="$qa_data" XDG_CONFIG_HOME="$qa_data" godot --path . --audio-driver Dummy -s res://tests/support/manual_qa_native.gd
```

- 신규 통합 회귀 8개는 Space 한계, A05/A06 임계값, 무료/유료 리롤 복원·횟수, 선택 후 SP/HUD, M01 실제 이동과 M02/M05 적재·만료, 디버그 목록 버튼 상태를 검증했다.
- 증강 수거·적재·거리 보조 스크립트는 모두 통과했다. 전체 회귀 합계에 추가하지 않는다. 실제 입력과 버튼 시그널 및 창고 콜백 호출은 매핑에서 구분했다.
- 실제 OpenGL 창에서 메뉴, 설정, 스킬 트리, 튜토리얼 진입, 일시정지, 요청, 증강 3등급, 디버그, 판매, 게임오버를 렌더링했다. 창은 1280×720·1536×864·1920×1080·1440×900를 사용했다. 16:10 창은 1440×810 게임 뷰포트를 캡처했다.
- F1, ESC, 방향키 및 증강 카드 마우스 호버·클릭을 Godot 이벤트로 주입했다. 판매와 게임오버 일부는 실제 UI 콜백을 호출해 표시를 확인했다. 사진 자체로 입력이나 저장을 통과 처리하지 않았다.
- 오디오 재생 상태와 호출 경로는 회귀로 확인했다. 캡처는 Dummy 오디오다. 실제 청취는 미검증이다.
- 임시 프로필만 사용했다. 정상 체크포인트와 손상 복구는 회귀에 포함된다. 강제 종료와 실제 과거 배포 파일은 미확인이다.
- 이 체크아웃에는 export preset과 설치된 4.7.2 export template이 없다. 배포 빌드 생성·실행 및 릴리스 F1 노출은 차단되었다. Windows, 장시간 캠페인, 모든 해상도와 장면의 교차 전수는 미실행이다.
- 의도된 손상 저장 JSON 로그와 종료 시 기존 리소스 정리 경고가 남아 있다.

## 문서와 현행 동작 불일치

| ID | 심각도 / 원문 ID | 재현과 실제 결과 | 관련 코드 / 저장 영향 / 권장 방향 |
| --- | --- | --- | --- |
| V019-QA-01 | 중간 · B-4-01 | 일반 D1 판에서 첫 전투 종료 후 두 번째 전투를 시작한다. 원문은 첫 두 전투에 요청 없음, 실제 캡처 06 및 로그 `second_battle=2 request_active=true`. | `data/dungeons/dungeons.json` 고정 요청 및 `DungeonManager.start_battle`. 저장 손실 증거 없음. 의도된 일정이면 문서의 기대를 갱신한다. |
| V019-QA-02 | 중간 · B-4-08 | 유효 물약/재고 없는 D2의 일반 요청을 만든다. 원문은 대기, 실제 `test_short_quest_collapses_the_hero_at_once`에서 pending이 비고 즉시 실패 신호와 쓰러짐 횟수가 증가한다. | `QuestController._start`, `DungeonManager._outcome`. 저장 손실 증거 없음. 재고 부족 즉시 실패와 이미 요청 중인 대기열을 문서에서 구분한다. |
| V019-QA-03 | 낮음 · B-7-08 | 메인 메뉴에서 스킬 트리를 연다. 원문 3묶음 대신 실제 캡처 03에 이동·탐색 / 긴급·생존 / 보관·정리 / 자동화 / 경영 5개 그룹이 표시된다. | `scripts/ui/skill_panel.gd`. 저장 영향 없음. 선행 조건은 이 캡처로 판정하지 않았다. 현행 그룹명을 문서에 반영한다. |

게임 규칙 변경 여부는 별도 기획 판단이다. 이 작업에서는 게임 코드와 원문 체크리스트의 역사적 기대를 그대로 보존한다.
