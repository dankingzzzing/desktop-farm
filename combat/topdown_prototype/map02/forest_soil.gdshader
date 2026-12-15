shader_type spatial;
uniform vec4 tint : source_color;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 point = world.xz;
	float broad = texture(grain,point*.071).r;
	float fine = texture(grain,point*.39).g;
	float meadow = smoothstep(.33,.71,texture(grain,point*.041+vec2(.16,.38)).g);
	ALBEDO = tint.rgb * (.72+.27*broad+.10*fine+.13*meadow);
	ROUGHNESS = .94;
}
