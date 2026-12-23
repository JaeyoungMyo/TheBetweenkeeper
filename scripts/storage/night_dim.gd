# 아공간 야간 밝기 (CAMP-ATMOSPHERE-01 STEP01). 휴식 진행률 (0~1) → 월드 곱셈색. 상태 없이 계산만 한다
class_name NightDim
extends RefCounted

## 임시 기본 최대 어두움 (0.45 = 최대 밝기 55%). 최종 승인값이 아니다 (대표 실화면 검토 후 확정)
const DEFAULT_MAX_DARK := 0.45
## 비교 검수용 최대 어두움 후보 (동일 조건 재현). 실행 인자 `-- --night-dark=0.25` 처럼 고른다
const COMPARE_DARK := [0.25, 0.45, 0.65]
## 진행률 구간: 0 ~ FADE_IN_END 는 어두워짐, FADE_IN_END ~ FADE_OUT_START 는 최대 유지, FADE_OUT_START ~ 1 은 복원
const FADE_IN_END := 0.33
const FADE_OUT_START := 0.80
## 최대 어두움일 때 흰색에 곱하는 색 비율 (차가운 남보라). 밝기 감소는 max_dark 가 정한다
const TINT := Color(0.90, 0.84, 1.0)
## 최대 어두움 실행 인자 접두어 · 허용 범위 (완전 암전 금지: 0.9 이하)
const ARG_PREFIX := "--night-dark="
const MAX_ALLOWED_DARK := 0.9

## 지금 월드에 걸린 곱셈색 (테두리 보정용). StorageRoom 이 바꾼다
static var current := Color.WHITE

## 조명 범위 (CAMP-ATMOSPHERE-01 STEP02). 값은 1280x720 화면 기준 px. 월드 단위로는 WorldView.zoom() 으로 나눈다
## 관리인 반경 (player) 과 선반 외곽 추가 범위 (shelf, 선반 몸통 바깥으로 더 넓히는 길이)
const LIGHT_RANGES := {
	"R1": {"player": 90.0, "shelf": 15.0},
	"R2": {"player": 130.0, "shelf": 30.0},
	"R3": {"player": 180.0, "shelf": 50.0},
}
## 임시 기본 조명 범위 (최종 승인값 아님). 실행 인자 --light-range=R1|R2|R3 로 바꾼다
const DEFAULT_LIGHT := "R2"
const ARG_LIGHT := "--light-range="
## 조명 색 (은은한 따뜻한 빛) 과 세기 (관리인 · 선반). 중첩 시 과하게 밝아지지 않게 낮게 둔다
const LIGHT_COLOR := Color(1.0, 0.82, 0.55)
const PLAYER_STRENGTH := 0.34
const SHELF_STRENGTH := 0.28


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


## 휴식 진행률 → 월드 곱셈색. dark 를 생략하면 실행 인자 · 기본값을 쓴다
static func color_for(progress: float, dark := -1.0) -> Color:
	var d := max_dark() if dark < 0.0 else clampf(dark, 0.0, MAX_ALLOWED_DARK)
	var full := Color(TINT.r * (1.0 - d), TINT.g * (1.0 - d), TINT.b * (1.0 - d), 1.0)
	return Color.WHITE.lerp(full, level(progress))


## 조명 범위 키 (R1/R2/R3). 잘못된 값이면 기본값
static func light_key() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ARG_LIGHT):
			var k := a.substr(ARG_LIGHT.length()).to_upper()
			if LIGHT_RANGES.has(k):
				return k
	return DEFAULT_LIGHT


## 관리인 반경 (월드 단위). 화면 px 를 현재 배율로 나눈다
static func player_radius(zoom: float) -> float:
	return float(LIGHT_RANGES[light_key()]["player"]) / zoom


## 선반 외곽 추가 범위 (월드 단위)
static func shelf_margin(zoom: float) -> float:
	return float(LIGHT_RANGES[light_key()]["shelf"]) / zoom


## 테두리 보정: 월드가 곱해지는 만큼 미리 나눠, 찾기 · 긴급 요청 외곽선은 밝기 변화에서 빠진다
static func lift(c: Color) -> Color:
	return Color(c.r / maxf(current.r, 0.05), c.g / maxf(current.g, 0.05), c.b / maxf(current.b, 0.05), c.a)
