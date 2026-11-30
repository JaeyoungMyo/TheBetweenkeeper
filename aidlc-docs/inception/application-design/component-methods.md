# 컴포넌트 메서드 (Component Methods) — v1.3

시그니처와 상위 목적만 적는다. 세부 규칙은 Functional Design (unit 별) 에서 정한다.

## DungeonManager (오토로드)
- `start_dungeon(no: int) -> void` — 던전 시작, 대기열 비움
- `start_battle() -> void` — 전투 시작, 예정된 요청 시작 시도 (`_begin_quest`)
- `finish_battle() -> void` — 전투 종료, SP 적립, 자동 저장 (던전 클리어 시)
- `put_in_delivery(item: ItemInstance) -> void` — 전달 영역에 넣기, 요청 평가
- `take_from_delivery(item: ItemInstance) -> void` — 전달 영역에서 꺼내기
- `spawn_quest_now(spec: Dictionary) -> void` — 튜토리얼용 즉시 요청
- `_begin_quest() -> void` — 요청 시작 알림, 전달 영역 아이템을 바닥으로 흩뿌림 (delivery_scattered 신호)
- `_quest_items() -> Array[ItemInstance]` — 요청 후보 (입고 대기 · 보관 · 들고 있음)

## DungeonFlow (순수)
- `start(no: int, rng: RandomNumberGenerator) -> void` — 던전 설정 로드, 전투 수 · 요청 전투 번호 계획
- `begin_battle() -> int` — 전투 시작, 이번 전투의 요청 수
- `finish_battle() -> Dictionary` — 전투 결과 (입고 수, 완료 여부, 고정 종류)
- `quest_spec() -> Dictionary` — 요청 명세 (수량, 줄 수, 제한 시간, SP)
- `can_start_quest(remaining_battle_seconds: float, time_limit: float) -> bool` — **AD2 A**: 남은 전투 시간이 제한 시간 이상일 때만 true
- `intake_pool() -> Array[String]` — 입고 종류 풀

## QuestController (순수)
- `spawn(spec: Dictionary, items: Array, rng: RandomNumberGenerator) -> Dictionary` — 요청 시작 (진행 중이면 대기열, 구성 불가면 대기열)
- `activate_pending(items: Array, rng: RandomNumberGenerator) -> Array` — 대기열 요청을 차례로 시작 (구성 불가면 멈춤)
- `on_delivery_changed() -> Dictionary` — 전달 영역 변화 평가 (성공 시 SP)
- `tick(delta: float) -> Dictionary` — 제한 시간 진행, 실패 판정
- `fail_active() -> Dictionary` — 던전 종료 시 진행 중 요청 실패 처리
- `clear_pending() -> void` — 대기열 비우기 (AD5 A)

## QuestRules (순수, static)
- `build_lines_from_items(items: Array, quantity: int, rng: RandomNumberGenerator) -> Array` — 물약 1 + 현존 비잡템에서 수량만큼. 후보 부족이면 빈 배열
- `build_lines(kinds: Array, quantity: int, line_max: int, rng) -> Array` — 이전 방식 (테스트 호환용)

## VillageFlow (순수)
- `open(override: Dictionary = {}, dungeon_no: int = 1) -> void` — 마을 방문 시작 (던전별 최소치 로드)
- `tick(delta: float) -> void` — 제한 시간 진행
- `on_output_changed() -> void` — 전달 영역 변화 시 판매 판정 (분류별 보유량 > 최소치 면 판매)
- `finish_now() -> void` — Enter 로 끝내기
- `pending_sales() -> String` — 판매 가능 분류와 개수 안내
- `close() -> void` — 마을 종료, 남은 아이템 맵으로 복귀

## VillageRules (순수, static)
- `load_config(dungeon_no: int = 1) -> Dictionary` — 던전 번호에 맞는 최소치 행 포함
- `reserve_for(config: Dictionary, item: ItemInstance) -> int` — 분류별 최소치 (목록에 없으면 0)
- `keep_text(config: Dictionary) -> String` — 화면 안내 문구
- `time_limit(config: Dictionary, dungeon_no: int) -> float` — 판매 제한 시간

## EconomyManager (오토로드)
- `reset_run() -> void` — 판 상태 초기화
- `add_run_sp(amount: int) -> void` — SP 적립 (SP 는 여기서만 바꾼다)
- `refresh_offers(must: Array = []) -> void` — 증강 후보 뽑기
- `buy_offer(index: int, items: Node, room: Node = null) -> bool` — 구매 (가격 지불 후 적용)
- `choose_augment(id: String, items: Node, room: Node = null) -> bool` — 적용 (횟수 증가, 도감 기록, 환생 포인트)
- `reroll_price() -> int`, `price_of(a: Dictionary) -> int`, `aug_count(id: String) -> int`

## MetaService (오토로드)
- `level(id: String) -> int`, `upgrade(id: String) -> bool`, `reset_skills(fee: int = 20) -> bool`
- `bank(run_sp: int, run_id: int, rebirth_pts: int) -> bool` — 판 종료 적립 (판당 1회, SP + 환생 포인트 합산)
- `record_item(id: String) -> void`, `record_skill(id: String) -> void`, `record_augment(id: String) -> void` — 도감 기록 (AD3 A)
- `collapse_drop_ratio() -> float`, `floor_limit_bonus() -> int`, `quest_time_bonus() -> float`, `free_rerolls() -> int`, `speed_bonus() -> float`

## ItemManager (오토로드)
- `create_item(data: ItemData, stage_id: int) -> ItemInstance`
- `try_pick_up(item: ItemInstance, player_pos: Vector2) -> bool` — 줍기, 도감 기록
- `drop_carried_at(item_id: int, feet_pos: Vector2) -> bool`
- `upgrade_bag(amount: int = 1) -> bool` — 가방 확장 (최대 15 목표로 조정 예정)
- `floor_position(pos: Vector2) -> Vector2`, `has_room() -> bool`

## SaveService / SaveData (오토로드 · 정적)
- `save_point(point: String) -> bool` — 판 저장 (`dungeon_clear`, `village_clear`)
- `load_save() -> Dictionary` — 이어하기 (형식 검사, 실패 시 빈 딕셔너리)
- `delete_save() -> void`, `has_save() -> bool`, `tutorial_done_saved() -> bool`, `mark_tutorial_done() -> void`
- `SaveData.capture(shelves, point, tutorial_done, village_visits) -> Dictionary`, `SaveData.restore(d) -> void`

## DungeonUi (씬)
- `_show_village() -> void` — 마을 화면 갱신 (판매 목록, 남은 시간, 안내 문구)
- `_on_village_visit() -> void` — 마을 시작 (`village.open(override, dungeon_no)`)
- `_finish_village() -> void` — 마을 종료: `village.close()`, 저장 호출 (`SaveService.save_point("village_clear")`), 다음 던전 시작 (AD4 A)
- `_on_delivery_scattered(items: Array) -> void` — 흩어진 아이템을 바닥에 배치
