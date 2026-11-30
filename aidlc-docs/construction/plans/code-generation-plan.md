# 코드 생성 계획 (Code Generation Plan, v1.3)

**기준**: `unit-of-work.md`, `application-design.md` (구현 차이 3건), U1 · U3 · U4 · U5 기능 설계 (U3, U4), `requirements.md` (v1.3)
**방식**: 이미 구현된 것은 다시 만들지 않는다. 남은 변경만 코드로 고치고, 각 변경에 테스트를 붙인다 (NFR-05 PBT).

## 현재 상태와 남은 변경

| unit | 이미 구현됨 | 남은 변경 |
| --- | --- | --- |
| U1 창고 · 조작 | 이동, 줍기, 선반, 무게, 여러 개 꺼내기 | 운반 개수 기본 1, 증강 · 스킬 합쳐 최대 15 |
| U2 성장 · 경제 · 도감 | 증강 상점, 스킬, 적립, 도감 | 없음 (검증만) |
| U3 던전 · 요청 | 요청 구성, 대기열, 흩뿌림, 게임오버, 쓰러짐 | 요청 시작 판정 `can_start_quest` (BR-R03) |
| U4 마을 · 판매 | 마을 판매, 최소치 표, 안내 문구 | 없음 (검증만) |
| U5 저장 · 설정 | 던전 클리어 저장, 이어하기 | 마을 종료 시 저장 (BR-V12) |

## 계획 (Steps)

### Step 1. U1 운반 개수
- [ ] `scripts/storage/carry_rules.gd`: `MAX_BAG` 를 15 로, 기본값 1 (`capacity` 의 시작 값)
- [ ] `autoload/item_manager.gd` `reset_run`: `bag_size = 1 + MetaService.level("bag_skill")`
- [ ] `autoload/economy_manager.gd` `buy_bag_offer` 상한 검사를 `CarryRules.MAX_BAG` 기준으로 유지
- [ ] 테스트: 가방 상한 15, 기본 1, 스킬 레벨에 따른 증가 (PBT: 증강 · 스킬 조합이 15 를 넘지 않음)
- [ ] 저장 복원: `bag_size` 가 새 상한 안인지 검사 (`SaveData.restore`)

### Step 2. U3 요청 시작 판정
- [ ] `scripts/dungeon/dungeon_flow.gd`: `can_start_quest(remaining_battle_seconds: float, time_limit: float) -> bool` 추가 (BR-R03)
- [ ] 전투 길이 상수 16초 (`DungeonFlow.BATTLE_SECONDS`, FD3-Q2 A)
- [ ] `autoload/dungeon_manager.gd` `start_battle`: 요청 시작 전에 판정. 불가하면 `QuestController` 에 대기열로 남김
- [ ] 남은 전투 시간 계산: (현재 전투 남은 시간) + (남은 전투 수) × 16. 현재 전투 남은 시간은 `DungeonUi` 가 전투 시작 때 알려준다 (또는 기본값 16, 구현 시 확인)
- [ ] 테스트 (PBT): 시간이 충분하면 true, 부족하면 false, 경계 (같을 때 true)
- [ ] 테스트 (흐름): 던전 마지막 전투 근처에서는 요청이 시작되지 않음

### Step 3. U3 요청 구성 · 대기열 (검증)
- [ ] 기존 테스트 확인: `test_junk_policy.gd` (구성, 대기), `test_quest_*`
- [ ] 추가 PBT: 구성 결과의 합계 = 수량, 물약 1 포함, 잡템 없음, 같은 개체 2번 사용 없음

### Step 4. U4 마을 · 판매 (검증)
- [ ] 기존 `test_village_rules.gd`, `test_village_flow.gd` 통과 확인
- [ ] 최소치 표 (던전 1~10, 10 이후) 테스트 확인 (기획서 6.2 와 일치)
- [ ] 안내 문구 (0 인 분류 생략, 모두 0 이면 "모두 팔아요") 테스트 추가

### Step 5. U5 마을 종료 시 저장
- [ ] `scripts/ui_dungeon/dungeon_ui.gd` `_finish_village`: `SaveService.save_point("village_clear")` 호출 (AD4 A, BR-V12)
- [ ] `SaveService.save_point` 가 `village_clear` 를 받을 때 `load_save` 의 분기 (`resume_next_dungeon`) 를 검사
- [ ] 테스트: 마을 종료 후 저장 파일 생성, 이어하기 시 다음 던전으로 진입 (통합 테스트)

### Step 6. 검증
- [ ] 전체 헤드리스 테스트: `timeout 900 $GODOT --headless --path . -s res://tests/run_tests.gd` 결과 `failed=0`
- [ ] TEST.md 의 해당 항목 갱신 (운반 개수, 요청 시기, 마을 저장)
- [ ] audit.md 기록

## 생성 규칙
- 코드 위치: 기존 파일 수정 (새 파일은 테스트만)
- 주석과 문자열은 한국어, 식별자는 영어
- 설계 문서의 BR 번호를 주석에 적는다 (예: `# BR-R03`)
- 테스트 시드 고정: `PBT seed=20261124`

## 승인 요청
이 계획으로 Step 1 ~ Step 6 을 진행해도 되는지 확인해 주세요. 추천: 그대로 진행.
