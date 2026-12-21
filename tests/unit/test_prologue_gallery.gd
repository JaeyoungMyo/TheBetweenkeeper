# 도감 프롤로그 다시 보기 (P-05): 항상 열림, 읽기 전용, 세 종료 경로에서 도감으로 한 번만 복귀
extends TestBase

var tree: SceneTree
const PANEL := "res://scripts/ui/codex_panel.gd"


func _save():
	return tree.root.get_node("SaveService")


func _panel():
	var p = load(PANEL).new()
	tree.root.add_child(p)
	await tree.process_frame
	p.show_panel()
	p._set_tab(p.STORY_TAB)
	return p


func _player_of(p):
	for c in p.get_children():
		if c.has_method("start") and c.has_signal("finished"):
			return c
	return null


func _count_players(p) -> int:
	var n := 0
	for c in p.get_children():
		if c.has_method("start") and c.has_signal("finished"):
			n += 1
	return n


func test_gallery_entry_is_always_open_and_read_only() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_gallery_settings.cfg"
	save.clear_tutorial_done()
	var p = await _panel()
	expect(p.TABS.size() == 5 and p.TABS[p.STORY_TAB] == "이야기", "tabs merged: 이야기 (Story in English) is tab 4 (EPILOGUE-01-P03)")
	expect(p._entries.size() >= 1 and p._entries[0]["kind"] == "prologue", "prologue is the first Story cell")
	expect(not save.prologue_seen_saved(), "unseen player can open the entry")
	expect(not save.tutorial_done_saved(), "opening the entry does not touch tutorial progress")
	p.free()
	save.clear_tutorial_done()
	save.settings_path = original


func test_each_exit_returns_to_gallery_once_without_marking_seen() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_gallery_settings.cfg"
	save.clear_tutorial_done()
	for reason in ["completed", "skipped", "error"]:
		var p = await _panel()
		p._play_prologue()
		expect(p._playing and _count_players(p) == 1, "%s: playback starts" % reason)
		var player = _player_of(p)
		player._finish(reason)
		player._finish(reason)  # 두 번째 종료 신호는 무시
		expect(not p._playing, "%s: playback flag cleared" % reason)
		expect(_count_players(p) == 0, "%s: player removed" % reason)
		expect(p.visible and p._tab == p.STORY_TAB, "%s: back on the Story tab" % reason)
		expect(not save.prologue_seen_saved(), "%s: replay does not change seen flag" % reason)
		p.free()
	save.clear_tutorial_done()
	save.settings_path = original


func test_input_is_blocked_while_playing_and_double_start_ignored() -> void:
	var save = _save()
	var original: String = save.settings_path
	save.settings_path = "user://test_gallery_settings.cfg"
	var p = await _panel()
	p._play_prologue()
	p._play_prologue()
	expect(_count_players(p) == 1, "double start creates one player")
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	p._input(ev)
	expect(p.visible and p._playing, "ESC does not close the gallery during playback")
	_player_of(p)._finish("skipped")
	p.free()
	save.settings_path = original
