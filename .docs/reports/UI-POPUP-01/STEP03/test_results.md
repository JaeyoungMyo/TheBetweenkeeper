# STEP03 검증 결과 (구현 SHA c794421, Linux, Godot 4.7.2)

| 실행 (`TEST_ONLY`) | 테스트 | 실패 |
|---|---|---|
| test_ui_screens_step04 | 13 | 0 |
| test_settle_failure | 6 | 0 |
| test_game_over_flow | 8 | 0 |
| test_story_gaps | 20 | 0 |
| test_true_ending | 25 | 0 |
| test_true_lock | 1 | 0 |
| test_settings | 63 | 0 |
| test_pause | 4 | 0 |
| test_run_end_offer | 15 | 0 |
| test_augment_v22 | 87 | 0 |
| test_skill | 40 | 0 |
| test_keyboard_only | 2 | 0 |
| test_gameplay_step05 | 58 | 0 |
| save_safety/run_save_safety.gd (전용 러너) | 104 | 0 |

| 화면 조작 확인 (Xvfb 1920x1080, STEP01 캡처 도구) | 결과 |
|---|---|
| POP-001·002: Tab·방향키 순환, 바깥 클릭 무시, ESC 닫기, Enter 기본 취소 | 유지 |
| POP-005: ESC 로 닫고 다시 열면 확인 해제 | 유지 |
| POP-006: Tab 이 두 버튼만, 남은 초 갱신 | 유지 |
| POP-009: 방향키 확인 취소, ESC 2회 넘기기 | 유지 |
| POP-010: 키보드 무반응, 마우스 다시 시도 | 기존과 같음 (결함 유지) |

| 미검증 | 사유 |
|---|---|
| 공식 전체 검증(verify_all.sh) | STEP04 병합 직전에 실행 |
| Windows PC 실기 · Windows 빌드 | 실행 환경 없음 |
| 1280x720 · 1536x864 화면 | 캡처하지 않음 |
| 승인 시안 대조 | 시안 파일 미수령 |
| 버튼 눌림 상태 화면 | 순간 상태라 캡처하지 않음 |
| 새 모양 자체의 자동 테스트 | 만들지 않음 |
