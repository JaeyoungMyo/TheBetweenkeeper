# 플레이어 이동 (CharacterBody2D). FR-01, FR-08 (든 개수와 무관한 속도), US-07, US-08
class_name PlayerController
extends CharacterBody2D

@export var move_speed: float = 180.0

const FEET_OFFSET := Vector2(0, 10)


## 걷기 · 정지 그림 (CHAR-01-03-R02): art/cat_player/walk/ 의 PNG 9장 (1312x1199 RGBA, 투명 배경). 이름 규칙: <대상>_<방향>_<포즈>.png (.docs/art/ART_INDEX.md 참고)
## 방향마다 프레임 순서 idle -> walk_a -> idle -> walk_b 를 반복한다 (idle = 정지 자세). 오른쪽은 side 그림을 수평 반전한다.
const WALK_DIR := "res://assets/art/characters/keeper/player/walk/"
const FRAMES := {
	"down": ["player_down_idle.png", "player_down_walk_a.png", "player_down_idle.png", "player_down_walk_b.png"],
	"side": ["player_side_idle.png", "player_side_walk_a.png", "player_side_idle.png", "player_side_walk_b.png"],
	"up": ["player_up_idle.png", "player_up_walk_a.png", "player_up_idle.png", "player_up_walk_b.png"],
}
## 공통 배율 (세 방향 그림 높이의 평균이 기존 시트 표시 높이와 맞도록 정함). 프레임별 크기 정규화는 하지 않는다
const WALK_SCALE := 0.0575
## 걷기 프레임 속도 (초기 제안, 화면 검증 후 확정)
const WALK_FPS := 8.0
## 그림 중심 (캔버스 1312x1199 의 중앙) 을 원점에서 이 위치에 둔다. 발 바닥 (캔버스 y 1135) 이 세계 y 약 +5 에 온다
const SPRITE_POS := Vector2(0, -25.5)
## 대시 점프 그림 (CHAR-01-04-A02): 방향별 1장 (art/cat_player/dash/). 오른쪽은 왼쪽 그림을 반전한다. 발 상승은 그림에 들어 있어 위치를 보정하지 않는다
const JUMP_DIR := "res://assets/art/characters/keeper/player/dash/"
const JUMP_FRAMES := {
	"jump_down": "player_down_dash_jump.png",
	"jump_side": "player_side_dash_jump.png",
	"jump_up": "player_up_dash_jump.png",
}
## 대시 시간 안에서 점프 그림이 보이는 구간 (초기 제안 20% ~ 80%, 0.15초 기준 30 ~ 120ms). 나머지 구간은 정지 I 그림
const DASH_JUMP_FROM := 0.2
const DASH_JUMP_TO := 0.8
## 마법 시전 정면 포즈 (CHAR-01-04-B02): 성공한 시전에만 표시. 정면 원화 1장씩 (art/cat_player/magic/)
const CAST_DIR := "res://assets/art/characters/keeper/player/magic/"
const CAST_FRAMES := {
	"cast_find_same": "player_down_find_same.png",
	"cast_auto_pick": "player_down_auto_pick.png",
	"cast_auto_sort": "player_down_auto_sort.png",
	"cast_time_stop": "player_down_time_stop.png",
}
## 정면 포즈 표시 시간 (초기 제안 0.3초). 실시간으로 센다. 시간 정지 중에도 흐른다 (플레이어는 시간 정지에 멈추지 않음)
const CAST_SECONDS := 0.3
## 시전 포즈의 몸체 맞춤 (PLAY-FIX-03-P05): 원화 캔버스 안에서 고양이 몸체가 작게 그려진 2 · 3번 포즈를 기본 자세 몸체 크기 · 발 위치에 맞춘다.
## scale: 기본 자세 몸체 높이 대비 역수 (auto_pick 0.81, auto_sort 0.70). pos: 기본 자세 발 위치 (월드) 와 몸체 중심에 맞춘 SPRITE_POS 대체값.
## 원화 자체는 다시 그리지 않는다. 이펙트도 같은 배율로 커진다. find_same · time_stop 은 기본 자세와 몸체가 맞아 맞춤하지 않는다.
const CAST_FIT := {
	"cast_auto_pick": {"scale": 1.23, "pos": Vector2(-0.14, -23.9)},
	"cast_auto_sort": {"scale": 1.43, "pos": Vector2(4.6, -26.9)},
}
var _cast_left := 0.0
var _cast_anim := ""
var _sprite: AnimatedSprite2D
var _used_rects: Dictionary = {}  # 그림 -> 투명하지 않은 영역 (픽셀)


