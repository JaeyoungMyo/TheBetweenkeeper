# FONT-07-03 노드별 글꼴 표 (old → 제안 new)

- 기준: 코드 읽기 전용 조사 (claude/font-07-03, 증강 하한 15px 반영 후)
- 현재 상태: **모든 노드가 기본 글꼴 (메이플스토리 Bold) 을 씀.** Light 는 코드 어디에서도 쓰지 않는다.
- 'old' = 현재 코드 값, 'new' = 권고안 (설백 범위 + 대표 권고 3·4번). 'new' 는 아직 적용 전이다.
- 자동 축소 하한: 현재 1px 까지 줄어듦 → 권고 3번에 따라 **하한 15px** 로 바꾸고, 안 맞으면 강제 잘림 없이 줄바꿈/검수 대상으로 남긴다.

## 1. 메인 메뉴·설정·스킬·도감

| 노드 | 파일 | old (크기 / 굵기 / 외곽선 / 축소 하한) | new (크기 / 굵기) | 비고 |
|---|---|---|---|---|
| 메인 메뉴 캡션 | main_menu_row.gd | 22 / Bold / – / 1px | 22 / Bold / 하한 15 | 중복 embolden 은 0ca9677 에서 제거 |
| 설정 제목 | settings_panel.gd:63 | 34 / Bold | 26–34 / Bold | 설백 범위 |
| 설정 힌트 | settings_panel.gd:68 | 14 / Bold | 15 / Light | 하한 15 |
| 설정 항목 이름 | settings_panel.gd:321, 373 | 22 / Bold | 20–22 / Bold | 버튼·항목 |
| 설정 항목 값 | settings_panel.gd:338 | 24 / Bold | 24 / Bold | 주요 수치 |
| 설정 안내 | settings_panel.gd:522 | 15 / Bold | 15 / Light | 보조 |
| 스킬 판 이름 (plaque) | skill_panel.gd:243 | 30 / 15 / 20 / 1px | 20–24 / Bold / 하한 15 | 1px 축소 → 하한 15 |
| 스킬 상세 이름 | skill_panel.gd:576 | 30 / Bold / 1px | 24 / Bold / 하한 15 | 축소 하한 |
| 스킬 상세 상태 | skill_panel.gd:576 | 15 / Bold | 15 / Light | 보조 |
| 스킬 상세 본문 | skill_panel.gd:576 | 20 / Bold | 18–20 / Light | 본문 |
| 스킬 구매 버튼 | skill_panel.gd:573 | 23 / Bold / 1px | 22 / Bold / 하한 15 | 버튼 |
| 스킬 초기화 버튼 | skill_panel.gd:527 | 18 / Bold / 1px | 18 / Bold / 하한 15 | 버튼 |
| 스킬 초기화 라벨 | skill_panel.gd:531 | 14 / Bold / 1px | 15 / Light / 하한 15 | 보조 |
| 도감 버튼 | codex_panel.gd:108 | 18 / Bold | 18 / Bold | 버튼 |
| 도감 라벨 | codex_panel.gd:493 | 인자 값 | 본문 18 / Light | 호출부 기준 |
| 일시정지 메뉴 | pause_menu.gd:56, 68 | 인자 값 / 20 / Bold | 20 / Bold | 버튼 |
| 활성 스킬 슬롯 | active_skill_slot.gd:110 | 16 / Bold | 16 / Light | 보조 |
| 가방 창 | inventory_window.gd:131 | 인자 값 (기본 0 = 기본 크기) | 호출부별 | 확인 필요 |

## 2. 증강·성장·엔딩

