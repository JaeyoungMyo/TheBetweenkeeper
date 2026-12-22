# 용사 패널 시제품 (HERO-DUNGEON-01 D01): 화면 하단 1280 x 184 의 횡스크롤 연출.
# 시각 전용이다. 게임 상태를 읽기만 하고 (snapshot), 전투 시간 · 판정 · 보상은 바꾸지 않는다.
# 상태가 바뀌면 연출을 바로 끊는다 (연출 때문에 진행을 늦추지 않는다)
class_name HeroStage
extends Control

const RECT := Rect2(0, 536, 1280, 184)
## 아트가 있는 던전. 그 밖의 던전은 예전 진행 바를 그대로 쓴다
const STAGE_DUNGEONS := [1]
const GROUND_Y := 164.0  # 발 위치 (무대 로컬). 배경 흙길 안
const FOOT := Vector2(128, 232)  # 캐릭터 PNG (256 x 256) 의 발 기준점
const HERO_X := 440.0
const ENEMY_X := 580.0
const BOSS_X := 660.0
const SPAWN_X := 1380.0
## 배율 = 목표 내용 높이 / 기본 자세 내용 높이. 같은 캐릭터의 모든 자세에 같은 값을 쓴다
const HERO_SCALE := 96.0 / 193.0
const MONSTER_SCALE := 72.0 / 104.0
const BOSS_SCALE := 128.0 / 185.0

## 연출 시간 (초). 게임 타이머와 무관하다
const SCROLL_SPEED := 160.0
const APPROACH_SEC := 1.0
const CYCLE_SEC := 3.0  # 공방 한 번: 0.0 용사 공격, 1.5 적 공격
const VICTORY_SEC := 0.8
const DEFEAT_HIT_SEC := 0.35
const DEFEAT_SEC := 1.4

