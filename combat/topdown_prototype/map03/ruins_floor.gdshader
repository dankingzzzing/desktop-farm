shader_type spatial;

uniform vec4 stone : source_color;
uniform float tile = 2.0;
uniform float joints = 1.0;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise_2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i+vec2(1.0,0.0)), f.x), mix(hash(i+vec2(0.0,1.0)), hash(i+vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = world_xz / tile;
	p.x += floor(p.y) * 0.5;
	vec2 cell = fract(p);
	vec2 edge = min(cell, 1.0 - cell);
	float joint = smoothstep(0.012, 0.027, min(edge.x, edge.y));
	float variation = (hash(floor(p)) - 0.5) * .15;
	float wash = sin(world_xz.x * 1.34 + cos(world_xz.y * .71)) * sin(world_xz.y * 1.03);
	float mottling = noise_2d(world_xz * .58) * .65 + noise_2d(world_xz * 2.4) * .35;
	float moss = smoothstep(.47, .79, mottling) * .30;
	vec3 base = stone.rgb * (1.0 + variation * joints + wash * .026 + (mottling - .5) * .30);
	base = mix(base, vec3(.23, .36, .17), moss);
	ALBEDO = mix(base * .67, base, mix(1.0, joint, joints));
	ROUGHNESS = .92;
}

