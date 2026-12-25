shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,diffuse_burley,specular_disabled;
#include "res://shaders/fishing_contact.gdshaderinc"
uniform float breeze_time=0.0;
uniform float wind_strength=1.0;
uniform float daylight=1.0;
uniform float container_mode=0.0;
uniform float lake_mode=0.0;
uniform sampler2D water_flow : filter_linear_mipmap,repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D pond_distance : filter_linear,repeat_disable;
uniform sampler2D stream_field : filter_linear,repeat_disable;
uniform sampler2D inlet_field : filter_linear,repeat_disable;
uniform bool island_mode=false;
uniform sampler2D surface_reflection : filter_linear,repeat_disable;
uniform bool has_scene_reflection=false;
uniform sampler2D rain_ripple_tex : filter_linear,repeat_disable;
uniform vec4 rain_ripple_bounds=vec4(-25.,-28.,18.,36.);
uniform bool has_rain_field=false;
uniform float rain_response=1.0;
uniform vec4 duck_wakes[3];
varying vec3 world;
float coast_distance(vec2 p){vec2 uv=(p-vec2(-17.2,-.70))/vec2(9.60);if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))return 2.5;return (texture(pond_distance,uv).r-.5)*5.0;}
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 vec2 uv=world.xz*.16+vec2(breeze_time*.010,-breeze_time*.006);
 float displacement=(textureLod(water_flow,uv,0.0).b-.5)*.012;
 float interior=1.0-smoothstep(.30,.68,COLOR.r);
 VERTEX.y+=displacement*wind_strength*interior*(1.0-container_mode);
}
void fragment(){
 if(island_mode&&(world.x< -16.5||world.z< -13.2) && !(world.x>=-49.&&world.x<=-12.6&&world.z>=-15.9&&world.z<=19.1))discard;
 float t=breeze_time;
 vec2 p=world.xz+vec2(world.y*11.7,world.y*5.3);
 vec4 a=texture(water_flow,p*.16+vec2(t*.010,-t*.006));
 vec2 turn=mat2(vec2(.78,.63),vec2(-.63,.78))*p;
 vec4 b=texture(water_flow,turn*.237+vec2(-t*.004,t*.009)+a.rg*.055);
 vec4 c=texture(water_flow,p*.69+vec2(t*.014,t*.003)+b.rg*.08);
 vec2 field_uv=(world.xz-vec2(-26.,-30.))/vec2(15.,34.);
 float river_shore=2.0;
 if(all(greaterThanEqual(field_uv,vec2(0.)))&&all(lessThanEqual(field_uv,vec2(1.))))river_shore=(texture(stream_field,field_uv).r-.5)*4.0;
 float pond_shore=coast_distance(world.xz);
 float running=(1.-smoothstep(.10,.65,river_shore))*smoothstep(-.85,.75,pond_shore)*(1.-container_mode);
 // The creek mesh has bank-to-bank U and downstream metres in V. Advect
 // along its bends, not downhill in world XZ (which reversed at the rapids).
 float reach=running*smoothstep(.15,1.1,UV.y)*(1.-smoothstep(-3.,-1.15,world.z));
 // Compress the distance coordinate just at the three existing riffles,
 // so a single downstream clock gives quicker glints without an opposing
 // current or accumulating a phase discontinuity over long play sessions.
 float along=UV.y;
 float current=along-.29*(smoothstep(5.22,6.42,along)+smoothstep(10.92,12.13,along)+smoothstep(15.38,16.52,along));
 vec4 flow_a=texture(water_flow,vec2(UV.x*.56,current*.115-t*.047));
 vec4 flow_b=texture(water_flow,vec2(UV.x*.84+(flow_a.r-.5)*.041,current*.283-t*.122));
 a=mix(a,flow_a,reach);b=mix(b,flow_b,reach);
 vec2 slope=((a.rg-.5)*.065+(b.gr-.5)*.035+(c.rg-.5)*.009)*wind_strength;
 slope*=mix(1.0,.95,container_mode);
 float rain_crest=0.0;
 if(has_rain_field&&container_mode<.5){
  vec2 rain_uv=(world.xz-rain_ripple_bounds.xy)/rain_ripple_bounds.zw;
  if(all(greaterThanEqual(rain_uv,vec2(0.)))&&all(lessThanEqual(rain_uv,vec2(1.)))){
   vec3 impact=texture(rain_ripple_tex,rain_uv).rgb;
   rain_crest=impact.b*rain_response;
   slope+=(impact.rg-.5)*rain_crest*.75;
  }
 }
 if(container_mode<.5){
  for(int i=0;i<3;i++){
   vec2 relative=world.xz-duck_wakes[i].xy;
   float r=length(relative);
   float moving=clamp(length(duck_wakes[i].zw)*1.8,0.0,1.0);
   float ring=sin(r*27.0-t*4.8-float(i)*1.7)*exp(-r*3.8)*moving;
   slope+=relative/max(r,.03)*ring*.025;
  }
 }
 // Advect the finer wind facets on the curved channel, not bright isolines
 // in the paint colour. Recover dh/d(world x,z) from a 7 mm height signal;
 // the bounded footprint fades at distance rather than turning into glitter.
 vec2 facet_uv=vec2(UV.x*1.62+(flow_a.g-.5)*.024,current*.115-t*.047);
 vec2 facet_dx=dFdx(facet_uv), facet_dy=dFdy(facet_uv);
 vec2 wx=dFdx(world.xz), wy=dFdy(world.xz);
 float footprint=max(length(wx),length(wy));
 float keep=1.-smoothstep(.025,.10,max(length(facet_dx),length(facet_dy)));
 // Derivatives below are evaluated on a complete pixel quad (outside any
 // divergent shoreline branch); only their contribution is masked.
 float height=.0035;
 if(reach>.001){height=textureGrad(water_flow,facet_uv,facet_dx,facet_dy).b*.007;}
 vec2 dh=vec2(dFdx(height),dFdy(height));
 float det=wx.x*wy.y-wx.y*wy.x;
 vec2 facet=vec2(dh.x*wy.y-dh.y*wx.y,wx.x*dh.y-wy.x*dh.x);
 if(abs(det)>.00000001){
  slope+=clamp(facet/det,vec2(-.092),vec2(.092))*reach*keep;
 }
 vec3 base_n=normalize(vec3(-slope.x,1.0,-slope.y));
 vec2 touch=fishing_contact_slope(world.xz,footprint)*(1.-container_mode);
 slope+=touch;
 vec3 normal_world=normalize(vec3(-slope.x,1.0,-slope.y));
 NORMAL=normalize((VIEW_MATRIX*vec4(normal_world,0.0)).xyz);
 float h=clamp(.5+.5*(river_shore-pond_shore)/.45,0.,1.);
 float shore=mix(river_shore,pond_shore,h)-.45*h*(1.-h);
 vec2 inlet_uv=(world.xz-vec2(-18.,-2.5))/vec2(7.,6.);
 if(all(greaterThanEqual(inlet_uv,vec2(0.)))&&all(lessThanEqual(inlet_uv,vec2(1.))))shore=min(shore,(texture(inlet_field,inlet_uv).r-.5)*4.);
 // Green stores the measured water-to-bed distance at each terrain vertex.
 // Reconstruct the actual opaque rock/plant/bed behind the water. Vertex bed
 // depth alone incorrectly tinted emergent stones with a hard surface stripe.
 float raw_depth=texture(scene_depth,SCREEN_UV).r;
 vec4 scene_view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw_depth,1.);
 scene_view.xyz/=max(abs(scene_view.w),.00001);
 vec3 scene_world=(INV_VIEW_MATRIX*vec4(scene_view.xyz,1.)).xyz;
 float measured_depth=clamp(world.y-scene_world.y,0.,2.);
 float column=mix(COLOR.g,measured_depth,1.-container_mode);
 float depth=smoothstep(.025,.65,column);
 depth=mix(depth,.56,container_mode);
 vec3 body=mix(vec3(.15,.29,.25),vec3(.042,.155,.173),depth);
 body=mix(body,vec3(.055,.183,.205),container_mode*.55);
 body*=.94+.09*b.b+.035*c.a;
 // Alpine lake: a clear blue sheet that still lets the pale bed read through.
 vec3 clear_body=mix(vec3(.30,.58,.66),vec3(.13,.37,.50),depth);
 body=mix(body,clear_body,lake_mode*.88);
 vec3 view_world=normalize(CAMERA_POSITION_WORLD-world);
 float fresnel=pow(1.0-clamp(dot(normal_world,view_world),0.0,1.0),3.5);
 float spark=smoothstep(.88,.97,c.a)*smoothstep(.66,.88,a.b)*(.45+.55*b.a);
 float shore_sheen=exp(-pow((shore+.055)/.065,2.0))*(.3+.7*b.a)*(1.0-container_mode);
 // Rapids occur at a few existing gradient changes, with independently advected foam.
 float shoal=exp(-pow((world.z+19.3)/.55,2.0))+exp(-pow((world.z+14.1)/.40,2.0))+exp(-pow((world.z+9.7)/.36,2.0));
 float foam=clamp(shoal,0.,1.)*smoothstep(.56,.80,flow_a.b*.57+flow_b.a*.43);
 // Aerated water belongs to the fast, shallow shelves, not the whole wet
 // channel. No fixed-intensity outlines are baked into the calmer reaches.
 float mid_shelf=smoothstep(.05,.16,column)*(1.-smoothstep(.33,.53,column));
 // The east shoulder of the surveyed r111–118 pocket already has shallow
 // water. Reveal it without enlarging the mesh, shoreline, or walkable bed.
 // Fade inside the actual SDF edge and across the original baked surface.
 float reach_pocket=smoothstep(16.075,16.300,along)*(1.-smoothstep(16.845,17.090,along));
 float east_bench=smoothstep(.75,.89,UV.x);
 float wet_bench=smoothstep(.024,.057,-river_shore)*(1.-smoothstep(.125,.208,-river_shore));
 float shallow_bench=smoothstep(.014,.043,column)*(1.-smoothstep(.123,.187,column));
 float reveal_bench=reach*reach_pocket*east_bench*wet_bench*shallow_bench;
 float burst=clamp(shoal,0.,1.);
 float whitewater=reach*smoothstep(.025,.19,-shore)*foam*(.16+.36*mid_shelf);
 float pool=reach*smoothstep(.10,.52,column);
 vec3 stream_body=mix(vec3(.052,.30,.32),vec3(.011,.193,.28),depth)*(.86+.29*flow_a.b);
 stream_body=mix(stream_body,vec3(.17,.345,.306),mid_shelf*burst*(.12+.22*flow_a.a));
 stream_body=mix(stream_body,stream_body*vec3(.73,.84,.93),.33*pool*(1.-burst));
 vec3 quiet_bench=vec3(.141,.363,.311)*(.94+.12*flow_a.b);
 stream_body=mix(stream_body,quiet_bench,reveal_bench*.51);
 body=mix(body,stream_body,reach);
 vec3 sky_colour=mix(vec3(.11,.19,.22),vec3(.31,.41,.43),smoothstep(.26,.76,b.a*.65+a.b*.35));
 vec3 reflected=sky_colour;
 if(has_scene_reflection){vec3 scene=texture(surface_reflection,clamp(SCREEN_UV+slope*.065,vec2(.002),vec2(.998))).rgb;reflected=mix(scene,sky_colour,smoothstep(.02,1.1,pond_shore));}
 body=mix(body,reflected,mix(.14,.065,running)+fresnel*.23);
 // A tilted facet samples a higher or lower part of the soft sky/valley
 // reflection. Compute the signed difference only; no additive painted crest.
 if(dot(touch,touch)>.00000001){
  float a0=reflect(-view_world,base_n).y,a1=reflect(-view_world,normal_world).y;
  float response=smoothstep(-.18,.92,a1)-smoothstep(-.18,.92,a0);
  body+=response*vec3(.24,.32,.34)*(.50+.50*fresnel)*(.50+.50*daylight);
 }
 // Clear water reads brighter and bluer at the surface, quieter underneath.
 body=mix(body,vec3(.34,.60,.66),lake_mode*fresnel*.18);
 ALBEDO=body+vec3(.13,.20,.21)*fresnel*.40+vec3(.18,.24,.23)*spark*mix(.28,.48,container_mode)+vec3(.055,.075,.061)*shore_sheen+vec3(.12,.20,.21)*rain_crest;
 ALBEDO=mix(ALBEDO,vec3(.53,.78,.74),whitewater);
 EMISSION=vec3(.38,.52,.51)*spark*.085*daylight+vec3(.045,.075,.08)*rain_crest*(.3+daylight*.7);
 EMISSION+=vec3(.10,.15,.14)*whitewater*daylight;
 ROUGHNESS=mix(.27,.20,container_mode)+b.a*.035;
 SPECULAR=.48;
 float contact_fade=mix(smoothstep(.002,.045,column),1.,container_mode);
 float alpha_mode=mix(mix(.20,mix(.61,.36,running),smoothstep(.015,.65,column)),.76,container_mode);
 float lake_alpha=mix(.30,.52,smoothstep(.03,.85,column));
 // Avoid a cut-glass edge where the surface ends just above the bank.
 contact_fade*=1.-reach*smoothstep(.79,.996,COLOR.r);
 alpha_mode=mix(alpha_mode,.52,pool);
 contact_fade=mix(contact_fade,max(contact_fade,.86*smoothstep(.014,.045,column)),reveal_bench*.82);
 alpha_mode=mix(alpha_mode,max(alpha_mode,.44),reveal_bench*.59);
 ALPHA=mix(mix(alpha_mode,lake_alpha,lake_mode),.79,whitewater)*contact_fade;
}
