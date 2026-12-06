# 플레이어 이동 (CharacterBody2D). FR-01, FR-08 (무게와 무관한 속도), US-07, US-08
class_name PlayerController
extends CharacterBody2D

@export var move_speed: float = 180.0

const FEET_OFFSET := Vector2(0, 10)


## 방향 그림 (art/cat_player/player_sheet.png: 256x256 셀 1열 x 4행, 걷기 프레임 없음)
## 행 0 = 앞 (아래), 행 1 = 옆 (왼쪽을 봄, 오른쪽은 뒤집기), 행 2 = 미사용, 행 3 = 뒤 (위)
const SHEET := "res://art/cat_player/player_sheet.png"
const CELL := Vector2(256, 256)
const SPRITE_SCALE := 0.3
var _sprite: AnimatedSprite2D


func _ready() -> void:
	_ensure_actions()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 20)
	shape.shape = rect
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _build_frames()
	_sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	# 발 (원점 근처) 이 캐릭터 위치에 오도록 올린다
	_sprite.position = Vector2(0, 8 - CELL.y * SPRITE_SCALE / 2.0)
	_sprite.animation = "down"
	_sprite.play()
	add_child(_sprite)


func _build_frames() -> SpriteFrames:
	var tex: Texture2D = load(SHEET)
	var frames := SpriteFrames.new()
	var rows := {"down": 0, "side": 1, "up": 3}
	for anim in rows:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.set_animation_speed(anim, 1.0)
		# 방향마다 그림 한 장 (걷기 모션 없음)
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(0, rows[anim] * CELL.y, CELL.x, CELL.y)
		frames.add_frame(anim, atlas)
	return frames


## 움직임 방향에 맞춰 걷기 애니메이션을 고른다. 멈추면 첫 프레임
func _update_anim(v: Vector2) -> void:
	if _sprite == null:
		return
	if v == Vector2.ZERO:
		_sprite.frame = 0
		_sprite.pause()
		return
	if absf(v.x) >= absf(v.y):
		# 옆 행은 왼쪽을 보는 그림이다: 왼쪽으로 갈 때는 그대로, 오른쪽으로 갈 때는 뒤집는다
		_sprite.animation = "side"
		_sprite.flip_h = v.x > 0
	elif v.y > 0:
		_sprite.animation = "down"
		_sprite.flip_h = false
	else:
		_sprite.animation = "up"
		_sprite.flip_h = false
	_sprite.play()


## 등짐 (가방) 의 위치: 그림 셀 중심 기준 오프셋 (그림 축척 0.3, 행마다 다름). 옆 방향은 flip_h 에 따라 x 를 뒤집는다
const BAG_OFFSETS := {"down": Vector2(0, -38.8), "side": Vector2(3.6, -46.3), "up": Vector2(-2.4, -41.8)}


## 가방이 있는 화면 (월드) 좌표. 줍기 · 꺼내기 연출의 도착점
func bag_world_position() -> Vector2:
	var off: Vector2 = BAG_OFFSETS.get(_sprite.animation if _sprite != null else "down", BAG_OFFSETS["down"])
	if _sprite != null and _sprite.flip_h:
		off.x = -off.x
	return global_position + off


## 선반 패널이 열려 있는 동안 true: 이동을 멈춘다
var locked := false
## 대시 (환생 스킬): 남은 돌진 시간, 쿨타임, 돌진 방향, 마지막으로 향한 방향
var _dash_left := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector2.DOWN
var _last_dir := Vector2.DOWN
const DASH_SECONDS := 0.15
const DASH_SPEED_MUL := 3.0


func _physics_process(delta: float) -> void:
	if locked:
		velocity = Vector2.ZERO
		_dash_left = 0.0
		_update_anim(Vector2.ZERO)
		return
	_dash_cd = maxf(0.0, _dash_cd - delta)
	# 키보드 방향키로만 이동한다 (마우스 클릭 이동 없음)
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		_last_dir = dir
	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = _dash_dir * current_speed() * DASH_SPEED_MUL
		move_and_slide()
		_update_anim(velocity)
		return
	# BR-U1-09: 손에 든 아이템 무게와 무관하게 속도는 일정
	velocity = dir * current_speed()
	move_and_slide()
	_update_anim(velocity)


## 무게와 무관 (BR-U1-09). 이동 속도 증강만 반영
func current_speed() -> float:
	return WeightRules.carry_speed(move_speed * (1.0 + EconomyManager.augment_bonus("speed") + MetaService.speed_bonus()) * MagicService.speed_mul(), 0)


## 대시를 쓸 수 있으면 0, 아니면 남은 쿨타임 (초)
func dash_wait() -> float:
	return _dash_cd


## 대시: 마지막으로 향한 방향으로 짧게 빠르게 달린다 (스킬을 찍은 경우에만)
func try_dash() -> bool:
	if locked or not MetaService.has_dash() or _dash_cd > 0.0 or _dash_left > 0.0:
		return false
	_dash_dir = _last_dir.normalized()
	_dash_left = DASH_SECONDS
	_dash_cd = MetaService.dash_cooldown()
	return true


func feet_position() -> Vector2:
	return global_position + FEET_OFFSET


## 방향키 (이동), 상호작용 키 (E) 를 실행 시 등록 (project.godot 입력 맵 대신)
static func _ensure_actions() -> void:
	var binds := {
		"move_left": [KEY_LEFT],
		"move_right": [KEY_RIGHT],
		"move_up": [KEY_UP],
		"move_down": [KEY_DOWN],
		"interact": [KEY_X],
		"open_shelf": [KEY_E],
		"shelf_up": [KEY_UP],
		"shelf_down": [KEY_DOWN],
		"shelf_left": [KEY_LEFT],
		"shelf_right": [KEY_RIGHT],
		"drop_item": [KEY_Z],
		"dash": [KEY_SHIFT],
		"find_same": [KEY_Q],
		"mark_item": [KEY_SPACE],
		"village_skip": [KEY_ENTER, KEY_KP_ENTER],
		"reroll": [KEY_R],
		"debug_menu": [KEY_F1],
		"pause": [KEY_P, KEY_ESCAPE],
		"slot_1": [KEY_1, KEY_KP_1],
		"slot_2": [KEY_2, KEY_KP_2],
		"slot_3": [KEY_3, KEY_KP_3],
		"slot_4": [KEY_4, KEY_KP_4],
		"slot_5": [KEY_5, KEY_KP_5],
		"slot_6": [KEY_6, KEY_KP_6],
	}
	for action in binds:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
