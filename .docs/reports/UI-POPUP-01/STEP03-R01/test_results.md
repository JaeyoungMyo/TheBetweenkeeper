# 검증 결과 (구현 SHA 6cc1fc5, Linux, Godot 4.7.2)

| 실행 | 테스트 | 실패 |
|---|---|---|
| ui_screens_step04 · settle_failure · game_over_flow | 13 · 6 · 8 | 0 |
| story_gaps · true_ending · true_lock | 20 · 25 · 1 | 0 |
| settings · pause · run_end_offer | 63 · 4 · 15 | 0 |
| augment_v22 · skill · keyboard_only · gameplay_step05 | 87 · 40 · 2 · 58 | 0 |
| save_safety 전용 러너 | 104 | 0 |

| 확인 | 결과 |
|---|---|
| 설정 15초 (실시간 프로브) | 15.0초에 자동 복귀, 저장값 변화 없음 |
| 설정 되돌리기 · 확인 | test_settings 통과 |
| 001 · 002 Tab · 방향키 · ESC · Enter · 바깥 클릭 | 유지, 기본 포커스는 취소 |
| 010 키보드 | 무반응 (기존 결함), 마우스 재시도 동작 |
| 1280x720 · 1536x864 | 001 · 002 · 010 · 012 확인, 잘림 · 겹침 없음 |

| 캡처 구분 | 방법 |
|---|---|
| captures/ | STEP01 도구. popup_inventory.csv 의 "확인 방법" (N 정상 조작 · P 준비 값 지정 · D 디버그 재현) |
| states/ | D: 포커스 · 비활성은 직접 지정, 눌림은 실제 마우스 누름 |

| 미검증 | 사유 |
|---|---|
| verify_all.sh | STEP04 병합 직전 |
| Windows 실기 · 빌드 | 환경 없음 |
| 보조 해상도의 003 · 011 · 013 · 014 · 016 | 같은 틀이라 캡처 생략 |
