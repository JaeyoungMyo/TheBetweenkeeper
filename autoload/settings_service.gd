# 설정 (오토로드). user://settings.cfg 의 "options" 섹션에 저장한다 (진행 저장과 분리)
extends Node

const PATH := "user://settings.cfg"
const SECTION := "options"

signal changed

var fullscreen := false
var bgm_on := true
## 배경음 음량 0.0 ~ 1.0
var bgm_volume := 0.8


func _ready() -> void:
	load_settings()
	apply_display()


## 값을 허용 범위로 맞춘다 (테스트 · 손상된 파일 대비)
static func clamp_volume(v: float) -> float:
	return clampf(v, 0.0, 1.0)


## 음량 (0~1) 을 데시벨로. 0 이면 무음 (-80dB)
static func volume_to_db(v: float) -> float:
	var c := clamp_volume(v)
	return -80.0 if c <= 0.0 else linear_to_db(c)


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply_display()
	_commit()


func set_bgm_on(on: bool) -> void:
	bgm_on = on
	_commit()


func set_bgm_volume(v: float) -> void:
	bgm_volume = clamp_volume(v)
	_commit()


func apply_display() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	fullscreen = bool(cfg.get_value(SECTION, "fullscreen", fullscreen))
	bgm_on = bool(cfg.get_value(SECTION, "bgm_on", bgm_on))
	bgm_volume = clamp_volume(float(cfg.get_value(SECTION, "bgm_volume", bgm_volume)))


func _commit() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)  # 다른 섹션 (progress) 은 그대로 둔다
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	cfg.set_value(SECTION, "bgm_on", bgm_on)
	cfg.set_value(SECTION, "bgm_volume", bgm_volume)
	cfg.save(PATH)
	changed.emit()
