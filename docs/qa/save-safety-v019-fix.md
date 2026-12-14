# v0.19.0 저장 안전 결함 6건 수정 증거 (2026-12-14)

기준: master `7efcd1650c8a4bb0be6fc0579015d83c8809f4d8`, 작업 브랜치 `claude/save-safety-v019` (기준 HEAD `0f4d4c8`).
게임 버전은 0.19.0 그대로 둔다. 밸런스 · 보상 수치 · 스킬 수치는 바꾸지 않았다.
환경: Godot 4.7.2 (headless), 실제 user:// 대신 테스트마다 만든 임시 폴더 (`user://save_safety_fix_*`). 실제 사용자 저장 파일은 쓰지 않았다.

## 1. 결함별 수정과 재현

| 결함 | 원인 | 수정 | 수정 전 재현 (테스트) | 수정 후 |
| --- | --- | --- | --- | --- |
| P0-01 정상 복구본 무확인 삭제 | `has_save()` 가 `.bak.old` 를 보지 않아 확인창 없이 `abandon_run()` 이 복구본을 지움 | `SafeStore.candidates()` 공통 목록을 `has_save()` 와 `resolve()` 가 함께 사용 | FAIL: `bak.old alone is a save` | PASS |
| P0-02 정산 기록 실패 후 SP 소실 | 게임오버 "새 게임" 이 정산 없이 판을 초기화 | `SaveService.settle_complete()` (지급 + 판 파일 · 정산 기록 정리 완료), `DungeonUi._bank_run()` 이 이를 쓰고 성공 전에는 새 게임 차단. 재시도 가능, 지급은 `banked_runs` 로 한 번만 | 서비스 수준 FAIL (함수 없음으로 빨강) | PASS (실패 차단 · 재시도 · 중복 지급 없음) |
| P1-01 읽기 불가 원본 삭제 | `abandon_run()` 이 `IO_ERROR` 를 무시하고 본 파일까지 삭제 | 본 파일 · 후보 중 `IO_ERROR` 면 삭제 전에 중단, 메인 메뉴 신규 진입도 `main_blocked()` 로 차단 | FAIL: `unreadable original kept` | PASS |
| P1-02 메타 저장 실패가 구매 성공 | `upgrade` · `reset_skills` · 도감 기록이 `save_meta()` 결과를 무시 | 실패 시 포인트 · 레벨 · 도감을 스냅샷으로 되돌리고 false 반환. 구매 · 초기화 UI 는 실패 안내 표시 | FAIL: 구매 · 초기화 · 도감 3건 | PASS |
| P1-03 확인창 뒤 메뉴 입력 | 확인창에 포커스 순환이 없어 Tab 이 배경 메뉴로 빠짐 | `_input` 에서 확인창 버튼 사이만 포커스 순환, ESC · 취소 시 새 게임 버튼 복원, 열 때마다 세대 번호로 이전 타이머 무시 | 실제 메인 메뉴 씬: Tab 2회 + Enter 가 이어하기를 실행 (FAIL). 빠른 재열기 FAIL | PASS |
| P2-01 확인창 중앙 정렬 | 중앙 앵커 프리셋만 써서 패널 좌상단이 화면 중앙에 놓임 | 중앙 앵커 + 양방향 grow. 디자인 · 아트 그대로 | FAIL: 패널 중심 (900, 395) / 기준 (640, 360) | PASS |

## 2. 테스트 결과

| 실행 | 결과 |
| --- | --- |
| 저장 안전 전용 `run_save_safety.gd` (기존 26 + 신규 17) | 43 / 0 |
| 전체 회귀 `run_tests.gd` | 394 / 0 |
| `TEST_ONLY=augment_v22` | 67 / 0 |
| `TEST_ONLY=save` · `continue` · `meta` | 7 / 0 · 3 / 0 · 14 / 0 |
| `git diff --check` | 통과 |

신규 테스트: `tests/save_safety/test_save_safety_v019_fix.gd` (17개). 전용 러너가 기존 파일과 함께 읽는다. 공용 `tests/run_tests.gd` 는 바꾸지 않았다.

## 3. 격리 fixture 와 실제 환경의 구분

- 읽기 불가 (P1-01): 본 파일 자리에 빈 디렉터리를 두는 격리 fixture다. 실제 OS 권한 오류 (`chmod`) 는 이 컨테이너가 root 라 재현할 수 없어 검증하지 않았다. 실제 권한 테스트는 TEST.md 에 PC 확인 항목으로 남겼다.
- 쓰기 실패 (P0-02, P1-02): 존재하지 않는 디렉터리 경로를 주입한다. 디스크 고갈은 재현하지 않았다.
- 강제 종료: 실제 프로세스 강제 종료는 하지 않았다. 정산 중간 상태 (기록만 있고 지급 전 · 지급 후 정리 전) 는 파일 상태를 직접 만들어 복구 경로를 검증했다.
- 정리 실패: 비어 있지 않은 디렉터리를 판 파일 경로에 두는 방식으로 주입했다.
- 손상 보존 100개 소진: `.corrupt`, `.corrupt.1` … `.corrupt.99` 를 미리 만들어 검증했다. 원본은 그대로 남고 삭제 실패로 처리된다.

## 4. 실제 입력과 렌더링

- P1-03: 키보드 입력은 `Viewport.push_input` 으로 실제 이벤트를 넣었다 (Tab · Shift+Tab · 방향키 · Enter · ESC). 마우스 클릭도 실제 마우스 이벤트로 넣었다. 콜백 직접 호출이 아니다.
- P2-01 캡처 (Xvfb, gl_compatibility):
  - `docs/qa/save-safety-v019-captures/confirm_1280x720.png` (패널 중심 640, 360 일치)
  - `docs/qa/save-safety-v019-captures/confirm_1536x864.png`
  - `docs/qa/save-safety-v019-captures/confirm_1920x1080.png`
  - `docs/qa/save-safety-v019-captures/confirm_1440x900.png` (요청은 1440×900 이었으나 실제 캡처는 1440×810 으로 생성됨. 16:10 레터박스는 검증하지 못함)
- 캡처 스크립트: `tests/save_safety/capture_new_game_confirm.gd` (QA 증거용, 프로덕션 리소스 아님)

## 5. 자체 결정과 기존 기획과의 차이

- 게임 버전은 0.19.0 유지 (사용자 지시). CLAUDE.md 의 패치 버전 규칙과는 맞지 않으므로 사용자 확인이 필요하다.
- 구매 · 초기화 실패 안내는 기존 `_reset_label` 을 재사용했다 (새 라벨 추가 없음).
- 게임오버 "새 게임" 버튼이 정산 재시도 역할을 겸한다 (별도 "다시 정산" 버튼은 추가하지 않음).

## 6. 미해결 · 미검증

- 스키마 2~4 · 미래 버전 본 파일: 사용자가 새 게임을 확정하면 `abandon_run()` 이 이를 `.corrupt` 보존 없이 지운다. 정책 문구 "미래 버전 삭제 금지" 와 충돌할 수 있어 사용자 판단이 필요하다. 코드는 바꾸지 않았다.
- 실제 PC 권한 오류, 실제 디스크 고갈, Windows 파일 교체 동작은 미검증 (TEST.md 누적).
- 16:10 레터박스 실제 렌더링은 미검증 (1440×810 캡처만 확보).
- `audit.md` 기록은 이번 작업에서 추가하지 않았다 (이 작업 지시에 감사 기록 항목 없음. CLAUDE.md 규칙과 다르므로 확인 필요).
- 독립 검증은 Codex가 별도 진행 예정.
