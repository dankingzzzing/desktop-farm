shader_type canvas_item;
render_mode unshaded;

uniform float moon_radius = 0.084;

float hash_cell(vec2 p) {
	vec3 q = fract(vec3(p.x, p.y, p.x) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f*f*(3.0-2.0*f);
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), u.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) / moon_radius;
	float r = length(p);
	float disk = 1.0 - smoothstep(0.982, 1.017, r);
	float shade = sqrt(max(0.0, 1.0 - dot(p,p)));
	float maria = smoothstep(0.37, 0.7, grain(p*3.9 + 4.0)*0.68 + grain(p*8.0 - 2.0)*0.32);
	float texture_grain = grain(p*42.0) - 0.5;
	vec3 light = mix(vec3(0.90, 0.83, 0.71), vec3(1.0, 0.96, 0.83), shade);
	float crater = length((p - vec2(0.26, 0.36)) * vec2(1.14, 1.0));
	float crater_rim = (1.0 - smoothstep(0.012, 0.031, abs(crater-0.123))) * 0.039;
	float crater_floor = (1.0 - smoothstep(0.082, 0.118, crater)) * 0.044;
	vec3 surface = light - vec3(0.18, 0.18, 0.15)*maria + texture_grain*0.055 + crater_rim - crater_floor;
	float rim_glow = exp(-max(0.0, r - 1.0)*5.8)*0.34;
	float soft_glow = exp(-dot(p,p)*0.68)*0.34;
	float haze = (1.0-disk)*(rim_glow+soft_glow)*(1.0-smoothstep(0.41, 0.50, length(UV-vec2(0.5))));
	vec3 glow = mix(vec3(0.48, 0.67, 0.99), vec3(1.0, 0.87, 0.67), smoothstep(0.02, 0.27, haze));
	float alpha = max(disk,haze);
	COLOR = vec4(mix(glow, surface, disk), alpha);
}
