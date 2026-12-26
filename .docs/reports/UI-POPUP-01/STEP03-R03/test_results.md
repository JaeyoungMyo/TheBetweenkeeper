# 검증 결과 (구현 SHA 74224b3b, Linux, Godot 4.7.2)

| 실행 | 테스트 | 실패 |
|---|---|---|
| ui_screens_step04 · settle_failure · game_over_flow | 13 · 6 · 8 | 0 |
| story_gaps · true_ending · true_lock | 20 · 25 · 1 | 0 |
| settings · keyboard_only · gameplay_step05 · completion_retry | 63 · 2 · 58 · 1 | 0 |
| pause · run_end_offer · augment_v22 · skill | 4 · 15 · 87 · 40 | 0 |
| save_safety 전용 러너 | 104 | 0 |

| 마지막 수정 (이음새 · 제목판) 후 다시 실행 | ui_screens_step04 · settle_failure · game_over_flow · story_gaps · true_ending · true_lock · pause · keyboard_only 모두 통과 |
|---|---|
| 그 밖의 행 (settings · skill · augment · save_safety 등) | 59abe89f 에서 실행. 이후 바뀐 것은 popup_frame 의 제목판과 popup_style 의 버튼 그림 경로뿐 |

| 화면 확인 (Xvfb) | 범위 |
|---|---|
| 1920x1080 | 9개 전부, 버튼 4상태. 001~003 정상 조작(N), 010~014 · 016 실패 유도 · 함수 호출(D) |
| 1280x720 · 1536x864 | 001 · 002 · 010 · 011 |

| 팝업 외 변경 없음 | 근거 |
|---|---|
| pause_menu · settings_panel · skill_panel · growth_ui | 2909747 (STEP03 전) 과 git diff 0 |
| 메인 메뉴 버튼 원본 · main_menu.gd | 이번 STEP 에서 수정 없음 |
| PopupFrame · PopupStyle 사용처 | popup_frame · popup_style · new_game_confirm · dungeon_ui 뿐 |

| 미검증 | 사유 |
|---|---|
| Windows PC 실기 (띄어쓰기 줄바꿈 포함) | 환경 없음 |
| 영어 설정 화면 | 캡처하지 않음 |
| verify_all.sh · 독립 검수 | 후속 STEP |
