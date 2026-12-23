# PLAY-FIX-02-P02-R01 설정창 포커스 보완 보고서

- 프로젝트: 아공간 관리인 (TheBetweenkeeper)
- 지시: 2팀장 지누 / 중앙 총괄 비니 추천 안건
- 착수 SHA: `8b5e2b1` (origin/master, 착수 시 확인)
- 선행 작업: PLAY-FIX-02-P02 (`fcf16f6`). 지시서의 기준 버전 0.22.3은 현재 master에서 0.25.1로 바뀌어 있어, 최신 master 기준으로 진행했다
- 버전: master 0.25.2 → **0.25.3** (패치, 버그 수정 · 조작 보완)
- 최종 SHA: 작업 브랜치 `claude/exciting-hopper-ujg0xl` 의 커밋 해시 (본 문서 안에는 기록하지 않는다. 최종 보고 참고)
- 작업 브랜치: 시스템 지정 브랜치 `claude/exciting-hopper-ujg0xl` 에서 진행 (지시서의 "별도 작업 브랜치" 와 차이, 아래 승인 요청 참고)

## 1. 결과 요약

| ID | 상태 | 재현 (수정 전) | 판정 · 조치 |
|---|---|---|---|
| P01 | 재현됨 | VSync ON 에서 비활성 FPS 버튼 5개가 Tab 순회에 들어가 포커스를 받는다 | 수정 완료 |
| P02 | 재현됨 | 확인 모달 중 Tab 이 배경 설정 항목 (화면 모드 · 해상도 · VSync 등) 으로 19회 이탈 | 수정 완료 |
| P03 | 부분 재현 | 기본 복구는 이미 동작. 진입 전 대상이 잠긴 FPS 버튼이면 복구 대상이 무효 | 대체 대상 복구 추가 |

## 2. 원인

| 항목 | 원인 | 위치 |
|---|---|---|
| P01 | Godot 4 에서 `disabled` 버튼도 `grab_focus()` 와 Tab 으로 포커스를 받는다. 잠금은 `disabled` 만 걸어 둬서 순회에서 빠지지 않았다 | `scripts/ui/settings_panel.gd` `_refresh` (FPS 버튼 루프) |
| P02 | 확인 모달은 별도 노드가 아니라 패널 안의 하단 버튼 상태 (`_asking_close`, `_screen_pending`) 다. 모달 중에도 Tab 이 GUI 기본 순회를 따라 배경 항목으로 갔다 | `_input` (Tab 처리 없음) |
| P03 | 모달 진입 시 포커스를 옮기지 않아 배경 항목에 포커스가 남았고, 복구 로직이 없었다. 복구 대상이 잠기거나 숨겨지면 대체 대상이 없었다 | `_refresh` 의 확인 상태 전환 |

## 3. 변경 파일

| 파일 | 변경 |
|---|---|
| `scripts/ui/settings_panel.gd` | FPS 잠금 시 `focus_mode` 를 끄고 포커스 이동, 확인 상태 Tab 을 하단 버튼 안에서만 순환, 진입 시 포커스 기억 · 종료 시 복구 (`_sync_modal_focus`, `_cycle_modal_focus` 등) |
| `tests/unit/test_settings_focus.gd` | 신규 6건 (Q01 · Q02 · Q03 · Q04 · Q05 · P03 대체). 기존 7건 유지 |
| `project.godot`, `TEST.md`, `aidlc-docs/aidlc-state.md`, 기획서 | 버전 0.25.3 (`tools/bump_version.py`) |
| `TEST.md` | 사람 확인 항목 누적 (실기 미검증 목록) |
| `aidlc-docs/reports/PLAY-FIX-02-P02-R01_설정창_포커스_보완_보고서.md` | 본 보고서 |

설계 유지: WASD · 방향키 차단, Tab · Shift+Tab, ESC, Ctrl+Tab 정책은 바꾸지 않았다. 전역 InputMap (P20) 과 설정 UI 디자인, 저장 구조는 건드리지 않았다.

## 4. 수정 전후 자동 검증

