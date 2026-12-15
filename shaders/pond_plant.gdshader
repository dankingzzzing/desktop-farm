shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec4 base_color : source_color = vec4(.3,.5,.3,1.0);
#include "res://shaders/valley_breeze.gdshaderinc"
varying vec3 local_point;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 local_point=VERTEX;
 float above=smoothstep(-.025,.025,VERTEX.y);
 float height=clamp(VERTEX.y+.03,0.0,.60);
 vec2 bend=valley_breeze(world.xz,.13).xy;
 float ripple=sin(world.z*2.1+dot(valley_flow.xy,vec2(-.5,.25)));
 vec3 motion=vec3(bend.x,0.,bend.y)*.036*(.24+height*1.3);
 motion.y=ripple*.0055*(1.0-smoothstep(.055,.16,VERTEX.y));
 VERTEX+=transpose(MODEL_NORMAL_MATRIX)*motion*above;
}
void fragment(){
 float grain=.97+.025*sin(local_point.x*42.0+local_point.z*23.0)*sin(local_point.z*31.0);
 ALBEDO=base_color.rgb*grain;
 ROUGHNESS=.88;
 SPECULAR=.16;
}
