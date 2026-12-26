# 액티브 스킬 칸 (맵 안 오른쪽 아래): 배운 액티브 스킬 (대시 · 같은 아이템 찾기 · 자동 줍기 · 자동 정리 · 시간 정지) 을 아이콘 + 단축키로 보여 주고,
# 쿨타임은 주문서 효과 아이콘처럼 원형 호와 남은 초로 보여 준다. 마우스로 칸을 누르면 그 스킬을 쓴다
# 배치 (PLAY-FIX-16): 마법 4종 (1~4) 은 아랫줄에 우측 정렬, 대시 (Shift) 는 오른쪽 끝 칸 (4번 스킬) 의 한 줄 위 (선반 창과 겹치지 않게). 마법이 없으면 대시는 아랫줄 오른쪽 끝. 해금된 것만, 배경 판 없이 아이콘만
class_name ActiveSkillBar
extends Control

const SLOT := Vector2(44, 56)  # 칸 44px (아이콘 41px + 단축키)
const GAP := 4.0  # 같은 그룹 안 칸 사이
const ROW_GAP := 4.0  # 마법 줄과 윗줄 (대시) 사이
const BACK_PAD := 8.0  # 낙하 금지 영역 여백 (화면에는 그리지 않는다)
## 오른쪽 아래 기준점 = 칸 묶음의 오른쪽 · 아래 끝. 창고 맵 (화면 y 536 까지) 안쪽 우측 하단 (P03: 용사 영역 침범 복원, 아래 끝 16px 여백)
const RIGHT_BOTTOM := Vector2(1250, 520)
const MAGIC_COUNT := 4
## 스킬 id -> 입력 액션 (단축키 표시용), 아이콘 종류
const SKILLS := [
	{"id": "dash", "action": "dash", "icon": "dash"},
	{"id": "find_same", "action": "find_same", "icon": "find_same"},
	{"id": "auto_pick", "action": "auto_pick", "icon": "auto_pick"},
	{"id": "auto_sort", "action": "auto_sort", "icon": "auto_sort"},
	{"id": "time_stop", "action": "time_stop", "icon": "time_stop"},
]
const READY_COLOR := Color(1.0, 0.84, 0.3)
const WAIT_COLOR := Color(0.55, 0.57, 0.62)

## 보호 영역 (낙하 금지): 해금 상태와 무관하게 최대 5종 (대시 + 마법 4종) 이 차지하는 판 전체.
## HUD 는 화면 좌표이고 floor_blocked 는 월드 좌표라서 월드로 바꿔 돌려준다 (PLAY-FIX-14).
## 아이템 반지름 (ItemManager.ITEM_HALF, 월드 단위) 만큼 더 넓혀서 아이템 외곽까지 HUD 에 닿지 않게 한다
static func drop_guard_rect() -> Rect2:
	var full_w := MAGIC_COUNT * SLOT.x + (MAGIC_COUNT - 1) * GAP
	var full_h := SLOT.y * 2.0 + ROW_GAP  # 마법 줄 + 윗줄 (대시)
	var r := Rect2(
		RIGHT_BOTTOM.x - full_w - BACK_PAD,
		RIGHT_BOTTOM.y - full_h - BACK_PAD,
		full_w + BACK_PAD * 2.0,
		full_h + BACK_PAD * 2.0)
	var zoom := WorldView.zoom()
	return Rect2(WorldView.to_world(r.position, zoom), r.size / zoom).grow(ItemManager.ITEM_HALF)

## 배웠는지 (Callable (id) -> bool)
var has_skill: Callable
## id -> [남은 쿨타임 초, 전체 쿨타임 초] (Callable (id) -> Array)
var cooldown_of: Callable
## id 를 받아 스킬을 쓴다 (Callable (id))
var use_skill: Callable

var _slots := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for s in SKILLS:
		var slot := ActiveSkillSlot.new()
		slot.name = "Skill_" + String(s["id"])
		slot.skill_id = s["id"]
		slot.action = s["action"]
		slot.icon_kind = s["icon"]
		slot.size = SLOT
		slot.clicked.connect(_on_clicked)
		add_child(slot)
		_slots[s["id"]] = slot
	refresh()


func _process(_delta: float) -> void:
	refresh()


## 배운 스킬만 보여 준다. 대시는 왼쪽 한 칸, 마법 4종은 오른쪽 그룹 (둘 다 우측 정렬). 쿨타임을 반영하고 배경 판을 칸 묶음에 맞춘다
func refresh() -> void:
	var magic: Array = []
	var dash_slot: ActiveSkillSlot = null
	for s in SKILLS:
		var slot: ActiveSkillSlot = _slots.get(s["id"])
		if slot == null:
			continue
		slot.visible = has_skill.is_valid() and bool(has_skill.call(s["id"]))
		if not slot.visible:
			continue
		var cd: Array = cooldown_of.call(s["id"]) if cooldown_of.is_valid() else [0.0, 1.0]
		slot.set_cooldown(float(cd[0]), float(cd[1]))
		if s["id"] == "dash":
			dash_slot = slot
		else:
			magic.append(slot)
	# 마법 그룹: 오른쪽 끝 기준으로 놓는다
	var magic_w := magic.size() * SLOT.x + maxf(0.0, magic.size() - 1) * GAP
	var x := RIGHT_BOTTOM.x - magic_w
	for slot: ActiveSkillSlot in magic:
		slot.position = Vector2(x, RIGHT_BOTTOM.y - SLOT.y)
		x += SLOT.x + GAP
	# 대시: 항상 오른쪽 끝 열. 마법이 있으면 한 줄 위 (4번 스킬 위), 없으면 아랫줄
	if dash_slot != null:
		var at := Vector2(RIGHT_BOTTOM.x - SLOT.x, RIGHT_BOTTOM.y - SLOT.y)
		if not magic.is_empty():
			at.y -= ROW_GAP + SLOT.y
		dash_slot.position = at


func slot_of(id: String) -> ActiveSkillSlot:
	return _slots.get(id)


func _on_clicked(id: String) -> void:
	if use_skill.is_valid():
		use_skill.call(id)
