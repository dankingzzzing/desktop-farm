shader_type spatial;
render_mode diffuse_lambert_wrap,specular_disabled;
varying vec3 local;
uniform float moisture=1.0;
uniform float bed_seed=0.0;
uniform bool enriched=false;
float hash21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float noise21(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
void vertex(){local=VERTEX;}
void fragment(){
 float loam=noise21(local.xz*4.8+vec2(.7+bed_seed,2.3));
 float crumbs=noise21(local.xz*32.0);
 float grains=noise21(local.xz*83.0+vec2(8.9,1.3));
 float shoulder=1.0-smoothstep(.02,.23,local.y);
 vec3 dry=vec3(.205,.112,.055);
 vec3 damp=vec3(.128,.064,.028);
 float furrow=pow(.5-.5*cos(local.x*6.283185/.53),4.0);
 float damp_patches=smoothstep(.32,.72,noise21(local.xz*5.8+bed_seed));
 vec3 colour=mix(dry,damp,moisture*(.42+damp_patches*.24+furrow*.24));
 colour*=1.0-furrow*.10;
 colour*=.85+loam*.25+crumbs*.09;
 colour=mix(colour,colour*1.12,shoulder*.46);
 if(enriched){
  colour*=vec3(.74,.68,.72);
  colour+=vec3(.077,.062,.039)*smoothstep(.68,.85,crumbs)*smoothstep(.03,.11,local.y);
 }
 ALBEDO=colour+vec3(.015,.009,.004)*smoothstep(.60,.83,grains);
 float height=loam*.005+crumbs*.0025+grains*.0008;
 vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);
 vec3 r1=cross(dp2,NORMAL),r2=cross(NORMAL,dp1);
 float det=dot(dp1,r1);
 if(abs(det)>.0000001)NORMAL=normalize(abs(det)*NORMAL-sign(det)*(dFdx(height)*r1+dFdy(height)*r2));
 AO=.86+.14*smoothstep(.01,.18,local.y);
 ROUGHNESS=.98-moisture*.16*(.5+furrow*.5);
}
