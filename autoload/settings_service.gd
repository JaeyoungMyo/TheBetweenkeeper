# 설정 (오토로드). user://settings.cfg 의 "options" (값) · "keys" (키 설정) 섹션에 저장한다 (진행 저장과 분리)
# 설정창은 values() 사본을 고친 뒤 apply_values() 로 한꺼번에 반영 · 저장한다 (적용 · 취소 방식, SET-08)
extends Node

const PATH := "user://settings.cfg"
const SECTION := "options"
const KEY_SECTION := "keys"

## 창 크기 선택지 (GFX-02), 최대 FPS 선택지 (GFX-04)
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1536, 864), Vector2i(1920, 1080)]
const FPS_CHOICES := [30, 60, 144]
const LANGUAGES := ["ko", "en"]
const BUSES := ["BGM", "SFX"]

signal changed

## 현재 값 (기본값은 defaults())
var fullscreen := false
var window_size := 1
var vsync := true
var max_fps := 60
var master_volume := 1.0
var bgm_volume := 0.8
var sfx_volume := 0.8
var language := "ko"
var keys := {}
## 테스트가 실제 사용자 설정을 덮어쓰지 않도록 저장 경로를 바꿀 수 있다
var path := PATH


func _ready() -> void:
	UiText.register()
	ensure_buses()
	load_settings()
	apply_all()


static func defaults() -> Dictionary:
	return {
		"fullscreen": false, "window_size": 1, "vsync": true, "max_fps": 60,
		"master_volume": 1.0, "bgm_volume": 0.8, "sfx_volume": 0.8,
		"language": "ko", "keys": KeyBindings.defaults(),
	}


## 값을 허용 범위로 맞춘다 (손상된 파일 대비)
static func clamp_volume(v: float) -> float:
	return clampf(v, 0.0, 1.0)


## 음량 (0~1) 을 데시벨로. 0 이면 무음 (-80dB)
static func volume_to_db(v: float) -> float:
	var c := clamp_volume(v)
	return -80.0 if c <= 0.0 else linear_to_db(c)


## 형이 틀린 값 (문자열 등) 은 기본값으로 (QA S-2)
static func _as_bool(v: Variant, fallback: bool) -> bool:
	return v if typeof(v) == TYPE_BOOL else fallback


static func _as_int(v: Variant, fallback: int) -> int:
	if typeof(v) == TYPE_INT:
		return v
	if typeof(v) == TYPE_FLOAT and is_finite(v):
		return int(v)
	return fallback


static func _as_volume(v: Variant, fallback: float) -> float:
	if (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and is_finite(float(v)):
		return clamp_volume(float(v))
	return fallback  # NaN · 문자열 (QA S-3)


static func sanitize(d: Dictionary) -> Dictionary:
	var out := defaults()
	out["fullscreen"] = _as_bool(d.get("fullscreen"), out["fullscreen"])
	out["window_size"] = clampi(_as_int(d.get("window_size"), out["window_size"]), 0, WINDOW_SIZES.size() - 1)
	out["vsync"] = _as_bool(d.get("vsync"), out["vsync"])
	var fps := _as_int(d.get("max_fps"), out["max_fps"])
	out["max_fps"] = fps if FPS_CHOICES.has(fps) else 60
	for k in ["master_volume", "bgm_volume", "sfx_volume"]:
		out[k] = _as_volume(d.get(k), out[k])
	var lang := str(d.get("language", "ko"))
	out["language"] = lang if LANGUAGES.has(lang) else "ko"
	var k_in: Variant = d.get("keys", {})
	out["keys"] = KeyBindings.sanitize(k_in if typeof(k_in) == TYPE_DICTIONARY else {})
	return out


## 현재 값의 사본 (설정창 편집용)
func values() -> Dictionary:
	return {
		"fullscreen": fullscreen, "window_size": window_size, "vsync": vsync, "max_fps": max_fps,
		"master_volume": master_volume, "bgm_volume": bgm_volume, "sfx_volume": sfx_volume,
		"language": language, "keys": keys.duplicate(),
	}


func _set_values(d: Dictionary) -> void:
	var s := sanitize(d)
	fullscreen = s["fullscreen"]
	window_size = s["window_size"]
	vsync = s["vsync"]
	max_fps = s["max_fps"]
	master_volume = s["master_volume"]
	bgm_volume = s["bgm_volume"]
	sfx_volume = s["sfx_volume"]
	language = s["language"]
	keys = s["keys"]


## 설정창의 "적용": 값 반영 + 저장
func apply_values(d: Dictionary) -> void:
	_set_values(d)
	apply_all()
	save_settings()


## 메뉴의 "전체 화면 전환" 버튼
func toggle_fullscreen() -> void:
	var d := values()
	d["fullscreen"] = not fullscreen
	apply_values(d)


func apply_all() -> void:
	_apply_display()
	_apply_audio()
	KeyBindings.apply_to_input_map(keys)
	TranslationServer.set_locale(language)
	changed.emit()


func _apply_display() -> void:
	Engine.max_fps = max_fps
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var size: Vector2i = WINDOW_SIZES[window_size]
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.screen_get_usable_rect()
	DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


## Master · BGM · SFX 버스 (BGM · SFX 는 Master 로 보낸다)
static func ensure_buses() -> void:
	for bus_name in BUSES:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")


func _apply_audio() -> void:
	ensure_buses()
	AudioServer.set_bus_volume_db(0, volume_to_db(master_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), volume_to_db(bgm_volume))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), volume_to_db(sfx_volume))


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		_set_values(defaults())
		return
	var d := {}
	for k in defaults():
		if k != "keys" and cfg.has_section_key(SECTION, k):
			d[k] = cfg.get_value(SECTION, k)
	var k_binds := {}
	# 옛 키 배치 (방향키 · X · Z · Q) 로 저장된 키는 버리고 새 기본값으로 시작한다 (보자기 창 6단계)
	if cfg.has_section(KEY_SECTION) and int(cfg.get_value(SECTION, "keys_version", 1)) >= KeyBindings.VERSION:
		for action in cfg.get_section_keys(KEY_SECTION):
			k_binds[action] = cfg.get_value(KEY_SECTION, action)
	d["keys"] = k_binds
	_set_values(d)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)  # 다른 섹션 (progress) 은 그대로 둔다
	var d := values()
	for k in d:
		if k != "keys":
			cfg.set_value(SECTION, k, d[k])
	if cfg.has_section_key(SECTION, "bgm_on"):
		cfg.erase_section_key(SECTION, "bgm_on")  # v1 값 (SND-04 로 없앰)
	if cfg.has_section(KEY_SECTION):
		cfg.erase_section(KEY_SECTION)  # 없어진 동작의 키가 남지 않게 (QA S-7)
	for action in keys:
		cfg.set_value(KEY_SECTION, action, keys[action])
	cfg.set_value(SECTION, "keys_version", KeyBindings.VERSION)
	cfg.save(path)
