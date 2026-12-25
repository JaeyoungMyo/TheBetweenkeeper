# 증강 상세 패널 검수 캡처 · 상태 점검 (AUGMENT-GUIDE-01-M01).
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/capture_augment_guide.gd -- --mode=static|check|locked|record [--sel=<칸 번호>] --out=<png>
# --sel: 칸 번호 (증강 칸 순서: 1행 M01 C01 O01 D01 A01 R01, 2행 M02 …). M02 = 6
# static: 증강 42종 해금, M01 선택 캡처. check: M01 → R07 → M01 전환과 표시 상태 출력. locked: M01 미해금 상태 확인.
# 저장 데이터는 건드리지 않는다: MetaService.path 를 임시 파일로 바꾸고 그 파일에만 기록한다.
extends SceneTree

const M01_INDEX := 0
var _sel := 0
var _frame := -1  # GIF 유형: 이 프레임으로 고정해 캡처 (-1 이면 그대로)
var _shots: Array = []  # record: [시각 ms, 프레임 번호, 그림]
var _last_seen := -1
var _hide := "M01"
const NO_GUIDE_INDEX := 41  # R07: 가이드가 아직 없는 칸
const FRAME_OPEN := 10
const FRAME_RUN := 14

var _frames := 0
var _mode := "static"
var _out := "user://augment_guide.png"
var _codex = null


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frame="):
			_frame = int(a.substr(8))
		elif a.begins_with("--hide="):
			_hide = a.substr(7)
		elif a.begins_with("--sel="):
			_sel = int(a.substr(6))
		elif a.begins_with("--mode="):
			_mode = a.substr(7)
		elif a.begins_with("--out="):
			_out = a.substr(6)
	root.add_child(load("res://scenes/main_menu.tscn").instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	var meta: Node = root.get_node("/root/MetaService")
	if _frames == 3:
		meta.path = "user://meta_augment_guide_capture.cfg"
		meta.reset_all()
		var ids: Array = []
		for c: Dictionary in AugmentV22Round.cards():
			ids.append(str(c["id"]))
		for id in ids:
			if _mode == "locked" and id == _hide:
				continue
			meta.record_augment(id)
		for d in []:
			pass
	if _frames == FRAME_OPEN:
		var menu: Node = root.get_child(root.get_child_count() - 1)
		menu._open_codex()
		_codex = menu._codex
		for d in _codex._all_items():
			if String(d.item_id) != ScrollEffects.SCROLL_ITEM_ID:
				meta.record_item(String(d.item_id))
		_codex.open_at(3, _sel)
	if _mode == "record" and _frames >= FRAME_RUN:
		return _record_step()
	if _frame >= 0 and _frames == FRAME_RUN - 2:
		_codex._aug_timer.stop()
		_codex._aug_image.texture = _codex._aug_frames[_frame]
	if _frames != FRAME_RUN:
		return false
	match _mode:
		"static":
			_save(_out)
			_print_state("M01")
			quit(0)
		"locked":
			_print_state("M01 locked")
			_save(_out)
			quit(0)
		"check":
			_codex._select(M01_INDEX)
			_print_state("select M01")
			_codex._select(NO_GUIDE_INDEX)
			_print_state("select R07 (no guide)")
			_codex._select(M01_INDEX)
			_print_state("reselect M01")
			_codex._set_tab(0)
			_print_state("items tab")
			quit(0)
	return false


## 실제 타이머 재생을 화면에서 받는다: 프레임이 바뀔 때마다 한 장씩, 13장 (두 주기 남짓). --out 은 디렉터리
func _record_step() -> bool:
	var f: int = _codex._aug_frame
	if f != _last_seen:
		_last_seen = f
		_shots.append([Time.get_ticks_msec(), f, root.get_texture().get_image()])
	if _shots.size() >= 13:
		var order: Array = []
		var gaps: Array = []
		for i in _shots.size():
			(_shots[i][2] as Image).save_png("%s/r%02d.png" % [_out, i])
			order.append(_shots[i][1])
			if i > 0:
				gaps.append(_shots[i][0] - _shots[i - 1][0])
		print("RECORD frames=%s gaps_ms=%s" % [str(order), str(gaps)])
		return true
	return false


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("CAPTURE %s size=%s" % [path, str(img.get_size())])


func _print_state(label: String) -> void:
	var c = _codex
	print("STATE %s: guide=%s name=%s effect=%s image=%s tip=%s" % [
		label, str(c._aug_guide.visible), c._aug_name.text, c._aug_effect.text,
		str(c._aug_image.visible), str(c._aug_tip.visible)])
	print("RECT card=%s guide=%s back=%s" % [str(c._detail_card.get_global_rect()), str(c._aug_guide.get_global_rect()), str(c._back_btn.get_global_rect())])
	if c._aug_image.visible:
		print("IMAGE rect=%s tex=%s" % [str(c._aug_image.get_global_rect()), str(c._aug_image.texture.get_size())])
