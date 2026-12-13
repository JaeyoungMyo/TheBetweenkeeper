# v0.19.0 수동 검증 전체 매핑

기준 c93f24f. 기존 체크, 우선순위 및 원문은 TEST.md에 보존했다. 표의 상태와 실행 근거는 기획자 체크와 별개다.

| ID | P | 원래 체크 | 상태 | 원문 | 근거 및 남은 경계 |
| --- | --- | --- | --- | --- | --- |
| B-0-01 | P0 | 완료 | OUT_OF_SCOPE | 실행하면 메인 메뉴가 나온다: 새 게임, 이어하기, 스킬, 튜토리얼, 게임 종료 (도감은 TODO 로 숨김) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-0-02 | P0 | 완료 | OUT_OF_SCOPE | 저장이 없으면 "이어하기"가 비활성이다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-0-03 | P0 | 완료 | OUT_OF_SCOPE | 화면은 1280x720 비율을 유지하며 창 크기를 바꿔도 비율이 깨지지 않는다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-01 | P1 | 완료 | OUT_OF_SCOPE | 1단계 이동: WASD 로 아이템 쪽으로 걸어간다. 문구에 "튜토리얼에서는 임시로 10개까지 들 수 있다" 가 보인다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-02 | P1 | 완료 | OUT_OF_SCOPE | 1단계 줍기: 아이템 앞에서 Space 로 주운다 (보자기에 들어간다). 처음에는 아이템 1개만 있고, 줍고 나면 나머지 4개가 나온다 (0.15.23) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-03 | P1 | 완료 | OUT_OF_SCOPE | 1단계 선반 앞: 선반 앞으로 가라는 안내가 나오고 선반 앞에 도착하면 다음 안내로 넘어간다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-04 | P1 | 완료 | OUT_OF_SCOPE | 1단계 열기: 선반 앞에서 E 로 선반 창이 열린다 (왼쪽 위 보자기, 오른쪽 선반 그림. 못 쓰는 칸은 거미줄) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-05 | P1 | 완료 | OUT_OF_SCOPE | 1단계 넣기: 보자기의 아이템을 마우스로 끌어 선반 칸 (단) 에 놓으면 들어가고, 단 위에 아이콘이 차곡차곡 보인다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-06 | P1 | 완료 | OUT_OF_SCOPE | 1단계 창 닫기: 선반 창이 열린 동안 움직일 수 없고, E 로 창을 닫으면 다음 안내로 넘어간다 (문구 "창을 닫아 보자냥"). 안내 문구에 "[b]N. 단계[/b]" 머리말이 없다 (0.15.21) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-07 | P1 | 완료 | OUT_OF_SCOPE | 1단계 나머지 넣기: Space 줍기 → 선반 앞 E → 끌어 놓기로 남은 아이템을 넣는다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-08 | P1 | 완료 | OUT_OF_SCOPE | 1단계 여러 개 꺼내기: 선반 창에서 Ctrl + 클릭으로 두 개 이상 고르고 (금색), 하나를 보자기로 끌면 고른 것 전부 꺼내진다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-09 | P1 | 완료 | OUT_OF_SCOPE | 1단계 다시 넣기: 보자기의 아이템을 다시 선반 칸으로 끌어 넣는다 (닫혔으면 선반 앞에서 E) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-10 | P1 | 완료 | OUT_OF_SCOPE | 2단계 드랍: 바닥의 도끼를 Space 로 줍고, 선반에서 떨어진 곳에서 E 로 보자기 창을 열어 도끼를 맵으로 끌어 놓으면 발 아래에 놓인다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-11 | P1 | 완료 | OUT_OF_SCOPE | 3단계 긴급 요청 꺼내기: 오른쪽 위에 긴급 요청 (회복약 1개) 이 뜨고, 선반 앞 E → 회복약을 보자기로 끌어 꺼낸다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-12 | P1 | 완료 | OUT_OF_SCOPE | 3단계 전달: 회복약을 든 채 보라색 포탈 (전달 영역) 위에서 E → 회복약을 포탈로 끌면 빙글빙글 돌며 빨려 들어가고 다음 안내로 넘어간다. 요청에 없는 물건을 끌면 포탈이 뱉어 맵으로 날아간다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-13 | P1 | 완료 | OUT_OF_SCOPE | 4단계 증강: SP 20 을 받고 증강 제안 (튜토리얼이 연다) 에서 ←→ 로 고른 뒤 Enter 로 증강을 하나 산다. R 은 카드를 다시 뽑는 키라는 안내가 있다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-14 | P1 | 완료 | OUT_OF_SCOPE | 5단계 수면: 수면이 시작되고, 안내가 잠든 동안에도 정리할 수 있다고 알려 준다 (E 창에서 맵으로 끌어 바닥에 놓고 선반에 넣기). 수면 중에는 증강 제안이 열리지 않는다 (던전 끝에만 열린다). 용사 깨우기 버튼으로 마을 방문까지 넘어간다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-15 | P1 | 완료 | OUT_OF_SCOPE | 6단계 마을 판매: 선반에 물약 3 · 무기 2 · 방어구 2 가 고정으로 놓이고, 판매 목록 (물약 1 · 무기 1 · 방어구 1) 에 있는 물건을 선반에서 꺼내 전달 영역에서 포탈로 끌어 넣으면 팔린다. 목록에 없는 물건은 포탈이 뱉어 맵으로 날아간다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-16 | P1 | 완료 | OUT_OF_SCOPE | 쓰러짐: 3초짜리 긴급 요청이 떠 있다가 실패하고 선반 물건이 바닥에 떨어진다. 떨어진 물건을 모두 다시 선반에 넣으면 다음 안내로 넘어간다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-17 | P1 | 완료 | OUT_OF_SCOPE | 바닥 게임오버 정보 (정보 페이지): 진행 바의 바닥 숫자 설명이 나오고, 튜토리얼 중에는 게임오버가 되지 않는다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-18 | P1 | 완료 | OUT_OF_SCOPE | 메뉴 단계: ESC 로 메뉴가 열리고, 한 번 더 ESC 로 닫히면 다음 안내로 넘어간다. P 는 메뉴를 열지 않는다 (0.15.29) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-19 | P1 | 완료 | OUT_OF_SCOPE | 던전 흐름 정보 (정보 페이지 2장): 전투 후 물건이 들어온다는 설명, 던전 후 수면 → 마을 판매 순서 설명이 나온다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-1-20 | P1 | 열림 | PARTIAL | 완료: 마지막 페이지는 말풍선이 가이드 옆 기본 위치 (이전 페이지와 같은 자리) 에 뜨고, 다음을 누르면 튜토리얼이 완료 표시되고 (메인 메뉴 "✔ 완료"), 메인 메뉴로 돌아간다 | test_tutorial_slice.gd::test_last_step_button_finishes_tutorial — 완료 버튼 처리. 마지막 말풍선 위치와 실제 메뉴 복귀 표시는 미확인. |
| B-1-21 | P1 | 완료 | OUT_OF_SCOPE | 튜토리얼 중에는 실패가 쌓여도 게임오버가 되지 않는다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-01 | P1 | 열림 | PARTIAL | WASD 이동, 벽과 선반에 막힌다. 방향키로는 움직이지 않는다 | test_behavior_input.gd::test_wasd_moves_player; test_story_gaps.gd::test_ac_08_2_player_does_not_pass_through_shelf — WASD·선반 충돌 확인. 방향키 부정 경로는 같은 장면에서 추가 확인. |
| B-2-02 | P1 | 완료 | OUT_OF_SCOPE | Space 줍기, 바닥 아이템 이름은 가까이 가면 보인다. X · Z · Q 는 아무 일도 하지 않는다 | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-03 | P1 | 완료 | OUT_OF_SCOPE | 바닥 아이템을 마우스로 클릭하면 주워서 보자기에 들어간다 (0.15.18) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-04 | P1 | 완료 | OUT_OF_SCOPE | E 로 보자기 창 열기 · 닫기 (선반 앞이면 선반 모드, 전달구역 위면 전달 모드, 아니면 보자기 모드). ESC 로는 창이 닫히지 않는다 (0.15.22) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-05 | P1 | 완료 | OUT_OF_SCOPE | 보자기 창 아래 가운데 "닫기" 버튼이 창 바닥에 붙어 있다 (0.15.28) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-06 | P1 | 완료 | OUT_OF_SCOPE | 맵 왼쪽 아래 보자기 버튼 (16, 648) 을 누르면 창이 열린다 (0.15.18) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-07 | P1 | 완료 | OUT_OF_SCOPE | 맵의 선반 · 전달 영역을 마우스로 클릭하면 창이 열린다 (0.15.18) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-08 | P1 | 열림 | AUTO_PASS | 선반 · 전달은 창 안에서 마우스로만 옮긴다 (끌어 놓기, Ctrl + 클릭 여러 개). 숫자 키로는 칸에 넣지 않는다 | test_inventory_window.gd::test_ctrl_click_selects_many_and_drags_all; test_inventory_window.gd::test_drag_bag_items_into_portal; test_behavior_input.gd::test_removed_keys_do_nothing — 다중 선택·포탈 투입·제거된 숫자 키 경로. |
| B-2-09 | P1 | 열림 | AUTO_PASS | 보자기 모드에서 보자기 아이템을 맵에 끌어 놓으면 발 아래에 내려놓는다 | test_inventory_window.gd::test_drop_on_map_puts_items_at_feet — 보자기 모드에서 실제 드롭 결과가 발 위치. |
| B-2-10 | P1 | 열림 | AUTO_PASS | 보자기 판과 선반 · 포탈 판이 화면 가운데 기준 좌우 대칭으로 뜬다. 선반 · 전달 창을 열면 뒤의 맵이 흐려지고, 보자기만 열면 흐려지지 않는다 | test_inventory_window.gd::test_panels_are_symmetric_and_shelf_zone_blur_the_map — 대칭 배치와 모드별 블러 상태. |
| B-2-11 | P1 | 열림 | PARTIAL | 창이 열려 있어도 전투 · 긴급 요청 · 판매 시간과 주문서 효과 시간이 흐른다 | test_inventory_window.gd::test_scroll_timer_runs_while_window_open — 주문서 시간은 확인. 전투·요청·판매 각각의 창 상태에서 실시간 경과는 미실행. |
| B-2-12 | P1 | 열림 | PARTIAL | 선반 창: 맵의 6칸 선반 그림, 못 쓰는 단은 거미줄, 넣은 아이콘이 단 위에 차곡차곡 쌓인다. 끄는 동안 못 넣는 단은 빨갛다 | test_inventory_window.gd::test_shelf_shows_six_rows_with_cobwebs; test_inventory_window.gd::test_partial_drop_shows_reason_and_blocked_slots_turn_red — 6칸·거미줄·불가 강조. 아이콘 시각적 적층 전수는 미확인. |
| B-2-13 | P1 | 열림 | PARTIAL | Shift 대시 (스킬 해금 후), 숫자 1 같은 아이템 찾기 (스킬 해금 후) | test_active_skills.gd::test_dash_needs_skill_and_has_cooldown; test_behavior_input.gd::test_key_one_finds_same_item — 대시의 잠금·쿨타임 및 숫자 1 입력. 실제 Shift 키 이벤트는 미주입. |
| B-2-14 | P1 | 완료 | OUT_OF_SCOPE | 액티브 스킬 칸 (오른쪽 아래): 칸 간격 4px, 아이콘 41px PNG, 칸 아래 가운데에 단축키. 배운 스킬만 나온다 (0.15.30, 0.15.32) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-15 | P1 | 완료 | OUT_OF_SCOPE | 쿨타임 중에는 아이콘이 흑백이 되고 가운데에 남은 초가 보인다. 쿨타임이 끝나면 색이 돌아온다 (0.15.34) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-16 | P1 | 완료 | OUT_OF_SCOPE | 칸 위에 마우스를 올리면 스킬 이름만 툴팁으로 보이고, 클릭으로 스킬을 쓴다 (0.15.35) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-17 | P1 | 완료 | OUT_OF_SCOPE | 긴급 요청 전달 창에서 필요 물건을 다 넣거나 보자기가 비면 창이 자동으로 닫히고 맵으로 돌아간다. 안내 문구는 없다 (0.15.36) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-18 | P1 | 완료 | OUT_OF_SCOPE | 전달 영역에 넣은 아이템은 포탈을 타고 사라진다 (바닥에 남지 않는다) (0.15.36) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-19 | P1 | 완료 | OUT_OF_SCOPE | 전달 영역이 닫혀 있어도 플레이어가 지나갈 수 있다 (0.15.26) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-20 | P1 | 열림 | PARTIAL | 설정창 키보드 탭: 이동 (WASD) · 줍기 (Space) · 보자기 창 (E) · 대시 · 같은 아이템 찾기 (1) 를 다시 정할 수 있고, 2 ~ 4 는 고정 (스킬 예정) 으로 보인다 | test_key_bindings.gd::test_new_default_layout — 기본 조작 등록. 문구에 적힌 2~4 예정 표시와 최신 액티브 실제 재지정은 별도. |
| B-2-21 | P1 | 열림 | AUTO_PASS | 옛 설정 파일 (방향키 · X 로 저장된 키) 로 시작해도 새 기본 키 (WASD · Space) 로 바뀐다 | test_settings.gd::test_old_key_layout_resets_to_new_defaults — 재현 Config 파일 로드 후 WASD·Space. |
| B-2-22 | P1 | 열림 | AUTO_PASS | 던전 끝 증강 제안 (던전 끝에만 열림), R 리롤, ESC 메뉴 | test_augment_v22_qa_fix.gd::test_fresh_game_and_legacy_save_keep_their_own_rules; test_augment_v22_manual_qa.gd::test_offer_reroll_keyboard_free_paid_limit_and_resume; test_behavior_input.gd::test_menu_keys_open_and_close — 던전 종료·리롤 키·ESC 메뉴 경로. |
| B-2-23 | P1 | 완료 | OUT_OF_SCOPE | 화면 위쪽 띠 없음: SP 줄과 "메뉴 (P · ESC)" 글자가 없고, 맵이 위로 넓어졌다 (0.15.29) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-24 | P1 | 완료 | OUT_OF_SCOPE | 성장 카드에 마우스를 올리면 그 카드가 선택된다 (0.15.24) | 기존 직접 확인 체크 기록 보존. 이번 미완료 집계 제외. |
| B-2-25 | P1 | 열림 | AUTO_PASS | 손에 든 개수가 2개일 때 세 번째 아이템을 주우면 줍지 못한다 (기본 2칸) | test_augment_v22_manual_qa.gd::test_space_capacity_boundary_and_release — Space 세 번에서 두 개 보유·세 번째 바닥 유지. |
| B-3-01 | P1 | 열림 | PARTIAL | 항목: 계속하기, 설정, 도감, 메인 메뉴로, 환생 (던전 2 이상) | manual_qa_native.gd/05-pause-1280; test_active_skills.gd::test_rebirth_needs_two_presses_and_does_not_end_run_on_first — 메뉴와 환생 조건 일부. 도감 항목의 현재 접근 조건은 재확인. |
| B-3-02 | P1 | 열림 | NOT_TESTED | "메인 메뉴로" 를 누르면 마지막 저장 지점에서 이어할 수 있다는 안내가 보인다 | 메인 메뉴로 이동 버튼에 표시되는 저장 안내 문구 미확인. |
| B-3-03 | P1 | 열림 | AUTO_PASS | 환생은 두 번 눌러야 확정된다 (던전 2 이상) | test_active_skills.gd::test_rebirth_needs_two_presses_and_does_not_end_run_on_first — 첫 입력에서 종료하지 않고 두 번째로 확정. |
| B-4-01 | P1 | 열림 | FAIL | 첫 두 전투 동안에는 긴급 요청이 나오지 않는다 | V019-QA-01/02/03. 오류 보고서 참조. |
| B-4-02 | P1 | 열림 | AUTO_PASS | 요청은 물약 1개를 포함하고, 잡템 (생고기, 메달 등) 을 요청하지 않는다 | test_junk_policy.gd::test_quest_always_has_potion_and_no_junk — 실제 후보에서 물약 포함, 잡템 제외. |
| B-4-03 | P1 | 열림 | PARTIAL | 던전 끝나기 직전에 요청이 시작되지 않는다 (남은 전투 시간이 부족하면 시작 안 함) | test_quest_fit.gd::test_regular_quests_any_battle_before_the_boss — 정규 요청의 보스 전 제한. 남은 전투 시간 부족 시 유보라는 옛 조건은 그대로 입증되지 않음. |
| B-4-04 | P1 | 열림 | PARTIAL | 긴급 요청 창은 오른쪽 위에 맵 위로 뜨고, 선반 · 전달 창과 겹치지 않는다 | manual_qa_native.gd/06-request-1280 — 요청 오른쪽 패널 확인. 선반·전달창을 각각 동시에 연 상태는 미확인. |
| B-4-05 | P1 | 열림 | PARTIAL | 전달 창 (포탈 위 E) 에서 요청에 필요한 아이템을 포탈로 끌면 빙글빙글 돌며 빨려 들어가고, 요청에 없거나 이미 다 채운 것은 포탈이 뱉어 맵 바닥으로 날아간다 (필요 없는 것은 사라지지 않는다) | test_inventory_window.gd::test_drag_bag_items_into_portal; test_inventory_window.gd::test_unwanted_item_is_spat_onto_the_map — 흡입·반환 및 아이템 상태. 회전/비행 애니메이션 실기 미검증. |
| B-4-06 | P1 | 열림 | PARTIAL | 요청이 시작되면 전달 영역의 아이템이 맵에 흩어지고 "요청이 시작되어 판매 영역의 아이템 N개가 맵에 흩어졌어요" 가 나온다 | test_junk_policy.gd::test_quest_start_scatters_delivery_zone_items — 아이템 흩어짐 확인. 메시지 전문 미검증. |
| B-4-07 | P1 | 열림 | AUTO_PASS | 제한 시간 안에 전달하면 SP 보상, 초과하면 쓰러짐 (게임오버 아님) | test_augment_v22_remaining.gd::test_d02_d03_real_deliveries_consumption_and_failure; test_game_over_flow.gd::test_failed_request_collapses_hero_without_game_over — 요청 실제 전달 보상, 요청 실패가 쓰러짐이 되며 게임오버는 아님. |
| B-4-08 | P1 | 열림 | FAIL | 후보가 모자라면 요청이 나오지 않고 대기한다 (수량이 줄어서 나오지 않는다) | V019-QA-01/02/03. 오류 보고서 참조.  2차 QA: 활성 요청 없음 재고 부족은 `test_stock_5`·`test_stock_8`에서 대기 대신 즉시 실패로 확인. 기획 승인 전까지 FAIL 유지. |
| B-4-1-01 | P1 | 열림 | PARTIAL | 긴급 요청 수량은 던전별 3·3·6·6·8·9·11·12·14·20 이다 (dungeons.json) | test_quest_timing.gd::test_dungeon_battles_and_quests_0_7_3 — 던전 설정 표 및 일부 타이밍 확인. 모든 던전의 실제 요청 수량은 미실행. |
| B-4-1-02 | P1 | 열림 | PARTIAL | 제한 시간 = 던전 기본값 + 수량 2 초과분 1개당 2초 + 스킬 + 증강 (요청 제한 시간 증강 +5초) | test_quest_timing.gd::test_time_bonus_is_table_seconds — 스킬 시간표만 확인. 수량 공식 및 구형 +5초 효과 결합 미확인. |
| B-4-1-03 | P1 | 열림 | PARTIAL | 쓰러짐 낙하 기본 비율은 50% 다 (스킬 · 증강으로 줄어든다) | test_meta.gd::test_fail_limit_skill_reduces_collapse_drop — 낙하율 규칙 일부. 구형 증강·하한 및 실제 낙하 비율 결합 미확인. |
| B-5-01 | P1 | 열림 | PARTIAL | 전투마다 입고가 생기고, 입고 목록에 물약이 최소 1개 있다 | test_junk_policy.gd::test_intake_always_contains_a_potion; test_dungeon_slice.gd::test_dungeon_one_full_flow_without_scene — 물약 보강과 D1 순서. 모든 전투의 실제 바닥 상태 미실행. |
| B-5-02 | P1 | 열림 | AUTO_PASS | 던전 1 첫 전투는 고정 입고 목록이다 | test_edge_cases.gd::test_dungeon_one_fixed_intake_and_quest — 전투 흐름이 반환한 고정 입고 목록 확인. |
| B-5-03 | P1 | 열림 | PARTIAL | 바닥 아이템이 35개를 넘으면 게임오버 화면이 나온다 (증강 "게임오버 완화" 와 스킬 "게임오버 완화" 로 기준이 올라간다) | test_game_over_flow.gd::test_floor_overflow_is_game_over_and_no_save_is_written; test_meta.gd::test_floor_limit_grows_with_augment_and_skill — 경계 게임오버와 기준 스킬/구형 효과 값 확인. 원문 수치 35개 및 복합 실제 입력 별도 확인. |
| B-5-04 | P1 | 열림 | AUTO_PASS | 긴급 요청 실패로는 게임오버가 되지 않는다 (쓰러짐 메시지와 선반 아이템 낙하만) | test_game_over_flow.gd::test_failed_request_collapses_hero_without_game_over — 실패·쓰러짐 신호에서 게임오버 미진입. |
| B-5-05 | P1 | 열림 | NOT_TESTED | 쓰러지면 떨어지는 아이템이 선반에서 포물선을 그리며 날아가 바닥에 떨어진다 | 쓰러짐 중 아이템 포물선 비행의 다중 프레임 관찰은 미실행. |
| B-5-06 | P1 | 열림 | PARTIAL | 쓰러짐 낙하 비율은 기본 50%, 스킬과 증강으로 줄어들고 최소 20% | test_meta.gd::test_fail_limit_skill_reduces_collapse_drop — 낙하율 규칙 일부. 구형 증강·하한 및 실제 낙하 비율 결합 미확인. |
| B-6-01 | P1 | 열림 | PARTIAL | 던전이 끝나면 오른쪽 위 판매 창이 나온다: 남은 시간, 판매 목록 (분류 ×개수), "판매 끝내기" 버튼 (Enter 안내 문구 없음, 0.15.20) | manual_qa_native.gd/11-village-1280; test_dungeon_ui.gd::test_dungeon_ui_runs_to_village_handoff — 실제 마을 UI와 인계 확인. 자발적 진행과 화면 항목을 같은 실행에서 전수 대조하지 않음. |
| B-6-02 | P1 | 열림 | AUTO_PASS | 목록에 있는 분류를 넣으면 팔리고 목록 줄이 줄어든다 | test_village_flow.gd::test_listed_item_sells_and_list_shrinks — 판매와 잔여 수량 반영. |
| B-6-03 | P1 | 열림 | PARTIAL | 목록에 없는 아이템을 포탈에 넣으면 "이건 아니잖아!" 와 함께 포탈이 뱉어 맵 바닥으로 날아간다 | test_village_flow.gd::test_unlisted_item_is_thrown_to_map — 거부 및 바닥 반환 확인. 문구와 비행 연출 미확인. |
| B-6-04 | P1 | 열림 | AUTO_PASS | 목록을 다 비우면 판매가 바로 끝난다 | test_village_flow.gd::test_empty_list_ends_village_at_once — 마지막 판매 시 즉시 종료. |
| B-6-05 | P1 | 열림 | PARTIAL | 최소 수량 표 (던전 1~2: 물약 2 · 무기 1 · 방어구 1, 던전 3: 물약 3, 던전 4: 무기 2 …) 가 설정과 맞는다 | test_junk_policy.gd::test_village_minimum_is_by_category — 분류별 최소 보유 규칙. 던전 전체 표값 대조 미완료. |
| B-6-06 | P1 | 열림 | AUTO_PASS | 판매 5개마다 SP 1 이 오른다 | test_story_gaps.gd::test_ac_24_sp_per_five_and_pending_text — 실제 설정의 5건당 SP 및 표시. |
| B-6-07 | P1 | 열림 | AUTO_PASS | 제한 시간이 끝나면 판매가 끝난다 | test_village_flow.gd::test_time_up_moves_leftovers_to_map — 시간 만료 및 잔여품 복귀. |
| B-6-08 | P1 | 열림 | PARTIAL | "판매 끝내기" 버튼 (마우스) 으로 여기까지만 팔고 끝낼 수 있다 (0.15.19) | manual_qa_native.gd/11-village-1280 — 버튼 표시 확인. 마우스 클릭에 의한 종료는 미실행. |
| B-6-09 | P1 | 열림 | AUTO_PASS | 마을 종료 후 게임을 끄고 다시 이어하면 다음 던전부터 시작한다 (마을 저장 확인) | test_continue_flow.gd::test_continue_after_village_clear_starts_next_dungeon — 마을 저장을 본 게임 씬에서 로드하고 다음 던전 확인. |
| B-7-01 | P1 | 열림 | PARTIAL | 후보 3개가 카드로 나오고 ←→ 로 고른다. 구매하면 제안이 닫힌다. Esc 로 넘기면 한 번 더 확인하고, V2.2에서 넘긴 증강은 이후 회차에 다시 등장할 수 있다 | test_run_end_offer.gd::test_buying_closes_the_offer_and_calls_back; test_run_end_offer.gd::test_esc_asks_once_more_before_skipping; test_augment_v22_round.gd::test_skipping_allows_later_reappearance_but_held_cards_are_excluded — 구형 구매/확인과 V2.2 재등장 각각 확인. 동일 실행의 3장·방향키는 일부 검증. |
| B-7-02 | P1 | 열림 | PARTIAL | SP 가 부족한 카드는 회색이고 "SP 부족" 이 보인다 | test_run_end_offer.gd::test_run_end_offer_starts_on_first_affordable_card — 구형 SP 판정. 회색 및 문구 미검증. |
| B-7-03 | P1 | 열림 | NOT_TESTED | 증강 11종이 모두 나온다 (등급 노말 · 레어 · 에픽 색 구분) | 구형 판 전용 11종의 게임 제안 전수 미실행. V2.2 활성 합계에는 포함하되 기획자 필수 코스에서 분리. |
| B-7-04 | P1 | 열림 | AUTO_PASS | 가방 증강은 손 개수가 최대 15를 넘지 않는다 | test_carry_capacity.gd::test_bag_grows_to_fifteen_and_stops; test_augment_rules.gd::test_bag_augment_invalid_at_max — 15칸 용량 및 가방 증강 최대치 후보 제외. |
| B-7-05 | P1 | 열림 | PARTIAL | 가방 스킬 1레벨마다 손 개수가 +2 된다 (기본 2 → 3레벨이면 8) | test_carry_capacity.gd::test_capacity_bounds — 용량 경계. 영구 가방 스킬 레벨별 실제 가방 크기 비교 미확인. |
| B-7-06 | P1 | 열림 | PARTIAL | 수면 시간 스킬 1레벨마다 수면 (정리) 시간이 +10초 된다 (기본 60초) | test_story_gaps.gd::test_ac_13_sleep_shows_time_and_allows_storing — 수면 시간 표시와 적재 확인. 영구 스킬별 +10초 반복은 미실행. |
| B-7-07 | P1 | 열림 | PARTIAL | 스킬 화면: 트리, 상세 패널, Enter 로 찍기, 선행 스킬이 없으면 잠김 | manual_qa_native.gd/03-skills-1920; test_meta.gd::test_skill_tree_prerequisites_and_find_same_cooldown — 상세/잠금과 선행 조건. 실기 Enter로 실제 구매·SP 차감 미확인. |
| B-7-08 | P1 | 열림 | FAIL | 스킬 트리는 3묶음 (이동 · 탐색 / 긴급 · 생존 · 상점 / 가방 · 선반 · 정리) 으로 보이고, 같은 아이템 찾기는 대시 1 이후, 요청 제한시간 +는 쓰러짐 피해 줄이기 1 이후에 열린다 | V019-QA-01/02/03. 오류 보고서 참조. |
| B-7-09 | P1 | 열림 | AUTO_PASS | 스킬 화면에서 ←→ 는 메뉴 버튼이 아니라 스킬 칸을 움직인다 | test_skill_focus.gd::test_arrows_move_skill_selection_even_with_menu_button_focused — 포커스된 버튼 대신 스킬 선택 위치 이동. |
| B-7-10 | P1 | 열림 | PARTIAL | 스킬 초기화: 단축키 없음. "스킬 초기화" 버튼을 마우스로 누르거나 맨 아래 스킬에서 ↓ 로 옮겨 Enter, 한 번 더 눌러 확정. 찍은 포인트 환급과 20 SP 차감. R 은 아무 일도 하지 않는다 | test_skill_keys.gd::test_skill_reset_has_no_shortcut_and_needs_two_selections; test_meta.gd::test_skill_reset_refunds_spent_points_minus_fee — 확인·환급·비용. 사용자 마우스와 최하단 키보드 경로 전수는 미실행. |
| B-7-11 | P1 | 열림 | AUTO_PASS | 판이 끝나면 남은 SP 와 환생 포인트가 합쳐서 영구 포인트로 쌓인다 | test_meta.gd::test_rebirth_points_bank_into_skill_points — 런 SP와 환생 가산분의 영구 포인트 정산. |
| B-8-01 | P2 | 열림 | OUT_OF_SCOPE | 초기 화면의 "도감" 과 메뉴의 "도감" 으로 열린다 | 숨김 도감 항목. 기능이 다시 노출될 때 재개. |
| B-8-02 | P2 | 열림 | OUT_OF_SCOPE | 탭 아이템, 스킬, 증강을 ←→ 로 바꾼다 | 숨김 도감 항목. 기능이 다시 노출될 때 재개. |
| B-8-03 | P2 | 열림 | OUT_OF_SCOPE | 얻은 것만 나오고, 얻지 않은 것은 이름이 보이지 않는다 | 숨김 도감 항목. 기능이 다시 노출될 때 재개. |
| B-8-04 | P2 | 열림 | OUT_OF_SCOPE | 요약 줄 "탭 이름 N / 전체 M (남은 K)" 가 맞다 (아이템 77, 증강 11) | 숨김 도감 항목. 기능이 다시 노출될 때 재개. |
| B-8-05 | P2 | 열림 | OUT_OF_SCOPE | ↑↓ 로 스크롤되고 ESC 또는 P 로 닫힌다 | 숨김 도감 항목. 기능이 다시 노출될 때 재개. |
| B-8-06 | P2 | 열림 | OUT_OF_SCOPE | 게임을 껐다 켜도 기록이 남는다 | 숨김 도감 항목. 기능이 다시 노출될 때 재개. |
| B-9-01 | P0 | 열림 | PARTIAL | 던전 클리어 후 저장되고, 이어하기에서 같은 상태로 돌아온다 (아이템 위치, 선반, 가방, SP) | test_save_flow.gd::test_save_then_restore_sp_failures_and_items; test_augment_v22_qa_fix.gd::test_offer_and_sleep_checkpoints — 데이터/선반 및 수면·선택 복원. 가방 자체는 체크포인트 정책 해당 시 별도 검증. |
| B-9-02 | P0 | 열림 | AUTO_PASS | 마을 종료 후 저장되고 다음 던전으로 이어진다 | test_continue_flow.gd::test_continue_after_village_clear_starts_next_dungeon — 마을 저장을 본 게임 씬에서 로드하고 다음 던전 확인. |
| B-9-03 | P0 | 열림 | PARTIAL | 저장 파일이 손상되면 새 게임으로 시작하고 안내가 나온다 | test_continue_flow.gd::test_corrupt_save_falls_back_to_new_game — 손상 저장 후 새 판 확인. 안내 문구 표시 전수는 미확인. |
| B-9-04 | P0 | 열림 | PARTIAL | "새 게임" 은 이전 저장을 지운다 | test_augment_v22_qa_fix.gd::test_fresh_game_and_legacy_save_keep_their_own_rules — 새 판 생성 확인. UI 새 게임으로 기존 파일 제거 단독 서명 대조 미실행. |
| B-10-01 | P2 | 열림 | AGENT_PASS | 설계 해상도 1280x720, 창을 키워도 비율 유지 | manual_qa_native.gd — 실제 1280×720·1536×864 및 1440×900 창에서 1440×810 비율 유지. |
| B-10-02 | P2 | 열림 | PARTIAL | 화면 아래 던전 진행 바가 던전마다 다른 테마 틀 (1 풀밭 ~ 10 마법 탑) 로 바뀌고, 글자 · 칸 막대가 틀 가운데 판 밖으로 나가지 않는다 | test_dungeon_ui.gd::test_progress_bar_uses_dungeon_theme_frame — 기능상 테마 전환. 실제 10종 텍스트 안전영역 전수 미검증. |
| B-10-03 | P2 | 열림 | PARTIAL | 글자와 아이콘이 잘리거나 겹치지 않는다 (도감, 마을 화면, 스킬 화면, 보자기 창) | manual_qa_native.gd/03-skills-1920,11-village-1280 — 대표 두 화면. 모든 보자기/도감은 미확인. |
| B-10-04 | P2 | 열림 | NOT_TESTED | 창 크기를 바꾼 뒤에도 보자기 창 끌어 놓기 위치가 마우스와 맞는다 | 창 변경 뒤 드롭 위치 추적 미실행. |
| B-10-1-01 | P2 | 열림 | PARTIAL | 메인 메뉴와 메뉴 (P · ESC) 에 "설정" 이 있고, 열면 화면 전체를 덮는 설정창에 탭 4개 (그래픽 · 사운드 · 키보드 · 언어) 가 보인다 | manual_qa_native.gd/02-settings-1280 — 설정 표시와 탭을 확인. 일시정지 메뉴의 설정 진입 버튼 클릭 미실행. |
| B-10-1-02 | P2 | 열림 | PARTIAL | 값을 바꾸고 "취소" 또는 ESC 로 닫으면 아무것도 바뀌지 않는다. "적용" 을 눌러야 바뀌고, 게임을 다시 켜도 유지된다 | test_settings.gd::test_apply_save_load_roundtrip_and_panel_draft — 취소·적용·파일 재로드. 별도 프로세스 설정 재실행 미확인. |
| B-10-1-03 | P2 | 열림 | HUMAN_REQUIRED | 그래픽: 전체 화면, 창 크기 3가지 (전체 화면이면 비활성), VSync, 최대 FPS 30 · 60 · 144 가 적용된다 | 실사용 PC의 전체화면·VSync·창 크기 및 FPS 정책을 적용 비교. |
| B-10-1-04 | P2 | 열림 | PARTIAL | 사운드: 전체 · 배경음 · 효과음 음량이 각각 소리를 바꾼다 (효과음 = 긴급 요청 사이렌) | test_settings.gd::test_zero_volume_is_silent_and_full_is_zero_db; test_settings.gd::test_buses_exist — 음량→dB와 버스. 실제 청취 및 세 슬라이더 전체 적용 미완료. |
| B-10-1-05 | P1 | 열림 | PARTIAL | 키보드: 키 버튼을 누르고 새 키를 누르면 바뀐다. 다른 동작이 쓰던 키면 두 동작이 서로 바뀌고 안내가 뜬다. P · ESC · 1~6 · R · Enter · F1 은 거부된다. ESC 는 입력 대기만 취소한다 | test_key_bindings.gd::test_rebind_to_used_key_swaps_the_two_actions; test_key_bindings.gd::test_fixed_keys_are_rejected — 중복/예약 키. 화면에서 키 수신과 ESC 대기는 미실행. |
| B-10-1-06 | P1 | 열림 | PARTIAL | 이동 키를 바꾸면 게임 이동과 선반 안 이동이 둘 다 새 키로 된다. | test_key_bindings.gd::test_apply_sets_move_key — InputMap 적용. 선반 모드와 일반 실제 이동 모두는 미확인. |
| B-10-1-07 | P2 | 열림 | PARTIAL | 언어: English 로 적용하면 메인 메뉴 · 메뉴 · 설정창이 영어가 된다 (나머지는 한국어). 한국어로 돌아올 수 있다 | test_settings.gd::test_apply_save_load_roundtrip_and_panel_draft — 로케일 및 설정 문자열. 세 화면 전체와 한국어 복귀는 미실행. |
| B-10-1-08 | P2 | 열림 | PARTIAL | "기본값으로" → "적용" 이면 모든 값과 키가 기본으로 돌아온다 | test_settings.gd::test_apply_save_load_roundtrip_and_panel_draft — 초기화 초안과 적용 전 상태 확인. UI로 전체 값 재적용 미확인. |
| B-10-1-09 | P2 | 열림 | HUMAN_REQUIRED | 배경음이 메뉴와 던전에서 끊기지 않고 반복된다 | 실제 청취 환경에서 메뉴↔던전 BGM 전환 이음새와 루프 확인. |
| B-10-1-10 | P2 | 열림 | HUMAN_REQUIRED | 긴급 요청이 뜨면 사이렌이 배경음 위로 반복되고 (이음새 끊김 없음), 성공 · 실패로 끝나면 멈춘다. 메뉴 (P · ESC) 를 열면 사이렌도 멈춘다 | 상태 켜짐/꺼짐은 test_settings.gd::test_siren_follows_active_quest 실행으로 확인. 실제 사이렌 루프 이음새 및 음량은 청취 필요. |
| B-10-1-11 | P2 | 열림 | HUMAN_REQUIRED | 긴급 요청이 실패하면 (쓰러짐) 아이템이 쏟아지는 소리가 한 번 난다. 성공하면 나지 않는다 | 성공/실패 호출 분기는 test_settings.gd::test_fail_sound_only_on_failed_quest 실행으로 확인. 실제 소리와 중복 청취 확인. |
| B-10-1-12 | P2 | 열림 | AGENT_PASS | 설정창에서 ESC 를 누르면 설정창만 닫히고 메뉴가 열리지 않는다 | manual_qa_native.gd/SETTINGS_ESCAPE — 실제 ESC로 설정 화면 닫힘. |
| B-10-1-13 | P2 | 열림 | AUTO_PASS | 값을 바꾸면 "● 적용하지 않은 변경 있음" 이 뜨고, 그 상태로 ESC · 취소를 누르면 "적용 후 닫기 / 버리고 닫기 / 돌아가기" 를 묻는다. 확인 중 ESC 는 돌아가기 | test_settings.gd::test_unapplied_change_asks_before_closing — 미적용 확인 및 취소 흐름. |
| B-10-1-14 | P2 | 열림 | PARTIAL | Ctrl+Tab · Ctrl+Shift+Tab 으로 탭이 바뀌고, 바뀐 탭의 첫 항목에 포커스가 간다 | test_settings.gd::test_ctrl_tab_switches_tabs — 탭 전환. 첫 요소 포커스 전수 미확인. |
| B-10-1-15 | P2 | 열림 | NOT_TESTED | 키보드 탭: 바꿀 수 없는 키 목록이 오른쪽에 스크롤 없이 보이고, 입력 대기 버튼이 호박색이다. 재지정 결과 문구에 키 이름이 나온다 | 오른쪽 예약 키 목록, 강조색, 재지정 표시의 실제 화면 미확인. |
| B-10-1-16 | P2 | 열림 | PARTIAL | 긴급 요청 중 메뉴 → 메인 메뉴로 나가면 사이렌이 멈추고, 메인 메뉴에서 실패 소리가 나지 않는다 | test_settings.gd::test_going_to_main_menu_clears_quest — 요청 제거 조건. 실패 소리 부재와 사이렌 중단의 실제 청취 미실행. |
| B-11-01 | P1 | 열림 | PARTIAL | F1 로 열리고 SP 추가, 아이템 생성, 요청 생성, 쓰러짐 발생, 바닥 채우기, 마을 열기가 동작한다 | manual_qa_native.gd/DEBUG_F1_CLOSE; test_main_menu.gd::test_debug_menu_opens_from_main_menu — F1 열기/닫기. 디버그 작업 단추 전수 미실행. |
| B-11-02 | P1 | 열림 | NOT_TESTED | 디버그 던전 시작 (새 판, SP 300, 바닥 아이템 8개) | F1 새 디버그 판 실제 진입 후 SP/아이템 수 검증 미실행. |
| B-12-1-01 | P0 | 열림 | PARTIAL | 테스트 전 일반 세이브, 보유 SP, 영구 스킬, 도감 상태를 기록해 둔다 → 기록이 확인 가능한 상태다 | test_augment_v22_effects.gd::test_debug_play_protects_meta_and_save_files — 격리 픽스처의 파일·포인트 비교. 수동 기록 양식은 별도. |
| B-12-1-02 | P0 | 열림 | PARTIAL | F1 → "디버그 던전 시작 (새 판)" 실행 시 기존 세이브가 유지된다 → 메인 메뉴 "이어하기" 가 테스트 전 판을 가리킨다 | test_augment_v22_effects.gd::test_debug_play_protects_meta_and_save_files — 세이브 해시 보존. F1 새 판 후 메인 메뉴 이어하기 화면까지 한 흐름은 미실행. |
| B-12-1-03 | P1 | 열림 | AGENT_PASS | 테스트 중 화면 우하단에 DEBUG PLAY 가 보이고 HUD (가방 · 시간 · 바닥 수) 를 가리지 않는다 → 표시는 작고 HUD 와 겹치지 않는다 | manual_qa_native.gd/DEBUG_BANNER 및 10-debug-1280 — 디버그 획득 뒤 우하단 표시가 진행 HUD와 분리됨. |
| B-12-1-04 | P1 | 열림 | AGENT_PASS | F1 → "증강 테스트 (V2.2) 창 열기" 로 창이 열리고 닫을 수 있다 → 창이 열리고 다시 F1 또는 창 조작으로 닫힌다 | manual_qa_native.gd/DEBUG_ESC, DEBUG_F1_CLOSE — F1·목록 콜백·ESC 복귀와 F1 종료. |
| B-12-1-05 | P1 | 열림 | AGENT_PASS | 42종 목록이 이동 · 운반 · 정리 · 배송 · 마법 · 위기 계열로 나뉘어 보인다 → 계열 제목 6개와 카드 42종이 모두 있다 | manual_qa_native.gd/CATALOG — 실제 목록 6개 제목·42개 행. |
| B-12-1-06 | P1 | 열림 | NOT_TESTED | 창 스크롤과 획득 버튼이 마우스로 동작한다 → 아래 카드까지 스크롤되고 버튼이 눌린다 | 실제 마우스 스크롤과 리스트 획득 클릭 미실행. |
| B-12-1-07 | P1 | 열림 | AUTO_PASS | 원하는 증강 "획득" 클릭 → 즉시 보유 목록에 추가되고 버튼이 "보유" 로 바뀐다 | test_augment_v22_manual_qa.gd::test_catalog_ui_grant_multiple_disable_and_clear — 기존 획득 버튼 시그널 후 보유 문구로 전환. |
| B-12-1-08 | P1 | 열림 | AUTO_PASS | 여러 증강을 연속으로 획득한다 → 보유 목록에 모두 쌓인다 | test_augment_v22_manual_qa.gd::test_catalog_ui_grant_multiple_disable_and_clear — M01 및 C01 연속 획득 경로 확인. |
| B-12-1-09 | P1 | 열림 | AUTO_PASS | 같은 증강을 다시 누른다 → 버튼이 비활성 "보유" 이고 중복되지 않는다 | test_augment_v22_manual_qa.gd::test_catalog_ui_grant_multiple_disable_and_clear; test_augment_v22_effects.gd::test_debug_grant_is_isolated_from_meta_and_saves — UI 보유 버튼 비활성 및 부여 API 중복 거부. |
| B-12-1-10 | P1 | 열림 | PARTIAL | 미충족 증강 (A01 · A04, 스킬 조건) 의 버튼이 "불가" 이고 아래에 사유가 보인다 → "필요 조건" 문구가 보인다 | test_augment_v22_manual_qa.gd::test_catalog_ui_grant_multiple_disable_and_clear — 미해금 A01/A04 실제 버튼 비활성 확인. 사유 문자열 및 스킬 경계의 전환 미확인. |
| B-12-1-11 | P1 | 열림 | AUTO_PASS | "보유 증강 전부 해제" → 보유 목록이 비고 효과 (이동 속도 · 줍기 범위 등) 가 사라진다 | test_augment_v22_manual_qa.gd::test_catalog_ui_grant_multiple_disable_and_clear — 초기화 버튼으로 보유 목록 및 활성 이동 효과 제거. |
| B-12-1-12 | P0 | 열림 | AUTO_PASS | 일반 플레이 도중 증강을 획득해도 세이브 파일은 그대로다 → 메인 메뉴 "이어하기" 가 획득 전 상태를 가리킨다 (여기서 획득은 F1 테스트 창의 디버그 획득이다. 정상 선택은 체크포인트에 저장한다.) | test_augment_v22_effects.gd::test_debug_play_protects_meta_and_save_files — 일반 저장 해시 및 영구 데이터 보존. |
| B-12-1-13 | P0 | 열림 | PARTIAL | "테스트 종료 (일반 데이터로 메인 메뉴)" 또는 메인 메뉴 진입 후 DEBUG PLAY 가 사라지고 일반 데이터가 복원된다 → 포인트 · 도감이 테스트 전과 같다 | test_augment_v22_effects.gd::test_debug_play_protects_meta_and_save_files — DebugPlay.end 후 상태 복원. F1 종료 버튼→실제 타이틀 표시는 미확인. |
| B-12-1-14 | P0 | 열림 | NOT_TESTED | 테스트 판에서 게임오버 후 메인 메뉴로 나간다 → SP · 영구 스킬 · 도감이 테스트 전과 같다 | 디버그 게임오버에서 영구 파일/메타 비교까지 미실행. |
| B-12-1-15 | P0 | 열림 | NOT_TESTED | 테스트 판에서 던전 클리어 및 환생 후 메인 메뉴로 나간다 → SP · 환생 포인트 · 도감이 테스트 전과 같다 | 디버그 클리어 및 환생의 전체 왕복 미실행. |
| B-12-1-16 | P0 | 열림 | PARTIAL | 테스트 중 게임을 종료하고 다시 실행한다 → 일반 세이브와 영구 데이터가 테스트 전 상태 그대로다 | test_augment_v22_effects.gd::test_debug_play_protects_meta_and_save_files — 같은 프로세스에서 파일 동일. 별도 프로세스 종료/재실행은 미실행. |
| B-12-2-01 | P1 | 열림 | AUTO_PASS | 던전 클리어 시 증강 선택창이 나온다 → 선택창이 열린다 | test_augment_v22_qa_fix.gd::test_fresh_game_and_legacy_save_keep_their_own_rules — 새 일반 판 던전 종료 때 실제 제안 표시. |
| B-12-2-02 | P1 | 열림 | PARTIAL | 선택창이 열린 동안 게임 진행 (타이머 · 입고 · 요청) 이 멈춘다 → 시간이 흐르지 않는다 | test_augment_v22_manual_qa.gd::test_offer_selection_keeps_sp_and_releases_hud — SceneTree paused 확인. 타이머·입고·요청 각각의 스냅샷 대조는 미실행. |
| B-12-2-03 | P1 | 열림 | AUTO_PASS | 같은 등급의 서로 다른 증강 3종이 제시된다 → 3장이 같은 등급이고 중복이 없다 | test_augment_v22_draw.gd::test_draw_three_distinct_same_rarity — 실 후보 추첨 3장의 등급과 ID 확인. |
| B-12-2-04 | P1 | 열림 | PARTIAL | 던전 번호별 등급 규칙을 확인한다 (던전 1 레어 100%, 던전 4 · 8 에픽, 던전 9 는 노말 · 레어 · 에픽 섞임) → 기록과 일치한다 | test_augment_v22_round.gd::test_rarity_follows_dungeon_table — D1·2·4·5·7·8 고정 등급. D9 실제 변동 표본은 미실행. |
| B-12-2-05 | P1 | 열림 | HUMAN_REQUIRED | 첫 번째로 고른 증강의 효과를 직접 체감한다 → 설명대로 속도 · 범위 · 횟수가 달라진다 | 첫 증강 선택 직후 체감을 1~5점과 예시 행동으로 기록. |
| B-12-2-06 | P1 | 열림 | PARTIAL | 고른 즉시 효과가 적용된다 → 선택 직후부터 효과가 나타난다 | test_augment_v22_manual_qa.gd::test_offer_selection_keeps_sp_and_releases_hud — 실제 확정 후 보유 등록. 각 증강 효과의 즉시성은 B-12-3별로 확인. |
| B-12-2-07 | P1 | 열림 | AUTO_PASS | 증강 획득 시 SP 가 줄지 않는다 → 획득 전후 SP 동일 | test_augment_v22_manual_qa.gd::test_offer_selection_keeps_sp_and_releases_hud — 정상 선택 전후 SP 동일. |
| B-12-2-08 | P1 | 열림 | AUTO_PASS | 이미 보유한 증강이 다음 선택창에 다시 나오지 않는다 → 보유 증강 재등장 없음 | test_augment_v22_draw.gd::test_held_cards_are_excluded — 3장의 유효 후보가 존재하고 보유 카드는 제외됨. |
| B-12-2-09 | P1 | 열림 | PARTIAL | 획득 조건을 못 맞춘 증강 (A01 대시만 보유, A04 스킬 2종 미만) 이 후보로 나오지 않는다 → 후보에서 빠진다 | test_augment_v22_draw.gd::test_blocked_cards_are_excluded — 유효 후보에서 blocked 제외. 스킬 조건을 실제로 바꾼 통합 추첨은 미실행. |
| B-12-2-10 | P1 | 열림 | AUTO_PASS | 한 던전에서 리롤은 최대 2회다 → 3번째 리롤 버튼이 막힌다 | test_augment_v22_manual_qa.gd::test_offer_reroll_keyboard_free_paid_limit_and_resume — 2회 후 비활성 및 세 번째 키 입력의 무효. |
| B-12-2-11 | P1 | 열림 | AUTO_PASS | 무료 리롤 (영구 스킬 적용) 이 첫 리롤에 무료로 적용된다 → 비용 없이 후보가 바뀐다 | test_augment_v22_manual_qa.gd::test_offer_reroll_keyboard_free_paid_limit_and_resume — 영구 스킬 1레벨, 첫 리롤 후보 변경과 무차감. |
| B-12-2-12 | P1 | 열림 | AUTO_PASS | 유료 리롤 비용이 표시되고 누르면 SP 가 차감된다 → 표시 비용과 차감 SP 가 같다 | test_augment_v22_manual_qa.gd::test_offer_reroll_keyboard_free_paid_limit_and_resume — 유료 3 SP 차감과 횟수 일치. 버튼 가격 표시 실기는 별도 항목. |
| B-12-2-13 | P1 | 열림 | AUTO_PASS | 리롤 후 이전에 안 보인 신규 후보가 우선 나온다 → 해당 회차에 처음 등장하는 유효 카드를 우선하고, 부족하면 이미 본 카드를 재사용한다 | test_augment_v22_round.gd::test_reroll_prefers_unseen_and_preserves_round_history — 시드 3개, 미등장 우선·고갈 후 재사용. |
| B-12-2-14 | P1 | 열림 | AUTO_PASS | SP 가 부족하면 유료 리롤이 막힌다 → 버튼 비활성 또는 부족 안내 | test_augment_v22_round.gd::test_reroll_reasons_and_failed_draw_keep_sp_and_use_count — SP 부족은 별도 사유로 거부. |
| B-12-2-15 | P1 | 열림 | AUTO_PASS | Esc 로 건너뛰면 확인 절차가 나오고, 확인하면 이번 획득 기회가 종료된다 → 미선택 카드는 이후 회차에 다시 등장할 수 있다 | test_augment_v22_card_b.gd::test_v22_visuals_keep_original_selection_and_skip_path; test_augment_v22_round.gd::test_skipping_allows_later_reappearance_but_held_cards_are_excluded — 확인·취소·종료 및 미선택 후보 재등장 허용. |
| B-12-2-16 | P0 | 열림 | AUTO_PASS | 선택창 중 저장 (던전 클리어 시점) 후 게임을 껐다 켜면 증강 후보가 그대로다 → 후보가 같다 | test_augment_v22_qa_fix.gd::test_offer_and_sleep_checkpoints — 체크포인트에서 제안 ID와 리롤 상태 일치. |
| B-12-2-17 | P0 | 열림 | AUTO_PASS | 같은 상태에서 리롤 횟수와 비용이 유지된다 → 남은 무료 리롤 · 다음 유료 비용 동일 | test_augment_v22_manual_qa.gd::test_offer_reroll_keyboard_free_paid_limit_and_resume — 무료 잔여량·사용량·다음 유료 가격 실제 로드. |
| B-12-2-18 | P1 | 열림 | AUTO_PASS | 한 번 고른 증강이 같은 판에서 다시 지급되지 않는다 → 보유 목록 중복 없음 | test_augment_v22_draw.gd::test_held_cards_are_excluded; test_augment_v22_round.gd::test_skipping_allows_later_reappearance_but_held_cards_are_excluded — 보유 카드가 후속 제안에서 제외된다. |
| B-12-2-19 | P1 | 열림 | PARTIAL | 최종 던전 클리어 시 증강 선택창이 나오지 않는다 → 엔딩 흐름으로 바로 간다 | test_story_gaps.gd::test_ac_12_3_last_dungeon_clear_ends_run — 마지막 던전 종료 흐름. 렌더링 또는 엔딩 장면 실제 전환 미검증. |
| B-12-2-20 | P1 | 열림 | PARTIAL | 게임오버 후 새 판을 시작하면 증강 보유가 0 이다 → 보유 목록이 비어 있다 | test_augment_v22_qa_fix.gd::test_fresh_game_and_legacy_save_keep_their_own_rules; test_game_over_flow.gd::test_floor_overflow_is_game_over_and_no_save_is_written — 일반 새 판과 게임오버를 별도로 실행. 실제 재시작 경유 보유 초기화는 미실행. |
| B-12-3-01 | P1 | 열림 | AUTO_PASS | [M01] 빈손의 자유 — 가방을 비운 상태로 걷기 → 이동 속도 25% 상승, 물건을 들면 사라짐 | test_augment_v22_manual_qa.gd::test_m01_empty_bag_changes_actual_movement_speed — 빈 가방과 보유 후 물리 이동 속도 차이 25%. |
| B-12-3-02 | P1 | 열림 | AUTO_PASS | [M02] 가벼운 발걸음 — 가방에서 선반으로 새 물건 적재 → 2초간 이동 20% 상승 | test_augment_v22_manual_qa.gd::test_m02_and_m05_store_trigger_and_expire_separately — 실제 신규 적재 첫 가속과 2초 종료. |
| B-12-3-03 | P1 | 열림 | AUTO_PASS | [M03] 도움닫기 — 2초 이상 계속 걷고 줍기 → 줍기 범위 50% 증가, 멈추면 리셋 | test_augment_v22_remaining.gd::test_m03_movement_pickup_stop_and_wall — 실제 이동·증가 거리 수거·정지/벽 판정. |
| B-12-3-04 | P1 | 열림 | PARTIAL | [M04] 바람의 주머니 — 걸으면서 물건 줍기 → 주변 물건 2개 추가 수거 (여유 칸 필요) | manual_qa_augment_actions.gd/M04 — 실제 픽업 +2. 걸음 충전은 픽스처로 지정, 가방 가득 찬 케이스 미검증. |
| B-12-3-05 | P1 | 열림 | AUTO_PASS | [M05] 황금 동선 — 직전과 다른 선반에 적재 → 4초간 이동 40% 상승 (첫 선반은 기록만) | test_augment_v22_manual_qa.gd::test_m02_and_m05_store_trigger_and_expire_separately — 두 선반 실제 적재, 첫 선반 미가속 및 4초 종료. |
| B-12-3-06 | P1 | 열림 | PARTIAL | [M06] 질풍가도 — 걸어온 길 근처에서 직접 줍기 → 최근 3초 경로 반경의 물건 최대 5개 추가 | manual_qa_augment_actions.gd/M06 — 경로 픽스처와 실제 +5 수거. 최근 3초의 경계 이동은 미검증. |
| B-12-3-07 | P1 | 열림 | AUTO_PASS | [M07] 공간 도약 — 직접 수거로 가방을 가득 채움 → 마지막 적재 선반에 거리 무시 1회 적재, 성공하면 종료 | manual_qa_augment_actions.gd/M07 — 직접 가방 만차, 마지막 선반에 원격 적재 후 소모. |
| B-12-3-08 | P1 | 열림 | AUTO_PASS | [C01] 끼워 담기 — 물건 1개 줍기 → 같은 품목 주변 1개 추가 | test_augment_v22_qa_fix.gd::test_direct_mouse_and_space_apply_the_same_effects; manual_qa_augment_actions.gd/C01_space — 같은 품목 실제 +1, 두 직접 수거 경로. |
| B-12-3-09 | P1 | 열림 | PARTIAL | [C02] 만차 출발 — 직접 수거로 가방 가득 참 → 5초간 이동 30% 상승, 절반 이하로 줄면 재준비 | test_augment_v22_effects.gd::test_c02_bonus_only_while_timer_active — 타이머 활성 배율. 만차·절반 재충전의 인과 경로 미검증. |
| B-12-3-10 | P1 | 열림 | AUTO_PASS | [C03] 마지막 한 짐 — 가방에 1개만 남긴 상태에서 선반 적재 → 두 배 거리에서 적재 가능 | manual_qa_augment_ranges.gd/C03 — 보유 하나로 96px에서 실제 적재. |
| B-12-3-11 | P1 | 열림 | AUTO_PASS | [C04] 묶음 배송 — 가방에 든 품목과 같은 물건을 줍기 → 두 배 거리에서 줍기 가능 | test_augment_v22_qa_fix.gd::test_c04_applies_only_to_matching_direct_pickups — 동일 품목·범위·출처·마우스와 Space. |
| B-12-3-12 | P1 | 열림 | AUTO_PASS | [C05] 일괄 하역 — 가방에서 선반에 같은 물건 적재 → 같은 선반에 최대 4개 추가 적재 | manual_qa_augment_actions.gd/C05 — 직접 적재 1건 뒤 같은 물건 4개 자동 적재. |
| B-12-3-13 | P1 | 열림 | PARTIAL | [C06] 직송 계약 — 가방 가득 찬 상태에서 바닥 물건 클릭 (같은 품목 있는 선반에 빈칸 있음) → 바로 그 선반으로 이동, 실패 시 바닥 유지 | manual_qa_augment_actions.gd/C06 — 만차에서 성공 실제 적재. 대상 선반 불가 시 유지 미실행. |
| B-12-3-14 | P1 | 열림 | PARTIAL | [C07] 아공간 하역장 — 가방 가득 찬 상태에서 선반에 적재 → 주변 선반 2곳에 최대 8개 추가 적재 | manual_qa_augment_actions.gd/C07 — 가방 만차 실제 +8. 이웃 선반 분산과 포화 조합은 미실행. |
| B-12-3-15 | P1 | 열림 | AUTO_PASS | [O01] 분류의 미학 — 같은 물건이 있는 선반에 적재 → 거리 50% 증가 | manual_qa_augment_ranges.gd/O01 — 같은 물건이 있는 선반에 실제 72px 배치. |
| B-12-3-16 | P1 | 열림 | AUTO_PASS | [O02] 진열 완료 — 선반을 가득 채움 → 다음 줍기에서 2개 추가 (1회) | test_augment_v22_qa_fix.gd::test_shelf_edge_pickup_and_single_shelf_completion; test_augment_v22_qa_fix.gd::test_direct_mouse_and_space_apply_the_same_effects — 개별 선반 만차 승격 및 다음 수거 +2. |
| B-12-3-17 | P1 | 열림 | PARTIAL | [O03] 정리의 리듬 — 같은 선반에 연속 적재 (2회째부터) → 3초간 이동 25% 상승 | test_augment_v22_effects.gd::test_o03_streak_starts_on_second_store_to_same_shelf — 두 번째 적재 이벤트와 선반 변경 조건. 실제 속도와 시간 미실행. |
| B-12-3-18 | P1 | 열림 | AUTO_PASS | [O04] 전용 보관함 — 한 품목 2개 이상만 있는 선반에 같은 물건 적재 → 두 배 거리 | manual_qa_augment_ranges.gd/O04 — 동일 품목 두 개 선반에 96px 실제 배치. |
| B-12-3-19 | P1 | 열림 | AUTO_PASS | [O05] 정리의 정석 — 한 품목만 있는 선반에서 꺼내기 → 두 배 거리 | manual_qa_augment_ranges.gd/O05 — 동일 품목 선반에서 96px 실제 인출. |
| B-12-3-20 | P1 | 열림 | PARTIAL | [O06] 완벽한 진열 — 한 품목 3개 이상만 있는 선반 (칸 용량 4 이상) 에 멀리서 같은 물건 적재 → 거리 무관 적재 | manual_qa_augment_actions.gd/O06_remote — 단일 품목 3개, 원격 허용 판정. 원격 드롭 완료 미검증. |
| B-12-3-21 | P1 | 열림 | AUTO_PASS | [O07] 연결된 선반 — 가득 찬 선반에 적재 시도 (같은 품목 있는 다른 선반에 빈칸) → 가까운 다른 선반으로 우회 적재 | manual_qa_augment_actions.gd/O07 — 원래 선반이 찼을 때 일치하는 대체 선반에 실제 적재. |
| B-12-3-22 | P1 | 열림 | AUTO_PASS | [D01] 긴급 출동 — 요청이 시작됨 → 4초간 이동 35% 상승 | test_augment_v22_remaining.gd::test_d01_starts_with_real_request_and_combines_with_swift_delivery — 요청 발생→실제 속도 +35%, 4초 만료. |
| B-12-3-23 | P1 | 열림 | AUTO_PASS | [D02] 선배송 — 요청 물건을 미리 들고 요청 시작 → 배달 성공 후 다음 줍기에서 3개 추가 | test_augment_v22_remaining.gd::test_d02_d03_real_deliveries_consumption_and_failure — 요청 전 보유·배송 후 +3 및 지연/실패 음성 경로 제외. |
| B-12-3-24 | P1 | 열림 | AUTO_PASS | [D03] 업무 복귀 — 배달 성공 → 5초간 줍기 범위 60% 증가 | test_augment_v22_remaining.gd::test_d02_d03_real_deliveries_consumption_and_failure — 배송 완료·38px 수거·5초 만료. |
| B-12-3-25 | P1 | 열림 | AUTO_PASS | [D04] 정시 배송 — 제한시간 절반 안에 배달 성공 → 다음 적재에서 대상 선반에 최대 4개 추가 | test_augment_v22_remaining.gd::test_d04_time_boundary_and_a07_delivery_trigger; test_augment_v22_remaining.gd::test_late_delivery_does_not_give_d04_and_a07_has_six_item_cap — 정확히 절반과 그 이후의 실제 적재 차이. |
| B-12-3-26 | P1 | 열림 | PARTIAL | [D05] 배송 전용 통로 — 진행 중 요청 물건을 들고 걷기 → 이동 45% 상승, 배달 즉시 해제 | manual_qa_augment_actions.gd/D05_active; manual_qa_augment_actions.gd/D05_ends — 실제 요청/배달 및 +45% 보너스. 물리 이동 속도는 미측정. |
| B-12-3-27 | P1 | 열림 | PARTIAL | [D06] 아공간 택배망 — 일반 요청 물건을 선반에서 꺼냄 (보스·중간보스 아님) → 바로 배달 처리, 불가하면 일반 꺼내기 | manual_qa_augment_actions.gd/D06_live; manual_qa_augment_actions.gd/D06_boss_excluded — 일반 요청 전달과 최종 보스 인출. 중간보스와 전달 불가 분기 미확인. |
| B-12-3-28 | P1 | 열림 | AUTO_PASS | [D07] 단골 용사 — 배달 2회 연속 성공 → 다음 줍기 6개, 다음 적재 6개 추가 (각각 1회) | test_augment_v22_remaining.gd::test_d07_streak_break_save_restore_and_independent_rewards — 연속 성공, 타임아웃 리셋, 저장 복원 및 수거/적재 각 6개. |
| B-12-3-29 | P1 | 열림 | PARTIAL | [A01] 마력 회수 — 새 물건 5개 적재 → 남은 시간이 가장 긴 수동 스킬 (대시 제외) 쿨타임 2초 감소 | manual_qa_augment_actions.gd/A01 — 실제 적재 5개 후 적용 헬퍼로 2초 단축. 복수 스킬 최장 선택은 미실행. |
| B-12-3-30 | P1 | 열림 | AUTO_PASS | [A02] 잔류 마력 — 액티브 스킬 사용 → 다음 줍기에서 3개 추가 | test_augment_v22_qa_fix.gd::test_failed_cast_leaves_augment_state_untouched; test_augment_v22_qa_fix.gd::test_direct_mouse_and_space_apply_the_same_effects — 시전 성공만 충전, 실제 다음 수거 +3 포함. |
| B-12-3-31 | P1 | 열림 | AUTO_PASS | [A03] 마법 자석 — 새 물건 6개 직접 수거 → 다음 직접 줍기 범위 3배 (성공 시 소모) | manual_qa_augment_ranges.gd/A03 — 신규 6회 수거, 실제 72px 수거 및 소모. |
| B-12-3-32 | P1 | 열림 | PARTIAL | [A04] 마력 순환 — 서로 다른 수동 스킬 2종 사용 → 직전 스킬 남은 쿨타임 20% 감소 (쿨타임당 총 단축 40% 이내) | test_augment_v22_qa_fix.gd::test_failed_cast_leaves_augment_state_untouched — 실제 두 주문 20%. 반복 40% 상한 미검증. |
| B-12-3-33 | P1 | 열림 | AUTO_PASS | [A05] 마법진 각인 — 새 물건 8개 적재 → 선반 주변 바닥 물건 최대 3개 정리 적재 | test_augment_v22_manual_qa.gd::test_a05_triggers_on_eighth_direct_deposit; test_augment_v22_qa_fix.gd::test_shelf_edge_pickup_and_single_shelf_completion — 7회 무반응, 8회 최대 3개, 거리·용량 경계. |
| B-12-3-34 | P1 | 열림 | AUTO_PASS | [A06] 마법 도서관 — 새 물건 10개 적재 → 다음 바닥 클릭 1회로 같은 품목 최대 6개 (거리 무관) | test_augment_v22_manual_qa.gd::test_a06_tenth_deposit_arms_a_single_remote_pick — 9회 무반응, 10회 충전 후 원격 6개, 한 번 소모. |
| B-12-3-35 | P1 | 열림 | AUTO_PASS | [A07] 아공간 공명 — 배달 성공 → 다음 적재에서 가방 물건 최대 6개가 같은 품목 선반으로 이동 | test_augment_v22_remaining.gd::test_late_delivery_does_not_give_d04_and_a07_has_six_item_cap — 실제 배송 후 일치 선반에 최대 6개 및 중복 방지. |
| B-12-3-36 | P1 | 열림 | PARTIAL | [R01] 비상 근무 — 바닥 물건이 한계의 70% 이상 → 이동 25% 상승 | manual_qa_augment_actions.gd/R01 — 실제 바닥 수 70% 경계에서 보너스 값. 이동 거리 자체는 미검증. |
| B-12-3-37 | P1 | 열림 | AUTO_PASS | [R02] 낙하물 회수 — 쓰러져 떨어진 물건 줍기 → 같은 사고 물건 3개 추가 | manual_qa_augment_actions.gd/R02 — 같은 사고의 물건 실제 +3. |
| B-12-3-38 | P1 | 열림 | AUTO_PASS | [R03] 구조 신호 — 요청 남은 시간 25% 이하 → 요청 물건을 두 배 거리에서 꺼냄 | test_augment_v22_remaining.gd::test_r03_inventory_entry_and_taking_at_real_range — 요청 항목 96px 실제 인출, 97px 및 비대상 거부. |
| B-12-3-39 | P1 | 열림 | AUTO_PASS | [R04] 긴급 복구 — 쓰러진 물건을 선반에 적재 → 같은 사고 물건 최대 3개 추가 적재 | manual_qa_augment_actions.gd/R04 — 같은 사고 추가 적재 3개. 다른 사고 물건 가방 유지. |
| B-12-3-40 | P1 | 열림 | AUTO_PASS | [R05] 비상 정리반 — 바닥 물건 70% 이상 상태에서 선반에 적재 → 3개 추가 적재 (자가 발동 허용, 추가 적재가 다시 발동하지 않음) | manual_qa_augment_actions.gd/R05_no_recursion — 70% 넘긴 바닥에서 실제 추가 적재 3개 및 직접 행동 1회. |
| B-12-3-41 | P1 | 열림 | AUTO_PASS | [R06] 최후의 야근 — 바닥이 한계를 넘김 → 8초 정리 기회 (판당 1회), 바닥 기준 이하 + 직접 적재 1회면 생존 | test_augment_v22_qa_fix.gd::test_r06_holds_and_delivers_one_intake; test_augment_v22_effects.gd::test_r06_last_chance_once_per_run — 실제 초과·적재·복귀에 더해 8초 및 판당 1회 검사. |
| B-12-3-42 | P1 | 열림 | PARTIAL | [R07] 재난 복구 매뉴얼 — 쓰러진 물건을 직접 줍기 → 원래 선반 빈칸으로 복귀 (사고당 최대 8개) | manual_qa_augment_actions.gd/R07 — 성공 경로는 원래 선반 복구. 사고당 8 상한 및 포화 미확인. |
| B-12-4-01 | P1 | 열림 | NOT_TESTED | A01 대시 쿨타임 감소 제외 → 대시 쿨타임이 줄지 않는다 | A01 차감 선택에서 대시만 또는 대시가 최장인 쿨타임을 주입하지 않음. |
| B-12-4-02 | P1 | 열림 | PARTIAL | A01 대시만 보유한 경우 후보에서 제외 → 선택창에 A01 이 안 나온다 | test_augment_v22_draw.gd::test_blocked_cards_are_excluded — blocked 목록 자체만 주입. 대시만 보유 UI 후보 미실행. |
| B-12-4-03 | P1 | 열림 | PARTIAL | A03 직접 줍기에만 범위 증가 적용 → 자동 줍기에는 범위 증가가 없다 | manual_qa_augment_actions.gd/auto_pick_distance_source; manual_qa_augment_ranges.gd/A03 — 자동으로 직접 충전을 소모하지 않음을 확인. 자동 줍기는 거리 무관이어서 동일 거리 효과 비교는 분리. |
| B-12-4-04 | P1 | 열림 | PARTIAL | A03 자동 줍기 범위 증가 제외 → 자동 줍기 (스킬) 가 기존 범위로 동작한다 | manual_qa_augment_actions.gd/auto_pick_distance_source — 자동 줍기의 거리 무관 동작·출처는 확인. 구형 설명의 자동 줍기 범위 규칙은 별도. |
| B-12-4-05 | P1 | 열림 | AUTO_PASS | A03 직접 수거 실패 시 충전 유지 → 범위 밖 실패 후에도 다음 줍기에서 3배가 남는다 | manual_qa_augment_actions.gd/A03_fail_keeps_charge; manual_qa_augment_actions.gd/A03_success_spends — 범위 밖 실패 뒤 충전 보존 후 실제 성공에 소모. |
| B-12-4-06 | P1 | 열림 | PARTIAL | A04 수동 스킬 2종 미만 보유 시 후보에서 제외 → 선택창에 A04 가 안 나온다 | test_augment_v22_draw.gd::test_blocked_cards_are_excluded — blocked 부정 후보는 확인. 1→2 스킬 경계 전환의 실제 화면 미실행. |
| B-12-4-07 | P1 | 열림 | PARTIAL | D06 보스 및 중간보스 요청 적용 제외 → 보스·중간보스 요청 물건은 일반 꺼내기만 된다 | manual_qa_augment_actions.gd/D06_boss_excluded — 최종 보스 제외만 실행. 중간보스 미실행. |
| B-12-4-08 | P1 | 열림 | AUTO_PASS | M07 마지막 직접 적재 선반 기준 동작 → 가장 최근에 적재한 선반에서 원격 1회 적재된다 | manual_qa_augment_actions.gd/M07 — 마지막 적재 선반 기준으로 실제 원격 적재 한 번. |
| B-12-4-09 | P1 | 열림 | PARTIAL | M07 저장 및 복원 후 기준 선반 유지 → 저장 후 재실행해도 기준 선반이 같다 | 2차 QA: `test_stock_phase2.gd::test_m07_reference_shelf_survives_run_dict_round_trip` 으로 실행 중 사전 왕복만 확인. 실제 세이브 파일 재실행 및 원격 적재 화면은 미확인. |
| B-12-4-10 | P1 | 열림 | AUTO_PASS | R05 위험 상태 자가 발동 허용 → 바닥을 일부러 많이 두고 적재해도 3개 추가가 된다 | manual_qa_augment_actions.gd/R05_no_recursion — 바닥을 채운 픽스처에서 자동 추가 적재 작동. |
| B-12-4-11 | P1 | 열림 | AUTO_PASS | R05 보조 적재를 통한 재귀 발동 방지 → 추가로 넣은 물건이 다시 추가 적재를 부르지 않는다 | manual_qa_augment_actions.gd/R05_no_recursion — 추가 수량이 다시 추가 적재를 부르지 않음. |
| B-12-4-12 | P1 | 열림 | PARTIAL | R06 발동 중 8초간 신규 입고 및 던전 진행 정지 → 8초 동안 타이머 · 요청 · 입고가 멈춘다 | test_augment_v22_qa_fix.gd::test_r06_holds_and_delivers_one_intake — 전투 시계·입고 정지. 활성 요청의 시간 변화까지 동시 검증 안 함. |
| B-12-4-13 | P1 | 열림 | PARTIAL | R06 발동 중 이동 및 창고 정리 가능 → 8초 안에 이동하고 선반에 넣을 수 있다 | test_augment_v22_qa_fix.gd::test_r06_holds_and_delivers_one_intake — 실제 적재로 회복. 방향키 물리 이동은 미주입. |
| B-12-4-14 | P0 | 열림 | PARTIAL | R06 성공 및 실패 처리 정상 동작 → 생존 시 진행 재개, 시간 초과 시 기존 패배 처리 | test_augment_v22_qa_fix.gd::test_r06_holds_and_delivers_one_intake — 생존 분기는 확인. 8초 초과 패배 분기 이번 실행 미확인. |
| B-12-4-15 | P0 | 열림 | AUTO_PASS | R06 보류된 입고 중복 및 유실 방지 → 정지 해제 후 입고 물건 수가 맞고 없어지거나 두 번 들어오지 않는다 | test_augment_v22_qa_fix.gd::test_r06_holds_and_delivers_one_intake — 보류 입고 수량과 정지 해제 후 단일 입고. |
| B-12-4-16 | P1 | 열림 | AUTO_PASS | R06 판당 1회 제한 → 같은 판에서 두 번째 발동이 없다 | test_augment_v22_effects.gd::test_r06_last_chance_once_per_run — 같은 판에서 실제 시작 훅 두 번째 거부. |
| B-12-4-17 | P0 | 열림 | PARTIAL | 동일 아이템 재수거 및 재적재를 통한 반복 충전 방지 → 같은 물건을 꺼냈다 넣어도 A01 · A03 · A05 · A06 충전이 늘지 않는다 | test_augment_v22_qa_fix.gd::test_shelf_edge_pickup_and_single_shelf_completion; test_augment_v22_manual_qa.gd::test_a05_triggers_on_eighth_direct_deposit — O02 재적재·A05 신규/보조 구분. A01/A03/A05/A06 각각 반복 행동 전수 미실행. |
| B-12-4-18 | P0 | 열림 | PARTIAL | 저장 및 복원 후 아이템별 최초 행동 기록 유지 → 저장 후 재실행해도 이미 센 물건은 다시 세지 않는다 | test_augment_v22_qa_fix.gd::test_sold_uid_high_watermark_survives_repeated_resume — UID와 기록 반복 복원. 같은 아이템으로 각 개별 증강을 재실행하지 않음. |
| B-12-4-19 | P0 | 열림 | PARTIAL | 자동화 및 증강 효과에 의한 무한 연쇄 방지 → 자동 정리 · 증강 추가 처리가 끝없이 반복되지 않는다 | manual_qa_augment_actions.gd/R05_no_recursion; test_augment_v22_qa_fix.gd::test_a06_auxiliary_pickups_do_not_charge_a03 — 대표 위험 조합은 루프 없음. 자동화 전 조합 미실행. |
| B-12-5-01 | P3 | 열림 | HUMAN_REQUIRED | 기동 집중 빌드 (M01 · M02 · M03 · M05 · M07) → 이동이 빨라지고 게임이 과하게 쉬워지지 않는다 | 기동 조합의 플레이 체감 및 난이도 평가는 사람에게 남긴다. 객관 조건은 개별 증강 ID 및 B-12-5의 조합 검증 참조. |
| B-12-5-02 | P3 | 열림 | HUMAN_REQUIRED | 운반 집중 빌드 (C01 · C02 · C03 · C07) → 한 번에 많이 옮기고 흐름이 자연스럽다 | 운반 조합의 플레이 체감 및 난이도 평가는 사람에게 남긴다. 객관 조건은 개별 증강 ID 및 B-12-5의 조합 검증 참조. |
| B-12-5-03 | P3 | 열림 | HUMAN_REQUIRED | 정리 집중 빌드 (O01 · O03 · O05 · O06) → 선반 정리 흐름이 개선된다 | 정리 조합의 플레이 체감 및 난이도 평가는 사람에게 남긴다. 객관 조건은 개별 증강 ID 및 B-12-5의 조합 검증 참조. |
| B-12-5-04 | P3 | 열림 | HUMAN_REQUIRED | 배송 집중 빌드 (D01 · D02 · D03 · D07) → 배달 반복 시 보상 체감이 있다 | 배송 조합의 플레이 체감 및 난이도 평가는 사람에게 남긴다. 객관 조건은 개별 증강 ID 및 B-12-5의 조합 검증 참조. |
| B-12-5-05 | P3 | 열림 | HUMAN_REQUIRED | 마법 집중 빌드 (A01 · A03 · A04 · A06) → 스킬 쿨타임과 줍기가 잘 맞물린다 | 마법 조합의 플레이 체감 및 난이도 평가는 사람에게 남긴다. 객관 조건은 개별 증강 ID 및 B-12-5의 조합 검증 참조. |
| B-12-5-06 | P3 | 열림 | HUMAN_REQUIRED | 위기 집중 빌드 (R01 · R05 · R06 · R07) → 바닥이 많을 때 체감 효과가 있다 | 위기 조합의 플레이 체감 및 난이도 평가는 사람에게 남긴다. 객관 조건은 개별 증강 ID 및 B-12-5의 조합 검증 참조. |
| B-12-5-07 | P1 | 열림 | NOT_TESTED | 기동 + 운반 조합 → 이동과 적재 효과가 겹쳐도 깨지지 않는다 | 해당 조합으로 반복 플레이 및 전체 종료 분기를 미실행. |
| B-12-5-08 | P1 | 열림 | PARTIAL | 정리 + 마법 조합 → 정리 효과와 충전이 함께 동작한다 | manual_qa_augment_actions.gd/R05_no_recursion; manual_qa_augment_actions.gd/auto_sort_source — A05/A06 및 R05 표본. 요구 목록 전체 조합 미실행. |
| B-12-5-09 | P1 | 열림 | NOT_TESTED | 배송 + 위기 조합 → 요청 중 바닥 효과가 정상 발동된다 | 해당 조합으로 반복 플레이 및 전체 종료 분기를 미실행. |
| B-12-5-10 | P1 | 열림 | PARTIAL | 자동화 영구 스킬 + 추가 수거 증강 조합 → 자동 줍기와 추가 수거가 중복 과다 없이 동작한다 | manual_qa_augment_actions.gd/R05_no_recursion; manual_qa_augment_actions.gd/auto_sort_source — 직접과 자동 수거의 출처를 분리해 실행. 같은 조합으로 장시간 중복 횟수 확인 안 함. |
| B-12-5-11 | P1 | 열림 | PARTIAL | 자동화 영구 스킬 + 추가 적재 증강 조합 → 자동 정리와 추가 적재가 중복 과다 없이 동작한다 | manual_qa_augment_actions.gd/R05_no_recursion; manual_qa_augment_actions.gd/auto_sort_source — C05 뒤 실제 자동 정리 직접 카운트 고정. 다른 적재 증강 및 장시간 조건 미실행. |
| B-12-5-12 | P1 | 열림 | NOT_TESTED | 에픽 증강 다수 보유 시 정상 동작 → 오류 · 멈춤 없이 진행된다 | 해당 조합으로 반복 플레이 및 전체 종료 분기를 미실행. |
| B-12-5-13 | P0 | 열림 | PARTIAL | 여러 증강 동시 발동 시 아이템 중복 및 유실 없음 → 화면 물건 수와 창고 물건 수가 맞는다 | manual_qa_augment_actions.gd/R05_no_recursion; manual_qa_augment_actions.gd/auto_sort_source — 대표 A05/R05와 직접 집계는 검증. 모든 동시 발동 상황의 수량 보존은 미실행. |
| B-12-5-14 | P3 | 열림 | HUMAN_REQUIRED | 과도한 자동화로 직접 조작이 불필요해지는지 확인 → 직접 조작이 의미 있게 남는다 | 자동화가 직접 조작의 재미를 대체하는지 두 판에서 비교. |
| B-12-5-15 | P2 | 열림 | HUMAN_REQUIRED | 후반부 대량 아이템 환경에서 프레임 저하 없음 → 체감 끊김이 없다 | 후반 실제 PC에서 대량 아이템 체감 프레임 및 환경 기록. |
| B-12-6-01 | P2 | 열림 | HUMAN_REQUIRED | 카드 간격 및 정렬이 어색하지 않다 | 정렬의 인상은 평가 보류. 카드 경계와 실제 캡처는 manual_qa_native.gd/07~09. |
| B-12-6-02 | P2 | 열림 | HUMAN_REQUIRED | 증강 이름과 설명이 읽기 쉽다 | 42종 글자 영역은 자동 확인. 독자가 느끼는 가독성은 별도 평가. |
| B-12-6-03 | P2 | 열림 | AUTO_PASS | 긴 설명이 줄바꿈되고 잘리지 않는다 | test_augment_v22_card_b.gd::test_all_card_names_and_descriptions_fit — 42종 실제 이름/설명 구성 및 영역 확인. |
| B-12-6-04 | P2 | 열림 | AGENT_PASS | 일반 · 레어 · 에픽 등급이 색으로 구분된다 | manual_qa_native.gd/07~09 — 세 등급 실제 프레임 및 등급 문구. |
| B-12-6-05 | P2 | 열림 | AGENT_PASS | 마우스 호버 및 선택 피드백이 있다 | manual_qa_native.gd/MOUSE_HOVER 및 09-epic-16x10 — 마우스 호버 이동과 실제 클릭 선택, 키보드 취소 확인. |
| B-12-6-06 | P2 | 열림 | HUMAN_REQUIRED | 리롤 버튼과 SP 비용이 한눈에 보인다 | 3 SP와 입력 동작은 회귀/렌더링 확인. 비용의 상대적 인지성 평가 보류. |
| B-12-6-07 | P2 | 열림 | PARTIAL | 무료 리롤 잔여 횟수가 표시된다 | test_augment_v22_manual_qa.gd::test_offer_reroll_keyboard_free_paid_limit_and_resume — 무료 사용량과 비용 정상. 무료 잔여 수의 실기 캡처 미실행. |
| B-12-6-08 | P2 | 열림 | NOT_TESTED | 보유 증강을 쉽게 확인할 수 있다 | 보유 증강 확인 동선 및 발견성 미평가. |
| B-12-6-09 | P2 | 열림 | AGENT_PASS | 해상도 및 화면 비율 변경 시 레이아웃이 유지된다 (1280x720 비율) | manual_qa_native.gd/07~09 — 1280×720·1536×864·16:10 창의 1440×810 뷰포트. |
| B-12-6-10 | P2 | 열림 | HUMAN_REQUIRED | 증강 선택 전후 게임 흐름이 자연스럽다 | 수면·HUD 복귀는 자동/실기 확인. 전후 흐름의 자연스러움은 평가 보류. |
| B-12-9-01 | P3 | 열림 | OUT_OF_SCOPE | 던전 클리어 기반 증강 획득 유지 여부 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-02 | P3 | 열림 | OUT_OF_SCOPE | 경험치 기반 증강 획득 방식 검토 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-03 | P3 | 열림 | OUT_OF_SCOPE | 증강 등급별 등장 확률 조정 여부 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-04 | P3 | 열림 | OUT_OF_SCOPE | 리롤 횟수 및 비용 조정 여부 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-05 | P3 | 열림 | OUT_OF_SCOPE | 증강 획득에 따른 등급별 환생 보상 폐지 최종 확정 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-06 | P3 | 열림 | OUT_OF_SCOPE | 개별 증강 효과 및 수치 조정 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-07 | P3 | 열림 | OUT_OF_SCOPE | 증강 선택창 UI 폴리싱 확정 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-08 | P3 | 열림 | OUT_OF_SCOPE | 증강 아이콘 42종 제작 확정 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-09 | P3 | 열림 | OUT_OF_SCOPE | 영구 스킬 및 증강 통합 밸런스 확정 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-10 | P3 | 열림 | OUT_OF_SCOPE | 0.19.0 버전 업데이트 여부 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| B-12-9-11 | P3 | 열림 | OUT_OF_SCOPE | master 병합 승인 | 과거 결정 목록. 최신 기획 의견은 B-12-7/B-14에 기록. |
| M-019-01 | P0 | 열림 | BLOCKED | 배포 빌드. 격리 PC 프로필에서 배포 실행 파일을 열고 메뉴 → 새 게임 → 첫 던전과 증강 선택 → 종료·이어하기를 실행한다. 치명 오류 없이 화면, 입력, 파일 저장과 불러오기가 작동해야 한다. 에디터 실행으로 대체하지 않는다. | 실행 가능한 Godot export preset/template 없음. Windows 환경 실기는 PC에서 필요. |
| M-019-02 | P0 | 열림 | PARTIAL | 구형 저장과 V2.2 저장 호환. 두 버전의 테스트용 복제본을 새 게임 전에 각각 이어한다. 구형 판은 기존 증강 체계, V2.2 판은 같은 후보·횟수·수면과 보유 증강을 유지한다. 영구 스킬·SP·도감·환생 기록이 바뀌지 않는다. | test_augment_v22_qa_fix.gd::test_fresh_game_and_legacy_save_keep_their_own_rules; test_augment_v22_qa_fix.gd::test_offer_and_sleep_checkpoints — 구형과 신규 판의 격리 픽스처·후보·수면. 실제 과거 배포판 파일 및 두 버전 영구 상태 전체 미검증. |
| M-019-03 | P0 | 열림 | PARTIAL | 수면 중 종료. 첫 증강을 확정한 뒤 남은 수면 시간을 적고 정상 종료 후 이어한다. 완료한 제안이 다시 열리지 않고 남은 수면과 마을 인계 순서가 유지된다. 별도 복제 프로필에서만 프로세스 강제 종료도 시도해 마지막 체크포인트와 데이터 손실 유무를 기록한다. | test_augment_v22_qa_fix.gd::test_offer_and_sleep_checkpoints — 저장 정상 복원 검증. 별도 프로세스 정상 종료 및 강제 종료 시나리오 미실행. |
| M-019-04 | P1 | 열림 | PARTIAL | 일반 신규 판. 디버그를 켜지 않고 첫 던전을 끝낸다. B안 V2.2 선택창에서 마우스와 방향키·Enter를 각각 사용한다. 선택 또는 건너뛰기 뒤 수면·마을·다음 던전으로 한 번씩 이어지고 창고 진행 HUD가 복원된다. | test_augment_v22_manual_qa.gd::test_offer_selection_keeps_sp_and_releases_hud; test_dungeon_ui.gd::test_dungeon_ui_runs_to_village_handoff — 일반 종료/선택/수면/HUD 경로와 마을 인계 별도 확인. 실제 1판의 마우스·키보드 교차 전수는 미실행. |
| M-019-05 | P2 | 열림 | HUMAN_REQUIRED | 실사용 환경의 B안. 1280×720·1536×864 및 16:10 등 실제 화면에서 창·전체화면을 전환한다. 3등급, 전용 아이콘, 장문·수치 강조, 포커스, 리롤·넘기기, HUD 복원 및 다른 화면과의 디자인 일관성을 확인한다. 이미 자동·개발자 검증한 항목도 해당 PC에서 직접 확인한다. | 실사용 디스플레이에서 그래픽 모드·디자인 통일성 평가. 개발자 창 4종은 별도 검증. |
| M-019-06 | P2 | 열림 | PARTIAL | ESC 취소 안내. ESC 한 번으로 금색 확인 문구와 확인/취소 키 안내를 본다. 좌우 또는 A/D로 취소하면 기본 안내가 돌아온다. 다음에 ESC 후 Enter 또는 넘기기 버튼으로 확정한다. 카드 선택·수면 진행에 중복 입력이 발생하면 기록한다. | manual_qa_native.gd/SKIP_CANCEL·HUD_RESTORE — 실제 ESC 진입·키 취소·Enter 선택은 확인. 실제 창에서 ESC 후 건너뛰기 확정은 미실행. 자동 B-12-2-15 참고. |
| M-019-07 | P3 | 열림 | HUMAN_REQUIRED | 첫 증강과 선택 주기. 첫 획득까지 시간과 중간 간격을 기록하고, 세 후보 가운데 고민할 이유가 있었는지와 선택 직후 효과 체감에 각각 1~5점을 준다. | 기획자의 체감과 비교 의견을 B-14에 기록. |
| M-019-08 | P3 | 열림 | HUMAN_REQUIRED | 두 판에서 선택 패턴을 비교한다. 선택이 플레이 방식에 준 변화, 특정 계열만 고르게 되는지, 리롤 동기·비용, 스킵 필요성, 영구 스킬과의 차이를 1~5점과 함께 기록한다. | 기획자의 체감과 비교 의견을 B-14에 기록. |
| M-019-09 | P3 | 열림 | HUMAN_REQUIRED | 중후반 체감. 자동화가 직접 조작과 정리의 재미에 미치는 영향, 난이도 상승, 게임오버 원인의 납득도와 다른 조합 재도전 의향에 1~5점을 준다. 판 시간을 30~40분 목표와 비교한다. | 기획자의 체감과 비교 의견을 B-14에 기록. |
| M-019-10 | P3 | 열림 | HUMAN_REQUIRED | 획득 방식 의견. 실제 던전 클리어 방식에서 느낀 장단점을 기록하고 경험치 기반 지급 방식의 적절성을 의견으로 남긴다. 경험치 지급은 별도 기능 검증 대상이 아니다. | 기획자의 체감과 비교 의견을 B-14에 기록. |

