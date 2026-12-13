shader_type canvas_item;

uniform float highlight : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 frame = COLOR;
	vec2 step_size = TEXTURE_PIXEL_SIZE * 4.0;
	float inside = min(
		min(texture(TEXTURE, UV + vec2(step_size.x, 0.0)).a, texture(TEXTURE, UV - vec2(step_size.x, 0.0)).a),
		min(texture(TEXTURE, UV + vec2(0.0, step_size.y)).a, texture(TEXTURE, UV - vec2(0.0, step_size.y)).a)
	);
	float edge = smoothstep(0.0, 0.8, 1.0 - inside);
	COLOR = vec4(mix(frame.rgb, vec3(1.0, 0.79, 0.34), edge * highlight), frame.a);
}