func _ready() -> void:
	_ensure_actions()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 20)
	shape.shape = rect
	add_child(shape)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _build_frames()
	_sprite.scale = Vector2(WALK_SCALE, WALK_SCALE)
	# 발 (원점 근처) 이 캐릭터 위치에 오도록 올린다
	_sprite.position = SPRITE_POS
	_sprite.animation = "down"
	_sprite.play()
	add_child(_sprite)


## 지금 보이는 그림 (투명 여백 제외) 이 화면에서 차지하는 영역 (논리 좌표). HUD 가림 판단용이며 이동 · 충돌과 무관하다
func screen_rect() -> Rect2:
	if _sprite == null or not _sprite.is_visible_in_tree():
		return Rect2()
	var tex := _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	if tex == null:
		return Rect2()
	if not _used_rects.has(tex):
		_used_rects[tex] = tex.get_image().get_used_rect()
	var used := Rect2(_used_rects[tex])
	var size := tex.get_size()
	if _sprite.flip_h:
		used.position.x = size.x - used.end.x
	used.position += _sprite.offset - size / 2.0
	return _sprite.get_global_transform_with_canvas() * used


func _build_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	for anim in FRAMES:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.set_animation_speed(anim, WALK_FPS)
		for file in FRAMES[anim]:
			frames.add_frame(anim, load(WALK_DIR + file))
	for anim in JUMP_FRAMES:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.add_frame(anim, load(JUMP_DIR + JUMP_FRAMES[anim]))
	for anim in CAST_FRAMES:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.add_frame(anim, load(CAST_DIR + CAST_FRAMES[anim]))
	return frames


## 시전 포즈 맞춤 (CAST_FIT) 을 적용한다. 맞춤이 없는 애니메이션은 기본 축척 · 위치
func _apply_fit(anim: String) -> void:
	var f: Dictionary = CAST_FIT.get(anim, {})
	var sc: float = f.get("scale", 1.0)
	_sprite.scale = Vector2(WALK_SCALE, WALK_SCALE) * sc
	_sprite.position = f.get("pos", SPRITE_POS)


## 움직임 방향에 맞춰 걷기 애니메이션을 고른다. 멈추면 첫 프레임
func _update_anim(v: Vector2) -> void:
	if _sprite == null:
		return
	_apply_fit(_cast_anim if (_cast_left > 0.0 and _dash_left <= 0.0) else "")
	if _cast_left > 0.0 and _dash_left <= 0.0:
		# 시전 포즈: 정면 원화 한 장. 이동 · 판정은 그대로, 표시만 정면으로 바꾼다. 끝나면 현재 이동 · 정지 방향으로 돌아간다
		_sprite.animation = _cast_anim
		_sprite.flip_h = false
		_sprite.frame = 0
		_sprite.pause()
		return
	if v == Vector2.ZERO:
		# 무입력: 시전 포즈가 끝났으면 기본 대기 자세 (정면) 로 돌아간다 (PLAY-FIX-03-P04). 걷기 행은 그대로 둔다
		if _sprite.animation.begins_with("cast_"):
			_sprite.animation = "down"
			_sprite.flip_h = false
		_sprite.frame = 0
		_sprite.pause()
		return
	var base: String
	if absf(v.x) >= absf(v.y):
		# 옆 행은 왼쪽을 보는 그림이다: 왼쪽으로 갈 때는 그대로, 오른쪽으로 갈 때는 뒤집는다
		base = "side"
		_sprite.flip_h = v.x > 0
	elif v.y > 0:
		base = "down"
		_sprite.flip_h = false
	else:
		base = "up"
		_sprite.flip_h = false
	if _dash_left > 0.0:
		# 대시 중: 정지 I → 점프 J → 정지 I. 화면 표시만 바꾸며 이동 · 판정은 건드리지 않는다
		var elapsed := DASH_SECONDS - _dash_left
		var jumping := elapsed >= DASH_SECONDS * DASH_JUMP_FROM and elapsed < DASH_SECONDS * DASH_JUMP_TO
		_sprite.animation = "jump_" + base if jumping else base
		_sprite.frame = 0
		_sprite.pause()
		return
	_sprite.animation = base
	_sprite.play()


