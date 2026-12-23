// 창고 바닥 레이어 전용 셰이더 (FLOOR-WALL-01 B06 STEP04-R01).
// 텍스처 반복은 로컬 좌표 기준이고, 외곽 검은 페이드는 창고 전체 영역의 정규화 좌표 (타일과 무관) 로 계산한다.
// 선반 · 아이템 · 캐릭터 · 포탈 · HUD · 용사 영역은 이 셰이더를 쓰지 않는다.
shader_type canvas_item;

uniform sampler2D floor_tex : filter_nearest, repeat_enable;
uniform vec2 tile_size = vec2(128.0, 128.0);
uniform vec2 area_size = vec2(853.33, 373.33);
uniform float fade_w = 33.33;
uniform float intensity = 1.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// 들어온 색 (야간 밝기의 modulate 포함) 을 곱한다. 기본은 흰색이라 평소 그림은 그대로다 (CAMP-ATMOSPHERE-01)
	vec4 tint = COLOR;
	vec3 c = texture(floor_tex, local_pos / tile_size).rgb;
	float d = min(min(local_pos.x, area_size.x - local_pos.x), min(local_pos.y, area_size.y - local_pos.y));
	float f = intensity * (1.0 - smoothstep(0.0, fade_w, d));
	COLOR = vec4(c * (1.0 - f) * tint.rgb, tint.a);
}
