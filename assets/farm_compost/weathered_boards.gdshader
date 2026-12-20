shader_type spatial;

/* Restrained sawn wood without a looping orange atlas. Use object coordinates:
   the original CC0 wall slats follow X / Z, the corner posts follow Y. */
uniform vec4 weathered : source_color = vec4(0.42, 0.32, 0.22, 1.0);
uniform vec4 honey : source_color = vec4(0.63, 0.50, 0.34, 1.0);
uniform bool cover = false;
varying vec3 board_position;

void vertex() { board_position = VERTEX; }

void fragment() {
	vec3 p = board_position;
	bool post = !cover && abs(p.x) > 0.80 && abs(p.z) > 0.80;
	float across = cover ? p.z : (post ? (p.x + p.z) : p.y);
	float along = cover ? p.x : (post ? p.y : (abs(p.z) > abs(p.x) ? p.x : p.z));
	float course = floor((across + 1.0) * (cover ? 2.5 : 3.0));
	float phase = fract(sin(course * 18.17 + 8.3) * 97.8);
	float ring = sin(across * 48.0 + 1.1*sin(along*3.2 + phase*5.0) + phase*9.0);
	float fade = 1.0 - smoothstep(0.015, 0.073, fwidth(across));
	float value = (post ? 0.41 : 0.52) + 0.30*(phase-0.5) + 0.042*ring*fade;
	ALBEDO = mix(weathered.rgb, honey.rgb, clamp(value, 0.0, 1.0));
	if (cover) {
		float t = (p.z+1.0)*2.5;
		float dt = abs(fract(t+0.5)-0.5)/2.5;
		float seam = (1.0-smoothstep(0.0015, 0.005+fwidth(p.z)*0.35, dt))
				* step(abs(p.z), 0.96);
		ALBEDO *= 1.0-0.28*seam;
	}
	ROUGHNESS = 0.94;
	SPECULAR = 0.22;
}