## 등짐 (가방) 의 위치: 그림 셀 중심 기준 오프셋 (그림 축척 0.3, 행마다 다름). 옆 방향은 flip_h 에 따라 x 를 뒤집는다
const BAG_OFFSETS := {"down": Vector2(0, -38.8), "side": Vector2(3.6, -46.3), "up": Vector2(-2.4, -41.8)}


## 가방이 있는 화면 (월드) 좌표. 줍기 · 꺼내기 연출의 도착점
func bag_world_position() -> Vector2:
	var key := "down"
	if _sprite != null and not _sprite.animation.begins_with("cast_"):
		key = _sprite.animation.trim_prefix("jump_")  # 대시 점프 · 정지 방향 (시전 포즈는 정면 기준)
	var off: Vector2 = BAG_OFFSETS.get(key, BAG_OFFSETS["down"])
	if _sprite != null and _sprite.flip_h:
		off.x = -off.x
	return global_position + off


## 선반 · 전달 모드 창이 열려 있는 동안 true: 이동을 멈춘다
var locked := false
## 대시 (환생 스킬): 남은 돌진 시간, 쿨타임, 돌진 방향, 마지막으로 향한 방향
var _dash_left := 0.0
var _dash_cd := 0.0
# 2단계: 경쾌한 발걸음 (대시 직후), 정리의 달인 (직접 적재 5초 가속), 게임 시계
var _light_left := 0.0
var _sort_left := 0.0
var _idle_sec := 0.0
var _clock := 0.0
var _placed_at: Array[float] = []
var _dash_dir := Vector2.DOWN
var _last_dir := Vector2.DOWN
const DASH_SECONDS := 0.15
const DASH_SPEED_MUL := 3.0


func _physics_process(delta: float) -> void:
	EconomyManager.v22_tick(delta)
	_cast_left = maxf(0.0, _cast_left - delta)
	if locked:
		_update_walk_time(delta, false)
		velocity = Vector2.ZERO
		_dash_left = 0.0
		_cast_left = 0.0  # 잠금 (선반 · 전달 창) 이면 시전 포즈도 즉시 취소
		_update_anim(Vector2.ZERO)
		return
	if not DungeonManager.player_cooldown_frozen():  # 시간 정지 스킬 중에만 대시 쿨타임이 멈춘다 (디버그 정지는 쿨타임 정상)
		_dash_cd = maxf(0.0, _dash_cd - delta)
	_clock += delta
	_light_left = maxf(0.0, _light_left - delta)
	_sort_left = maxf(0.0, _sort_left - delta)
	EconomyManager.v22_record_path(global_position, delta)  # M06 경로
	# WASD (다시 정한 키) 로만 이동한다 (마우스 클릭 이동 없음)
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		_last_dir = dir
	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = _dash_dir * current_speed() * DASH_SPEED_MUL
		move_and_slide()
		_update_walk_time(delta, dir.dot(get_position_delta()) > 0.001)
		_update_anim(velocity)
		return
	# BR-U1-09: 손에 든 아이템과 무관하게 속도는 일정
	velocity = dir * current_speed()
	move_and_slide()
	_update_walk_time(delta, dir.dot(get_position_delta()) > 0.001)
	_update_anim(velocity)


## 입력으로 실제 이동한 시간만 센다. 벽에 막혀 정지하면 발걸음 효과가 끝난다.
func _update_walk_time(delta: float, walked: bool) -> void:
	if walked:
		_idle_sec = 0.0
		EconomyManager.v22_walk_sec += delta
	else:
		_idle_sec += delta
		if _idle_sec >= 0.25:
			EconomyManager.v22_walk_sec = 0.0


