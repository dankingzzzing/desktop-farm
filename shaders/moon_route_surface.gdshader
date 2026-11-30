shader_type spatial;
render_mode diffuse_burley;

uniform vec4 pigment : source_color = vec4(.42,.52,.37,1.0);
uniform vec4 second_pigment : source_color = vec4(.30,.40,.33,1.0);
uniform sampler2D motif : repeat_enable, filter_linear_mipmap;
uniform int surface = 0;
varying vec3 world;

void vertex() {
 world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
 vec2 p = world.xz;
 vec4 field = texture(motif,p*.084);
 vec4 fine = texture(motif,p*vec2(.38,.60)+vec2(.18,.71));
 float mottled = smoothstep(.17,.80,field.r*.63+fine.g*.37);
 vec3 base = mix(pigment.rgb,second_pigment.rgb,mottled);
 ROUGHNESS = .93;

 if (surface == 1) {
  float disturbed_edge = smoothstep(.60,1.0,abs(UV.y-.5)*2.+field.g*.22);
  base = mix(base,second_pigment.rgb*.85,disturbed_edge*.55);
  base *= .90+fine.r*.16;
 }
 if (surface == 2) {
  vec4 flow = texture(motif,p*vec2(.13,.62)+vec2(-TIME*.043,0.));
  vec4 shell = texture(motif,p*vec2(.24,1.1)+vec2(-TIME*.078,.43));
  float shore = smoothstep(.69,1.0,abs(p.y)/1.39);
  float waves = smoothstep(.62,.89,flow.b*.55+shell.r*.45);
  float foam = smoothstep(.70,.91,flow.r)*shore;
  base = mix(pigment.rgb,second_pigment.rgb,shore*.76+waves*.22);
  base += vec3(.17,.29,.27)*(waves*.38+foam*.78);
  EMISSION = base*.10;
  ROUGHNESS = .34;
 }
 if (surface == 3) {
  float streak = texture(motif,p*vec2(.17,2.6)).r;
  base *= .78+streak*.30+fine.g*.09;
 }
 if (surface == 4) {
  float bands = sin(length(p)*4.8+field.r*1.15);
  base *= .88+mottled*.18+bands*.045;
  EMISSION = base*.13;
 }
 ALBEDO = base;
}
