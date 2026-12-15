shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform float temperature : hint_range(0.0, 1.0) = 0.0;
uniform vec4 finish_tint : source_color = vec4(0.52, 0.62, 0.73, 1.0);
uniform float finish_strength : hint_range(0.0, 1.0) = 0.0;
varying vec3 point_on_metal;

void vertex() {
	point_on_metal = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = point_on_metal;
	float vein = sin(p.x * 23.0 + p.z * 17.0 + sin(p.y * 21.0) * 1.3 + TIME * 1.15) * 0.5 + 0.5;
	float heat = clamp(temperature + (vein - 0.5) * 0.14, 0.0, 1.0);
	vec3 iron = mix(vec3(0.28, 0.041, 0.035), vec3(0.99, 0.18, 0.038), smoothstep(0.05, 0.68, heat));
	iron = mix(iron, vec3(1.0, 0.65, 0.25), smoothstep(0.57, 0.87, heat));
	iron = mix(iron, vec3(1.0, 0.94, 0.72), smoothstep(0.84, 1.0, heat));
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	vec3 oxide = mix(finish_tint.rgb * 0.74, finish_tint.bgr * 1.32, vein * 0.72 + rim * 0.28);
	ALBEDO = mix(oxide, iron, smoothstep(0.04, 0.48, heat));
	EMISSION = iron * heat * mix(0.14, 0.82, vein);
	ALPHA = clamp(temperature * (0.94 + vein * 0.14) + finish_strength * (1.0 - temperature) * (0.31 + vein * 0.49), 0.0, 0.96);
}