## 든 아이템과 무관 (BR-U1-09). 이동 속도 증강 · 스킬 · 주문서만 반영
func current_speed() -> float:
	var ctx := {"dash_recent": _light_left > 0.0, "quest": _quest_active(), "sort_fast": _sort_left > 0.0}
	return compose_speed(move_speed, EconomyManager.augment_bonus("speed") + EconomyManager.v22_move_bonus(), MetaService.move_bonus(ctx), MagicService.speed_mul())


## 이동 속도 합연산 (DEC-02): 기본 x (1 + 구형·V2.2 증강 + 영구 스킬 + 주문서 기여분). 주문서 기여분 = 배율 - 1
static func compose_speed(base: float, augment: float, skill: float, magic_mul: float) -> float:
	return base * (1.0 + augment + skill + (magic_mul - 1.0))


## 긴급 요청 진행 중인지 (신속한 배달)
func _quest_active() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	return tree.root.has_node("DungeonManager") and tree.root.get_node("DungeonManager").quests.is_active()


## 직접 적재 한 번 (보자기 → 선반, 플레이어가 직접 한 것만). 최근 5초에 3개 이상이면 정리의 달인 가속
func note_direct_placement() -> void:
	_placed_at.append(_clock)
	while not _placed_at.is_empty() and _clock - _placed_at[0] > MetaService.SORT_WINDOW:
		_placed_at.pop_front()
	if _placed_at.size() >= MetaService.SORT_COUNT:
		_sort_left = MetaService.SORT_WINDOW  # 활성 중 추가 적재는 갱신 (중첩 없음)


## 대시를 쓸 수 있으면 0, 아니면 남은 쿨타임 (초)
func dash_wait() -> float:
	return _dash_cd


## 대시: 마지막으로 향한 방향으로 짧게 빠르게 달린다 (스킬을 찍은 경우에만)
var _dash_disabled := false


## 마지막 요청 모드 등에서 대시를 막는다 (켜면 진행 중인 대시도 끝난다)
func set_dash_disabled(v: bool) -> void:
	_dash_disabled = v
	if v:
		_dash_left = 0.0


func try_dash() -> bool:
	if _dash_disabled or locked or not MetaService.has_dash() or _dash_cd > 0.0 or _dash_left > 0.0:
		return false
	_dash_dir = _last_dir.normalized()
	_dash_left = DASH_SECONDS
	_cast_left = 0.0  # 대시가 시작되면 시전 포즈는 취소 (우선순위: 잠금 > 대시 > 시전 > 이동)
	_dash_cd = MetaService.dash_cooldown()
	_light_left = MetaService.light_step_seconds() if MetaService.level("light_step") > 0 else 0.0
	return true


## 성공한 시전 (dash 제외) 에 호출. 잠금 · 대시 중이면 무시한다. 같은 스킬을 다시 쓰면 타이머를 새로 시작한다
func show_cast_pose(id: String) -> void:
	var anim := "cast_" + id
	if locked or _dash_left > 0.0 or not CAST_FRAMES.has(anim):
		return
	_cast_anim = anim
	_cast_left = CAST_SECONDS
	_update_anim(velocity)


func feet_position() -> Vector2:
	return global_position + FEET_OFFSET


## 이동 (WASD), 줍기 (Space), 창 (E) 등 키를 실행 시 등록 (project.godot 입력 맵 대신).
## 기본 키는 KeyBindings.DEFAULTS 를 따른다. 선반 조작 키는 없다 (마우스로만, KEY-14)
static func _ensure_actions() -> void:
	var binds := {
		"village_skip": [KEY_ENTER, KEY_KP_ENTER],
		"reroll": [KEY_R],
		"debug_menu": [KEY_F1],
		"pause": [KEY_ESCAPE],
	}
	for action in KeyBindings.DEFAULTS:
		binds[action] = [KeyBindings.DEFAULTS[action]]
	for action in binds:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
