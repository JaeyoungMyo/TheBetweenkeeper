# 검증 결과 (게임 코드 74224b3b, Linux, Godot 4.7.2)

| 실행 (부분 러너) | 테스트 | 실패 |
|---|---|---|
| ui_screens_step04 · settle_failure · game_over_flow | 13 · 6 · 8 | 0 |
| story_gaps · true_ending · true_lock | 20 · 25 · 1 | 0 |
| pause · keyboard_only · completion_retry | 4 · 2 · 1 | 0 |

| 화면 | 상태 |
|---|---|
| 독립 팝업 9개 | captures/popups/ (74224b3b 캡처, 1920x1080) |
| 일반 · 위험 버튼 4상태 | captures/button_states.png |
| 재현 조건별 X11 화면 | captures/repro/ |
| 수정 전후 비교 | 해당 없음 (수정 없음) |
| 검수 증빙과의 비교 | captures/codex_vs_local/ (이 세션에서는 재현 안 됨) |
| 검수 A/B (검수 환경에서 실행된 증빙) | 양피지 그림을 숨기면 0 |
| 진단 스크립트 popup_fmt.gd | 여기서 4조건 모두 0 (동작 확인) |
| Windows 실기 | NOT RUN |
| 공식 전체 검증 | NOT RUN (이번 단계 의무 아님) |
