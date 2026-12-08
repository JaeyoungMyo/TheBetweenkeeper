# 현재 상태 (2026-11-29 기준, 2026-11-30 갱신)

이 문서는 **현재 기준 문서**이자 `aidlc-docs/` 의 색인이다. 설계 문서 (inception, u1~u5 설계) 는 당시 결정의 기록이므로 고치지 않는다. 바뀐 사실은 이 문서와 `audit.md` 에 적는다. 값의 원본은 코드와 `data/*.json` 이다. 이 문서와 코드가 다르면 코드가 맞다.

## 0. 문서 색인

| 구분 | 경로 | 내용 |
|---|---|---|
| 현재 | `construction/current-state-2026-11-29.md` | 이 문서 (게임 사실, 색인) |
| 현재 | `construction/difficulty-by-dungeon.md` | 던전 난이도 해설 (표 값은 `balance/dungeon-difficulty.md`) |
| 현재 | `balance/README.md`, `balance/dungeon-difficulty.md`, `balance/skill-points.md`, `balance/augments.md`, `balance/generate.py` | 밸런스 값 (generate.py 가 생성, 직접 고치지 않는다) |
| 현재 | `backlog/TODO.md` | 남은 작업 |
| 현재 | `aidlc-state.md` | AI-DLC 단계 진행 기록 |
| 현재 | `audit.md` | 변경 이력 (append-only) |
| 보류 | `construction/build-and-test/coverage-hold.md` | 커버리지 측정 보류 (PC 필요) |
| 대기 | `operations/performance/performance-validation.md` | 로직 측정 통과, 실제 FPS 는 PC 에서 확인 |
| 대기 | `operations/deployment/deployment-plan.md` | Windows zip 배포 계획 (실행은 PC 필요) |
| 이력 | `construction/tuning/pace-2026-11-27.md` | 진행 속도 조정 기록 (2026-11-27) |
| 이력 | `construction/u1-storage-controls/`, `u2-growth-economy/`, `u3-dungeon-requests/`, `u4-shop/`, `u5-save-platform/` | 단위별 설계 · 코드 요약 (당시 기록) |
| 이력 | `construction/plans/*.md` | 단위별 설계 · 코드 생성 계획 (당시 기록) |
| 이력 | `construction/build-and-test/` (build-and-test-summary, build-instructions, unit-test-instructions, integration-test-instructions, performance-test-instructions, test-gap-survey) | Build and Test 단계 산출물 (2026-11-26 기준) |
| 이력 | `construction/plans/u1-storage-controls-code-generation-plan.md`, `construction/plans/u2-growth-economy-code-generation-plan.md` 외 `construction/plans/` 전부 | 단위별 계획 (당시 기록) |
| 이력 | `inception/` | 요구사항, 스토리, 설계, 단위 분해 (당시 기록). `inception/application-design/unit-of-work-dependency.md` 포함 |
| 보관 | `construction/archive/drops-storage-speed-by-dungeon-2026-11-29.md` | 골드 기반 선반 구매 시절 설계 (현재 값과 다름, 참고용) |

`TEST.md` (수동 테스트 항목) 와 루트의 기획서 (`아공간_관리인_최종_게임_기획서_Godot_개발명세서_v1.3.md`) 는 aidlc-docs 밖에 있다.

## 1. 게임 흐름
- 메인 메뉴: 새 게임 · 이어하기 · 스킬 (포인트 N) · 튜토리얼 (완료 표시) · 게임 종료
- 튜토리얼: 단계 17개 (0~16) 와 설명 페이지 7장. 설명 페이지에는 키보드 조작이 적혀 있다 (`scripts/storage/tutorial_storage.gd` `_build_steps`)
- 던전 루프: 전투 (16초) → 정비 (4초) 를 전투 수 (3~5회) 만큼 반복 → 던전 클리어 → 수면 (60초) → 마을 방문 (판매 시간) → 다음 던전
- 게임오버: 긴급 요청 실패 3회. 게임을 멈추고 "새 게임" 만 누를 수 있다. 저장은 지운다
- 환생: 메뉴 (P · ESC) 의 "환생 (포인트 받기)" 을 두 번 눌러 확정. 던전 2 도달 뒤부터 가능 (튜토리얼에는 없다). 이번 판의 SP 와 환생 포인트를 영구 스킬 포인트로 옮기고 이어하기 저장을 지운 뒤 메인 메뉴로
- 메뉴 (P · ESC): 계속하기 · 전체 화면 전환 · 조작 안내 · 메인 메뉴로 (마지막 저장 지점에서 이어진다) · 환생

