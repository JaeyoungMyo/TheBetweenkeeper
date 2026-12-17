# 액티브 스킬 칸 (맵 안 오른쪽 아래): 배운 액티브 스킬 (대시 · 같은 아이템 찾기 · 자동 줍기 · 자동 정리 · 시간 정지) 을 아이콘 + 단축키로 보여 주고,
# 쿨타임은 주문서 효과 아이콘처럼 원형 호와 남은 초로 보여 준다. 마우스로 칸을 누르면 그 스킬을 쓴다
# 배치 (P05-02): 대시 (Shift) 한 칸 + 마법 4종 (1~4) 그룹을 한 줄에 놓고, 그룹 사이를 GROUP_GAP 만큼 띄운다. 해금된 것만, 우측 정렬
# 배경은 판매 오버레이 (DungeonUi._build_hud) 와 같은 검은 반투명 판 (alpha 0.45, 모서리 4, 여백 8)
class_name ActiveSkillBar
extends Control

const SLOT := Vector2(44, 56)  # 칸 44px (아이콘 41px + 단축키)
const GAP := 4.0  # 같은 그룹 안 칸 사이
const GROUP_GAP := 16.0  # 대시 칸과 마법 그룹 사이
const BACK_PAD := 8.0  # 배경 판 여백 (판매 오버레이 content margin 과 같다)
## 오른쪽 아래 기준점 = 칸 묶음의 오른쪽 · 아래 끝. 방 (ROOM 24..1256 x 24..624) 안쪽 우측 하단.
## 배경 판의 오른쪽 끝은 1248 (판매 오버레이 오른쪽 끝과 맞춘다), 아래 끝은 방 바닥 안쪽 8px
const RIGHT_BOTTOM := Vector2(1240, 608)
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
## 아이템 반지름 (ItemManager.ITEM_HALF) 만큼 더 넓혀서 아이템 외곽까지 HUD 에 닿지 않게 한다. 화면 고정 HUD 라 방 좌표와 같다
static func drop_guard_rect() -> Rect2:
	var full_w := SLOT.x + GROUP_GAP + MAGIC_COUNT * SLOT.x + (MAGIC_COUNT - 1) * GAP
	var r := Rect2(
		RIGHT_BOTTOM.x - full_w - BACK_PAD,
		RIGHT_BOTTOM.y - SLOT.y - BACK_PAD,
		full_w + BACK_PAD * 2.0,
		SLOT.y + BACK_PAD * 2.0)
	return r.grow(ItemManager.ITEM_HALF)

## 배웠는지 (Callable (id) -> bool)
var has_skill: Callable
## id -> [남은 쿨타임 초, 전체 쿨타임 초] (Callable (id) -> Array)
var cooldown_of: Callable
## id 를 받아 스킬을 쓴다 (Callable (id))
var use_skill: Callable

var _slots := {}
var _backdrop: Panel


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_backdrop = Panel.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.45)
	style.set_corner_radius_all(4)
	_backdrop.add_theme_stylebox_override("panel", style)
	add_child(_backdrop)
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
	# 대시: 마법이 있으면 그룹과 GROUP_GAP 만큼 띄우고, 없으면 오른쪽 끝에 맞춘다
	var union := Rect2()
	var has_any := false
	if dash_slot != null:
		var dx := (RIGHT_BOTTOM.x - magic_w - GROUP_GAP if not magic.is_empty() else RIGHT_BOTTOM.x) - SLOT.x
		dash_slot.position = Vector2(dx, RIGHT_BOTTOM.y - SLOT.y)
		union = Rect2(dash_slot.position, SLOT)
		has_any = true
	if not magic.is_empty():
		var mr := Rect2(RIGHT_BOTTOM.x - magic_w, RIGHT_BOTTOM.y - SLOT.y, magic_w, SLOT.y)
		union = mr if not has_any else union.merge(mr)
		has_any = true
	_backdrop.visible = has_any
	if has_any:
		_backdrop.position = union.position - Vector2(BACK_PAD, BACK_PAD)
		_backdrop.size = union.size + Vector2(BACK_PAD, BACK_PAD) * 2.0


func slot_of(id: String) -> ActiveSkillSlot:
	return _slots.get(id)


func _on_clicked(id: String) -> void:
	if use_skill.is_valid():
		use_skill.call(id)
