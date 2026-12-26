shader_type spatial;
render_mode diffuse_lambert_wrap,cull_disabled,specular_disabled;
uniform vec4 base_color : source_color = vec4(.36,.52,.28,1.0);
#include "res://shaders/valley_breeze.gdshaderinc"
uniform float normal_softness = 0.3;
uniform bool individual_leaves = false;
uniform sampler2D landscape_edge : filter_linear,repeat_disable;
uniform bool clip_ground_scatter=false;
varying vec3 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 // The heavier crown follows the passing grass; fallen leaves stay put.
 float weight=clip_ground_scatter?0.:smoothstep(1.7,5.5,world.y);
 // Broad crowns trail a passing front; detached leaf tips respond slightly
 // faster. Do not apply the offset to bark or fallen ground scatter.
 float lag=individual_leaves ? .47 : .74;
 vec2 bend=valley_breeze(world.xz,lag).xy;
 VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(bend.x,-.045*dot(bend,bend),bend.y)*(.082*weight);
}
void fragment(){
 vec2 land_uv=(world.xz-vec2(-27.,-29.))/vec2(47.,44.);
 if(clip_ground_scatter&&texture(landscape_edge,land_uv).r<.5)discard;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 NORMAL=normalize(mix(NORMAL,(VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz,normal_softness));
 float mottling=0.0;
 float shade=.98+.04*smoothstep(.1,.85,UV.y);
 if(individual_leaves){
  float vein=1.0-smoothstep(.005,.045,abs(UV.x-.5));
  float margin=smoothstep(.20,.49,abs(UV.x-.5));
  shade*=1.0+vein*.035-margin*.035;
  mottling=0.0;
 }
 float rear=1.0-smoothstep(-24.0,-12.0,world.z);
 vec3 canopy=mix(base_color.rgb,base_color.rgb*vec3(.89,.98,1.08),rear*.35);
 canopy=mix(canopy,vec3(.30,.39,.30),rear*.12);
 vec3 leaf_pigment=mix(vec3(1.0),clamp(COLOR.rgb,vec3(.65),vec3(1.08)),.65);
 ALBEDO=canopy*leaf_pigment*(shade+mottling);
 ROUGHNESS=1.0;
}
