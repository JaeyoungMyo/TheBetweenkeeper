# 증강 도감 레이아웃 검수 캡처 (AUGMENT-GUIDE-01-STEP02-P01). 메인 메뉴의 도감을 증강 탭으로 연 뒤 PNG 로 저장하고, 실제 배치 값을 출력한다.
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/capture_augment_codex.gd -- [--tab=3] --mode=all|partial --out=<png>
# all: 증강 42종 전부 해금 (임시 메타 파일에만 기록). partial: 앞 20종만 해금 (미획득 칸 확인용).
# 저장 데이터(user://save · meta.cfg)는 건드리지 않는다: MetaService.path 를 임시 파일로 바꾼 뒤 기록한다.
extends SceneTree

const WAIT_FRAMES := 60
var _frames := 0
var _mode := "all"
var _tab := 3
var _sel := 0
var _out := "user://augment_codex.png"
var _codex = null


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sel="):
			_sel = int(a.substr(6))
		elif a.begins_with("--tab="):
			_tab = int(a.substr(6))
		elif a.begins_with("--mode="):
			_mode = a.substr(7)
		elif a.begins_with("--out="):
			_out = a.substr(6)
	root.add_child(load("res://scenes/main_menu.tscn").instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	var meta: Node = root.get_node("/root/MetaService")
	if _frames == 3:
		meta.path = "user://meta_augment_capture.cfg"
		meta.reset_all()
		var ids: Array = []
		for c: Dictionary in AugmentV22Round.cards():
			ids.append(str(c["id"]))
		var take := ids.size() if _mode == "all" else 20
		for i in take:
			meta.record_augment(ids[i])
		# 다른 카테고리 검수용: 아이템 · 주문서 · 스킬 전부 해금 (임시 메타 파일에만 기록)
		for e: Dictionary in ScrollEffects.EFFECTS:
			meta.record_scroll(str(e["id"]))
		for sk: Dictionary in root.get_node("/root/MetaService").SKILLS:
			meta.record_skill(str(sk["id"]))
	if _frames == 10:
		var menu: Node = root.get_child(root.get_child_count() - 1)
		menu._open_codex()
		_codex = menu._codex
		for d in _codex._all_items():
			if String(d.item_id) != ScrollEffects.SCROLL_ITEM_ID:
				meta.record_item(String(d.item_id))
		_codex.open_at(_tab, _sel)
	if _frames == WAIT_FRAMES:
		var img := root.get_texture().get_image()
		var err := img.save_png(_out)
		_print_metrics()
		print("CAPTURE %s size=%s mode=%s got=%d err=%s" % [_out, img.get_size(), _mode, meta.codex_augments.size(), err])
		quit(0)
	return false


func _print_metrics() -> void:
	var vp := root.get_visible_rect().size
	print("VIEWPORT %s" % str(vp))
	print("PANEL root=%s size=%s" % [str(_codex._root.get_global_rect()), str(_codex.size)])
	print("LIST scroll=%s" % str(_codex._scroll.get_global_rect()))
	var first: Control = _codex._entries[0]["cell"]
	var second: Control = _codex._entries[1]["cell"]
	print("CELL size=%s  col-gap(M01->C01)=%.1f  row-gap(M01->M02)=%.1f" % [
		str(first.get_global_rect().size),
		second.get_global_rect().position.x - first.get_global_rect().end.x,
		_codex._entries[mini(6, _codex._entries.size() - 1)]["cell"].get_global_rect().position.y - first.get_global_rect().end.y,
	])
	print("GRID M01=%s R07=%s" % [str(first.get_global_rect()), str(_codex._entries[mini(41, _codex._entries.size() - 1)]["cell"].get_global_rect())])
	var card: PanelContainer = _codex._detail_card
	var r := card.get_global_rect()
	var pad := 18.0  # 카드 스타일의 안쪽 여백 (_flat(..., pad=18))
	print("DETAIL card=%s content_avail=%.0fx%.0f" % [str(r), r.size.x - pad * 2.0, r.size.y - pad * 2.0])
	for i in _codex._tab_buttons.size():
		print("TAB %d %s" % [i, str(_codex._tab_buttons[i].get_global_rect())])
	print("SUMMARY selected_index=%d" % _codex._sel)
	print("BACK=%s" % str(_codex._back_btn.get_global_rect()))
