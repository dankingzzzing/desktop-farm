shader_type spatial;
render_mode diffuse_lambert_wrap;
#include "res://shaders/j14_roadbed_common.gdshaderinc"
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
 vec3 values=roadbed_channels(world);
 ALBEDO=COLOR.rgb*values.x;
 ROUGHNESS=values.y;
 SPECULAR=values.z;
 // No ALPHA assignment here: the interior writes normal depth and renders opaque.
}
