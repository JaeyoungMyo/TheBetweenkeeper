# 용사 패널 (HERO-DUNGEON-01): 화면 하단 1280 x 184.
# D01 ~ D10: 던전 1 ~ 10 의 횡스크롤 전투 · 이동. CAMP: 모든 던전의 휴식 (밤) · 상인 판매 (낮) 를 고정 야영지로 보여 준다.
# 시각 전용이다. 게임 상태를 읽기만 하고 (snapshot), 전투 시간 · 판정 · 보상은 바꾸지 않는다.
# 상태가 바뀌면 연출을 바로 끊는다 (연출 때문에 진행을 늦추지 않는다)
class_name HeroStage
extends Control

const RECT := Rect2(0, 536, 1280, 184)
const FOOT := Vector2(128, 232)  # 캐릭터 PNG (256 x 256) 의 발 기준점
const HERO_X := 440.0
const ENEMY_X := 580.0
const BOSS_X := 660.0
const SPAWN_X := 1380.0
## 배율 = 목표 내용 높이 / 기본 자세 내용 높이. 같은 캐릭터의 모든 자세에 같은 값을 쓴다
const HERO_SCALE := 96.0 / 193.0
const MONSTER_SCALE := 72.0 / 104.0
const BOSS_SCALE := 128.0 / 185.0
const GOLEM_SCALE := 128.0 / 161.0  # 바위 골렘 기본 자세 내용 높이 161. 공격 자세도 같은 배율
const ANCIENT_GOLEM_SCALE := 128.0 / 158.0  # 고대 · 얼음 골렘 기본 자세 내용 높이 158
const MIDBOSS_SCALE := 100.0 / 104.0  # 중간 보스 = 일반 슬라임 그림 확대 (일반 72px 와 보스 128px 사이)
const SCORPION_SCALE := 72.0 / 168.0  # 전갈은 그림이 화면을 꽉 채워 높이 72 에 맞춘다
const SANDWORM_SCALE := 128.0 / 214.0
const FIRE_LIZARD_SCALE := 72.0 / 155.0  # 전갈처럼 화면을 꽉 채운 그림은 높이 72 에 맞춘다
const FIRE_DRAGON_SCALE := 128.0 / 165.0
const IMP_SCALE := 72.0 / 208.0  # 날개 · 뿔까지 화면을 꽉 채운 그림은 높이 72 에 맞춘다
const DARK_DEMON_SCALE := 128.0 / 170.0
const GARGOYLE_SCALE := 72.0 / 178.0
const DEMON_KING_SCALE := 150.0 / 148.0  # 최종 보스만 더 크게 (대표 요청)
const THRONE_SCALE := 0.55  # 왕좌 높이 약 115px (마왕보다 작게)
const THRONE_X := 865.0  # 마왕 뒤 (오른쪽)
const BAT_LIFT := 28.0  # 박쥐는 바닥에서 띄워 그린다 (그림 위치만)

## 연출 시간 (초). 게임 타이머와 무관하다
const SCROLL_SPEED := 160.0
const APPROACH_SEC := DungeonFlow.ENCOUNTER_SECONDS  # 마주치는 순간부터 긴급 요청이 나올 수 있다
# 공격 때 전진 거리 (그림 위치만, 전투 판정과 무관)
const HERO_DASH := 36.0
const HERO_BOSS_DASH := 90.0  # 보스는 멀리 서 있어 더 나아간다
const ENEMY_DASH := 40.0
const BOSS_DASH := 90.0
const CYCLE_SEC := 3.0  # 공방 한 번: 0.0 용사 공격, 1.5 적 공격
const VICTORY_SEC := 0.8
const DEFEAT_HIT_SEC := 0.35
const DEFEAT_SEC := 1.4

