shader_type spatial;
render_mode diffuse_lambert_wrap,specular_disabled;
#include "res://shaders/meadow_common.gdshaderinc"
uniform vec4 soil_color : source_color = vec4(.57,.48,.31,1.0);
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 float fine=meadow_noise(world.xz*30.0);
 // Keep the travelled centre continuous; breakup belongs at the grassy verge.
 float edge=min(UV.x,1.0-UV.x);
 float verge=meadow_noise(world.xz*2.4);
 float mask=smoothstep(.015,.21+(verge-.5)*.075,edge);
 float wear=meadow_noise(world.xz*1.1);
 vec3 soil=soil_color.rgb*mix(.94,1.05,fine)*mix(.97,1.03,wear);
 NORMAL=normalize((VIEW_MATRIX*vec4(meadow_normal(world),0.0)).xyz);
 ALBEDO=mix(meadow_color(world),soil,mask*.86);
 ROUGHNESS=1.0;
}
