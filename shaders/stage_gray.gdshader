// 용사 패널: 긴급 요청 중 회색 처리 (amount 0 = 원래 색, 1 = 저채도 · 약간 어둡게)
shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float g = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, vec3(g * 0.82), amount);
}