## 야영지 (무대 로컬 좌표). 배율은 96 x 96 캔버스 기준 (승인 합성 시안과 같은 크기)
const CAMP_SCALE := 96.0 / 256.0
const STUMP_AT := Vector2(548, 138)  # 앉은 용사: 왼쪽 그루터기 상면
const STAND_AT := Vector2(548, 158)  # 일어선 용사: 그루터기 앞 땅
const MERCHANT_AT := Vector2(820, 158)
const MERCHANT_OUT_X := 1340.0
const MERCHANT_IN_SEC := 1.2
const LEAVE_SEC := 0.8
const FADE_SEC := 0.25  # 밤 → 낮 겹쳐 녹기
const SLEEP_AFTER := 1.0 / 3.0  # 휴식 시간 중 이만큼 지나면 텐트에 들어가 잔다
const ZZZ_AT := Vector2(388, 70)  # 텐트 위

const CAMP_DAY := preload("res://assets/art/environment/camp/camp_day.png")
const CAMP_NIGHT := preload("res://assets/art/environment/camp/camp_night.png")
const MERCHANT := preload("res://assets/art/characters/npc/merchant_idle.png")
## 전투 · 이동 아트가 있는 던전. 그 밖의 던전의 전투 · 이동은 예전 진행 바를 그대로 쓴다.
## ground = 발 위치 (무대 로컬, 배경 흙길 안), normal = 보스 앞 전투의 적 (순서대로)
const STAGES := {
	1: {"bg": preload("res://assets/art/environment/dungeon/bg_01.png"), "ground": 164.0, "normal": ["slime", "rat"], "boss": "king_slime"},
	2: {"bg": preload("res://assets/art/environment/dungeon/bg_02.png"), "ground": 148.0, "normal": ["slime_yellow", "boar"], "boss": "king_slime_yellow"},
	3: {"bg": preload("res://assets/art/environment/dungeon/bg_03.png"), "ground": 148.0, "normal": ["slime_poison", "wolf"], "boss": "king_slime_poison"},
	4: {"bg": preload("res://assets/art/environment/dungeon/bg_04.png"), "ground": 150.0, "normal": ["slime_ore", "bat"], "boss": "rock_golem"},
	5: {"bg": preload("res://assets/art/environment/dungeon/bg_05.png"), "ground": 150.0, "normal": ["slime_cursed", "skeleton"], "boss": "ancient_golem"},
	6: {"bg": preload("res://assets/art/environment/dungeon/bg_06.png"), "ground": 150.0, "normal": ["slime_ice", "yeti"], "boss": "ice_golem"},
	7: {"bg": preload("res://assets/art/environment/dungeon/bg_07.png"), "ground": 150.0, "normal": ["slime_sand", "scorpion"], "midboss": "slime_sand_big", "boss": "sandworm"},
	8: {"bg": preload("res://assets/art/environment/dungeon/bg_08.png"), "ground": 150.0, "normal": ["slime_fire", "fire_lizard"], "midboss": "slime_fire_big", "boss": "fire_dragon"},
	9: {"bg": preload("res://assets/art/environment/dungeon/bg_09.png"), "ground": 150.0, "normal": ["slime_dark", "imp"], "midboss": "slime_dark_big", "boss": "dark_demon"},
	10: {"bg": preload("res://assets/art/environment/dungeon/bg_10.png"), "ground": 156.0, "normal": ["slime_dark", "gargoyle"],
		"midboss": ["fire_dragon", "dark_demon"], "boss": "demon_king", "throne": preload("res://assets/art/environment/dungeon/demon_king_throne.png")},
}
const HERO := {
	"idle": preload("res://assets/art/characters/hero/hero_idle.png"),
	"attack": preload("res://assets/art/characters/hero/hero_attack.png"),
	"hit": preload("res://assets/art/characters/hero/hero_hit.png"),
	"down": preload("res://assets/art/characters/hero/hero_down.png"),
	"sit": preload("res://assets/art/characters/hero/hero_sit.png"),  # 야영지
}
const ENEMY := {
	"slime": {"idle": preload("res://assets/art/characters/monster/slime_green_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"rat": {"idle": preload("res://assets/art/characters/monster/field_rat_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"king_slime": {"idle": preload("res://assets/art/characters/boss/king_slime_idle.png"),
		"attack": preload("res://assets/art/characters/boss/king_slime_attack.png"), "scale": BOSS_SCALE, "x": BOSS_X},
	"slime_yellow": {"idle": preload("res://assets/art/characters/monster/slime_yellow_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"boar": {"idle": preload("res://assets/art/characters/monster/boar_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"king_slime_yellow": {"idle": preload("res://assets/art/characters/boss/king_slime_yellow_idle.png"),
		"attack": preload("res://assets/art/characters/boss/king_slime_yellow_attack.png"), "scale": BOSS_SCALE, "x": BOSS_X},
	"slime_poison": {"idle": preload("res://assets/art/characters/monster/slime_poison_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"wolf": {"idle": preload("res://assets/art/characters/monster/wolf_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"king_slime_poison": {"idle": preload("res://assets/art/characters/boss/king_slime_poison_idle.png"),
		"attack": preload("res://assets/art/characters/boss/king_slime_poison_attack.png"), "scale": BOSS_SCALE, "x": BOSS_X},
	"slime_ore": {"idle": preload("res://assets/art/characters/monster/slime_ore_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"bat": {"idle": preload("res://assets/art/characters/monster/bat_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X, "lift": BAT_LIFT},
	"rock_golem": {"idle": preload("res://assets/art/characters/boss/rock_golem_idle.png"),
		"attack": preload("res://assets/art/characters/boss/rock_golem_attack.png"), "scale": GOLEM_SCALE, "x": BOSS_X},
	"slime_cursed": {"idle": preload("res://assets/art/characters/monster/slime_cursed_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"skeleton": {"idle": preload("res://assets/art/characters/monster/skeleton_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"ancient_golem": {"idle": preload("res://assets/art/characters/boss/ancient_golem_idle.png"),
		"attack": preload("res://assets/art/characters/boss/ancient_golem_attack.png"), "scale": ANCIENT_GOLEM_SCALE, "x": BOSS_X},
	"slime_ice": {"idle": preload("res://assets/art/characters/monster/slime_ice_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"yeti": {"idle": preload("res://assets/art/characters/monster/yeti_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"ice_golem": {"idle": preload("res://assets/art/characters/boss/ice_golem_idle.png"),
		"attack": preload("res://assets/art/characters/boss/ice_golem_attack.png"), "scale": ANCIENT_GOLEM_SCALE, "x": BOSS_X},
	"slime_sand": {"idle": preload("res://assets/art/characters/monster/slime_sand_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"slime_sand_big": {"idle": preload("res://assets/art/characters/monster/slime_sand_idle.png"), "scale": MIDBOSS_SCALE, "x": ENEMY_X + 20.0},
	"scorpion": {"idle": preload("res://assets/art/characters/monster/scorpion_idle.png"), "scale": SCORPION_SCALE, "x": ENEMY_X},
	"sandworm": {"idle": preload("res://assets/art/characters/boss/sandworm_idle.png"),
		"attack": preload("res://assets/art/characters/boss/sandworm_attack.png"), "scale": SANDWORM_SCALE, "x": BOSS_X - 20.0},
	"slime_fire": {"idle": preload("res://assets/art/characters/monster/slime_fire_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"slime_fire_big": {"idle": preload("res://assets/art/characters/monster/slime_fire_idle.png"), "scale": MIDBOSS_SCALE, "x": ENEMY_X + 20.0},
	"fire_lizard": {"idle": preload("res://assets/art/characters/monster/fire_lizard_idle.png"), "scale": FIRE_LIZARD_SCALE, "x": ENEMY_X},
	"fire_dragon": {"idle": preload("res://assets/art/characters/boss/fire_dragon_idle.png"),
		"attack": preload("res://assets/art/characters/boss/fire_dragon_attack.png"), "scale": FIRE_DRAGON_SCALE, "x": BOSS_X},
	"slime_dark": {"idle": preload("res://assets/art/characters/monster/slime_dark_idle.png"), "scale": MONSTER_SCALE, "x": ENEMY_X},
	"slime_dark_big": {"idle": preload("res://assets/art/characters/monster/slime_dark_idle.png"), "scale": MIDBOSS_SCALE, "x": ENEMY_X + 20.0},
	"imp": {"idle": preload("res://assets/art/characters/monster/imp_idle.png"), "scale": IMP_SCALE, "x": ENEMY_X},
	"dark_demon": {"idle": preload("res://assets/art/characters/boss/dark_demon_idle.png"),
		"attack": preload("res://assets/art/characters/boss/dark_demon_attack.png"), "scale": DARK_DEMON_SCALE, "x": BOSS_X},
	"gargoyle": {"idle": preload("res://assets/art/characters/monster/gargoyle_idle.png"), "scale": GARGOYLE_SCALE, "x": ENEMY_X},
	"demon_king": {"idle": preload("res://assets/art/characters/boss/demon_king_idle.png"),
		"attack": preload("res://assets/art/characters/boss/demon_king_attack.png"), "scale": DEMON_KING_SCALE, "x": BOSS_X + 30.0},
}
const GRAY_SHADER := preload("res://shaders/stage_gray.gdshader")

## 지금 무대를 보여 줄 상태인지 (던전 UI 가 진행 바와 바꿔 그린다)
var active := false
var hero_pose := "idle"
var enemy_id := ""
var enemy_attacking := false
var grayed := false
var scroll := 0.0
var camp := ""  # "" | "rest" (밤) | "sale" (낮) | "leave" (상인 퇴장)
var sleeping := false  # 텐트 안 (Zzz)
var merchant_on := false

var _camp: Sprite2D
var _night: Sprite2D  # 낮 배경 위에서 옅어지는 밤 그림
var _fade_left := 0.0
var _merchant: Sprite2D
var _zzz: Zzz
var _merchant_t := 0.0
var _leave_left := 0.0
var _leave_from := 0.0
var _zzz_t := 0.0

var _bg: Array[Sprite2D] = []
var _hero: Sprite2D
var _throne: Sprite2D  # 최종 보스 뒤 소품 (배경 반복과 별개)
var _enemy: Sprite2D
var _dungeon := 0
var _ground := 164.0
var _battle := 0  # 연출 중인 전투 번호 (0 = 전투 아님)
var _fight_t := 0.0
var _walk_t := 0.0
var _victory_left := 0.0
var _defeat_left := 0.0

## UI-FEEDBACK-02 STEP03: 용사 영역 안 알림. 보스 · 중간 보스 는 그 캐릭터 머리 위, 용사 쓰러짐은 용사 머리 위, 던전 시작은 하단 중앙.
## 상단 중앙 알림을 대신한다. 이벤트 1회당 SAY_SEC 초 (앞뒤 SAY_FADE 초 페이드) 보이고 사라진다. 조작 · 게임 진행에는 관여하지 않는다.
enum Anchor { NONE = -1, HERO, ENEMY, CENTER }
const SAY_SEC := 2.0
const SAY_FADE := 0.25
const SAY_RISE := 6.0  # 등장 시 아래에서 위로 올라오는 거리 (px)
const SAY_FONT_SIZE := 22  # 기본 크기 (중간 보스 · 용사 쓰러짐)
const SAY_BOSS_FONT_SIZE := 26  # STEP04: 보스 등장
const SAY_DUNGEON_FONT_SIZE := 28  # STEP04: 던전 시작
const SAY_BOSS_COLOR := Color("#FF5555")  # STEP04: 보스 등장 (붉은색)
const SAY_MIDBOSS_COLOR := Color("#FFB057")  # STEP04: 중간 보스 등장 (주황색)
const SAY_MARGIN := 6.0  # 용사 영역 가장자리 여백
const SAY_ENEMY_INSET := 100.0  # 적이 화면 오른쪽 끝에서 이만큼 안으로 들어온 뒤 문구를 띄운다 (등장 이동 중 가장자리에 붙지 않게)
var _head_rows: Dictionary = {}  # 텍스처 → 실제로 그려진 첫 줄 (px). 여백이 있는 그림도 머리 바로 위에 붙인다
var _say: Label
var _say_anchor: int = Anchor.NONE
var _say_left := 0.0
var _say_hold := false  # 이벤트 신호 직후 한 번은 무대가 아직 이전 전투 상태라서 건너뛴다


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
		var s := _sprite(STAGES[1]["bg"], CanvasItem.TEXTURE_FILTER_LINEAR)
		_bg.append(s)
	_hero = _sprite(HERO["idle"], CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_hero.offset = -FOOT
	_hero.scale = Vector2.ONE * HERO_SCALE
	_enemy = _sprite(null, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_enemy.offset = -FOOT
	_throne = _sprite(null, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_throne.offset = -FOOT
	_throne.scale = Vector2.ONE * THRONE_SCALE
	move_child(_throne, _hero.get_index())  # 배경 앞, 용사 · 적 뒤
	_camp = _sprite(CAMP_DAY, CanvasItem.TEXTURE_FILTER_LINEAR)
	move_child(_camp, _hero.get_index())  # 야영지 배경은 용사 뒤
	_night = _sprite(CAMP_NIGHT, CanvasItem.TEXTURE_FILTER_LINEAR)
	move_child(_night, _hero.get_index())  # 낮 배경 위, 용사 뒤
	_merchant = _sprite(MERCHANT, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	_merchant.offset = -FOOT
	_merchant.scale = Vector2.ONE * CAMP_SCALE
	_zzz = Zzz.new()
	_zzz.position = ZZZ_AT
	_zzz.use_parent_material = true
	add_child(_zzz)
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


## snap: dungeon (번호), state (DungeonFlow.State), running, village (방문 중), selling (판매 중), tutorial,
## battle_index, battle_total, quest (긴급 요청 중), frozen (시간 정지 등), sleep_left, sleep_total
func advance(snap: Dictionary, delta: float) -> void:
	_tick_say(delta)
	var no := int(snap["dungeon"])
	var state: int = snap["state"]
	if no != _dungeon:
		_dungeon = no
		reset()
		if STAGES.has(no):
			scroll = 0.0
			_ground = float(STAGES[no]["ground"])
			for b in _bg:
				b.texture = STAGES[no]["bg"]
	if bool(snap["tutorial"]) or state == DungeonFlow.State.GAME_OVER:
		reset()
		_end_camp()
		active = false
		_apply()
		return
	var trading := bool(snap["village"]) or state == DungeonFlow.State.VILLAGE_HANDOFF
	grayed = bool(snap["quest"])
	var road := false
	if trading or not STAGES.has(no):
		reset()  # 상인 판매는 바로 전환한다 (남은 전투 연출은 끊는다)
	else:
		road = _advance_road(snap, delta)
	_advance_camp(snap, trading, delta)
	active = camp != "" or road
	_apply()


## 전투 · 이동 연출. 무대를 보여 줄 상태면 true
func _advance_road(snap: Dictionary, delta: float) -> bool:
	var state: int = snap["state"]
	var fighting := state == DungeonFlow.State.IN_BATTLE
	if fighting and _battle != int(snap["battle_index"]):
		_battle = int(snap["battle_index"])
		_fight_t = 0.0
		_victory_left = 0.0
		enemy_id = _enemy_for(_battle, int(snap["battle_total"]), bool(snap.get("midboss", false)))
	elif not fighting and _battle != 0:
		_battle = 0
		_victory_left = VICTORY_SEC  # 전투가 실제로 끝난 뒤에만 승리 (적 점멸 · 소멸)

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
	if fighting:
		return true
	if state == DungeonFlow.State.READY:
		return bool(snap["running"])
	return _victory_left > 0.0 or _defeat_left > 0.0


## 야영지: 게임 타이머는 만들지 않고 지금 상태와 남은 휴식 시간만 따른다
func _advance_camp(snap: Dictionary, trading: bool, delta: float) -> void:
	var state: int = snap["state"]
	var tick := 0.0 if bool(snap["frozen"]) else delta
	sleeping = false
	_fade_left = maxf(0.0, _fade_left - delta)  # 0.25초 전환은 시간 정지 중에도 끝까지 간다
	if trading:
		if camp != "sale":
			var from_night := camp == "rest"
			_end_camp()
			_fade_left = FADE_SEC if from_night else 0.0
			camp = "sale"
		if bool(snap["selling"]):
			merchant_on = true
			_merchant_t += tick
	elif state == DungeonFlow.State.SLEEP:
		merchant_on = false
		camp = ""
		if _victory_left <= 0.0 and _defeat_left <= 0.0:  # 마지막 전투의 승리 · 쓰러짐을 먼저 보여 준다
			camp = "rest"
			var total := float(snap["sleep_total"])
			sleeping = total - float(snap["sleep_left"]) >= total * SLEEP_AFTER
			_zzz_t += tick
	elif merchant_on and not bool(snap["quest"]):
		# 판매가 끝났다. 다음 던전은 이미 시작하고, 퇴장만 잠깐 덧보여 준다 (진행 · 입력을 늦추지 않는다)
		if camp != "leave":
			camp = "leave"
			_leave_left = LEAVE_SEC
			_leave_from = _merchant_x()
		_leave_left -= tick
		if _leave_left <= 0.0:
			_end_camp()
	else:
		_end_camp()


func _end_camp() -> void:
	camp = ""
	sleeping = false
	merchant_on = false
	_merchant_t = 0.0
	_leave_left = 0.0
	_fade_left = 0.0


func _merchant_x() -> float:
	return lerpf(MERCHANT_OUT_X, MERCHANT_AT.x, minf(1.0, _merchant_t / MERCHANT_IN_SEC))


## 마지막 전투는 그 던전의 보스, 그 앞 전투는 일반 적을 순서대로
func _enemy_for(index: int, total: int, midboss: bool) -> String:
	var stage: Dictionary = STAGES[_dungeon]
	if index >= total:
		return stage["boss"]
	if midboss and stage.has("midboss"):
		var mid: Variant = stage["midboss"]
		if mid is Array:  # 중간 보스가 둘인 던전: 앞쪽 절반 = 첫째, 뒤쪽 = 둘째
			return mid[0] if index * 2 <= total else mid[1]
		return mid
	var normal: Array = stage["normal"]
	return normal[(index - 1) % normal.size()]


func _apply() -> void:
	(material as ShaderMaterial).set_shader_parameter("amount", 1.0 if grayed else 0.0)
	var shift := -floorf(fposmod(scroll, RECT.size.x))
	_bg[0].position = Vector2(shift, 0)
	_bg[1].position = Vector2(shift + RECT.size.x, 0)

	hero_pose = "idle"
	enemy_attacking = false
	var hero_at := Vector2(HERO_X, _ground)
	var enemy_at := Vector2.ZERO
	var tint := Color.WHITE
	var shown := enemy_id != ""
	if shown:
		enemy_at = Vector2(float(ENEMY[enemy_id]["x"]), _ground)
	if _battle != 0 and _fight_t < APPROACH_SEC:
		enemy_at.x = lerpf(SPAWN_X, enemy_at.x, _fight_t / APPROACH_SEC)
		hero_at.y -= _bob(_fight_t)
	elif _battle != 0 and _defeat_left <= 0.0:
		var c := fmod(_fight_t - APPROACH_SEC, CYCLE_SEC)
		var boss: bool = ENEMY[enemy_id].has("attack")  # 공격 그림이 있는 적 = 보스
		if c < 0.45:
			hero_pose = "attack"
			hero_at.x += sin(PI * c / 0.45) * (HERO_BOSS_DASH if boss else HERO_DASH)
			if c > 0.2:
				tint = Color(1.6, 1.6, 1.6)  # 타격 점멸
		elif c >= 1.5 and c < 2.0:
			enemy_attacking = true
			enemy_at.x -= sin(PI * (c - 1.5) / 0.5) * (BOSS_DASH if boss else ENEMY_DASH)  # 돌진 후 제자리
			if c > 1.68:
				hero_pose = "hit"
	elif _battle == 0 and _victory_left <= 0.0:
		hero_at.y -= _bob(_walk_t)
	if _defeat_left > 0.0:
		hero_pose = "hit" if _defeat_left > DEFEAT_SEC - DEFEAT_HIT_SEC else "down"
		hero_at = Vector2(HERO_X, _ground)
	if _victory_left > 0.0:
		tint = Color(2.0, 2.0, 2.0, _victory_left / VICTORY_SEC)
		shown = shown and int(_victory_left * 10.0) % 2 == 1  # 점멸 후 소멸

	var in_camp := camp != ""
	var merchant_at := Vector2(_merchant_x(), MERCHANT_AT.y)
	if camp == "leave":
		merchant_at.x = lerpf(MERCHANT_OUT_X, _leave_from, _leave_left / LEAVE_SEC)
	if in_camp:
		hero_pose = "idle" if camp == "leave" else "sit"
		hero_at = STAND_AT if camp == "leave" else STUMP_AT
		enemy_attacking = false
		shown = false
	if merchant_on and camp != "rest":
		merchant_at.y -= _bob(_merchant_t) if camp == "leave" or _merchant_t < MERCHANT_IN_SEC else 0.0
	for b in _bg:
		b.visible = not in_camp
	_camp.visible = in_camp
	_camp.texture = CAMP_NIGHT if camp == "rest" else CAMP_DAY
	_night.visible = in_camp and _fade_left > 0.0
	_night.modulate.a = _fade_left / FADE_SEC
	_merchant.visible = in_camp and merchant_on
	_merchant.position = merchant_at
	_zzz.visible = sleeping
	_zzz.t = _zzz_t
	_zzz.queue_redraw()

	_hero.texture = HERO[hero_pose]
	_hero.scale = Vector2.ONE * (CAMP_SCALE if in_camp else HERO_SCALE)
	_hero.visible = not sleeping
	_hero.position = hero_at
	_enemy.visible = shown
	var stage: Dictionary = STAGES.get(_dungeon, {})
	_throne.visible = stage.has("throne") and not in_camp and enemy_id != "" and enemy_id == stage["boss"]
	if _throne.visible:
		_throne.texture = stage["throne"]
		_throne.position = Vector2(THRONE_X, _ground)
	if enemy_id != "":
		var e: Dictionary = ENEMY[enemy_id]
		_enemy.texture = e["attack"] if enemy_attacking and e.has("attack") else e["idle"]
		_enemy.scale = Vector2.ONE * float(e["scale"])
		_enemy.position = enemy_at - Vector2(0, float(e.get("lift", 0.0)))
		_enemy.self_modulate = tint


## 용사 영역 안에 문구를 띄운다. 새 문구는 이전 문구를 바꿔 쓴다. 대상이 보이는 동안만 2초를 센다
func say(anchor: int, text: String, color: Color, font_size := SAY_FONT_SIZE) -> void:
	if _say == null:
		_say = Label.new()
		_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_say.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_say.add_theme_constant_override("outline_size", 6)
		if FontService.bold != null:
			_say.add_theme_font_override("font", FontService.bold)
		_say.visible = false
		add_child(_say)
	_say.text = text
	_say.add_theme_color_override("font_color", color)
	_say.add_theme_font_size_override("font_size", font_size)  # 라벨을 다시 쓰므로 매번 지정한다
	_say.reset_size()
	_say_anchor = anchor
	_say_left = SAY_SEC
	_say_hold = true
	_say.modulate.a = 0.0
	_say.visible = false


func _tick_say(delta: float) -> void:
	if _say == null or _say_anchor == Anchor.NONE:
		return
	if _say_hold:
		_say_hold = false
		return
	var target_ok := true
	if _say_anchor == Anchor.HERO:
		target_ok = _hero.visible
	elif _say_anchor == Anchor.ENEMY:
		# 앞 전투의 승리 점멸 (사라지는 적) 에 붙지 않게, 새 전투의 적이 화면 안에 들어온 뒤에 띄운다
		target_ok = _battle != 0 and _victory_left <= 0.0 and _enemy.visible and _enemy.position.x <= RECT.size.x - SAY_ENEMY_INSET
	if not visible or not target_ok:  # 용사 영역이 가려졌거나 대상이 아직 없으면 세지 않는다
		_say.visible = false
		return
	_say_left -= delta
	if _say_left <= 0.0:
		_say_anchor = Anchor.NONE
		_say.visible = false
		return
	var elapsed := SAY_SEC - _say_left
	_say.modulate.a = clampf(minf(elapsed / SAY_FADE, _say_left / SAY_FADE), 0.0, 1.0)
	_say.visible = true
	_place_say(elapsed)


func _place_say(elapsed: float) -> void:
	var w := _say.size.x
	var h := _say.size.y
	var x := 0.0
	var y := 0.0
	if _say_anchor == Anchor.HERO:
		x = _hero.position.x - w * 0.5
		y = _head_y(_hero) - h
	elif _say_anchor == Anchor.ENEMY:
		x = _enemy.position.x - w * 0.5
		y = _head_y(_enemy) - h
	else:
		x = (RECT.size.x - w) * 0.5
		y = RECT.size.y - h - SAY_MARGIN
	y += SAY_RISE * maxf(0.0, 1.0 - elapsed / SAY_FADE)  # 등장 시 아래에서 올라온다
	x = clampf(x, SAY_MARGIN, RECT.size.x - w - SAY_MARGIN)  # 가장자리에서 잘리지 않게
	y = clampf(y, SAY_MARGIN, RECT.size.y - h - SAY_MARGIN)
	_say.position = Vector2(x, y)


## 캐릭터 그림의 머리 위 끝 (용사 영역 좌표)
func _head_y(s: Sprite2D) -> float:
	if not _head_rows.has(s.texture):
		var row := 0.0
		var img := s.texture.get_image()
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			row = float(img.get_used_rect().position.y)
		_head_rows[s.texture] = row
	return s.position.y + (float(_head_rows[s.texture]) - FOOT.y) * s.scale.y


static func _bob(t: float) -> float:
	return absf(sin(t * TAU * 1.6)) * 6.0


## 텐트 위의 잠 표시 (그림 없이 글자 세 개)
class Zzz extends Node2D:
	var t := 0.0

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for i in 3:
			var p := fmod(t * 0.45 + i / 3.0, 1.0)  # 아래에서 위로 올라가며 커지고 옅어진다
			var size := int(16 + p * 18)
			var at := Vector2(p * 64.0, -p * 46.0)
			var a := minf(1.0, (1.0 - p) * 2.0)
			draw_string_outline(font, at, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0.1, 0.12, 0.3, a))
			draw_string(font, at, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.95, 0.96, 1.0, a))
