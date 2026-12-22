shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D screen_texture : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D reflection_tex : filter_linear,repeat_disable;
uniform sampler2D ripple_tex : filter_linear,repeat_disable;
uniform sampler2D puddle_noise : filter_linear,repeat_enable;
uniform float wetness=0.;
global uniform vec2 farm_surface_weather;
uniform float weather_time=0.;
uniform float daylight=1.;
uniform vec3 sky_colour : source_color = vec3(.51,.65,.70);
varying vec3 world_pos;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=world_pos.xz;
 float shape=texture(puddle_noise,p*.075).r*.72+texture(puddle_noise,p*.21).r*.28;
 float limit=mix(.96,.39,wetness);
 float rim=smoothstep(limit-.035,limit+.035,shape);
 float inner=smoothstep(limit+.045,limit+.14,shape);
 float patch=1.-smoothstep(.65,1.,max(abs(UV.x-.5),abs(UV.y-.5))*2.);
 vec2 ripple_uv=(p-vec2(-16.5,-13.2))/vec2(33.,26.4);
 bool legacy_atlas=all(greaterThanEqual(ripple_uv,vec2(0.)))&&all(lessThanEqual(ripple_uv,vec2(1.)));
 vec3 ripple=texture(ripple_tex,clamp(ripple_uv,vec2(0.),vec2(1.))).rgb;
 if(!legacy_atlas){
  // Outside the legacy actor-reflection/footfall atlas: independent local
  // drop impacts, not a stretched copy of its last row. Weather-time pauses.
  vec2 grid=p*2.8,cell=floor(grid);
  float salt=hash(cell),phase=fract(weather_time*(1.08+.27*salt)+salt);
  vec2 centre=vec2(.26+.48*salt,.26+.48*hash(cell+17.));
  vec2 q=fract(grid)-centre;
  float ring=(1.-smoothstep(.012,.055,abs(length(q)-phase*.28)))*(1.-phase)*farm_surface_weather.y;
  ripple=vec3(.5+normalize(q+vec2(.0001))*.24*ring,ring*.68);
 }
 vec2 slow=vec2(noise(p*3.+vec2(weather_time*.15,0.)),noise(p*3.-vec2(0.,weather_time*.14)))-.5;
 vec2 offset=(slow*.0025+(ripple.rg-.5)*.009*ripple.b)*wetness;
 vec3 ground=texture(screen_texture,SCREEN_UV+offset).rgb;
 vec4 reflected=texture(reflection_tex,SCREEN_UV+offset);
 vec3 reflection=mix(sky_colour,reflected.rgb,legacy_atlas?reflected.a:0.);
 float glancing=pow(1.-max(dot(normalize(NORMAL),normalize(VIEW)),0.),2.);
 vec3 colour=mix(ground*.72,reflection*.62,.22+glancing*.36);
 colour+=vec3(.34,.43,.46)*ripple.b*.16*daylight;
 ALBEDO=colour;
 ALPHA=clamp((rim*.23+inner*.39)*patch*wetness,0.,.66);
}
