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
 // Shared-edge vertices are fully opaque; only genuine road shoulders feather.
 float edge=clamp(COLOR.a,0.,1.);
 ALPHA=clamp(edge+(roadbed_grit(world)-.5)*.5*4.*edge*(1.-edge),0.,1.);
}
