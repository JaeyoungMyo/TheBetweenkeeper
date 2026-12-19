# PLAY-FIX-01-P20-R01 · P20 통합 완료 보고 (WASD · 방향키 동등 입력)

- 기준: 버전 0.20.1 유지 (추가 상승 없음)
- 작업 브랜치: claude/blissful-hawking-xqav5f
- master 병합: 중앙 승인 전 금지 (하지 않음)
- 실제 플레이 미검증: INTEGRATED-QA-01 로 이관 (TEST.md)

## 1. 변경 내용

| 번호 | 지시 | 처리 |
|---|---|---|
| 1 | 설정창 이동 키에 WASD · 방향키 함께 표시 | 이동 4행을 "주 키 / 방향키" 로 표시 (예: W / ↑). 표시와 입력은 `KeyBindings.move_keys` 를 같이 씀 |
| 2 | 재지정으로 방향 조작 누락 방지, 충돌은 정책 적용 | 방향키는 항상 해당 이동 동작에 묶임 (누락 없음). 방향 키 (WASD · 방향키) 는 이동 동작만 사용 가능. 위반 재지정은 사유와 함께 거부 (묵시적 비활성화 없음). 저장값 로드 시 위반 값은 기본값으로 정리 |
| 3 | 전 메뉴 방향 입력 전수 확인 · 화면별 결과 제출 | 아래 2절. InputMap 등록만으로 PASS 처리하지 않음 |
| 4 | 실제 플레이 미검증 → INTEGRATED-QA-01 이관 | TEST.md 에 항목 추가 (아래 4절) |
| 5 | audit.md 변경 · 검증 이력 기록 | 기록 추가 |
| 6 | P21 기존 지시대로 진행 | 저장소에 P21 지시 원문 없음 (3절 참조) |
| 7 | 버전 0.20.1 유지 | 버전 상승 안 함 |
| 8 | 완료 보고서 제출 | 본 문서 |

### 재지정 충돌 정책 (R01)

| 상황 | 처리 | 사유 코드 |
|---|---|---|
| 고정 키 (ESC · R · Enter · F1) 재지정 | 거부 | fixed_key |
| 이동이 아닌 동작에 W·A·S·D 또는 방향키 지정 | 거부 | direction_reserved |
| 이동 동작에 다른 방향의 방향키 지정 | 거부 | arrow_reserved |
| 이동 키를 다른 동작 키로 맞바꿔 상대가 방향 키를 받게 되는 경우 | 거부 | swap_conflict |
| 이동 키끼리 맞바꿈 (W ↔ S 등) | 허용 | 기존 교환 규칙 |
| 저장값에 위 충돌이 있는 경우 | 해당 동작을 기본값으로 정리 | sanitize |

## 2. 화면별 방향 입력 검증 결과

| 화면 | 방향 입력 경로 | 검증 방법 | 결과 |
|---|---|---|---|
| 메인 메뉴 포커스 이동 | Godot 포커스 (ui_*) | 실제 키 이벤트로 W/S/W 와 ↑/↓/↑ 의 포커스 경로 비교 | AUTO_PASS (경로 일치) |
| 도감 칸 커서 | 도감 `_input` (ui_*) | 실제 키 이벤트로 D/S/A/W 와 →/↓/←/↑ 의 칸 경로 비교 | AUTO_PASS (경로 일치) |
| 인게임 캐릭터 이동 | move_* (주 키 + 방향키) | test_behavior_input: WASD 이동, 방향키 이동 확인 | AUTO_PASS |
| 설정창 이동 키 표시 | `direction_label` | 단위 테스트: "A / ←" 등 표시 문자열 | AUTO_PASS (표시 문자열). 실제 화면 모양은 HUMAN_REQUIRED |
| 키 재지정 정책 | `rebind` · `sanitize` | 단위 테스트 17건 | AUTO_PASS |
| 영구 스킬 화면 | skill_panel `_input` (ui_*) | 화면 실행 테스트 없음 | PARTIAL (INTEGRATED-QA-01) |
| 증강 선택 화면 | growth_ui `_input` (ui_*, KEY_A/D 제거) | 기존 증강 테스트만 통과. 방향 비교 테스트 없음 | PARTIAL (INTEGRATED-QA-01) |
| 일시정지 메뉴 | Godot 포커스 (ui_*) | 화면 테스트 없음 | NOT_TESTED (INTEGRATED-QA-01) |
| 설정 하위 메뉴 · 탭 이동 | settings_panel (ui_* 포커스) | 화면 테스트 없음 | NOT_TESTED (INTEGRATED-QA-01) |
| 새 게임 확인 팝업 | new_game_confirm `_input` (ui_*) | 화면 테스트 없음 | NOT_TESTED (INTEGRATED-QA-01) |
| 엔딩 선택 | ending_choice `_input` (ui_*) | 화면 테스트 없음 | NOT_TESTED (INTEGRATED-QA-01) |
| 도감 엔딩 탭 키보드 다시 보기 | codex `_keyboard_replay` (ui_*) | 기존 테스트 (방향키 기준) 만 통과 | PARTIAL (WASD 경로 미검증) |

- 전체 자동 테스트: 780건 중 실패 0
- 위 "NOT_TESTED / PARTIAL" 화면은 공통 InputMap 등록 (ui_* 에 WASD 포함) 으로 동작할 것으로 보나, 실행으로 확인하지 않았으므로 PASS 처리하지 않음

## 3. P21 진행 상태

- 저장소 (CLAUDE.md, PROJECT_CONTROL.md, aidlc-docs, TEST.md) 에 P21 지시 원문이 없어 착수하지 않음
- P21 지시 원문 또는 범위를 알려 주시면 기존 지시대로 진행 (단일 통합 브랜치, 통합 패치 버전 1회 상승 원칙 유지)

## 4. INTEGRATED-QA-01 이관 목록

| ID | 항목 | 대상 화면 |
|---|---|---|
| IQA-01-01 | 실제 플레이 중 WASD · 방향키 이동 조작감 | 인게임 |
| IQA-01-02 | 연속 · 동시 입력 (예: 대각선 이동, 방향 두 개 동시) | 인게임, 메뉴 |
| IQA-01-03 | 영구 스킬 화면 WASD · 방향키 실제 동작 | 영구 스킬 |
| IQA-01-04 | 증강 선택 화면 WASD · 방향키 실제 동작 | 증강 |
| IQA-01-05 | 일시정지 메뉴 WASD · 방향키 포커스 | 일시정지 |
| IQA-01-06 | 설정 하위 메뉴 · 탭 WASD · 방향키 | 설정 |
| IQA-01-07 | 새 게임 확인 팝업 WASD · 방향키 | 메인 메뉴 |
| IQA-01-08 | 엔딩 선택 WASD · 방향키 | 엔딩 |
| IQA-01-09 | 도감 엔딩 탭 다시 보기 WASD 경로 | 도감 |
| IQA-01-10 | 설정창 이동 키 표시 모양 (WASD · 방향키 함께) | 설정 |
| IQA-01-11 | 화면 전환 시 기존 Enter · ESC · 마우스 회귀 | 전체 |

## 5. 결정 요청

| 번호 | 질문 |
|---|---|
| 1 | P21 지시 원문 제공 여부 |
| 2 | INTEGRATED-QA-01 담당자 지정 (기존 관례: 중앙 총괄) |
| 3 | 중앙 승인 후 master 병합 진행 여부 |