## 복합 항목 하위 추적

| 하위 ID | 상태 | 분리된 조건 |
| --- | --- | --- |
| B-12-6-02.O | AUTO_PASS | 42종 텍스트 영역 측정 (test_augment_v22_card_b.gd::test_all_card_names_and_descriptions_fit) |
| B-12-6-02.H | HUMAN_REQUIRED | 실제 읽기 편한 정도 |
| B-10-1-10.O | AUTO_PASS | 활성 요청/일시정지/종료의 사이렌 상태 (test_settings.gd::test_siren_follows_active_quest) |
| B-10-1-10.H | HUMAN_REQUIRED | 사이렌 루프의 실제 이음새와 음량 |
| B-10-1-11.O | AUTO_PASS | 실패 신호에서만 효과음 호출 (test_settings.gd::test_fail_sound_only_on_failed_quest) |
| B-10-1-11.H | HUMAN_REQUIRED | 실제 소리와 중복 청취 확인 |
| M-019-05.O | AGENT_PASS | 대표 레이아웃과 등급 렌더링 (manual_qa_native.gd/07~09) |
| M-019-05.H | HUMAN_REQUIRED | 실제 PC 전체화면과 디자인 통일성 |

하위 ID는 원문 ID 집계에 중복 합산하지 않는다.
