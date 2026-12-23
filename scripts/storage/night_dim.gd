# 아공간 야간 밝기 (CAMP-ATMOSPHERE-01 STEP01~03). 휴식 진행률 (0~1) → 야간 덮개 세기. 상태 없이 계산만 한다
class_name NightDim
extends RefCounted

## 최대 어두움 (0.65 = 비조명 영역 밝기 35%). STEP03 에서 우선 적용값으로 올렸다. 최종 승인값이 아니다 (대표 실화면 검토 후 확정)
const DEFAULT_MAX_DARK := 0.65
## 비교 검수용 최대 어두움 후보. 실행 인자 `-- --night-dark=0.45` 처럼 고른다
const COMPARE_DARK := [0.25, 0.45, 0.65]
## 진행률 구간: 0 ~ FADE_IN_END 는 어두워짐, FADE_IN_END ~ FADE_OUT_START 는 최대 유지, FADE_OUT_START ~ 1 은 복원
const FADE_IN_END := 0.33
const FADE_OUT_START := 0.80
## 비조명 영역에 곱하는 색비 (차가운 남보라 · 회청). 밝기는 dark 가, 색감은 이 값이 정한다. 세 채널이 모두 0 보다 커서 완전 검정이 되지 않는다
const NIGHT_RATIO := Color(0.84, 0.72, 1.0)
## 최대 어두움 실행 인자 접두어 · 허용 범위 (완전 암전 금지: 0.9 이하)
const ARG_PREFIX := "--night-dark="
const MAX_ALLOWED_DARK := 0.9

## 관리인 조명 반경 성장 (STEP04). 화면 기준 px (1280x720). 레벨 0 = 기본 90px, 최대 레벨 5. 수치는 이 배열 한 곳에서만 바꾼다.
## 레벨은 LIGHT_SKILL_ID 영구 스킬의 레벨을 읽는다. 이 스킬은 아직 스킬 목록에 없어 항상 0 이다 (구매 기능 미활성)
const LIGHT_RADII := [90.0, 130.0, 180.0, 230.0, 280.0, 330.0]
const MAX_LIGHT_LEVEL := 5
const LIGHT_SKILL_ID := "magic_light"
## 비교 검수용 실행 인자 (허용 값은 LIGHT_RADII 만). 있으면 레벨보다 우선한다
const ARG_RADIUS := "--light-radius="
## 선반 조명 외곽 추가 범위 (화면 px, 임시 기준 30px). 관리인 조명 성장과 분리한다
const SHELF_MARGIN_PX := 30.0


## 실행 인자 값이 있으면 그 값, 없으면 임시 기본값
static func max_dark() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ARG_PREFIX):
			return clampf(a.substr(ARG_PREFIX.length()).to_float(), 0.0, MAX_ALLOWED_DARK)
	return DEFAULT_MAX_DARK


## 휴식 진행률 → 어두움 세기 (0 ~ 1). 0~33% 부드럽게 올라가고, 33~80% 최대, 80~100% 부드럽게 내려간다
static func level(progress: float) -> float:
	var p := clampf(progress, 0.0, 1.0)
	if p < FADE_IN_END:
		return smoothstep(0.0, FADE_IN_END, p)
	if p < FADE_OUT_START:
		return 1.0
	return 1.0 - smoothstep(FADE_OUT_START, 1.0, p)


## 휴식 진행률 → 덮개 세기 (0 ~ 최대 어두움). 조명 마스크로 줄어든 만큼 빠진다
static func dark_for(progress: float, dark := -1.0) -> float:
	var d := max_dark() if dark < 0.0 else clampf(dark, 0.0, MAX_ALLOWED_DARK)
	return d * level(progress)


## 레벨 → 관리인 조명 반경 (화면 px). 범위 밖 레벨은 0 ~ MAX 로 맞춘다
static func radius_for_level(level: int) -> float:
	return LIGHT_RADII[clampi(level, 0, MAX_LIGHT_LEVEL)]


## 지금 적용할 관리인 조명 반경. 허용 실행 인자 (--light-radius=) 가 있으면 그 값, 없으면 영구 스킬 레벨
static func player_radius_px() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ARG_RADIUS):
			var v := a.substr(ARG_RADIUS.length()).to_float()
			if LIGHT_RADII.has(v):
				return v
	return radius_for_level(skill_level())


## 영구 스킬 레벨 (MetaService). 자동로드 이름을 컴파일 시점에 쓰지 않고 트리에서 찾는다 (-s 도구의 컴파일 순서 문제 회피).
## 없거나 미등록이면 0
static func skill_level() -> int:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return 0
	var meta: Node = (loop as SceneTree).root.get_node_or_null("MetaService")
	return meta.level(LIGHT_SKILL_ID) if meta != null else 0
