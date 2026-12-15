shader_type spatial;
render_mode blend_mix, cull_disabled;

uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float pour : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 plane = UV * 2.0 - 1.0;
	float angle = atan(plane.y, plane.x);
	float r = length(plane);
	float edge = r + 0.045 * sin(angle * 5.0) + 0.028 * cos(angle * 8.0 + 1.4);
	float oil = 1.0 - smoothstep(0.83, 0.97, edge);
	float waves = sin(25.0 * r - 8.7 * TIME + 1.4 * cos(angle * 3.0));
	float gleam = smoothstep(0.58, 1.0, waves) * (pour * 0.62 + heat * 0.18);
	float fringe = smoothstep(0.69, 0.87, edge) * oil;
	ALBEDO = mix(vec3(0.91, 0.61, 0.22), vec3(1.0, 0.88, 0.47), gleam + fringe * 0.28);
	ROUGHNESS = 0.28;
	SPECULAR = 0.82;
	ALPHA = oil * (0.38 + 0.41 * gleam + 0.12 * fringe);
}
