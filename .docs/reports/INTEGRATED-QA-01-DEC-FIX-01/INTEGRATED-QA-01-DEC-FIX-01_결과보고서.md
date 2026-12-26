# INTEGRATED-QA-01-DEC-FIX-01 — 대표 결정 6건 통합 반영 결과보고

- 작성일: 2026-12-26
- 판정: STEP01~04 완료, master 병합 대기

## 1. 작업 정보

| 항목 | 값 |
|---|---|
| 착수 기준 | `69661ccf` (0.45.11) → 작업 중 master 갱신분 `3e202b26` (0.45.12) · `d5dc5faa` (0.45.13, C07 GIF) 반영 |
| 작업 브랜치 | `claude/awesome-ride-g0zjt1` |
| 작업 버전 | 0.45.14 (0.45.12 · 0.45.13 은 master 의 C07 작업이 사용) |

## 2. 안건별 결과

| DEC | RQA | 기존 구현 | 승인 사양 | 분류 | 수정 | 검증 | 잔여 |
|---|---|---|---|---|---|---|---|
| 01 | 0055 | 1개 이상 판매 후 방문 종료 시 완료. 단 판매 자동화 스킬이 대신 팔아 손대지 않아도 완료 | 1개 이상 실제 판매, 임의 완료 불허 | PRODUCT + DOC | 튜토리얼은 자동 판매 미적용, 기획서 12절 · 원장 정정 | 수정 전 FAIL (3개 자동 판매) → PASS | 완료 |
| 02 | 0061 | 빵 요청 단계 이미 삭제 (`d147cd86`, TUT-FINAL-R01) | 삭제 유지, 긴급 교육 유지 | DOC | 원장 무효 처리, 낡은 코드 주석 1줄 | tutorial PASS | 대체·폐기 |
| 03 | 0026 | 재지정 UI 없음 | 제한 유지, 기능 추가 없음 | DOC | 기대값 정정 | P · 1~6 입력에도 키 배치 불변 | 완료 |
| 04 | 0020 · 0027 (0484) | 조작 탭 읽기 전용 | 동일 | DOC | 기대값 정정 | 버튼 0개 확인, 1920×1080 캡처 | 0020 완료, 0027 대체·폐기, 0484 유지 |
| 05 | 0037 | ESC 메뉴가 게임 · 요청 시간을 멈춤 | 동일 | MATCH (원장 문구 잘림: DOC) | 기대값 복원 · 보강 | 정지 300프레임 25.749초 불변, 재개 후 이어짐. 메뉴 나가기 후 요청 · 경보 해제 | 완료 |
| 06 | 0117 · 0124 | 보스전 앞 전투면 시작, 요청 중 시계 정지. 제한 = 기본 + 스킬 | 기획서 7.1 · 7.5절 | DOC | 원장 정정, 기획서 8.1절 보스 제한 시간 낡은 수치 정정 | test_quest_fit · test_quest_timing PASS | 완료 |

- 신규 대표 결정 필요 사항: 없음. 밸런스 수치 · 발생 조건 변경 없음.
- 근거 코드: `dungeon_ui.gd::_open_village`, `tutorial_storage.gd::_on_tutorial_sell`, `key_bindings.gd`, `settings_panel.gd::_build_controls`, `pause_menu.gd`, `dungeon_flow.gd::quest_spec · boss_quest_time_limit`
- 기획 근거: 7.1 · 7.4 · 7.5 · 8.1 · 12절, 변경 기록 0.7.3 · 0.9.0 · 0.21.0

## 3. 검증

| 항목 | 결과 |
|---|---|
| 부분 러너 `test_dec_fix01` `tutorial` `test_pause` `test_settings` `test_key_bindings` `test_quest` `urgent` `village` `sfx` `augment_v22` | 모두 failed=0 |
| GUI (Xvfb 1920×1080) | ESC 실제 키 입력, 조작 탭, 메인 메뉴 나가기 |
| 공식 전체 검증 | 미실행 (병합 때 실행) |

증빙: `captures/urgent_pause_and_controls_1920x1080.png`, `captures/controls_tab_1920x1080.png`. 메뉴 나가기는 상태값 출력으로 확인 (캡처 없음).

## 4. 변경 파일

- 제품: `scripts/ui_dungeon/dungeon_ui.gd`, `scripts/dungeon/quest.gd` (주석), `project.godot`
- 테스트: `tests/integration/test_dec_fix01.gd` (신규), `test_tutorial_practice_c.gd`, `tests/run_tests.gd`
- 문서: 기획서, `TEST.md`, `checklist.md`, `ai_checklist_FINAL.md`, `pending.md`, 이 보고서
- `representative_checklist_FINAL.md`: 해당 ID 없어 변경 없음

## 5. 검수 원장 (작업 브랜치 기준, master 는 159 · 77 · 236)

| 구분 | ID |
|---|---|
| 자동 대체 | 0055 · 0026 · 0037 · 0117 · 0124 |
| AI 화면 확인 | 0020 |
| 대체·폐기 (검수 조건 무효, PASS 아님) | 0061 · 0027 |
| 유지 | 0484 |

| 집계 | 전 | 후 |
|---|---:|---:|
| AI 검수 잔여 | 159 | 151 |
| 대표 직접 검수 잔여 | 77 | 77 |
| 실질 전체 잔여 | 236 | 228 |

대표 실기 판정은 바꾸지 않았다. 고유 ID 488 · 검수 대상 433 · 제외 55 불변.

## 6. 미검증 · 참고 (수정 안 함)

- 실제 PC 전체화면, 물리 입력, 소리 청취.
- 0.21.0 전에 키를 바꿔 저장한 설정이 있으면 그 배치가 계속 적용되고, 읽기 전용 탭에는 되돌릴 버튼이 없다.
- `KeyBindings.rebind` 자체는 P · 1~6 을 거부하지 않는다 (부르는 곳이 없어 동작 영향 없음).
