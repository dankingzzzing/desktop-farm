
shader_type spatial;
render_mode cull_back;
uniform float growth : hint_range(0.,7.)=0.;
uniform bool side_root=false;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 k=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(k),hash(k+vec2(1.,0.)),f.x),mix(hash(k+vec2(0.,1.)),hash(k+vec2(1.,1.)),f.x),f.y);
}
float vein(float p,float w){return 1.-smoothstep(w,w*1.9,abs(p));}
void fragment(){
 float u=UV.x,a=UV.y;
 vec2 around=vec2(cos(a*6.283185),sin(a*6.283185));
 float grain=noise2(vec2(u*17.6+around.x*3.73,around.y*5.107));
 float speck=noise2(vec2(u*101.+around.y*16.,around.x*22.));
 float scars=0.;
 for(int i=0;i<7;i++){
  float f=float(i);
  float origin=.13+f*.104+.019*sin(f*4.1)+.017*sin(a*12.566+f*4.)+.009*sin(a*25.133-f);
  float window=smoothstep(-.29,.40,cos(a*6.283185+.71*f));
  float edge=u-origin+.003*(speck-.5);
  scars=max(scars,(1.-smoothstep(.003,.015,abs(edge)))*window*(.8+.2*grain));
 }
 vec3 red=vec3(.315,.044,.005),gold=vec3(.735,.165,.009);
 vec3 skin=mix(red,gold,smoothstep(.05,.94,u)*.62+grain*.33);
 skin*=1.-.27*scars+(speck-.52)*.11;
 float band=0.;
 if(side_root){
  band=smoothstep(.10,.21,a)*(1.-smoothstep(.56,.77,a));
  vec3 edge=vec3(.59,.135,.011);
  vec3 clay=vec3(.34,.055,.005);
  if(growth>=2.&&growth<3.){edge=vec3(.68,.151,.010);clay=vec3(.41,.053,.004);}
  skin=mix(clay,edge,band*.72+grain*.25);
 } else if(growth>=2. && growth<3.){skin*=vec3(.72,.54,.51);}
 float face=atan(around.y,around.x);
 float turn=(noise2(vec2(u*10.,8.))-.5)*.21+(noise2(vec2(u*27.,3.))-.5)*.07;
 float glow=vein(face-turn,.018)*(1.-smoothstep(.48,.67,u));
 for(int i=0;i<8;i++){
  float id=float(i),start=.043+id*.051,span=.22+mod(id,3.)*.043;
  float t=(u-start)/span,sgn=mod(id,2.)*2.-1.;
  float track=turn+sgn*(max(t,0.)*(1.02+mod(id,4.)*.08)-.136*sin(t*7.1));
  float mask=smoothstep(.0,.075,t)*(1.-smoothstep(.77,1.02,t));
  glow=max(glow,mask*vein(face-track,.016*(1.-clamp(t,0.,1.)*.66)));
  float twig=track-sgn*.88*max(t-.49,0.);
  glow=max(glow,.78*mask*smoothstep(.44,.62,t)*vein(face-twig,.008));
 }
 float magic=0.;
 if(growth>=.5&&growth<1.5)magic=.15;
 else if(growth>=1.5&&growth<2.5)magic=.38;
 else if(growth>=2.5)magic=.91;
 if(side_root)glow=band*.09+.075*vein(a-.39,.025);
 glow*=magic*(.84+.16*sin(TIME*2.3-u*4.3));
 ALBEDO=mix(skin,vec3(.91,.48,.058),glow*.74);
 EMISSION=vec3(1.,.34,.032)*glow*.72;
 ROUGHNESS=.73+scars*.08-glow*.17;
 METALLIC=.0;
}