const BG := preload("res://assets/art/environment/dungeon/bg_01.png")
const HERO := {
	"idle": preload("res://assets/art/characters/hero/hero_idle.png"),
	"attack": preload("res://assets/art/characters/hero/hero_attack.png"),
	"hit": preload("res://assets/art/characters/hero/hero_hit.png"),
	"down": preload("res://assets/art/characters/hero/hero_down.png"),
	"sit": preload("res://assets/art/characters/hero/hero_sit.png"),  # 휴식 연출 (후속) 용
}
const ENEMY := {
	"slime": {"idle": preload("res://assets/art/characters/monster/slime_green_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"rat": {"idle": preload("res://assets/art/characters/monster/field_rat_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"king_slime": {"idle": preload("res://assets/art/characters/boss/king_slime_idle.png"),
		"attack": preload("res://assets/art/characters/boss/king_slime_attack.png"), "scale": BOSS_SCALE, "x": BOSS_X},
}
const GRAY_SHADER := preload("res://shaders/stage_gray.gdshader")

## 지금 무대를 보여 줄 상태인지 (던전 UI 가 진행 바와 바꿔 그린다)
var active := false
var hero_pose := "idle"
var enemy_id := ""
var enemy_attacking := false
var grayed := false
var scroll := 0.0

var _bg: Array[Sprite2D] = []
var _hero: Sprite2D
var _enemy: Sprite2D
var _dungeon := 0
var _battle := 0  # 연출 중인 전투 번호 (0 = 전투 아님)
var _fight_t := 0.0
var _walk_t := 0.0
var _victory_left := 0.0
var _defeat_left := 0.0


func _init() -> void:
	name = "hero-stage"
	position = RECT.position
	size = RECT.size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var mat := ShaderMaterial.new()
	mat.shader = GRAY_SHADER
	material = mat
	for i in 2:
		var s := _sprite(BG, CanvasItem.TEXTURE_FILTER_LINEAR)
		_bg.append(s)
	_hero = _sprite(HERO["idle"], CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_hero.offset = -FOOT
	_hero.scale = Vector2.ONE * HERO_SCALE
	_enemy = _sprite(null, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_enemy.offset = -FOOT
	var line := ColorRect.new()  # 창고와 나누는 단순 경계선
	line.size = Vector2(RECT.size.x, 2)
	line.color = Color(0.12, 0.08, 0.06)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.use_parent_material = true
	add_child(line)
	_apply()


func _sprite(tex: Texture2D, filter: CanvasItem.TextureFilter) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.texture_filter = filter
	s.use_parent_material = true
	add_child(s)
	return s


## 긴급 요청 실패 (용사가 쓰러짐): 피격 → 쓰러짐 → 대기를 한 번
func defeat() -> void:
	_defeat_left = DEFEAT_SEC


func reset() -> void:
	_battle = 0
	_fight_t = 0.0
	_walk_t = 0.0
	_victory_left = 0.0
	_defeat_left = 0.0
	enemy_id = ""


## snap: dungeon (번호), state (DungeonFlow.State), running, village, tutorial, battle_index, battle_total,
## quest (긴급 요청 중), frozen (시간 정지 등)
func advance(snap: Dictionary, delta: float) -> void:
	var no := int(snap["dungeon"])
	var state: int = snap["state"]
	if no != _dungeon:
		_dungeon = no
		reset()
	if not STAGE_DUNGEONS.has(no) or bool(snap["tutorial"]) or bool(snap["village"]) or state == DungeonFlow.State.GAME_OVER:
		reset()
		active = false
		return
	var fighting := state == DungeonFlow.State.IN_BATTLE
	if fighting and _battle != int(snap["battle_index"]):
		_battle = int(snap["battle_index"])
		_fight_t = 0.0
		_victory_left = 0.0
		enemy_id = _enemy_for(_battle, int(snap["battle_total"]))
	elif not fighting and _battle != 0:
		_battle = 0
		_victory_left = VICTORY_SEC  # 전투가 실제로 끝난 뒤에만 승리 (적 점멸 · 소멸)

	grayed = bool(snap["quest"])
	if not bool(snap["frozen"]):
		var defeated := _defeat_left > 0.0  # 연속 요청 중이어도 (회색인 채) 쓰러짐은 보여 준다
		_defeat_left = maxf(0.0, _defeat_left - delta)
		if _victory_left > 0.0:
			if defeated or not grayed:
				_victory_left = maxf(0.0, _victory_left - delta)  # 쓰러짐과 겹치면 같이 흘러 화면을 오래 붙잡지 않는다
				if _victory_left <= 0.0:
					enemy_id = ""
		elif not defeated and not grayed:
			if _battle != 0:
				if _fight_t < APPROACH_SEC:
					scroll += SCROLL_SPEED * delta
				_fight_t += delta
			elif state == DungeonFlow.State.READY:
				enemy_id = ""
				scroll += SCROLL_SPEED * delta
				_walk_t += delta
	# 휴식 · 판매 아트가 아직 없다: 마지막 전투의 승리 · 쓰러짐만 마저 보여 주고 예전 화면으로 돌아간다
	if state == DungeonFlow.State.IN_BATTLE:
		active = true
	elif state == DungeonFlow.State.READY:
		active = bool(snap["running"])
	else:
		active = _victory_left > 0.0 or _defeat_left > 0.0
	_apply()


## D01: 보스 (마지막 전투) 는 대왕 슬라임, 그 앞 전투는 슬라임 → 들쥐 순
func _enemy_for(index: int, total: int) -> String:
	if index >= total:
		return "king_slime"
	return "slime" if index % 2 == 1 else "rat"


func _apply() -> void:
	(material as ShaderMaterial).set_shader_parameter("amount", 1.0 if grayed else 0.0)
	var shift := -floorf(fposmod(scroll, RECT.size.x))
	_bg[0].position = Vector2(shift, 0)
	_bg[1].position = Vector2(shift + RECT.size.x, 0)

	hero_pose = "idle"
	enemy_attacking = false
	var hero_at := Vector2(HERO_X, GROUND_Y)
	var enemy_at := Vector2.ZERO
	var tint := Color.WHITE
	var shown := enemy_id != ""
	if shown:
		enemy_at = Vector2(float(ENEMY[enemy_id]["x"]), GROUND_Y)
	if _battle != 0 and _fight_t < APPROACH_SEC:
		enemy_at.x = lerpf(SPAWN_X, enemy_at.x, _fight_t / APPROACH_SEC)
		hero_at.y -= _bob(_fight_t)
	elif _battle != 0 and _defeat_left <= 0.0:
		var c := fmod(_fight_t - APPROACH_SEC, CYCLE_SEC)
		if c < 0.45:
			hero_pose = "attack"
			hero_at.x += sin(PI * c / 0.45) * 36.0
			if c > 0.2:
				tint = Color(1.6, 1.6, 1.6)  # 타격 점멸
		elif c >= 1.5 and c < 2.0:
			enemy_attacking = true
			if not ENEMY[enemy_id].has("attack"):
				enemy_at.x -= sin(PI * (c - 1.5) / 0.5) * 40.0  # 일반 적: 짧은 돌진
			if c > 1.68:
				hero_pose = "hit"
	elif _battle == 0 and _victory_left <= 0.0:
		hero_at.y -= _bob(_walk_t)
	if _defeat_left > 0.0:
		hero_pose = "hit" if _defeat_left > DEFEAT_SEC - DEFEAT_HIT_SEC else "down"
		hero_at = Vector2(HERO_X, GROUND_Y)
	if _victory_left > 0.0:
		tint = Color(2.0, 2.0, 2.0, _victory_left / VICTORY_SEC)
		shown = shown and int(_victory_left * 10.0) % 2 == 1  # 점멸 후 소멸

	_hero.texture = HERO[hero_pose]
	_hero.position = hero_at
	_enemy.visible = shown
	if enemy_id != "":
		var e: Dictionary = ENEMY[enemy_id]
		_enemy.texture = e["attack"] if enemy_attacking and e.has("attack") else e["idle"]
		_enemy.scale = Vector2.ONE * float(e["scale"])
		_enemy.position = enemy_at
		_enemy.self_modulate = tint


static func _bob(t: float) -> float:
	return absf(sin(t * TAU * 1.6)) * 6.0
