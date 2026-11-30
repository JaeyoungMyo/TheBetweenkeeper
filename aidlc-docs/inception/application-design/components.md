# 컴포넌트 (Components) — v1.3

구현 기준: `scripts/`, `autoload/`, `data/`. 설계 원칙은 기존 방식을 유지한다 (오토로드 = 전역 상태, 순수 클래스 = 규칙 · PBT 대상, 씬 노드 = 화면과 입력).

## 1. 오토로드 (전역 소유)

| 이름 | 책임 |
| --- | --- |
| ItemManager | 아이템 개체 생성, 손에 든 아이템 (carried_ids), 가방 크기 (bag_size), 바닥 위치 |
| EconomyManager | 판 SP (run_sp), 증강 상점 (후보, 구매, 리롤, 가격, 적용), 환생 포인트 (run_rebirth), 증강 횟수 |
| DungeonManager | 던전 흐름 (DungeonFlow), 전투 시작 · 종료, 입고, 요청 (QuestController), 게임오버 판정, 전달 영역 (DeliverySpace), 요청 시작 시 흩뿌림 |
| MetaService | 영구 포인트, 스킬 레벨 · 비용 · 효과, 판 종료 적립, 도감 기록 (AD3 A) |
| SaveService | 판 저장 (`user://save.dat`, 암호화), 이어하기, 손상 처리, 튜토리얼 완료 표시 |
| GameSession | 메인 메뉴와 게임 씬 사이 상태 (이어하기, 디버그 던전) |
| KeyboardOnly | 키보드 전용 입력 보조 |

## 2. 순수 클래스 (노드 없음, PBT 대상)

| 이름 | 책임 |
| --- | --- |
| DungeonFlow | 던전 한 개의 상태 (READY, IN_BATTLE, 완료, 게임오버), 전투 번호, 입고 계획, 퀘스트 전투 번호, 제한 시간 공식 (`quest_spec`), 남은 전투 시간 판정 (AD2 A) |
| DungeonRules | 전투 수 굴림, 입고 풀 (`intake_pool`), 물약 고정 (`ensure_potion`), 요청 전투 번호 (`spawn_battles`, first_battle = 3) |
| DungeonTable | 던전 번호별 설정 조회 (`dungeons.json`) |
| QuestController | 요청 시작, 진행 중 요청, 대기열 (AD5 A), 전달 영역 평가, 성공 · 실패 |
| QuestRules | 요청 구성 (`build_lines_from_items`: 물약 1 + 현존 비잡템), 모자라면 빈 결과 |
| Quest | 요청 한 개의 줄, 진행 수량, 제한 시간, 완료 판정 |
| DeliverySpace | 전달 영역 아이템 (put, take, remove_all, counts) |
| VillageFlow | 마을 판매 상태 (SELL, DONE), 제한 시간, 판매 개수 · SP, 분류별 보관 최소치 적용 (AD1 A) |
| VillageRules | 판매 설정 로드 (던전 번호별 행), 최소치, 안내 문구, 제한 시간 공식 |
| AugmentPool | 증강 후보 추첨 (등급 가중치 → 등급 안에서 균등) |
| CarryRules | 손에 드는 개수 계산 (기본 1, 최대 15 목표), 칸 한도 |
| WeightRules | 무게 허용 값, 칸 적재 판정 |
| FloorRules | 바닥 배치 (겹침 회피) |
| SaveData, SaveCodec | 저장 조립 · 복원, 형식 검사, 암호화 · 복호화 |
| ItemData (Resource) | 아이템 종류 (id, 이름, 분류, 무게, 아이콘) |
| ItemInstance | 아이템 개체 (상태, 위치, 시설 칸) |

## 3. 씬 노드 (화면과 입력)

| 이름 | 책임 |
| --- | --- |
| StorageRoom | 창고 공간, 선반 배치, 바닥 |
| GameRoom | 본 게임 씬. 새 게임 / 이어하기 분기 |
| PlayerController | 이동, 줍기 · 놓기 입력, 대시, 같은 아이템 찾기 |
| DungeonUi | 던전 화면. 전투 진행, 입고 생성, 요청 표시, 마을 방문 (AD4 A: 마을 종료 시 저장 호출), 쓰러짐과 게임오버 화면, 요청 시작 흩뿌림 연결 |
| PauseMenu | 메뉴 (P · ESC), 조작 안내 표, 도감 열기, 환생 확정 |
| MainMenu | 새 게임, 이어하기, 스킬, 도감, 튜토리얼, 종료 |
| SkillPanel | 스킬 트리 (아이콘 노드, 상세 패널, 찍기, 초기화) |
| GrowthUi | 증강 상점 화면 (B), 후보 카드, 리롤 |
| CodexPanel | 도감 (탭: 아이템 · 스킬 · 증강, 얻은 것만, 획득 N / 전체 M) |
| TutorialStorage | 튜토리얼 단계 (`_build_steps`), 단계 완료 검사 |
| DebugMenu | F1 개발용 메뉴 (릴리스 노출 미정, D-17) |
| ItemView | 아이템 그림 (상태 표시) |

## 4. 데이터 (Data)

| 파일 | 내용 |
| --- | --- |
| data/items/*.tres | 아이템 종류 30개 |
| data/augments/augments.json, rarity.json | 증강 12종, 등급 가중치 |
| data/skills/skills.json | 스킬 10종, 비용, 선행, 포인트 규칙 |
| data/dungeons/dungeons.json | 던전 설정 (입고, 종류, 전투 수, 요청, 제한 시간, SP) |
| data/economy/economy.json | 증강 가격, 리롤 가격, 환생 포인트 |
| data/village/village.json | 판매 제한 시간, 시간당 개수, SP 비율, 던전별 최소치 (`sell_reserve_by_dungeon`) |

## 5. 저장 경계

- 판 저장: 던전 클리어 시 + 마을 판매 종료 시 (AD4 A, RQ2 B). 진행 중 요청과 대기열은 저장하지 않는다.
- 영구 저장: 영구 포인트, 스킬 레벨, 적립한 판 번호, 도감 기록 (`user://meta.cfg`).
- 튜토리얼 완료 표시: 설정 파일 (`user://settings.cfg`), 판 저장과 별도.
