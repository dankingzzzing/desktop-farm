shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/valley_breeze.gdshaderinc"
uniform sampler2D yard_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec4 relocated_ground[15];
uniform int relocated_ground_count=0;
uniform vec2 distance_fade=vec2(18.,25.);

void vertex(){
 // UV2 and UV.x store the root once for all vertices of a tuft. Fold the
 // entire plant away under new paving/buildings instead of clipping leaves.
 vec3 root=vec3(UV2.x,UV.x,UV2.y);
 float growth=1.-smoothstep(distance_fade.x,distance_fade.y,distance(root,CAMERA_POSITION_WORLD));
 growth*=1.-smoothstep(.08,.7,textureLod(yard_mask,UV2/128.+vec2(.5),0.).r);
 for(int i=0;i<relocated_ground_count;i++){
  vec4 rect=relocated_ground[i];
  vec2 edge=abs(UV2-rect.xy)-rect.zw;
  growth*=smoothstep(.04,.28,max(edge.x,edge.y));
 }
 vec3 gust=valley_breeze(UV2,.23);
 float weight=clamp(UV.y*1.44,0.,1.);
 VERTEX.xz+=gust.xy*(.15*weight*weight);
 VERTEX=mix(root,VERTEX,growth);
 NORMAL=vec3(0.,1.,0.);
 COLOR.rgb*=mix(.72,1.08+.065*gust.z,weight);
}
void fragment(){
 NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
 ALBEDO=COLOR.rgb;
 ROUGHNESS=1.;
}
