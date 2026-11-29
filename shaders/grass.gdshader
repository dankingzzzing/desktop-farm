shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/meadow_common.gdshaderinc"
uniform vec4 player_decor_clearance[24];
uniform float wind = 1.0;
uniform sampler2D contact_field : filter_linear, repeat_disable;
uniform vec4 contact_bounds = vec4(-8.7,-4.3,17.4,10.9);
uniform sampler2D landscape_edge : filter_linear,repeat_disable;
uniform bool woodland_sward=false;
varying vec3 world;
varying float tip;
varying float wind_light;
varying float cover;
void vertex(){
 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 vec2 origin=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xz;
 float verge=smoothstep(.025,.22,road_edge(origin));
 vec2 margin=min(origin-vec2(-16.2,-12.4),vec2(16.2,12.38)-origin);
 float core_fade=smoothstep(.03,1.65,min(margin.x,margin.y));
 float land_distance=(textureLod(landscape_edge,(origin-vec2(-27.,-29.))/vec2(47.,44.),0.0).r-.5)*4.;
 float edge_fade=smoothstep(.025,.70,land_distance);
 // Trade whole clumps across the shared band. Shrinking both sets made a low,
 // visibly thinner stripe along the original rectangular grass boundary.
 float seam_weight=woodland_sward?1.0-core_fade:core_fade;
 float clump_choice=meadow_hash(origin*vec2(37.1,43.7));
 if(clump_choice>seam_weight)edge_fade=0.0;
 cover=vegetation_amount(origin)*edge_fade;
 for(int i=0;i<24;i++){vec4 d=player_decor_clearance[i];if(d.z>.01)cover*=smoothstep(d.z-.05,d.z+.10,distance(origin,d.xy));}
 float growth=.48+(textureLod(painter_field,world.xz*.043+vec2(.17,.29),2.0).a-.5)*.16;
 growth+=(fract(sin(dot(origin,vec2(12.9898,78.233)))*43758.5453)-.5)*.14;
 vec4 habitat=habitat_at(origin);
 VERTEX.y*=mix(1.55,3.50,growth)*verge*cover*(1.0-habitat.a*.77)*(1.0-habitat.r*.75)*(1.0-habitat.b*.48);
 tip = clamp(UV.y,0.0,1.0);
 vec2 contact_uv=(world.xz-contact_bounds.xy)/contact_bounds.zw;
 vec3 contact=vec3(0.0);
 if(all(greaterThanEqual(contact_uv,vec2(0.0))) && all(lessThanEqual(contact_uv,vec2(1.0)))){
  vec3 field=textureLod(contact_field,contact_uv,0.0).rgb;
  contact=vec3((field.rg*255.0-vec2(128.0))/127.0,field.b);
 }
 VERTEX.y*=1.0-contact.b*tip*.65;
 float phase=world.x*.68+world.z*.44+breeze_time*1.55;
 float gust=sin(phase)*.62+sin(world.z*1.5+breeze_time*2.15)*.18;
 vec3 movement=vec3((.24+gust)*.105,0.0,(.24+gust)*.034+sin(phase*.8+.9)*.032);
 movement*=tip*tip*wind*mix(.7,1.1,growth)*cover;
 movement*=1.0-contact.b*.70;
 movement+=vec3(contact.x,0.0,contact.y)*.28*tip*tip*cover;
 // All randomly rotated clumps bend along the same world-space breeze.
 VERTEX+=transpose(MODEL_NORMAL_MATRIX)*movement;
 VERTEX.y-=abs(gust)*tip*tip*.012*wind*cover;
 wind_light=gust*tip;
 NORMAL = vec3(0.0,1.0,0.0);
 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 if(texture(landscape_edge,(world.xz-vec2(-27.,-29.))/vec2(47.,44.)).r<.505)discard;
 if(road_edge(world.xz)<-.018)discard;
 if(cover<.015 || vegetation_amount(world.xz)<.04)discard;
 vec4 habitat=habitat_at(world.xz);
 if(habitat.r>.40+meadow_hash(floor(world.xz*11.0))*.30)discard;
 // Keep back faces lit like the meadow; automatic back-face normals made dark needles.
 NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
 float variation=meadow_hash(floor(world.xz*5.0));
 float close_detail=1.0-smoothstep(9.,27.,distance(CAMERA_POSITION_WORLD,world));
 ALBEDO = meadow_color(world)*mix(.98,1.10,tip)*mix(.98,1.025,variation*close_detail)*(1.0+wind_light*.023);
 ROUGHNESS = 1.0;
}
