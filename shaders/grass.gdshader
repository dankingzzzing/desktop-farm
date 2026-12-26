shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/meadow_common.gdshaderinc"
uniform sampler2D yard_mask : hint_default_black, filter_linear, repeat_disable;
#include "res://shaders/valley_breeze.gdshaderinc"
uniform sampler2D contact_field : filter_linear, repeat_disable;
uniform vec4 contact_bounds = vec4(-8.7,-4.3,17.4,10.9);
uniform sampler2D landscape_edge : filter_linear,repeat_disable;
uniform bool woodland_sward=false;

uniform vec4 living_court_grass_rects[2];
uniform int living_court_grass_count=0;
float living_court_coverage(vec2 p){
 float result=1.0;
 for(int i=0;i<living_court_grass_count && i<2;i++){
  vec4 rect=living_court_grass_rects[i];
  vec2 edge=abs(p-rect.xy)-rect.zw;
  // Clip beneath the real soil. Recover softly just outside its footprint.
  result*=smoothstep(.03,.12,max(edge.x,edge.y));
 }
 return result;
}

uniform vec4 center_garden_grass_rects[6];
uniform int center_garden_grass_count=0;
float center_garden_coverage(vec2 p){
 float result=1.0;
 for(int i=0;i<center_garden_grass_count && i<6;i++){
  vec4 rect=center_garden_grass_rects[i];
  vec2 edge=abs(p-rect.xy)-rect.zw;
  result*=smoothstep(.02,.12,max(edge.x,edge.y));
 }
 return result;
}

varying vec3 world;
varying float tip;
varying vec3 wind_response;
varying float cover;
void vertex(){
 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 vec2 origin=MODEL_MATRIX[3].xz;
 vec2 margin=min(origin-vec2(-16.2,-12.4),vec2(16.2,12.38)-origin);
 float core_fade=smoothstep(.03,1.65,min(margin.x,margin.y));
 float land_distance=(textureLod(landscape_edge,(origin-vec2(-27.,-29.))/vec2(47.,44.),0.0).r-.5)*4.;
 float edge_fade=smoothstep(.025,.70,land_distance);
 // Trade whole clumps across the shared band. Shrinking both sets made a low,
 // visibly thinner stripe along the original rectangular grass boundary.
 float seam_weight=woodland_sward?1.0-core_fade:core_fade;
 float clump_choice=meadow_hash(origin*vec2(37.1,43.7));
 if(clump_choice>seam_weight)edge_fade=0.0;
 cover=0.;
 if(edge_fade>0.){
  cover=vegetation_amount(origin)*edge_fade*living_court_coverage(origin)*center_garden_coverage(origin);
  cover*=1.0-textureLod(yard_mask,origin/128.0+vec2(.5),0.0).r;
 }
 tip=clamp(UV.y,0.,1.);
 wind_response=vec3(0.);
 if(cover<.015){
  // Uniform per tuft. The fragment stage already discarded all of this clump;
  // collapse it before wind/contact/road samples and produce no filled pixels.
  VERTEX=vec3(0.);
 }else{
 float verge=smoothstep(.025,.22,road_edge(origin));
 float growth=.48+(textureLod(painter_field,origin*.043+vec2(.17,.29),2.0).a-.5)*.16;
 // Independent of the seam lottery: no band of exclusively short blades.
 float stalk=meadow_hash(origin.yx*vec2(11.7,19.3)+vec2(.21,.83));
 growth+=(stalk-.5)*.14;
 vec4 habitat=habitat_at(origin);
 VERTEX.y*=mix(1.55,3.50,growth)*verge*cover*(1.0-habitat.a*.77)*(1.0-habitat.r*.75)*(1.0-habitat.b*.48);
 vec2 contact_uv=(world.xz-contact_bounds.xy)/contact_bounds.zw;
 vec3 contact=vec3(0.0);
 if(all(greaterThanEqual(contact_uv,vec2(0.0))) && all(lessThanEqual(contact_uv,vec2(1.0)))){
  vec3 field=textureLod(contact_field,contact_uv,0.0).rgb;
  contact=vec3((field.rg*255.0-vec2(128.0))/127.0,field.b);
 }
 VERTEX.y*=1.0-contact.b*tip*.65;
 // Sample a single gust at the clump's planted foot. Flex grows with the
 // actual blade height; short clipped turf never slides along the ground.
 vec3 breeze=valley_breeze(origin,0.);
 float free_tip=tip*cover*(1.0-contact.b*.70);
 float length_y=max(0.,MODEL_MATRIX[1].y*VERTEX.y);
 vec2 lean=breeze.xy*(.32+.12*stalk)*free_tip;
 vec3 movement=vec3(lean.x,0.,lean.y)*length_y;
 movement+=vec3(contact.x,0.0,contact.y)*.28*tip*tip*cover;
 // All randomly rotated clumps bend along the same world-space breeze.
 VERTEX+=transpose(MODEL_NORMAL_MATRIX)*movement;
 // Slight shortening preserves the arc length; contact shape remains independent.
 VERTEX.y-=VERTEX.y*min(.14,.5*dot(lean,lean));
 wind_response=vec3(lean*.52,breeze.z*free_tip);
 }
 NORMAL = vec3(0.0,1.0,0.0);
 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 if(texture(landscape_edge,(world.xz-vec2(-27.,-29.))/vec2(47.,44.)).r<.505)discard;
 if(road_edge(world.xz)<-.018)discard;
 if(cover<.015 || vegetation_amount(world.xz)<.04 || living_court_coverage(world.xz)<.015 || center_garden_coverage(world.xz)<.015)discard;
 vec4 habitat=habitat_at(world.xz);
 if(habitat.r>.40+meadow_hash(floor(world.xz*11.0))*.30)discard;
 // Keep back faces lit like the meadow; automatic back-face normals made dark needles.
 NORMAL = normalize((VIEW_MATRIX*vec4(wind_response.x,1.0,wind_response.y,0.0)).xyz);
 float variation=meadow_hash(floor(world.xz*5.0));
 float close_detail=1.0-smoothstep(9.,27.,distance(CAMERA_POSITION_WORLD,world));
 ALBEDO = meadow_color(world)*mix(.98,1.10,tip)*mix(.98,1.025,variation*close_detail)*mix(vec3(.996),vec3(1.063,1.041,1.018),wind_response.z);
 ROUGHNESS = 1.0;
}
