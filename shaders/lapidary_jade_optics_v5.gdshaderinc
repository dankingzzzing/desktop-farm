// World-anchored aggregate. The original closed pre-break envelope defines
// rind thickness: missing geometry opens a true window at any angle or cut.
#include "res://shaders/lapidary_finish_v1.gdshaderinc"
uniform vec3 stone_axes=vec3(.17,.1,.12);
uniform vec3 extent_m=vec3(.17,.1,.12);
uniform float stone_phase;
uniform float stone_skew;
uniform float heel;
uniform float fold_offset;
uniform vec3 seed_phase;
uniform int surface_mode=0;
uniform vec4 soil_shadow : source_color;
uniform vec4 sun_bleached : source_color;
uniform vec4 iron_oxide : source_color;
uniform vec4 clay_edge : source_color;
uniform vec4 pale_jade : source_color;
uniform vec4 green_jade : source_color;
uniform vec4 deep_root : source_color;
uniform vec4 cotton_cream : source_color;
uniform vec4 dark_seam : source_color;
varying vec3 source_m;
varying float piece_m;
void vertex(){
 source_m=VERTEX;piece_m=UV2.y;
 finish_cross_view=normalize(mat3(MODELVIEW_MATRIX)*finish_cross);
}
float hash_cell(ivec3 i){
 uint h=uint(i.x)*1597334677u ^ uint(i.y)*3812015801u ^ uint(i.z)*958689547u;
 h^=h>>16u;h*=2246822519u;h^=h>>13u;return float(h&65535u)/65535.;
}
float noise3(vec3 p){
 ivec3 i=ivec3(floor(p));vec3 f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(mix(hash_cell(i),hash_cell(i+ivec3(1,0,0)),f.x),mix(hash_cell(i+ivec3(0,1,0)),hash_cell(i+ivec3(1,1,0)),f.x),f.y),
 mix(mix(hash_cell(i+ivec3(0,0,1)),hash_cell(i+ivec3(1,0,1)),f.x),mix(hash_cell(i+ivec3(0,1,1)),hash_cell(i+ivec3(1,1,1)),f.x),f.y),f.z);
}
float parent_r(vec3 d){
 float r=1.42;
 r=min(r,(.74+heel)/max(.12,dot(d,vec3(-.91,.25,.29))));
 r=min(r,(.79+.15*stone_skew)/max(.12,dot(d,vec3(.92,-.19,.33))));
 r=min(r,(.69+.20*stone_skew)/max(.12,dot(d,vec3(.50,.82,-.26))));
 r=min(r,(.81-.11*stone_skew)/max(.12,dot(d,vec3(-.40,.85,.32))));
 r=min(r,(.70+.09*stone_skew)/max(.12,dot(d,vec3(-.25,-.92,.29))));
 r=min(r,.77/max(.12,dot(d,vec3(.34,-.74,-.58))));
 r=min(r,(.71+heel)/max(.12,dot(d,vec3(-.10,.14,.98))));
 r=min(r,(.88-.22*stone_skew)/max(.12,dot(d,vec3(-.19,.18,-.94))));
 r=min(r,.89/max(.12,dot(d,vec3(.76,.48,.43))));
 r=min(r,.82/max(.12,dot(d,vec3(-.67,-.12,-.72))));
 return r+.034*sin(d.x*5.6+d.z*3.2+stone_phase)*cos(d.y*5.1-.3*stone_phase)+.018*sin(12.7*d.x-8.9*d.z+stone_phase)*cos(9.2*d.y+.6*stone_phase);
}
void fragment(){
 vec3 u=source_m/stone_axes,q=source_m/extent_m+seed_phase;
 float l=length(u);vec3 d=u/max(l,1.e-6);
 float dep=l<.001?min(stone_axes.x,min(stone_axes.y,stone_axes.z)):max(0.,(parent_r(d)-l)*length(d*stone_axes));
 float macro=noise3(q*1.63),fog=noise3(q*3.85);
 vec3 axis=vec3(u.x+.29*u.z,u.y-.30*u.x+.58*u.z,u.z-.2*u.y);
 float silk=noise3(axis*vec3(4.,14.,7.)+seed_phase*1.52+vec3(macro,-fog,.3*macro));
 float grit=noise3(q*34.),pepper=noise3(q*13.7);
 float line=axis.y+.19*sin(3.4*axis.x+stone_phase)+.26*(macro-.5)+fold_offset*.62;
 float lens=(1.-smoothstep(.015,.19,abs(line)))*smoothstep(.17,.72,fog+.12*sin(4.3*axis.x+stone_phase));
 float fork=axis.y*.36+axis.z*.67+axis.x*.27+.19*sin(3.8*axis.x+seed_phase.z)+.25*(fog-.5)-.12;
 float lace=line+.128+.066*sin(axis.x*8.2+stone_phase)+.10*(silk-.5);
 float thread=(1.-smoothstep(.004,.039,abs(lace)))*(.36+.38*pepper);
 float joint=abs(fork+.11*sin(axis.z*11.+stone_phase)+.07*(silk-.5));
 float twig=(1.-smoothstep(.005,.043,joint))*(.29+.55*smoothstep(.32,.68,silk));
 float roots=clamp(max(lens*(.68+.32*silk),(1.-smoothstep(.010,.082,abs(fork)))*smoothstep(.29,.77,macro)*.77)+.16*smoothstep(.62,.82,pepper),0.,1.);
 roots=max(roots,max(thread,twig));
 float cotton=smoothstep(.48,.69,.21*fog+.55*silk+.24*pepper)*(.88-.53*roots);
 float fissure=(1.-smoothstep(.006,.025,abs(.73*u.x-.30*u.y+.52*u.z+.16*(fog-.5)-.28)))*smoothstep(.45,.72,pepper);
 float sand=noise3(q*97.);
 float fracture=abs(.68*u.x+.74*u.y-.34*u.z+.16*sin(4.9*u.z+stone_phase)+.062*(pepper-.5)-.32);
 float radial=abs(u.y-.31*u.x+.52*u.z-.72+.164*(fog-.5)+.052*(pepper-.5));
 float crack=max((1.-smoothstep(.002,.017,fracture))*smoothstep(.24,.58,silk),(1.-smoothstep(.002,.010,radial))*smoothstep(.29,.67,fog));
 float skin=.005+.006*fog+.0024*grit+.0016*(sand-.5);
 float core=smoothstep(skin,skin+.00165,dep);
 float ironfront=smoothstep(skin-.0050,skin-.0027,dep)*(1.-smoothstep(skin-.0028,skin-.0008,dep));
 float chalk=smoothstep(skin-.0022,skin-.0002,dep)*(1.-smoothstep(skin+.0006,skin+.0020,dep));
 float clarity=clamp(.49+.39*macro-.51*cotton-.25*fissure,.04,.90);
 vec3 weather=mix(soil_shadow.rgb,sun_bleached.rgb,.15+.44*macro+.23*pepper+.15*grit);
 weather=mix(weather,iron_oxide.rgb,.43*smoothstep(.44,.74,fog));
 float eroded=clamp(.50+1.6*(sand-.5)+.54*(grit-.5),0.,1.);
 float speck=smoothstep(.60,.82,pepper+.39*(sand-.5));
 weather*=.72+.55*eroded;
 weather=mix(weather,soil_shadow.rgb,.52*crack+.27*speck);
 weather=mix(weather,sun_bleached.rgb,.32*smoothstep(.64,.83,grit)*(.35+.65*sand));
 vec3 inner=mix(pale_jade.rgb,green_jade.rgb,.12+.47*fog);
 inner=mix(mix(inner,deep_root.rgb,roots*.94),cotton_cream.rgb,cotton*.77);
 inner=mix(inner,dark_seam.rgb,min(.70,fissure*.58+.27*smoothstep(.72,.89,grit)*smoothstep(.44,.67,pepper)));
 // Translucent jadeite is a tight grain aggregate, not blue glass or a blurred green fill.
 float grainpack=clamp(.5+1.8*(grit-.5)+.9*(sand-.5),0.,1.);
 inner*=.94+.11*grainpack;
 inner=mix(inner,cotton_cream.rgb,.28*smoothstep(.58,.83,silk+.45*(grit-.5))*(.30+.70*pepper));
 vec3 edge=mix(mix(weather,iron_oxide.rgb,.73*ironfront),clay_edge.rgb,.81*chalk);
 vec3 color=mix(edge,inner,core);
 // Exposed fine-grained aggregate is still dry when newly sawn. Coarse
 // honing leaves intermittent short grit trails, never painted parallel lines.
 float dry=surface_mode==0?1.:(finish_stage==3?.025:(finish_stage==2?.23*(1.-finish_progress):.71));
 float rough=mix(.84+.08*grit,.40+.14*cotton+.16*dry,core);
 float scour=0.;
 if(finish_stage>0){
  float a=dot(source_m,finish_along),b=dot(source_m,finish_cross);
  float patch=noise3(vec3(a*46.,b*58.,seed_phase.y));
  float bent=b*1420.+a*510.+4.2*noise3(vec3(a*47.,b*54.,seed_phase.x));
  float trail=(1.-smoothstep(.06,.44,abs(sin(bent))))*(1.-smoothstep(.48,2.8,fwidth(bent)))*smoothstep(.29,.65,patch);
  scour=trail*(finish_stage==1?.82:(finish_stage==2?.07*(1.-finish_progress):0.));
  rough=finish_stage==1?.73+.10*grit:(finish_stage==2?mix(.40+.07*grit,.244+.035*cotton,finish_progress):.164+.062*cotton+.025*grit);
  float frosting=finish_stage==1?.40:(finish_stage==2?.13*(1.-finish_progress):0.);
  color=mix(color,mix(clay_edge.rgb,cotton_cream.rgb,.8),core*frosting*(.37+.45*pepper+.18*grit));
  color*=1.-.50*scour;
 }
 if(surface_mode==0){
  vec3 g=cross(dFdx(VERTEX),dFdy(VERTEX));
  if(dot(g,g)>1.e-18){g=normalize(g);if(dot(g,NORMAL)<0.)g=-g;NORMAL=normalize(mix(NORMAL,g,.24+.23*core));}
 }
 float bump=(grit-.5)*mix(.00134,.00021*dry,core)+(sand-.5)*mix(.00057,.00010*dry,core)-.00031*scour-.00019*fissure-.00118*crack*(1.-core);
 vec3 t=cross(dFdy(VERTEX),NORMAL),b=cross(NORMAL,dFdx(VERTEX));
 float det=dot(dFdx(VERTEX),t),pix=max(length(dFdx(source_m)),length(dFdy(source_m)));
 NORMAL=normalize(NORMAL-(1.-smoothstep(.0011,.004,pix))*clamp(sign(det)*(dFdx(bump)*t+dFdy(bump)*b)/max(abs(det),1.e-12),vec3(-.48),vec3(.48)));
 float polish=finish_stage==3?1.:(finish_stage==2?.55*finish_progress:0.);
 float tr=core*clarity*polish*exp(-max(0.,piece_m)*(24.+44.*cotton+17.*roots));
 ALBEDO=color;ROUGHNESS=rough;SPECULAR=mix(.26,finish_stage==3?.52:.42,core);
 SSS_STRENGTH=core*clarity*(.075+.28*polish);
 SSS_TRANSMITTANCE_COLOR=vec4(mix(green_jade.rgb,cotton_cream.rgb,.24+.30*clarity),tr);
 SSS_TRANSMITTANCE_DEPTH=.004+.018*clarity;SSS_TRANSMITTANCE_BOOST=0.;
 BACKLIGHT=green_jade.rgb*tr*.45;
#ifdef POLISHED_WINDOW
 // Only selected thin polished facets transmit; never apply alpha to the rind.
 float optical_mm=max(.4,piece_m*1000.)/max(.32,dot(NORMAL,VIEW));
 ALPHA=1.-.46*exp(-optical_mm*(.103+.14*cotton+.09*roots))*clarity*core*polish;
#endif
}
