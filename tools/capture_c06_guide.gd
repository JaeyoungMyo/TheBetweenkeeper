# C06 상세 가이드 검수 캡처 · 상태 점검 (AUGMENT-GUIDE-01-STEP02-P02).
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/capture_c06_guide.gd -- --mode=live|static|gif|check|locked [--t=2.2] --out=<png 또는 디렉터리>
# live: 해금 상태에서 C06 선택 후 실시간 시연 캡처. static: --t 시각으로 고정 캡처. gif: 시연 한 주기를 프레임으로 저장 (데모 영역만).
# check: 선택 전환 · 탭 전환 · 종료에 따른 시연 상태 출력. locked: C06 미해금일 때 상세 비공개 확인.
# 저장 데이터는 건드리지 않는다: MetaService.path 를 임시 파일로 바꾸고 그 파일에만 기록한다.
extends SceneTree

const C06_INDEX := 31  # 증강 칸 순서 (6열 × 7행, 1행 M01 C01 O01 D01 A01 R01 …): 6행 C06 = 5 × 6 + 1
const FRAME_OPEN := 10
const FRAME_START := 14
const GIF_FRAMES := 50
const GIF_STEP := 0.1

var _frames := 0
var _mode := "live"
var _t := -1.0
var _out := "user://c06.png"
var _codex = null
var _meta: Node = null
var _gif_i := 0
var _gif_pending := -1
var _check_step := 0
var _check_wait := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			_mode = a.substr(7)
		elif a.begins_with("--t="):
			_t = float(a.substr(4))
		elif a.begins_with("--out="):
			_out = a.substr(6)
	root.add_child(load("res://scenes/main_menu.tscn").instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		_meta = root.get_node("/root/MetaService")
		_meta.path = "user://meta_c06_capture.cfg"
		_meta.reset_all()
		var ids: Array = []
		for c: Dictionary in AugmentV22Round.cards():
			ids.append(str(c["id"]))
		if _mode == "locked":
			# C06 을 빼고 앞의 20종만 해금 (C06 미해금 검수)
			var n := 0
			for id in ids:
				if id != "C06" and n < 20:
					_meta.record_augment(id)
					n += 1
		else:
			for id in ids:
				_meta.record_augment(id)
	if _frames == FRAME_OPEN:
		var menu: Node = root.get_child(root.get_child_count() - 1)
		menu._open_codex()
		_codex = menu._codex
		for d in _codex._all_items():
			if String(d.item_id) != ScrollEffects.SCROLL_ITEM_ID:
				_meta.record_item(String(d.item_id))
		_codex.open_at(3, C06_INDEX if _mode != "check" else C06_INDEX)
	if _frames < FRAME_START:
		return false
	match _mode:
		"static":
			if _frames == FRAME_START:
				_codex._aug_demo.freeze_at(_t)
			if _frames == FRAME_START + 3:
				_save_full(_out)
				_print_metrics()
				quit(0)
		"live":
			if _frames == FRAME_START + 60:
				_save_full(_out)
				_print_metrics()
				quit(0)
		"locked":
			if _frames == FRAME_START + 3:
				_save_full(_out)
				print("LOCKED guide_visible=%s demo_running=%s" % [str(_codex._aug_guide.visible), str(_codex._aug_demo.is_running())])
				quit(0)
		"gif":
			return _gif_step()
		"check":
			return _check_step_run()
	return false


func _save_full(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("CAPTURE %s size=%s" % [path, str(img.get_size())])


## 시연 한 주기를 프레임으로 저장한다 (데모 영역만 잘라 PNG 로 쓴다). 고정 → 2프레임 뒤 저장
func _gif_step() -> bool:
	if _gif_pending >= 0:
		var img := root.get_texture().get_image()
		var r: Rect2 = _codex._aug_demo.get_global_rect()
		var crop := img.get_region(Rect2i(int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)))
		crop.save_png("%s/f%03d.png" % [_out, _gif_pending])
		_gif_pending = -1
		_gif_i += 1
		if _gif_i >= GIF_FRAMES:
			print("GIF frames=%d dir=%s" % [GIF_FRAMES, _out])
			quit(0)
			return false
	if _gif_pending < 0 and _frames >= FRAME_START + 2:
		_codex._aug_demo.freeze_at(_gif_i * GIF_STEP + 0.02)
		_gif_pending = _gif_i
	return false


## 선택 · 탭 · 종료 전환 점검 (출력만 한다)
func _check_step_run() -> bool:
	var demo = _codex._aug_demo
	match _check_step:
		0:
			print("C06 selected: guide=%s running=%s" % [str(_codex._aug_guide.visible), str(demo.is_running())])
			_codex._select(0)
			_check_step = 1
		1:
			print("after M01: guide=%s running=%s" % [str(_codex._aug_guide.visible), str(demo.is_running())])
			_codex._select(C06_INDEX)
			_check_step = 2
		2:
			print("C06 reselected: guide=%s running=%s" % [str(_codex._aug_guide.visible), str(demo.is_running())])
			_codex._set_tab(0)
			_check_step = 3
		3:
			print("items tab: guide=%s running=%s" % [str(_codex._aug_guide.visible), str(demo.is_running())])
			_codex._set_tab(3)
			_codex._select(C06_INDEX)
			_check_step = 4
		4:
			print("back to augment, C06: guide=%s running=%s" % [str(_codex._aug_guide.visible), str(demo.is_running())])
			_codex._close()
			_check_step = 5
		5:
			print("closed: running=%s" % str(demo.is_running()))
			quit(0)
	return false


func _print_metrics() -> void:
	var r: Rect2 = _codex._aug_demo.get_global_rect()
	print("DEMO rect=%s" % str(r))
	print("GUIDE visible=%s running=%s t=%.2f" % [str(_codex._aug_guide.visible), str(_codex._aug_demo.is_running()), _codex._aug_demo.current_time()])
	var card: PanelContainer = _codex._detail_card
	print("DETAIL card=%s" % str(card.get_global_rect()))
	var g: Rect2 = _codex._aug_guide.get_global_rect()
	print("GUIDE rect=%s" % str(g))
	print("BACK=%s" % str(_codex._back_btn.get_global_rect()))
	for c in _codex._aug_demo.get_children():
		if c is TextureRect:
			print("DEMOCHILD tex=%s rect=%s min=%s" % [str(c.texture.get_size()), str(c.get_global_rect()), str(c.get_combined_minimum_size())])
	for c in _codex._detail_box.get_children():
		var nm := str(c.get("text")) if c is Label else ""
		print("CHILD %s vis=%s y=%.0f h=%.0f text=%s" % [c.get_class(), str(c.visible), c.get_global_rect().position.y, c.get_global_rect().size.y, nm.substr(0, 20)])
