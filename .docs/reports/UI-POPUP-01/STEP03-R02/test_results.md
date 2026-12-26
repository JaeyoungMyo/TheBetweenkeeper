# 검증 결과 (구현 SHA 1300b9ba, Linux, Godot 4.7.2)

| 실행 | 테스트 | 실패 |
|---|---|---|
| ui_screens_step04 · settle_failure · game_over_flow | 13 · 6 · 8 | 0 |
| story_gaps · true_ending · true_lock | 20 · 25 · 1 | 0 |
| settings · keyboard_only · gameplay_step05 · completion_retry | 63 · 2 · 58 · 1 | 0 |
| save_safety 전용 러너 | 104 | 0 |

| 화면 확인 (Xvfb 1920x1080) | 방법 |
|---|---|
| 001~003 | N (저장 상태 준비 후 클릭) |
| 010~014 · 016 | D (저장 실패 유도 · 함수 호출) |

| 미검증 | 사유 |
|---|---|
| Windows PC 실기 | 환경 없음 |
| 영어 설정의 팝업 화면 | 캡처하지 않음 |
| 1280x720 · 1536x864 | 이번에는 1920x1080 만 |
| verify_all.sh | 병합 직전에 실행 |
| POP-005~009 · 설정 · 스킬 · 증강 · 메뉴 화면 | 해당 파일을 고치지 않아 캡처 생략 |
