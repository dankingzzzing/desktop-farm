shader_type spatial;
render_mode diffuse_burley;
uniform vec4 timber_color : source_color = vec4(.67,.58,.44,1.0);
varying vec3 local_normal;
varying vec3 world;
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){local_normal=NORMAL;world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 knot=(UV-vec2(.61,.58))*vec2(2.8,5.0);
 float knot_bend=exp(-dot(knot,knot)*3.0)*.12;
 float grain=noise(vec2((UV.x+knot_bend)*22.0,UV.y*1.8));
 float broad=noise(vec2(UV.x*7.0,UV.y*2.0));
 float phase=UV.x*110.0+sin(UV.y*11.0)*.9+broad*2.0;
 float line=sin(phase)*exp(-fwidth(phase)*fwidth(phase));
 float tint=.80+broad*.17+grain*.16+line*.021-knot_bend*.36;
 if(abs(local_normal.y)>.75){
  vec2 uv=UV-vec2(.48,.52);
  float rings=length(uv)*52.0+noise(UV*5.0)*1.5;
  tint=.87+sin(rings)*.065+noise(UV*20.0)*.035;
 }
 ALBEDO=timber_color.rgb*tint;
 ROUGHNESS=.94;
 SPECULAR=.16;
}
