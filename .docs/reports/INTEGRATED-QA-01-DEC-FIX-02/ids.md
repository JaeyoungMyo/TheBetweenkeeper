# DEC-FIX-02: 24개 ID 처리표

| RQA | 결정 | 결과 | 승인 기준 | 증빙 | 관측 |
|---|---|---|---|---|---|
| 0079 | DEC-B3-08-01 | PASS (화면) | 판매 교육 뒤 G08 임명 표정·대사, [다음] 으로 작별 단계 진입 | 현재 코드 화면 점검 tut (shots/sheet.jpg t12_appoint, logs/screen_checks.txt) | 단계 12 포즈 G08·대사 표시, [다음] 뒤 단계 13 작별 대사 |
| 0095 | DEC-B3-01 | PASS (화면) | Space 줍기, X·Z·Q 무반응. 바닥 이름 표시는 추가하지 않음 | 화면 점검 store + test_behavior_input::test_removed_keys_do_nothing | 0095-space·0095-xzq PASS |
| 0133 | DEC-B3-02 | PASS (화면) | 현행 문구 (마지막 자동 저장 이후 진행은 저장되지 않습니다) | 화면 점검 menu (shots/sheet.jpg 0133_pause) | 일시정지 메뉴에 문구 표시 |
| 0263 | DEC-B3-08-02 | PASS (자동) | R05 활성·재사용 대기 중 재발동·중복·시간 초기화 없음 (80%/10초/60초) | test_dec_fix02::test_r05_does_not_retrigger_while_active_or_cooling | 80% 에서 10/60초, 활성·대기 중 거부, 남은 시간 유지 |
| 0272 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. M01·M02·M03·M05·M07, 선반 2, 보자기 2 | test_dec_fix02::test_build_mobility | 속도 1.25→1.45→1.85 (획득 순서 무관), 가득 차면 M01 만 해제, M07 원격 열기, M03 줍기 범위 36px |
| 0273 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. C01·C02·C03·C07, 선반 3, 보자기 4 | test_dec_fix02::test_build_carry | C01 1개만 추가, C02 x1.2, C07 이웃 선반 3개 분배 1회, C03 90px 열기 |
| 0274 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. O01·O03·O05·O06, 선반 4개 적재 | test_dec_fix02::test_build_sort | O06 200px 보관만 (꺼내기·혼합 거절), O05 90px 꺼내기, O01 72px (73px 불가), O03 x1.25 |
| 0275 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. D01·D02·D03·D07 | test_dec_fix02::test_build_delivery | D02 보자기 1 → D07 선반 1 (우선순위), D03 가득 1회, D01 x1.35, SP 1회 지급 |
| 0276 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. A01·A03·A04·A06, 자동 줍기·찾기 스킬 | test_dec_fix02::test_build_magic | A03 72px, A04 직전 마법 기본의 20% 단축, A01 -2초, A06 300px 줍기 |
| 0277 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. R01·R05·R06·R07, 전투 중 | test_dec_fix02::test_build_crisis | 70% x1.25, 80% R05, 초과 R06 15초, R05·R06 동시, R07 낙하 방지 |
| 0278 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. M01·M02·M04·C01·C02 (속도·추가 줍기가 겹치는 조합) | test_dec_fix02::test_combo_move_carry | 직접 1+C01 1+M04 2 (연쇄 없음), 용량 준수, x1.2 |
| 0279 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. O01·O03·A03·A05 (보관 거리·속도·신규 보관 집계가 겹치는 조합) | test_dec_fix02::test_combo_sort_magic | A05 8번째 보관에 소환, 소환분 재집계 없음, O03 x1.25, O01 72px |
| 0280 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. D01·D05·R01·R03 (속도 3종 합연산·요청 꺼내기) | test_dec_fix02::test_combo_delivery_crisis | x2.05 = 1+0.35+0.45+0.25, R03 90px 꺼내기 |
| 0281 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. 자동 줍기 + C01·O02·A02 | test_dec_fix02::test_combo_auto_skill_extra_pick | 자동 줍기는 C01 연쇄 없음·A02 충전, 다음 줍기 1+1+3, O02 충전 뒤 1+1+2 |
| 0282 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. 자동 정리 + C05·C07·O07 | test_dec_fix02::test_combo_auto_skill_extra_store · test_combo_extra_store_each_effect | 자동 정리에 추가 적재 연쇄 없음, C05·C07·O07 각각 발동, 유실·중복 없음 |
| 0283 | DEC-B3-07 | PASS (자동) | 현행 효과 정상 발동·동시 적용·조건/상한/우선순위·합연산·충돌/누락/연쇄 없음. data rarity "epic" 12종 동시 보유 (A07 4회 시전·D07 연속 2 는 상태 지정) | test_dec_fix02::test_combo_all_epics · test_all_epics_pick_effects_c06_m06 · test_all_epics_store_effects_c07_o07_o06_m07_a06 · test_all_epics_spell_delivery_crisis_a07_d06_d07_r06_r07 | 12종 각각 발동 (M07·O06 은 원격 창에서 실제 보관 (M07 은 꺼내기·1회 소비까지) 확인), 배달 1회 집계, 용량 준수, 유실·중복 없음 |
| 0306 | DEC-B3-04 | PASS (화면) | 방향키 이동·ESC 닫기. P 닫기 요구 없음 | 화면 점검 codex + test_direction_parity_p20r01::test_codex_wasd_and_arrows_move_the_same_cells | 0306-arrows·0306-esc PASS |
| 0317 | DEC-B3-05 | PASS (화면) | 유효 입력 1회당 1컷, 길게 누르기 무효, 의도적 연속 입력 허용, 진입 0.4초·에필로그 0.5초·메뉴 복귀 0.4초 보호 | 화면 점검 end (게임오버 전 과정) + test_dec_fix02::test_ending_input_one_cut_per_press_and_guards + test_epilogue_scene + test_settle_failure_flow::test_clear_auto_confirms_and_enters_the_ending_without_a_result_screen | 0317-onecut·0317-full PASS, 보호 3종 PASS. 클리어 → 정산 → 엔딩 화면에서 Enter 1회당 1컷 4장 → 메뉴 (Codex 검수 후속) |
| 0326 | DEC-B3-08-04 | PASS (자동) | 주문서 안내·자동 정리·창고 적재·증강 선택·수면 종료가 최신 사양대로 (과거 화면 비교 제외) | test_dec_fix02::test_scroll_guidance_lines, test_magic_icon_hud, test_active_skills (자동 정리), test_gameplay_step05·test_inventory (적재), test_augment_v22_manual_qa·test_run_end_offer (선택), test_augment_v22_qa_fix::test_offer_and_sleep_checkpoints·test_story_gaps::test_ac_13·test_dec_fix01 (수면) | 모두 PASS. 정리 주문서 성공 문구 없음·대상 없음 안내, 지속형 통일 대사 |
| 0425 | DEC-B3-08-05 | PASS (화면) | 조우 직후 긴급: 용사 패널 회색·전투 시계 정지·요청 활성 (확률·시점 불변) | 현재 코드 화면 점검 vis (shots/sheet.jpg 0425_urgent) | gray=true, 전투 시계 10.4→10.4, 긴급 요청 표시 |
| 0484 | DEC-B3-06 | PASS (화면) | 키보드 그림·안내 문구의 WASD·방향키 지원, 읽기 전용 | 화면 점검 last (shots/sheet.jpg 0484_controls) + test_dec_fix01::test_controls_tab_is_read_only | WASD·방향키 강조와 안내 문구 2곳, 읽기 전용 PASS |
| 0169 | DEC-B3-03 C | 이관·잔여 | UI-AUGMENT-HUD-01 신규 업무 후보. 현재 화면 없음 | - | 실행 안 함 |
| 0320 | DEC-B3-08-03 A | 출시 전 보류·잔여 | 출시 직전 최종 QA | - | 실행 안 함 |
| 0470 | DEC-B3-08-06 A | 출시 전 보류·잔여 | 출시 직전 최종 QA, 0320 과 1회 실행 | - | 실행 안 함 |
