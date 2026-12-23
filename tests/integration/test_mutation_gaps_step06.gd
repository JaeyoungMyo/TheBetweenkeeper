# TEST-RENEW-STEP06 결함 주입에서 살아남은 변이를 잡는 검증. 각 테스트 앞의 ID 는 tools/mutation/mutations.json 의 변이다.
extends TestBase

const DIR := "user://step06/"
const SWORD := preload("res://data/items/wooden_sword.tres")
const AXE := preload("res://data/items/battle_hammer.tres")

var tree: SceneTree
var _saved := {}


func _isolate() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "meta": MetaService.path}
	SaveService.path = DIR + "save.dat"
	MetaService.path = DIR + "meta.cfg"
	_wipe()


func _wipe() -> void:
	var abs_dir := ProjectSettings.globalize_path(DIR)
	for f in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir + f)
	for d in DirAccess.get_directories_at(abs_dir):
		DirAccess.remove_absolute(abs_dir + d)


func _unisolate() -> void:
	_wipe()
	SaveService.path = _saved["save"]
	MetaService.path = _saved["meta"]
	MetaService.reset_all()


# S03
func test_step06_abandon_with_an_unreadable_slot_changes_nothing_at_all() -> void:
	_isolate()
	var f := FileAccess.open(SaveService.path, FileAccess.WRITE)
	f.store_string("damaged original")
	f.close()
	var before := FileAccess.get_file_as_bytes(SaveService.path)
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(SafeStore.bak_of(SaveService.path)))  # 읽기 불가 슬롯
	expect(not SaveService.abandon_run(), "refused")
	expect(FileAccess.get_file_as_bytes(SaveService.path) == before, "main file left exactly as it was")
	var made := Array(DirAccess.get_files_at(ProjectSettings.globalize_path(DIR)))
	expect(made == ["save.dat"], "no preserved copy was made before refusing: %s" % str(made))
	_unisolate()


# S05
func test_step06_recovery_prefers_the_newer_leftover_over_the_older_backup() -> void:
	_isolate()
	SaveService.village_visits = 1
	expect(SaveService.save_point("dungeon_clear"), "precondition: older save")
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveService.path), ProjectSettings.globalize_path(SafeStore.bak_of(SaveService.path)))
	SaveService.village_visits = 2
	expect(SaveService.save_point("dungeon_clear"), "precondition: newer save")
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveService.path), ProjectSettings.globalize_path(SafeStore.tmp_of(SaveService.path)))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveService.path), ProjectSettings.globalize_path(DIR + "newer.dat"))
	SaveService.village_visits = 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SafeStore.bak_of(SaveService.path)))
	expect(SaveService.save_point("dungeon_clear"), "precondition: rewrite older")
	DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveService.path), ProjectSettings.globalize_path(SafeStore.bak_of(SaveService.path)))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(DIR + "newer.dat"), ProjectSettings.globalize_path(SafeStore.tmp_of(SaveService.path)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	SaveService.village_visits = 0
	var d := SaveService.load_save()
	expect(not d.is_empty() and SaveService.village_visits == 2, "newer leftover wins (visits %d)" % SaveService.village_visits)
	SaveService.village_visits = 0
	_unisolate()


# E03
func test_step06_banking_a_new_ending_keeps_the_ones_already_owned() -> void:
	_isolate()
	MetaService.codex_endings = ["G00", "H01"]
	MetaService.banked_runs = []
	expect(MetaService.bank(0, 61001, 0, false, {"endings": ["N00"]}), "banked")
	expect(MetaService.codex_endings == ["G00", "H01", "N00"], "earlier endings kept: %s" % str(MetaService.codex_endings))
	MetaService.codex_endings = []
	MetaService.load_meta()
	expect(MetaService.codex_endings == ["G00", "H01", "N00"], "and persisted")
	_unisolate()


# G08
func test_step06_a_v22_card_cannot_be_taken_twice() -> void:
	EconomyManager.reset_run(true)
	expect(EconomyManager.choose_augment("M01", ItemManager, null, false), "first pick")
	expect(not EconomyManager.choose_augment("M01", ItemManager, null, false), "second pick refused")
	expect(EconomyManager.augments == {"M01": 1}, "held once: %s" % str(EconomyManager.augments))
	EconomyManager.reset_run()


# G10
func test_step06_o06_needs_four_of_one_kind() -> void:
	EconomyManager.reset_run(true)
	EconomyManager.augments = {"O06": 1}
	var state := FacilityState.new("A", 1, 4)
	var kind := str(SWORD.item_id)
	for i in 3:
		state.slot_items[0].append(ItemManager.create_item(SWORD, 0).instance_id)
	expect(not EconomyManager.v22_o06_ok(state, kind), "three are not enough")
	state.slot_items[0].append(ItemManager.create_item(SWORD, 0).instance_id)
	expect(EconomyManager.v22_o06_ok(state, kind), "four open the shelf")
	expect(not EconomyManager.v22_o06_ok(state, str(AXE.item_id)), "other kinds stay out")
	state.slot_limit = 3
	expect(EconomyManager.v22_o06_ok(state, kind), "slot capacity no longer matters")
	ItemManager.reset_run()
	EconomyManager.reset_run()


# G11
func test_step06_m07_is_ready_only_while_full_or_remote_window_open() -> void:
	ItemManager.reset_run()
	EconomyManager.reset_run(true)
	ItemManager.bag_size = 1
	var held := ItemManager.create_item(SWORD, 0)
	ItemManager.carried_ids.append(held.instance_id)
	EconomyManager.v22_m07_shelf = "A"
	expect(EconomyManager.v22_m07_ready("A") and not EconomyManager.v22_m07_ready("B"), "full bag: only the marked shelf")
	ItemManager.carried_ids.clear()
	expect(not EconomyManager.v22_m07_ready("A"), "room in the bag ends it")
	EconomyManager.v22_m07_remote = true
	expect(EconomyManager.v22_m07_ready("A") and not EconomyManager.v22_m07_ready("B"), "an open remote window keeps the marked shelf even with room")
	EconomyManager.v22_m07_done()
	expect(EconomyManager.v22_m07_shelf == "" and not EconomyManager.v22_m07_ready("A"), "closing the remote window consumes it")
	ItemManager.reset_run()
	EconomyManager.reset_run()


# G12
func test_step06_d05_is_active_only_while_carrying_a_requested_item() -> void:
	ItemManager.reset_run()
	DungeonManager.reset_run()
	EconomyManager.reset_run(true)
	EconomyManager.augments = {"D05": 1}
	DungeonManager.spawn_quest_now({"fixed_lines": [{"item_kind": QuestRules.line_kind(AXE), "required": 1}], "time_limit": 60.0, "sp": 1})
	expect(DungeonManager.quests.is_active(), "precondition: request active")
	expect(not EconomyManager.v22_d05_active(), "empty bag")
	var other := ItemManager.create_item(load("res://data/items/potion_hp.tres"), 0)  # 검은 도끼와 같은 분류라 쓰지 않는다
	ItemManager.carried_ids.append(other.instance_id)
	expect(not EconomyManager.v22_d05_active(), "unrequested item")
	ItemManager.carried_ids.append(ItemManager.create_item(AXE, 0).instance_id)
	expect(EconomyManager.v22_d05_active(), "requested item")
	DungeonManager.reset_run()
	expect(not EconomyManager.v22_d05_active(), "request gone")
	ItemManager.reset_run()
	EconomyManager.reset_run()
