shader_type spatial;

uniform vec4 tint : source_color = vec4(.52,.54,.53,1.);
uniform float panel_size = 3.;
uniform float wear = .5;
varying vec3 site_point;

void vertex() {
	site_point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

float noise_at(vec2 point) {
	return fract(sin(dot(point,vec2(127.1,311.7)))*43758.5453);
}

void fragment() {
	vec2 point = site_point.xz;
	vec2 grid = point/panel_size;
	vec2 fraction = fract(grid);
	vec2 edge = min(fraction,1.0-fraction);
	float joint = 1.-smoothstep(.001,.008,min(edge.x,edge.y));
	float grain = noise_at(floor(point*39.));
	float panel = noise_at(floor(grid));
	float stain = smoothstep(.42,.79,sin(point.x*.47+sin(point.y*.72))*.28+sin(point.y*.45)*.24+.48);
	float crack = (1.-smoothstep(.009,.031,abs(fraction.y-.42-sin(fraction.x*16.)*.06)));
	crack *= smoothstep(.15,.31,fraction.x)*(1.-smoothstep(.51,.81,fraction.x))*step(.92,panel);
	float shade = .95+.09*panel+.03*grain-.075*stain*wear-.17*joint-.105*crack*wear;
	ALBEDO = tint.rgb*shade;
	ROUGHNESS = .92;
}
