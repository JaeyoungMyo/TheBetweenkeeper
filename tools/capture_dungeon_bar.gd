extends SceneTree

# 던전 진행 바 캡처: 던전 1~10 의 진행 바를 같은 크기로 그려 한 장씩 PNG 로 저장한다.
# 실행은 tools/capture_dungeon_bar.sh 가 한다 (가상 화면 Xvfb 필요).
# 저장 폴더는 사용자 인자로 받는다: godot ... -s res://tools/capture_dungeon_bar.gd -- <저장 폴더>
const BAR_POS := Vector2(0, 590)
const BAR_SIZE := Vector2(1280, 120)
const SAMPLE_TOTAL := 6
const SAMPLE_DONE := 2
const SAMPLE_ACTIVE := 2
const SAMPLE_FILL := 0.5
const SAMPLE_COLOR := Color(0.55, 0.8, 0.3)
const WAIT_FRAMES := 3

var _out_dir := ""
var _bar: DungeonProgressBar
var _no := 1
var _wait := 0
var _started := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out_dir = args[0] if args.size() > 0 else "/tmp/dungeon_bar_capture"
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_bar = DungeonProgressBar.new()
	_bar.position = BAR_POS
	_bar.size = BAR_SIZE
	root.add_child(_bar)


func _show(no: int) -> void:
	_bar.set_background(DungeonTable.bar_background_path(no))
	var title := "%d. %s" % [no, DungeonTable.name_for(no)]
	var phase := "전투 %d / %d" % [SAMPLE_ACTIVE + 1, SAMPLE_TOTAL]
	_bar.set_view(title, phase, SAMPLE_TOTAL, SAMPLE_DONE, SAMPLE_ACTIVE, SAMPLE_FILL, SAMPLE_COLOR)
	_wait = 0


func _process(_delta: float) -> bool:
	# 첫 프레임에 값을 넣는다 (바의 글자 라벨은 준비된 뒤에 만들어진다)
	if not _started:
		_started = true
		_show(_no)
		return false
	_wait += 1
	if _wait < WAIT_FRAMES:
		return false
	var path := _out_dir.path_join("dungeon_bar_%02d.png" % _no)
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
	_no += 1
	if _no > 10:
		quit()
		return true
	_show(_no)
	return false