| 노드 | 파일 | old | new | 비고 |
|---|---|---|---|---|
| 증강 카드 설명 | augment_offer_card.gd:70–85 | 19 시작, 14–19 축소 (하한 14, 맞지 않으면 14) | 19 시작, 하한 **15** (반영 완료) | 설명 Light 전환은 측정 후 |
| 증강 카드 제목·수치 | augment_offer_card.gd:159 | 인자 값 | 이름 20–24 Bold / 수치 18–24 Bold | 실제 캡처 필요 |
| 성장 창 제목 | growth_ui.gd:226 | 22 / Bold | 22 / Bold | 제목 |
| 성장 창 이름 | growth_ui.gd:442 | 20 / Bold | 20–24 / Bold | 이름 |
| 성장 창 선택지 | growth_ui.gd:351–359 | 인자 값 | 본문 18 / Light | 호출부 확인 필요 |
| 엔딩 제목 | ending.gd:76 | 40 / Bold | 32–40 / Bold | 엔딩팀 확인 후 |
| 엔딩 점 | ending.gd:67 | 28 / Bold | 28 / Bold | 장식 |
| 엔딩 크레딧 | ending.gd:114 | 24 / Bold | 24 / Bold / 본문은 Light | 엔딩팀 확인 후 |
| 엔딩 선택 확인 | ending_choice.gd:100 | 20 / Bold | 20 / Bold | 버튼 |
| 엔딩 선택지 버튼 | ending_choice.gd:121 | 17 / Bold | 18 / Bold | 버튼 |
| 엔딩 선택 라벨 | ending_choice.gd:164 | 인자 값 | 호출부 확인 필요 | – |
| 새 게임 확인 제목 | new_game_confirm.gd:40 | 24 / Bold | 24 / Bold | 제목 |

## 3. 던전·저장고·프롤로그

| 노드 | 파일 | old (크기 / 외곽선) | new | 비고 |
|---|---|---|---|---|
| 던전 진행 바 제목 | dungeon_progress_bar.gd:63 | 15 / Bold | 20 / Bold | 설백 범위 |
| 던전 진행 바 페이즈 | dungeon_progress_bar.gd:69 | 20 / Bold | 20 / Bold | 유지 |
| 던전 진행 바 정보 | dungeon_progress_bar.gd:63, 70 | 13 / Bold, 16 / Bold | 16 / Light | 13px Bold 가독성 낮음 |
| 던전 HUD 라벨 | dungeon_ui.gd:986 | 18 / 외곽선 6 | 18 / Bold / 외곽선 6 | 유지 |
| 던전 배너 | dungeon_ui.gd:1162, 1165 | 36 / 외곽선 6 | 32–36 / Bold / 외곽선 6 | 설백 범위 |
| 던전 마을 귀환 버튼 | dungeon_ui.gd:1214 | 18 / Bold | 18 / Bold | 버튼 |
| 저장고 요청 제목 | storage_room.gd:156 | 22 / Bold | 22 / Bold | 제목 |
| 저장고 요청 본문 | storage_room.gd:157 | 18 / Bold | 18 / Light | 본문 |
| 저장고 요청 대상 | storage_room.gd:158 | 16 / Bold | 16 / Light | 보조 |
| 저장고 제한 없음 | storage_room.gd:159 | 14 / Bold | 15 / Light | 하한 15 |
| 저장고 메시지 | storage_room.gd:370 | 20 / Bold | 20 / Bold | 메시지 |
| 저장고 목록 라벨 | storage_room.gd:1583 | 13 / Bold | 15 / Light | 13px Bold → 하한 15 |
| 저장고 안내 라벨 | storage_room.gd:1620, 1623 | 18 / 외곽선 5 | 18 / Bold / 외곽선 5 | 유지 |
| 프롤로그 라벨 | prologue_player.gd:164–167 | 인자 값 / 외곽선 6 | 굵기·외곽선 **프롤로그팀 협의** | 직접 변경 금지 |

## 4. 측정 · 미정 항목

| 항목 | 상태 |
|---|---|
| 타이머 폭 (00:00~100:00) | 18px 기준 47–61px, 24px 기준 63–81px (측정 완료). 고정 폭 영역은 아직 미적용 |
| 글리프 ✔ ✦ ➜ ↳ – ◈ ▦ ─ | 대체 출처 미확인. 표에 포함하지 않음 |
| 인자 값으로 받는 노드 (표 ※) | 호출부를 더 읽어야 확정 가능 |
| 엔딩·프롤로그·튜토리얼 | 타 팀 소관. 배치·굵기 변경은 협의 후 |

## 5. 적용 결과 (2026-12-16, claude/font-07-03)

| 노드 | 적용 전 | 적용 후 | 파일 |
|---|---|---|---|
| 메인 메뉴 캡션 자동 축소 하한 | 1px | 15px | main_menu_row.gd |
| 스킬 자동 축소 공통 하한 (_fit_text) | 1px | 15px | skill_panel.gd |
| 스킬 구매 버튼 | 23 | 22 | skill_panel.gd |
| 스킬 상세 이름 | 30 | 24 | skill_panel.gd |
| 설정 힌트 | 14 | 15 | settings_panel.gd |
| 저장고 목록 라벨 | 13 | 15 | storage_room.gd |