| 테스트 | 수정 전 | 수정 후 |
|---|---|---|
| VSync ON 에서 FPS 버튼 Tab 순회 제외 (Q01) | FAIL | PASS |
| VSync 토글 시 잠긴 FPS 에서 포커스 이동 (Q03) | FAIL | PASS |
| 확인 모달 Tab 격리 (Q04) | FAIL (19회 이탈) | PASS |
| 잘못된 복구 대상 대체 (P03) | FAIL | PASS |
| VSync OFF 에서 FPS 순회 · 선택 가능 (Q02) | PASS | PASS |
| 모달 돌아가기 후 포커스 복구 (Q05) | PASS | PASS |
| 기존 WASD · 방향키 · 슬라이더 · 옵션 테스트 7건 | PASS | PASS |

- 수정 전 코드로 신규 테스트를 돌려 4건이 실패함을 확인했다 (결함을 실제로 잡는다).
- 전체 자동 테스트: **876 통과, failed=0, SCRIPT ERROR 0** (기존 기록 870 + 신규 6)

## 5. 검증 항목별 판정

| ID | 판정 | 근거 |
|---|---|---|
| Q01 | AUTO_PASS | 헤드리스 unit 테스트. GUI 실기 NOT RUN |
| Q02 | AUTO_PASS | 헤드리스 unit 테스트. GUI 실기 NOT RUN |
| Q03 | AUTO_PASS | 토글 반복 · 잠긴 포커스 이동 검증. 탭 변경 후 실기 NOT RUN |
| Q04 | AUTO_PASS | Tab · Shift+Tab 각 12회 입력, 이탈 0회 |
| Q05 | PARTIAL | 돌아가기 경로 AUTO_PASS. 확인 · 버리고 닫기 · ESC 경로는 NOT RUN |
| Q06 | PARTIAL | 설정창 포커스 · 값 변경은 AUTO_PASS. 배경 캐릭터 이동은 NOT RUN (씬 단위 확인 필요) |
| Q07 | NOT RUN | 이번 변경 범위 밖. 마우스 · 슬라이더 드래그 · 탭 전환 실기 확인 필요 |
| Q08 | AUTO_PASS | 전체 876건 통과 |
| 1280×720 · 1536×864 | NOT RUN | 헤드리스 환경에서 실제 GUI 입력 불가 |
| 메인 메뉴 · 인게임 일시정지 | NOT RUN | 같은 설정창 패널 기준 자동 검증. 진입 경로별 실기 확인 필요 |

## 6. 잔여 위험

| 위험 | 내용 | 대응 제안 |
|---|---|---|
| 마우스로 배경 조작 | 확인 모달 중 마우스로 배경 설정 항목을 누르면 막히지 않는다 (기존 동작, 이번 변경은 키보드만 다룬다) | 지시서의 "모달 중 배경 설정 조작 차단" 범위에 마우스를 넣을지 중앙 판단 필요 |
| 화면 확인 15초 | 해상도 변경 후 확인 대기 중 포커스 이동은 헤드리스에서 확인하지 않았다 | 실기 확인 항목으로 TEST.md 에 누적 |
| 포커스 복구 대상 | 복구 대상이 숨겨진 경우 탭 첫 항목으로 대체한다. 탭 전환 중 모달이 열리는 경우는 테스트하지 않았다 | 실기 확인 |

## 7. 승인 요청

| 항목 | 내용 |
|---|---|
| 작업 브랜치 | 지시서는 별도 브랜치를 요구했으나, 시스템 지정 브랜치 `claude/exciting-hopper-ujg0xl` 에 커밋했다. 다른 이름이 필요하면 알려 달라 |
| master 병합 | 지시서에 따라 **병합하지 않았다**. 중앙 승인 후 병합 |
| 마우스 차단 | 확인 모달 중 배경 마우스 조작 차단을 이번 범위에 넣을지 결정 필요 |
| 실기 검수 | TEST.md 의 HUMAN_REQUIRED 항목을 PC-CLAUDE-03 에서 확인 필요 |