## 2. 조작 (2026-12-08 보자기 창 업데이트로 갱신)
| 키 | 동작 |
| --- | --- |
| WASD | 이동 |
| Space | 줍기 (보자기에 담기) |
| E | 보자기 창 열기 · 닫기. 선반 앞이면 선반 모드, 전달 영역 위면 전달 모드, 그 밖은 보자기 모드 (ESC 로도 닫음) |
| 마우스 끌기 (창 안) | 보자기 ↔ 선반 칸, 선반 칸 ↔ 선반 칸, 보자기 ↔ 포탈, 보자기 → 맵 (발 아래 내려놓기) |
| Ctrl + 클릭 (창 안) | 여러 개 고르기. 고른 것 하나를 끌면 전부 옮김 |
| Shift | 대시 (스킬을 찍은 뒤) |
| 1 | 같은 아이템 찾기 (스킬을 찍은 뒤) |
| 2 ~ 4 | 액티브 스킬 자리 (예정, 고정 키) |
| P 또는 ESC | 메뉴 |
| 메뉴 안 ↑↓ · Tab · Enter | 버튼 이동과 누르기 |

- 마우스는 E 창이 열려 있을 때만 쓴다. 옛 키 (방향키 이동, X, Z, Q, 선반 패널 키, 숫자 1 ~ 6 넣기) 는 없앴다
- 창이 열려 있어도 게임 시간과 주문서 효과 시간은 흐른다 (옛 SCR-12 시간 정지 없음)
- 포탈에 요청 · 판매 목록에 없는 아이템을 넣으면 포탈이 뱉어 맵 바닥으로 날려 보낸다

- C 구매 메뉴 (선반 · 가방 구매) 는 없다. 선반 · 칸 · 가방 증가는 증강과 스킬로만 한다
- F1 디버그 메뉴 (`debug_menu.gd`) 가 코드에 남아 있다. 배포 전 제거 여부는 사용자 결정이 필요하다 (9번 참고)
- F2 설정 패널은 없다. 전체 화면 전환은 메뉴 안에 있다

## 3. 화면
- 창 1536 x 864 (`project.godot` window override), 디자인 해상도 1280 x 720 (비율 유지 확대)
- 맵은 가로로 넓혔다 (0fb4bdb)
- HUD 상단 줄: `Lv.N  SP N  (환생 포인트 +N)  [B] 증강 상점`. Lv 는 증강을 산 횟수다 (`EconomyManager.level`). 레벨 · EXP 기능은 없다 (9번 참고)
- 맵 (창고 방) 이 화면 전체를 쓴다 (2026-12-08). 전달 영역: 방 안 왼쪽 아래 (`dungeon_ui.gd` DELIVERY_SHELF). 판매는 여기 포탈에 넣은 아이템만 대상이다
- 아래: 던전 진행 바 (전투 칸 막대 + 단계 글자 + 실패 수)
- 옆 열은 없다 (2026-12-08). 긴급 요청 · 판매 창은 오른쪽 위에 맵 위로 뜨고, E 창 (왼쪽 위 보자기, 오른쪽 선반 · 포탈) 도 맵 위에 뜬다

## 4. 재화 · 스킬 · 환생
- 재화는 SP 하나다. 골드 · EXP 는 없다
- 판 SP 획득: 전투 1회 끝 1, 던전 클리어 3, 긴급 요청 성공 (던전별 보상: 던전 1~10 = 2, 2, 3, 4, 4, 5, 6, 7, 8, 9), 마을 판매 (판매 5개마다 1). 획득 SP 는 증강 `sp_bonus` 로 +20% 씩 늘어난다
- 증강을 사면 등급에 따라 환생 포인트를 얻는다: 노말 1 · 레어 2 · 에픽 3. 판이 끝나면 SP 와 함께 영구 스킬 포인트가 된다
- 스킬 (`data/skills/skills.json`, 9개, 3열 트리, 아이콘만 있고 연결선은 없다):

| 스킬 | 종류 | 레벨별 비용 | 효과 |
|---|---|---|---|
| 이동 속도 (speed) | 패시브 3 | 4 · 8 · 12 | 이동 속도 +10% (레벨마다) |
| 실패 가능 횟수 +1 (fail_limit) | 패시브 3 | 12 · 24 · 36 | 판 전체 실패 한도 +1 (레벨마다) |
| 요청 제한시간 + (time_bonus) | 패시브 3 | 6 · 12 · 18 | 긴급 요청 제한 시간 +3초 (레벨마다). 실패 한도 1 이 필요 |
| 대시 (dash) | 액티브 2 | 8 · 16 | Shift 대시. 쿨타임 4초 → 2.5초 (레벨 2) |
| 같은 아이템 찾기 (find_same) | 액티브 3 | 8 · 10 · 14 | Q. 레벨 1 에 열림. 쿨타임 40 → 30 → 20초. 대시 1 이 필요 |
| 리롤 무료 (reroll_free) | 패시브 3 | 8 · 16 · 24 | 판마다 증강 리롤 무료 1 · 2 · 3회 |
| 가방 확장 (bag_skill) | 패시브 3 | 8 · 16 · 24 | 손에 드는 개수 +1 (레벨마다) |
| 선반 추가 (shelf_skill) | 패시브 2 | 12 · 24 | 판 시작 때 선반 +1 (레벨마다) |
| 선반 칸 추가 (slot_skill) | 패시브 3 | 8 · 16 · 24 | 판 시작 때 모든 선반 칸 +1 (선반당 최대 6칸). 선반 추가 1 이 필요 |

