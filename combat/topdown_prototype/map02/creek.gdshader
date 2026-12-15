shader_type spatial;
render_mode cull_disabled;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float margin = abs(world.x) + .19*sin(world.z*.58) + .11*sin(world.z*1.7);
	float bank = smoothstep(1.7, 3.0, margin);
	float current = sin(world.z * 2.0 + sin(world.x * 5.3) * 2.8 - TIME * 1.7);
	float streak = sin(world.x * 14.0 + sin(world.z * .7 - TIME) * .8);
	float sheen = smoothstep(.65, .99, current * .6 + streak * .4);
	vec3 clear_water = mix(vec3(.10,.33,.38),vec3(.17,.47,.46),.5+.5*sin(world.z*.24));
	vec3 shallows = vec3(.36,.62,.49);
	float foam = smoothstep(.55,.92,current) * smoothstep(2.15,2.9,margin);
	ALBEDO = mix(clear_water, shallows, bank) + vec3(.12,.19,.17)*sheen + vec3(.27,.33,.28)*foam;
	ROUGHNESS = .32;
}


