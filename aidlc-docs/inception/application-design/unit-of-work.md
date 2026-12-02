# Unit of Work 정의 — v1.3 (Part 2 Generation)

**기준**: `plans/unit-of-work-plan.md` (UG-Q1~UG-Q5 추천 채택), `application-design/application-design.md` (v1.3), `user-stories/stories.md`
**방식**: UG-Q5 A — 대부분 구현되어 있으므로 unit 마다 "이미 구현된 것" 과 "남은 변경" 을 나눠 적는다.

## 1. 코드 구성 (단일 Godot 프로젝트, 폴더 단위 unit)

```text
res://
├── autoload/        # 오토로드 (소유 unit 표시)
│   ├── item_manager.gd        # U1
│   ├── economy_manager.gd     # U2
│   ├── dungeon_manager.gd     # U3
│   ├── meta_service.gd        # U2 (영구 진행, 도감 기록)
│   ├── save_service.gd        # U5
│   ├── game_session.gd        # U5
│   └── keyboard_only.gd       # U1 (키보드 전용 입력)
├── scripts/
│   ├── storage/               # U1: storage_room, player_controller, carry_rules, weight_rules, floor_rules, item_view, tutorial_storage(공통, 단계 U1 중심)
│   ├── growth/ (scripts/ui/ 와 augment_pool, skill 규칙)   # U2
│   ├── dungeon/               # U3: dungeon_flow, dungeon_rules, dungeon_table, quest_controller, quest_rules, quest, delivery_space
│   ├── village/               # U4: village_flow, village_rules
│   └── save/                  # U5: save_data, save_codec
├── scripts/ui/                # U2: skill_panel, growth_ui, codex_panel (도감), U5: pause_menu, main_menu, debug_menu (F1)
├── scripts/ui_dungeon/        # U3 (던전 화면), U4 (마을 화면 부분)
├── scenes/                    # 씬 (unit 별 폴더)
├── data/                      # 데이터 (unit 별, 아래 표)
└── tests/                     # unit 별 PBT (tests/unit), 흐름 (tests/integration)
```

