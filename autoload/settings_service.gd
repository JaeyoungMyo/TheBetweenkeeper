# 설정 (오토로드). user://settings.cfg 의 "options" (값) · "keys" (키 설정) 섹션에 저장한다 (진행 저장과 분리)
# 설정창은 values() 사본을 고친 뒤 apply_values() 로 한꺼번에 반영 · 저장한다 (적용 · 취소 방식, SET-08)
extends Node

const PATH := "user://settings.cfg"
const SECTION := "options"
const KEY_SECTION := "keys"

## 창 크기 선택지 (GFX-02, 16:9 만). 앞 3개는 옛 저장값 (window_size 0~2) 과 맞추려고 그대로 둔다
const WINDOW_SIZES := [
	Vector2i(1280, 720), Vector2i(1536, 864), Vector2i(1920, 1080),
	Vector2i(1600, 900), Vector2i(2560, 1440), Vector2i(3840, 2160),
]
## 화면 모드 (0 창 모드, 1 전체 화면, 2 테두리 없는 창). 옛 fullscreen 값은 1 / 0 으로 옮긴다
const MODE_WINDOWED := 0
const MODE_FULLSCREEN := 1
const MODE_BORDERLESS := 2
## 최대 FPS 선택지 (GFX-04). 0 은 무제한 (Engine.max_fps = 0)
const FPS_CHOICES := [30, 60, 120, 144, 0]
const UNLIMITED_FPS := 0
const LANGUAGES := ["ko", "en"]
const BUSES := ["BGM", "SFX"]

signal changed

## 현재 값 (기본값은 defaults())
var display_mode := MODE_WINDOWED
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
## 마지막으로 저장된 값 (load · save 때 갱신)
var _saved := {}


func _ready() -> void:
	UiText.register()
	ensure_buses()
	load_settings()
	apply_all()
	KeyBindings.apply_direction_aliases(keys)
	_reapply_display_after_window_ready()


## R02 (PLAY-FIX-05-P06): 자동 로드 시점에 한 화면 모드 적용은 메인 창이 준비되기 전에 호출되어 Godot 가 창 모드로 되돌린다
## (Xvfb 1920×1080 재현: 저장값 전체화면인데 시작 창 모드 0). 창이 준비된 첫 프레임 뒤에 화면 모드만 한 번 다시 적용한다.
## 장면마다 다시 적용하지 않는다 (시작 시 1회)
func _reapply_display_after_window_ready() -> void:
	await get_tree().process_frame
	_apply_display()