- 전부 찍는 데 368 포인트 (`balance/skill-points.md` 가 같은 값을 생성한다)
- 영구 저장: `user://meta.cfg` (포인트, 스킬 레벨, 환생 횟수, 포인트를 받은 판 번호 최근 50개). 새 게임과 무관하게 남는다
- 판 번호 (`run_id`): 판마다 새로 만든다. 같은 판은 포인트를 한 번만 받는다

## 5. 증강 상점 (B)
- 후보 3개를 보여 준다. 등급 추첨 가중치 노말 60 · 레어 30 · 에픽 10
- 가격 = (6 + 2 x 지금까지 산 증강 수) x 등급 배수 (노말 1 · 레어 2 · 에픽 3). 가방 확장은 가방 칸이 늘수록 +3 x (칸 - 2) 더 비싸다
- 리롤 3 SP (무료 리롤 스킬 횟수 안에서는 0)
- 증강 목록 (`data/augments/augments.json`): 이동 속도, SP 보너스, 선반 추가 (레어), 선반 칸 추가, 가방 확장 (노말 +1 / 레어 +2 / 에픽 +3, 최대 12칸). 운반 배수와 판매 가치 증강은 제거되었다
- 튜토리얼에서 SP 20 을 주고 증강 상점을 한 번 써 보게 한다

## 6. 마을 방문 (판매)
- 던전 클리어 뒤 수면 (60초) 다음에 열린다. 판매는 **퀘스트가 아니다**. 성공 · 실패도 없다
- 제한 시간 동안 전달 영역에 넣은 아이템이 팔린다. 시간 = 전투 수 평균 x 드랍 평균 x 2.5초 (최소 30초). 판매 5개마다 SP 1
- 종류별 보관 최소치: 물약 · 주문서 2개, 나머지 (장비 · 재료) 1개. 최소치 이하는 팔지 않는다
- 시간이 끝나면 남은 아이템은 맵으로 돌아간다. 다음 던전은 그 뒤에 시작한다
- 수치는 `balance/dungeon-difficulty.md` 와 `data/village/village.json` 이 원본이다

## 7. 저장
- 판 저장: `user://save.dat` (암호화 + HMAC). 형식 버전 5 (`scripts/save/save_data.gd` VERSION). 키에는 `run_sp`, `run_rebirth`, `level` (증강 구매 횟수), `village_visits`, `village_clear`, `run_id` 등이 있다
- 자동 저장 시점: 던전 완료 (수면 전)와 마을 방문 완료 뒤
- 튜토리얼 완료 표시: `user://settings.cfg` (판 저장과 별도)
- 저장 실패 시 화면에 알리고 (`SaveService.save_failed`), 손상된 저장은 지운다

## 8. 이름 정리 (shop → village, 2026-11-28)
| 이전 | 현재 |
| --- | --- |
| ShopFlow / ShopRules | VillageFlow / VillageRules (`scripts/village/`) |
| data/shop/shop.json | data/village/village.json |
| 상점 (용사의 방문) | 마을 방문 |
| 상점 (C 메뉴) | 증강 상점 (B) |
| shop_visits / shop_clear | village_visits / village_clear |
| shop_menu (입력) | buy_menu |
| 테스트 파일 test_shop_* | test_village_*, test_buy_bag |

## 9. 알려진 사항 · 사용자 결정 필요
- `EconomyManager.level` (HUD 의 Lv, 저장 키 `level`) 은 증강 구매 횟수를 센다. 레벨 · EXP 가 제거되었으므로 이름을 바꾸거나 HUD 표시를 없앨지 정해야 한다 (코드 변경이 필요해 이 문서에서는 고치지 않는다)
- 코드에 F1 디버그 메뉴 (`debug_menu.gd`) 가 있다. 배포 빌드에 둘지 정해야 한다
- `tests/` 아래 `tmp_*.gd` (tmp_tut_full, tmp_fullplay_bot, tmp_block_playtest, tmp_playtest_tutorial) 는 임시 파일로 보인다. 삭제 여부는 사용자가 정한다
- 자동 테스트 기대 결과 (`PBT seed=20261124 tests=134 failed=0`) 는 2026-11-29 기록이다. 이번 정리에서 다시 돌리지 않았다

## 10. 테스트
- 실행: `godot --headless --path . -s res://tests/run_tests.gd`
- 새 테스트 파일 (2026-11-29 기준): test_meta, test_keyboard_only, test_active_skills, test_game_over_flow, test_village_flow, test_village_rules, test_village_properties, test_buy_bag
- 수동 확인 항목: `TEST.md` (화면 · 키보드 조작, 다른 작업자가 관리)
- 커버리지 80%: 보류 (`build-and-test/coverage-hold.md`)

## 11. 남은 작업
`backlog/TODO.md` 를 본다.
