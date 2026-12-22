shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded;
uniform vec4 earth : source_color = vec4(0.3176, 0.2137, 0.1392, 1.0);
varying float wet;
varying float shift;
void vertex() {
	wet = COLOR.a;
	vec2 p = MODEL_MATRIX[3].xz;
	shift = dot(p, vec2(0.73,1.15));
}
void fragment() {
	vec2 uv = (UV - vec2(0.5))*2.0;
	float angle = atan(uv.y,uv.x);
	float r = length(uv);
	float edge = 0.78 + 0.10*sin(3.0*angle+shift) + 0.06*cos(5.0*angle-1.7*shift);
	float fringe = 1.0-smoothstep(edge*0.38,edge,r);
	float grain = 0.84 + 0.12*sin(uv.x*17.0+uv.y*8.0+shift)*cos(uv.y*13.0-uv.x*4.0);
	ALBEDO = earth.rgb;
	ALPHA = wet*fringe*grain*0.80;
}
