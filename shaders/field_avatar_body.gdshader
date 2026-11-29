shader_type spatial;

uniform vec4 coat : source_color = vec4(0.949, 0.788, 0.298, 1.0);
uniform vec4 belly : source_color = vec4(0.973, 0.898, 0.663, 1.0);

varying vec3 body_point;

void vertex() {
	body_point = VERTEX;
}

void fragment() {
	vec2 patch = (body_point.xy - vec2(0.0, -0.265)) / vec2(0.355, 0.247);
	float edge = length(patch);
	float blend_width = max(fwidth(edge), 0.012);
	float apron = (1.0 - smoothstep(1.0 - blend_width, 1.0 + blend_width, edge))
		* smoothstep(0.06, 0.22, body_point.z);
	ALBEDO = mix(coat.rgb, belly.rgb, apron);
	ROUGHNESS = 0.86;
}
