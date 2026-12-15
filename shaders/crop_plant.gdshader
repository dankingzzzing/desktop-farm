shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec4 base_color : source_color = vec4(.3,.5,.2,1.0);
#include "res://shaders/valley_breeze.gdshaderinc"
uniform bool produce=false;
varying float maturity;
varying float chroma;
varying vec3 local;
varying float plant_phase;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 maturity=INSTANCE_CUSTOM.x;chroma=INSTANCE_CUSTOM.z;
 plant_phase=INSTANCE_CUSTOM.y;
 local=VERTEX;
 float anchor=smoothstep(.03,.55,VERTEX.y);
 // Stem and fruit use the same point function even on rotated plant instances.
 vec2 bend=valley_breeze(world.xz,.22).xy;
 VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(bend.x,0.,bend.y)*(.029*anchor);
}
void fragment(){
 vec3 color=base_color.rgb;
 if(produce && chroma>.16){
  vec3 alternate=chroma<.5?vec3(.94,.70,.27):chroma<.84?vec3(.92,.88,.66):vec3(.68,.44,.72);
  float stripe=.73+.14*sin(local.x*21.+local.y*4.);color=mix(color,alternate,stripe);
 }
 if(produce)color=mix(vec3(.20,.34,.09),color,smoothstep(.42,.93,maturity));
 float grain=.97+.025*sin(local.x*57.0)*sin(local.y*43.0+local.z*31.0);
 float midrib=1.-smoothstep(.012,.047,abs(UV.x-.5));
 float vein=pow(.5+.5*cos(UV.y*61.+abs(UV.x-.5)*32.),9.);
 float leaf_detail=produce?1.:.96+midrib*.04+vein*.025;
 ALBEDO=color*grain*leaf_detail*(.96+plant_phase*.065);
 ROUGHNESS=produce?.79:.94;SPECULAR=produce?.20:.14;
}
