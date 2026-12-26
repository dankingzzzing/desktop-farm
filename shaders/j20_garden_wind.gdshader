shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/valley_breeze.gdshaderinc"

uniform bool imported_plant = false;
uniform vec4 tint : source_color = vec4(1.);
uniform float surface_roughness = .88;

void vertex(){
 // Native imported part pivots vary: e.g. a daisy head sits above the stem.
 // Both parts are given the same real foot in their respective model spaces.
 vec3 base=imported_plant ? INSTANCE_CUSTOM.xyz : vec3(UV2.x,UV.x,UV2.y);
 vec3 foot=(MODEL_MATRIX*vec4(base,1.)).xyz;
 float height=max(0.,(MODEL_MATRIX*vec4(VERTEX-base,0.)).y);
 // A young rosette barely stirs; taller stems yield and nod. Term and slope
 // are both zero at the root, including lamp-lit vase displays above ground.
 float flex=smoothstep(.0,.36,height);
 vec2 wind=valley_breeze(foot.xz,.22).xy;
 vec2 lean=wind*(.125*flex);
 vec3 motion=vec3(lean.x,-.5*dot(lean,lean),lean.y)*height;
 VERTEX+=transpose(MODEL_NORMAL_MATRIX)*motion;
}

void fragment(){
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec3 pigment=COLOR.rgb;
 if(OUTPUT_IS_SRGB){
  pigment=mix(12.92*pigment,1.055*pow(max(pigment,vec3(0.)),vec3(1./2.4))-.055,step(vec3(.0031308),pigment));
 }
 ALBEDO=imported_plant?tint.rgb:pigment;
 ROUGHNESS=surface_roughness;
}