- 하한 15px 에서도 안 맞는 경우: 잘리지 않고 15px 로 두며, 검수 대상으로 남긴다.
- 검증: TEST_ONLY=skill tests=30 failed=0 / verify_all general 588·0, save_safety 91·0, scene_chain 17·0
- **적용 안 함 (보류)**: Light 굵기 전환 (실제 캡처 후 판단), 엔딩·프롤로그·튜토리얼 진행 바 (타 팀 소관), 인자 값 노드 (호출부 확인 필요), 타이머 고정 폭, 실제 화면 캡처 (증강·정산 등)

## 6. Light 굵기 전환 적용 (2026-12-16)

| 노드 | 굵기 | 파일 |
|---|---|---|
| 설정 힌트, 설정 안내 | Light | settings_panel.gd |
| 스킬 상세 상태·본문, 스킬 초기화 라벨 | Light | skill_panel.gd (이름 24 은 Bold 유지) |
| 활성 스킬 슬롯 | Light | active_skill_slot.gd |
| 저장고 요청 본문·대상·제한 없음 (22 제목 제외), 목록 라벨 | Light | storage_room.gd |
| 증강 카드 설명 | Light | augment_offer_card.gd |
| `FontService.use_light()` 헬퍼 | light 원본이 없으면 Bold 유지 | font_service.gd |

- 보류: 도감 라벨 (범위 불명확), 던전 진행 바 (지누팀 소관), 엔딩·프롤로그 (타 팀).
- 검증: augment 74/0, skill 30/0, storage 10/0, settings 16/0, verify_all general 588/0, save_safety 91/0, scene_chain 17/0.
- 미검증: Light 적용 후 **실제 화면 가독성 캡처는 아직 없음** (설백 재검수 필요).

## 7. Light 적용 후 캡처 결과 (2026-12-16)

- 전: 92f9400 (Light 적용 전), 후: ad52e5f (Light 적용 후). 1280×720, Linux, Xvfb. 증빙: `aidlc-docs/font/FONT-07-03_Light_Captures.zip`

| 화면 | 변경 픽셀 | 판단 |
|---|---|---|
| 메인 메뉴, 도감, 팝업 2종, 프롤로그, 저장고 | 0 | 변경 없음 (예상대로) |
| 설정 | 124,423 | 힌트 Light 적용 확인. 나머지 차이는 패널 위치 미세 차이로 보이나 **원인 미확인** |
| 스킬 패널 | 7,440 | 본문 (효과·다음 레벨·요구 SP) Light 적용 확인. 얇아져 대비가 낮아짐 |
| 엔딩 (직접 진입) | 1,506 | 변경 대상 아님. 원인 미확인 (애니메이션 시점 추정) |
| 던전 HUD | 2,192 | 변경 대상 아님. 원인 미확인 (애니메이션 시점 추정) |

- **문제**: 스킬 패널처럼 밝은 양피지 배경 위의 Light 본문은 획이 얇아 대비가 떨어진다. 가독성 판정은 설백 재검수 필요.
- 증강 카드·저장고 본문 Light 는 이번 캡처에 포함되지 않음 (증강 화면 캡처 미해결, 저장고 캡처는 요청 목록 전환 전 상태로 변화 없음).

## 8. 설백 의견 반영 (2026-12-16)

- 판정: 밝은 배경 본문은 **Light 유지**. 전체 Bold 복원은 하지 않는다.
- 핵심 수치만 Bold: 스킬 상세의 **다음 레벨 (효과 증가량)** 과 **필요 SP 상태** 는 Bold 로 되돌림 (`skill_panel.gd`).
- 현재 상태 (스킬 상세): 현재 효과 Light / 다음 레벨 Bold / 필요 SP 상태 Bold / 이름 Bold.
- 검증: TEST_ONLY=skill 30/0, verify_all general 588/0, save_safety 91/0, scene_chain 17/0.
- 한계: 비교 이미지 기준 판정이다. **실제 원본 크기에서의 최종 가독성 검수는 별도로 필요**하다 (미완료).

## 9. 최종 캡처 및 증강 화면 조사 (2026-12-16, 커밋 e8a9279 기준)

### 9-1. 스킬 패널 원본 크기 캡처
- 1280×720 원본 전체 화면 + 상세 영역 1:1 크롭 (`final/skill_final_1280x720.png`, `final/skill_detail_crop_1to1.png`)
- 확인: 현재 효과·설명 본문은 Light, 다음 레벨 (효과 증가량) 과 필요 SP, 이름은 Bold.
- **한계**: 1:1 크롭으로 확인했지만 사람의 최종 가독성 판정은 별도로 필요하다 (미완료).