static func defaults() -> Dictionary:
	return {
		"display_mode": MODE_WINDOWED, "window_size": 1, "vsync": true, "max_fps": 60,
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


## 옛 저장값 (fullscreen 불리언) 을 화면 모드로 옮긴다. display_mode 가 있으면 그 값을 쓴다
static func mode_from_saved(d: Dictionary) -> int:
	if d.has("display_mode"):
		return clampi(_as_int(d["display_mode"], MODE_WINDOWED), MODE_WINDOWED, MODE_BORDERLESS)
	return MODE_FULLSCREEN if _as_bool(d.get("fullscreen"), false) else MODE_WINDOWED


## 화면 (screen) 안에 들어가는 16:9 해상도 선택지의 번호 목록 (실제 디스플레이 기준)
static func window_sizes_fitting(screen: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for i in WINDOW_SIZES.size():
		var s: Vector2i = WINDOW_SIZES[i]
		if s.x <= screen.x and s.y <= screen.y:
			out.append(i)
	return out


## 해상도 (창 크기) 를 바꿔야 하는 화면 모드인가. 전체 화면 · 테두리 없는 창은 창 크기를 쓰지 않는다
static func uses_window_size(mode: int) -> bool:
	return mode == MODE_WINDOWED


## 화면 모드 · 해상도가 바뀌었는가. 이때만 15초 확인창을 띄운다 (FPS · VSync · 언어 · 음량은 제외)
static func is_screen_change(before: Dictionary, after: Dictionary) -> bool:
	return int(before.get("display_mode", MODE_WINDOWED)) != int(after.get("display_mode", MODE_WINDOWED)) \
		or int(before.get("window_size", 1)) != int(after.get("window_size", 1))


## 실제 엔진에 넘기는 FPS. VSync 가 켜져 있으면 엔진 FPS 제한을 끄고 수직 동기화에 맡긴다 (사용자 선택은 max_fps 에 그대로 둔다)
static func effective_max_fps(vsync_on: bool, user_fps: int) -> int:
	return UNLIMITED_FPS if vsync_on else user_fps


static func sanitize(d: Dictionary) -> Dictionary:
	var out := defaults()
	out["display_mode"] = mode_from_saved(d)
	out["window_size"] = clampi(_as_int(d.get("window_size"), out["window_size"]), 0, WINDOW_SIZES.size() - 1)
	out["vsync"] = _as_bool(d.get("vsync"), out["vsync"])
	var fps := _as_int(d.get("max_fps"), out["max_fps"])
	out["max_fps"] = fps if FPS_CHOICES.has(fps) else 60  # 0 = 무제한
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
		"display_mode": display_mode, "window_size": window_size, "vsync": vsync, "max_fps": max_fps,
		"master_volume": master_volume, "bgm_volume": bgm_volume, "sfx_volume": sfx_volume,
		"language": language, "keys": keys.duplicate(),
	}


func _set_values(d: Dictionary) -> void:
	var s := sanitize(d)
	display_mode = s["display_mode"]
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
	apply_temp(d)
	save_settings()


## 저장 없이 반영만 한다 (화면 변경 확인창 중, 또는 되돌릴 때). 저장 파일은 건드리지 않는다
func apply_temp(d: Dictionary) -> void:
	_set_values(d)
	apply_all()


## 마지막으로 저장된 값 (설정창의 변경 여부 · 되돌리기 기준)
func saved_values() -> Dictionary:
	return _saved.duplicate(true)


## 마지막 저장값으로 되돌린다 (취소 · 미저장 닫기). 저장 파일은 읽지 않는다
func revert_to_saved() -> void:
	apply_temp(_saved)


## 음량만 임시 반영 (슬라이더를 끌 때 즉시 들리게). 저장하지 않는다
func preview_volumes(master: float, bgm: float, sfx: float) -> void:
	master_volume = clamp_volume(master)
	bgm_volume = clamp_volume(bgm)
	sfx_volume = clamp_volume(sfx)
	_apply_audio()


func apply_all() -> void:
	_apply_display()
	_apply_audio()
	KeyBindings.apply_to_input_map(keys)
	TranslationServer.set_locale(language)
	changed.emit()


func _apply_display() -> void:
	Engine.max_fps = effective_max_fps(vsync, max_fps)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if display_mode == MODE_FULLSCREEN:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if display_mode == MODE_BORDERLESS:
		# 테두리 없는 창: 화면 크기 그대로 (해상도 선택 안 씀)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		var screen_size := DisplayServer.screen_get_size()
		DisplayServer.window_set_size(screen_size)
		DisplayServer.window_set_position(Vector2i.ZERO)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	var screen := DisplayServer.screen_get_usable_rect()
	var size := fitted_window_size(WINDOW_SIZES[window_size], screen.size)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


## 저장된 창 크기가 화면보다 크면 (다른 모니터에서 저장한 값) 화면에 들어가는 가장 큰 16:9 크기로 낮춘다.
## 저장값은 바꾸지 않는다 (화면이 바뀌면 다시 원래 크기를 쓴다)
static func fitted_window_size(wanted: Vector2i, screen: Vector2i) -> Vector2i:
	if screen.x <= 0 or screen.y <= 0 or (wanted.x <= screen.x and wanted.y <= screen.y):
		return wanted
	var best := WINDOW_SIZES[0]
	for s in WINDOW_SIZES:
		if s.x <= screen.x and s.y <= screen.y and s.x > best.x:
			best = s
	return best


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
		_saved = values()
		return
	var d := {}
	for k in defaults():
		if k != "keys" and cfg.has_section_key(SECTION, k):
			d[k] = cfg.get_value(SECTION, k)
	# 옛 파일: fullscreen 불리언만 있다 (화면 모드 도입 전) → 화면 모드로 옮긴다
	if not d.has("display_mode") and cfg.has_section_key(SECTION, "fullscreen"):
		d["display_mode"] = mode_from_saved({"fullscreen": cfg.get_value(SECTION, "fullscreen")})
	var k_binds := {}
	# 옛 키 배치 (방향키 · X · Z · Q) 로 저장된 키는 버리고 새 기본값으로 시작한다 (보자기 창 6단계)
	if cfg.has_section(KEY_SECTION) and int(cfg.get_value(SECTION, "keys_version", 1)) >= KeyBindings.VERSION:
		for action in cfg.get_section_keys(KEY_SECTION):
			k_binds[action] = cfg.get_value(KEY_SECTION, action)
	d["keys"] = k_binds
	_set_values(d)
	_saved = values()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)  # 다른 섹션 (progress) 은 그대로 둔다
	var d := values()
	for k in d:
		if k != "keys":
			cfg.set_value(SECTION, k, d[k])
	cfg.set_value(SECTION, "fullscreen", display_mode == MODE_FULLSCREEN)  # 옛 빌드 호환용 (화면 모드의 전체 화면 여부)
	if cfg.has_section_key(SECTION, "bgm_on"):
		cfg.erase_section_key(SECTION, "bgm_on")  # v1 값 (SND-04 로 없앰)
	if cfg.has_section(KEY_SECTION):
		cfg.erase_section(KEY_SECTION)  # 없어진 동작의 키가 남지 않게 (QA S-7)
	for action in keys:
		cfg.set_value(KEY_SECTION, action, keys[action])
	cfg.set_value(SECTION, "keys_version", KeyBindings.VERSION)
	cfg.save(path)
	_saved = values()
