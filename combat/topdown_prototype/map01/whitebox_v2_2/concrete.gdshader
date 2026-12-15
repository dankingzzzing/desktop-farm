shader_type spatial;
uniform vec4 tint : source_color = vec4(0.5,0.5,0.5,1.0);
uniform float panel_size = 3.2;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
float grain(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
	vec2 grid = world.xz / panel_size;
	vec2 uv = fract(grid);
	vec2 edge = min(uv,1.0-uv);
	float joint = 1.0-smoothstep(0.002,0.008,min(edge.x,edge.y));
	float panel = grain(floor(grid));
	float chips = grain(floor(world.xz*31.0));
	float shade = 0.975 + (panel-0.5)*0.078 + (chips-0.5)*0.028;
	ALBEDO = tint.rgb * shade * (1.0-joint*0.19);
	ROUGHNESS = 0.94;
}
