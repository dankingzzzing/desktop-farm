shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec4 straw_color : source_color = vec4(.70,.60,.39,1.);
uniform bool shavings=false;
uniform float depth=3.;
varying vec3 local;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex(){local=VERTEX;}
void fragment(){
 vec2 p=local.xz;vec2 cell=floor(p*24.);vec2 f=fract(p*24.)-.5;
 float random=hash(cell);float angle=random*6.28318;
 vec2 uv=mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*f;
 float fibre=(1.-smoothstep(.012,.055,abs(uv.y)))*(1.-smoothstep(.22,.46,abs(uv.x)));
 if(shavings)fibre=(1.-smoothstep(.08,.13,abs(uv.y)))*(1.-smoothstep(.14,.24,abs(uv.x)));
 float worn=smoothstep(depth*.60,depth,local.z)*.065;
 float banks=(1.-smoothstep(.12,.85,local.z))*.035;
 ALBEDO=straw_color.rgb*(.94+random*.07-worn+banks)+vec3(.07,.055,.024)*fibre;
 ROUGHNESS=.98;SPECULAR=.10;
}
