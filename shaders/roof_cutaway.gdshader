shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec4 base_color : source_color = vec4(.5,.4,.25,1.0);
uniform int surface_kind = 0;
uniform float roughness_value = .89;
uniform float detail_strength = .035;
uniform bool has_painted_uv=false;
global uniform vec2 farm_surface_weather;
instance uniform float roof_cutaway=0.0;
instance uniform vec4 yard_paint=vec4(0.0);
varying vec3 world;
varying vec3 object_pos;
varying vec3 object_normal;
float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float n(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;object_pos=VERTEX;object_normal=NORMAL;}
void fragment(){
 // Opaque cutaway writes depth; stacked roof boards never sort as glass.
 if(roof_cutaway>0.5)discard;
 float low=n(world*1.5);
 float fine=n(world*70.0);
 float relief=fine;
 float tint=.94+low*.10;
 if(surface_kind==1){
  vec3 grain_pos=has_painted_uv?vec3(UV.x*7.0,UV.y*.35,.7):world*vec3(25.0,2.0,25.0);
  float grain=n(grain_pos+n(world*2.0)*.50);
  float ridge=pow(abs(sin(world.y*1.8+grain*7.0)),8.0);
  tint=.86+grain*.20+low*.08-ridge*.055;
  relief=grain*.65+fine*.15;
 }else if(surface_kind==2){
  tint=.95+low*.065+fine*.02;
  relief=fine*.65;
 }else if(surface_kind==3){
  float grain=n(world*vec3(13.0,2.1,13.0));
  float fissure=pow(abs(sin(world.x*20.0+world.z*16.0+grain*9.0)),10.0);
  tint=.94+grain*.09-fissure*.045;
  relief=grain-fissure*.4;
 }else if(surface_kind==4){
  tint=.975+low*.05+fine*.012;
  relief=fine*.45;
 }else if(surface_kind==5){
  float fibre=n(world*vec3(17.0,9.0,63.0));
  float strand=pow(abs(sin((world.x+world.z*.32)*106.0+fibre*3.1)),5.0);
  tint=.74+fibre*.34+low*.12-strand*.12;
  relief=fibre*.60+strand*.32;
 }else if(surface_kind==6){
  float wet=n(world*vec3(5.0,2.0,7.0));
  tint=.80+wet*.28;
  relief=wet*.25;
 }
 ALBEDO=mix(base_color.rgb,yard_paint.rgb,yard_paint.a)*tint*COLOR.rgb;
 float film=farm_surface_weather.x*(.58+.42*low);
 ALBEDO*=1.-.12*film;
 ROUGHNESS=mix(roughness_value,max(.24,roughness_value*.51),film);
 SPECULAR=.20+.27*film;
 vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
 vec3 r1=cross(dp2,NORMAL),r2=cross(NORMAL,dp1);
 float det=dot(dp1,r1);
 vec3 grad=sign(det)*(dFdx(relief)*r1+dFdy(relief)*r2);
 NORMAL=normalize(abs(det)*NORMAL-detail_strength*grad);
}