### 9-2. 증강 화면 조사
| 항목 | 결과 |
|---|---|
| 진입 경로 | `tutorial_storage.tscn` 방 인스턴스 → `GrowthUi.open_run_end()` 호출 (`tests/integration/test_run_end_offer.gd` 와 같은 방식) |
| 조건 | `EconomyManager.run_sp = 50`, `reset_run()` 후 호출. 던전 실제 런 불필요 |
| 결과 | 제안 카드 3장 표시, 캡처 성공 (`aug/augment_offer_1280x720.png`) |
| 이전 중단 원인 | 확정 못함. 추정: 런 밖 씬에서 GrowthUi 없이 호출하거나 제안이 비어 있을 때 done 콜백만 호출되는 경로 |
| before/after 비교 | **무효**. 제안 카드가 매번 무작위로 뽑혀 두 캡처의 증강 종류가 달랐음. 고정 시드 필요 |

- 남은 것: 고정 시드로 before/after 재캡처, 정산·게임 오버·정상 엔딩·실제 전투 타이머는 여전히 미확보.

## 10. 고정 시드 증강 비교 (2026-12-16)

- 조건: 실제 게임과 같은 **v2.2 모드** (`reset_run(true)`, `v22_mode=true`), 라운드 시작 `v22.mark_pending(1)`, RNG 시드 20261216, run_sp 50, 1280×720.
- 전: 92f9400 (Light 적용 전), 후: e8a9279 (Light 적용 후). 후를 두 번 찍어 결정성 확인.
- 결과: **후 vs 후2 = 차이 없음 (결정적)**. 전 vs 후 = 차이 있음, 영역 (216, 406)–(1051, 480) = 설명 문구 영역만.
- 증빙: `aidlc-docs/font/FONT-07-03_Seeded_Augment.zip` (`v22/cards_before_after.png`, `v22/desc_before_after.png`).
- 판정: 설명 문구가 Light 로 얇아졌고 위치·줄바꿈은 같다. 강조 수치 (8개, 3개, 4개) 는 색으로 구분되어 유지된다. 실제 원본 크기 가독성 판정은 별도 필요.

### 중요: 이전 증강 캡처 정정
- 앞의 증강 캡처 (`aug/`, 섹션 9) 는 **v2.2 가 아닌 기존 카드 경로 (`_card`)** 였다. 실제 게임 (`dungeon_ui` 가 `reset_run(true)` 호출) 은 v2.2 카드 (`augment_offer_card.gd`) 를 쓴다.
- 따라서 이번 설명 Light · 15px 하한 변경은 **v2.2 카드에 적용된 것이 맞다** (정상). 다만 섹션 9 의 증강 캡처는 실제 화면이 아니므로 참고용으로만 본다.

## 11. 설백 P2 권고 적용 (2026-12-16)

| 권고 | 적용 | 결과 |
|---|---|---|
| 어절 중간 줄바꿈 방지 | 어절 안 글자 사이에 단어 결합 기호 (U+2060), 띄어쓰기에서만 줄바꿈. 15px 에 안 들어가는 장문은 묶지 않고 원래 방식으로 되돌림 (잘림 방지) | 캡처상 "선반 / 주변 바닥 물건도 / 3개까지" 형태로 어절 단위 줄바꿈 확인 |
| 핵심 수치 금색 Bold | 수치를 `[b]` + 금색, Bold 원본 연결 (`bold_font`) | 8개, 3개, 4개 금색 굵게 확인 |
| 회색 카드 Light 대상 | **미적용**. 회색 카드는 기존 카드 경로 (`_card`) 이며 v2.2 카드와 다름. 설백 확인 필요 | 보류 |
| 자동 축소 하한 15px 유지 | 유지 | 장문은 묶지 않음 처리로 잘림 없음 |

- 검증: TEST_ONLY=augment 74/0 (처음 1건 실패 → 장문 되돌림으로 해결), verify_all general 588/0, save_safety 91/0, scene_chain 17/0.
- 캡처: `aidlc-docs/font/FONT-07-03_P2_Card_Before_After.png` (위: 적용 전, 아래: 적용 후).
- 미확인: 증강 42종 전체 줄바꿈 (이번에는 3장만 확인), 원본 크기 사람 판정.
