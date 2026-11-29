shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform float breeze_time=0.;
varying float tail;
varying float kind;
void vertex(){
 tail=1.-smoothstep(-.20,-.045,VERTEX.z);
 kind=INSTANCE_CUSTOM.g;
 float phase=INSTANCE_CUSTOM.r*17.;
 VERTEX.x+=sin(breeze_time*5.5+phase+VERTEX.z*7.)*.020*tail;
}
void fragment(){
 vec3 tint=mix(vec3(.72,.88,1.),vec3(1.,.84,.62),kind);
 ALBEDO=COLOR.rgb*tint;
 ROUGHNESS=.72;SPECULAR=.21;
}
