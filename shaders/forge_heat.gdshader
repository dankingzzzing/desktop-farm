shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform float temperature : hint_range(0.0, 1.0) = 0.0;
varying vec3 point_on_metal;

void vertex() {
	point_on_metal = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = point_on_metal;
	float vein = sin(p.x * 23.0 + p.z * 17.0 + sin(p.y * 21.0) * 1.3 + TIME * 1.15) * 0.5 + 0.5;
	float heart = smoothstep(0.18, 0.88, temperature + 0.13 * vein);
	vec3 iron_red = mix(vec3(0.63, 0.115, 0.035), vec3(1.0, 0.5, 0.16), heart);
	ALBEDO = iron_red;
	EMISSION = iron_red * heart * mix(0.24, 0.7, vein);
	ALPHA = clamp(temperature * 0.93 + vein * temperature * 0.20, 0.0, 0.96);
}
