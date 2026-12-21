# 튜토리얼 가이드 표정 (TUT-05-11): 승인된 PNG 8종 (art/cat_guide/tutorial/g01~g08.png) 을 표정 이름으로 불러오고,
# 이벤트마다 연출 한 번만 만든다. 표정 PNG 는 수정하지 않는다 (1408 정사각 · 하단 기준점 고정, 자동 확대 없음).
# 표시 크기와 위치는 기존 가이드 영역 (튜토리얼 노드) 이 정한다. 연출은 Tween 으로만 하고 프레임마다 재시작하지 않는다.
class_name TutorialGuidePose
extends RefCounted

const PATHS := {
	"G01": "res://art/cat_guide/tutorial/g01.png",  # 일반 안내 · 실패 후 격려
	"G02": "res://art/cat_guide/tutorial/g02.png",  # 첫 출근
	"G03": "res://art/cat_guide/tutorial/g03.png",  # 첫 입고
	"G04": "res://art/cat_guide/tutorial/g04.png",  # 첫 적재 성공
	"G05": "res://art/cat_guide/tutorial/g05.png",  # 긴급 시작
	"G06": "res://art/cat_guide/tutorial/g06.png",  # 긴급 실패
	"G07": "res://art/cat_guide/tutorial/g07.png",  # 수면 진입
	"G08": "res://art/cat_guide/tutorial/g08.png",  # 최종 임명
}
# 우선순위: 긴급 시작 · 실패 (3) > 일반 (2) > 수면 (1). 더 높은 연출이 도는 동안 낮은 연출은 무시한다
const PRIORITY := {"G05": 3, "G06": 3, "G01": 2, "G02": 2, "G03": 2, "G04": 2, "G08": 2, "G07": 1}

# 연출 값 (개발 위임, 실제 화면에서 조정 가능). 픽셀은 가이드 기준 (논리 픽셀)
const ENTRANCE_SEC := 0.2
const BOUNCE_PX := 6.0
const JUMP_PX := 6.0
const CHEER_PX := 8.0
const FLINCH_PX := 3.0
const SHAKE_PX := 3.0
const CRY_PX := 6.0
const SLEEP_PX := 2.0
const SLEEP_PERIOD_SEC := 1.5


## 표정 경로. 없는 표정이면 G01, G01 도 없으면 "" 을 돌려준다 (구형 그림으로 대체하지 않는다).
## check 는 파일 존재 확인 (테스트용 주입). 비어 있으면 ResourceLoader.exists 를 쓴다.
static func path_for(pose: String, check: Callable = Callable()) -> String:
	var path: String = PATHS.get(pose, "")
	if path != "" and _has(path, check):
		return path
	push_warning("튜토리얼 가이드 표정 누락: %s -> G01 대체" % pose)
	if _has(PATHS["G01"], check):
		return PATHS["G01"]
	push_warning("튜토리얼 가이드 G01 도 없음 -> 가이드 그림 없이 표시")
	return ""


## 표정 텍스처. 경로가 없으면 null (호출부는 TextureRect 에 null 을 넣어도 안전하다)
static func texture_for(pose: String) -> Texture2D:
	var path := path_for(pose)
	if path == "":
		return null
	return load(path) as Texture2D


static func _has(path: String, check: Callable) -> bool:
	return check.call(path) if check.is_valid() else ResourceLoader.exists(path)


## 표정별 연출 이름 (G06 은 떨림 뒤 격려로 이어짐)
const ANIM := {"G01": "entrance", "G02": "bounce", "G03": "flinch", "G04": "jump", "G05": "shake", "G06": "cry", "G07": "sleepy", "G08": "cheer"}


static func anim_of(pose: String) -> String:
	return str(ANIM.get(pose, "entrance"))


static func priority_of(pose: String) -> int:
	return int(PRIORITY.get(pose, 2))


## 연출을 만든다. base 는 가이드 기준 위치. 반환된 Tween 을 호출한 쪽이 보관하고, 새 연출 전에 kill 한다.
## anim: "entrance" · "bounce" · "flinch" · "jump" · "shake" · "cry" · "cheer" · "sleepy" · "" (정지, 기준 위치 복원)
static func animate(node: Control, base: Vector2, anim: String) -> Tween:
	node.position = base
	node.modulate.a = 1.0
	node.rotation = 0.0
	var t := node.create_tween()
	match anim:
		"entrance":
			node.modulate.a = 0.0
			node.position = base + Vector2(0, 6)
			t.set_parallel(true)
			t.tween_property(node, "modulate:a", 1.0, ENTRANCE_SEC)
			t.tween_property(node, "position", base, ENTRANCE_SEC)
		"bounce":
			t.tween_property(node, "position", base + Vector2(0, -BOUNCE_PX), 0.2)
			t.tween_property(node, "position", base, 0.2)
		"flinch":
			t.tween_property(node, "position", base + Vector2(-FLINCH_PX, 0), 0.1)
			t.tween_property(node, "position", base, 0.15)
		"jump":
			t.tween_property(node, "position", base + Vector2(0, -JUMP_PX), 0.2)
			t.tween_property(node, "position", base, 0.2)
		"cheer":
			t.tween_property(node, "position", base + Vector2(0, -CHEER_PX), 0.25)
			t.tween_property(node, "position", base, 0.25)
		"shake":
			t.tween_property(node, "position", base + Vector2(-SHAKE_PX, 0), 0.075)
			t.tween_property(node, "position", base + Vector2(SHAKE_PX, 0), 0.15)
			t.tween_property(node, "position", base, 0.075)
		"cry":
			# 코믹한 떨림: 짧은 좌우 떨림 (0.5초). 끝나면 호출한 쪽이 G01 격려를 이어 붙인다
			t.tween_property(node, "position", base + Vector2(-CRY_PX, 0), 0.07)
			t.tween_property(node, "position", base + Vector2(CRY_PX, 0), 0.1)
			t.tween_property(node, "position", base + Vector2(-CRY_PX, 0), 0.1)
			t.tween_property(node, "position", base + Vector2(CRY_PX, 0), 0.1)
			t.tween_property(node, "position", base, 0.13)
		"sleepy":
			# 졸림: 느린 상하 왕복 (2px). 이 표정에서만 반복하고 다른 표정이 오면 kill 된다
			t.set_loops()
			t.tween_property(node, "position", base + Vector2(0, SLEEP_PX), SLEEP_PERIOD_SEC / 2.0)
			t.tween_property(node, "position", base, SLEEP_PERIOD_SEC / 2.0)
		_:
			t.kill()
			return null
	return t
