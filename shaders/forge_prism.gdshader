shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float phase = 0.0;
varying vec3 pattern_position;

void vertex() {
	pattern_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = pattern_position;
	float fold = sin(16.0 * p.y + 8.0 * p.z + phase) * 0.47;
	float wave = dot(p, vec3(9.3, 19.0, 8.2)) + fold - TIME * 6.3 + phase;
	float bright = smoothstep(-0.32, 0.87, sin(wave * 1.83));
	vec3 prism = 0.57 + 0.42 * cos(wave + vec3(0.0, 2.09, 4.19));
	ALBEDO = mix(prism * 0.77, prism + 0.12, bright);
	EMISSION = prism * (0.12 + bright * 0.34);
	ALPHA = strength * (0.46 + bright * 0.53);
}