| 데이터 | 소유 unit |
| --- | --- |
| data/items/*.tres | U1 |
| data/augments/*.json | U2 |
| data/skills/skills.json | U2 |
| data/economy/economy.json | U2 |
| data/dungeons/dungeons.json | U3 |
| data/village/village.json | U4 |

## 2. Unit 정의

### U1 창고 · 조작 (Storage & Controls)
- **목적**: 플레이어가 키보드로 아이템을 직접 옮겨 정리하는 기본 경험
- **범위**: 방향키 이동, 줍기 (X), 놓기 (Z), 선반 열기 (E), 칸 고르기 (↑↓, ←→), 칸에 넣기 (1~6), 여러 개 표시 (Space) 와 한꺼번에 꺼내기 (X), 무게 적재 규칙, 아이템 30종 데이터, 조작 안내 표 (메뉴 표시는 U5)
- **이미 구현됨**: 이동, 줍기, 선반 패널, 칸 적재, 무게 거부, 여러 개 꺼내기, 아이템 30종, 대시 (Shift), 같은 아이템 찾기 (Q)
- **남은 변경**: 운반 개수 기본 1, 증강 · 스킬 합쳐 최대 15 (`carry_rules.gd`, `ItemManager.bag_size`). 현재는 기본 2, 최대 12
- **관련 FR**: FR-01 ~ FR-09, FR-10 ~ FR-13
- **Functional Design**: 미적용 (UG-Q4 A)
- **완료 기준**: FR-01~FR-09 검증, CarryRules · WeightRules PBT 통과

### U2 성장 · 경제 · 도감 (Growth, Economy & Codex)
- **목적**: SP 로 증강과 스킬을 키우고, 얻은 것을 도감에서 확인
- **범위**: SP (EconomyManager), 증강 상점 (B, 후보 3, 리롤, 가격), 증강 12종, 등급 추첨, 환생 포인트 (증강 등급별), 스킬 10종과 찍기 · 초기화 (R 두 번, 20 SP), 판 종료 적립 (MetaService.bank), 도감 (CodexPanel, 기록)
- **이미 구현됨**: 증강 상점, 증강 12종, 가격, 리롤, 스킬 트리, 스킬 초기화, 적립, 도감 화면과 기록
- **남은 변경**: 없음 (골드 · EXP · 레벨업은 이미 제거됨). 설계 점검: 증강 가격 공식과 PBT 확인
- **관련 FR**: FR-39 ~ FR-50 (경제, 증강, 스킬, 도감)
- **Functional Design**: 미적용
- **완료 기준**: 가격 · 적립 · 도감 PBT 통과, 수동 점검 (TEST.md)

### U3 던전 · 요청 (Dungeon & Requests)
- **목적**: 던전 흐름, 입고, 긴급 요청, 게임오버, 쓰러짐
- **범위**: 던전 흐름 (전투 3~5회), 입고 (풀, 물약 고정), 완료 판정, 수면, 긴급 요청 (시기, 구성, 대기열, 흩뿌림, 성공 · 실패), 게임오버 (바닥 35 기준), 쓰러짐 낙하
- **이미 구현됨**: 던전 흐름, 입고, 물약 고정, 요청 구성 (물약 1 + 현존 비잡템, 부족 시 대기), 대기열, 흩뿌림, 쓰러짐, 게임오버 (바닥 기준)
- **남은 변경**: **요청 시작 판정** (`DungeonFlow.can_start_quest`, 남은 전투 시간 ≥ 제한 시간). 현재는 세 번째 전투부터만 확인
- **관련 FR**: FR-14 ~ FR-31
- **Functional Design**: **적용** (UG-Q4 A). 요청 시작 판정, 구성, 대기열 규칙을 정한다
- **완료 기준**: FR-20 ~ FR-31 검증, QuestRules · DungeonFlow 의 PBT 통과, 던전 끝 전에 끝나지 않는 요청만 시작됨을 테스트로 확인

### U4 마을 · 판매 (Village & Sale)
- **목적**: 던전 종료 후 전달 선반에 넣은 아이템을 분류별 최소치 기준으로 팔아 SP 를 얻는다
- **범위**: 마을 방문 (제한 시간), 판매 판정, 분류별 최소치 (던전마다 증가), 판매 SP, 안내 문구, 맵 복귀
- **이미 구현됨**: VillageFlow, VillageRules, 던전별 최소치 표, 안내 문구 (설정값에서 생성)
- **남은 변경**: 없음. 판매 퀘스트 (구 U4) 와 구매품 (구 FR-20) 은 향후 (D-16)
- **관련 FR**: FR-32 ~ FR-38
- **Functional Design**: **적용** (UG-Q4 A). 최소치 표와 제한 시간 공식을 정한다
- **완료 기준**: FR-32 ~ FR-38 검증, VillageRules PBT (최소치, 던전별 값) 통과

### U5 저장 · 설정 (Save & Settings)
- **목적**: 판 저장 · 이어하기, 설정 (해상도, 언어), 메인 · 메뉴 화면
- **범위**: 판 저장 (던전 클리어 시, 마을 종료 시), 이어하기, 손상 처리, 튜토리얼 완료 표시, 메인 메뉴, 메뉴 (P · ESC), 조작 안내 표 표시, F1 개발 메뉴 (노출 미정)
- **이미 구현됨**: 저장 (던전 클리어 시), 이어하기, 손상 처리, 튜토리얼 완료 표시, 메인 · 메뉴, 조작 안내 표
- **남은 변경**: 마을 종료 시 저장 추가 (`DungeonUi._finish_village` → `SaveService.save_point("village_clear")`). 웹 내보내기 · 배포는 제외 (D-18)
- **관련 FR**: FR-51 ~ FR-59
- **Functional Design**: 미적용
- **완료 기준**: FR-55 ~ FR-57 검증 (저장 왕복 PBT, 두 저장 시점)

## 3. 구현 순서 (UG-Q3 A)

U1 → U2 → U3 → U4 → U5. 각 unit 은 "검증과 남은 변경" 중심으로 진행한다. U3 의 요청 시작 판정과 U4 의 최소치 검증을 Functional Design 에서 먼저 정한다.
