shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = world.xz;
	float broad = texture(grain,p*.071).r;
	float fine = texture(grain,p*.39).g;
	float soil_patch = smoothstep(.33,.71,texture(grain,p*.041+vec2(.16,.38)).g);
	vec3 color = tint.rgb * (.72 + .27*broad + .10*fine + .13*soil_patch);
	float opacity = 1.;
	{
		float side = abs(UV.y-.5)*2.;
		float ragged = .94 + .04*sin(UV.x*5.) + .028*sin(UV.x*14.);
		float rim = smoothstep(.65,.94,side);
		float tracks = smoothstep(.02,.095,abs(side-.38));
		vec2 tile = vec2(UV.x*3.,UV.y*7.);
		float seed = fract(sin(dot(floor(tile),vec2(44.1,13.7)))*4137.81);
		vec2 pebble = (fract(tile)-vec2(.25+seed*.43,.55))*vec2(1.,1.5);
		float stone = (1.-smoothstep(.12,.23,length(pebble)))*step(.56,seed)*rim;
		color *= mix(.84,1.,tracks)*(1.-rim*.20);
		color = mix(color,vec3(.64,.54,.39),stone*.74);
		opacity = 1.-smoothstep(ragged-.05,ragged,side);
	}
	ALBEDO = color;
	ROUGHNESS = .94;
	ALPHA = opacity;
	ALPHA_SCISSOR_THRESHOLD = .5;
}



