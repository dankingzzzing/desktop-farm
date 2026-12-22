#include "res://shaders/lapidary_finish_v1.gdshaderinc"

// Polished jade transmits diffuse light; it is not transparent glass.
// Local scattering and back-light react to actual light. No blended shells,
// emission, screen reads, UV art, random glitter or per-frame texture upload.
uniform vec3 stone_axes;
uniform float stone_skew;
uniform float stone_phase;
varying vec3 eye_local;
varying float piece_m;
uniform vec3 extent_m = vec3(.2,.13,.15);
uniform vec3 seed_phase;
uniform int surface_mode = 0;
uniform bool use_mesh_depth = false;
uniform bool study_lamp = false;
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
varying float depth_m;
void vertex() {
	source_m=VERTEX;
	depth_m=UV2.x;
	piece_m=UV2.y;
	eye_local=(inverse(MODELVIEW_MATRIX)*vec4(0.,0.,0.,1.)).xyz;
	finish_cross_view=normalize(mat3(MODELVIEW_MATRIX)*finish_cross);
}
float cell(ivec3 i) {
	uint h=uint(i.x)*1597334677u ^ uint(i.y)*3812015801u ^ uint(i.z)*958689547u;
	h^=h>>16u;h*=2246822519u;h^=h>>13u;
	return float(h & 65535u)/65535.0;
}
float n3(vec3 p) {
	ivec3 v=ivec3(floor(p));vec3 f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(mix(cell(v),cell(v+ivec3(1,0,0)),f.x),mix(cell(v+ivec3(0,1,0)),cell(v+ivec3(1,1,0)),f.x),f.y),
		mix(mix(cell(v+ivec3(0,0,1)),cell(v+ivec3(1,0,1)),f.x),mix(cell(v+ivec3(0,1,1)),cell(v+ivec3(1,1,1)),f.x),f.y),f.z);
}
float sq(float x){return x*x;}
void fragment() {
	vec3 n=source_m/extent_m;
	vec3 q=n+seed_phase;
	float fold=n3(q*1.88);
	float fleck=n3(q*7.65+vec3(.36,-.18,.57)*fold);
	vec3 fibre_axis=vec3(dot(q,vec3(.81,.48,-.32)),dot(q,vec3(-.47,.87,.11)),dot(q,vec3(.34,.06,.94)));
	float silk=n3(fibre_axis*vec3(4.7,15.6,7.8)+vec3(fold,-.46*fold,.31));
	float grain=n3(q*37.0);
	float sand=n3(q*vec3(90.,112.,98.)+vec3(1.7,-.8,3.1));
	float splinter=abs(sin((q.x*.80+q.z*.27-q.y*.50)*16.+2.0*fold+.24*fleck+.055*grain));
	float scuff=(1.0-smoothstep(.015,.1,splinter))*smoothstep(.38,.68,fleck)*(.42+.58*grain);
	float warp=.27*(fold-.5)+.105*(fleck-.5);
	vec3 u=source_m/max(stone_axes,vec3(.0001));
	vec3 unit=u/max(length(u),.00001);
	float x=u.x-stone_skew;
	float shear=u.y+.32*x-.12+.065*sin(5.*x+stone_phase);
	float d=shear+.23*(u.z-.81)+warp;
	float dx=unit.x-stone_skew;
	float dy=unit.y+.32*dx-.12+.065*sin(5.*dx+stone_phase);
	float ledge=1.-pow(abs((dx+.10)/.73),2.25)-pow(abs(dy/.28),1.5)+.25*sin(14.*dx+stone_phase)*cos(9.*dy-.37*stone_phase)-.85*exp(-sq((dx-.12)/.12)-sq((dy+.11)/.105));
	float win=min(ledge,(unit.z-.53)*3.5);
	float chip_edge=win+.09*(fleck-.5)+.025*(sand-.5);
	float natural_chip=smoothstep(.08,.34,chip_edge);
	float lip=(1.-smoothstep(0.,.23,abs(chip_edge)))*smoothstep(.27,.73,silk);
	float ribbon=n3(fibre_axis*vec3(7.2,18.6,9.1)+vec3(.77,fold,-.28));
	float fork=n.y*.57+n.z*.69-n.x*.11+.29*(fold-.5)+.12*sin(n.x*2.1+seed_phase.y)-.16;
	float lode=1.0-smoothstep(.024,.29,abs(d));
	float root=clamp(max(lode*(.69+.31*fleck),(1.0-smoothstep(.028,.12,abs(fork)))*smoothstep(.32,.69,fold)*.70),0.0,1.0);
	float thread=abs(d+.16+.075*sin(5.*u.x+seed_phase.z)+.064*(silk-.5));
	root=max(root,(1.-smoothstep(.007,.060,thread))*(.39+.31*fleck));
	float twig=abs(.72*u.y-.35*u.z+.53*u.x-.13+.16*sin(4.3*u.z+seed_phase.y)+.10*(silk-.5));
	float twig_mask=smoothstep(.29,.70,silk)*(.29+.49*root);
	root=max(root,(1.-smoothstep(.011,.099,twig))*twig_mask);
	float wisp=smoothstep(.43,.75,.24*fleck+.49*silk+.27*ribbon)*(.67-.29*root);
	float cloud=smoothstep(.55,.77,.55*silk+.45*ribbon)*smoothstep(.38,.78,fold);
	wisp=clamp(wisp+.29*cloud,0.,.79);
	float seam=abs(.68*n.x-.22*n.y+.57*n.z+.24*fold+.048*(silk-.5)-.11);
	float trace=(1.0-smoothstep(.0035,.016,seam))*smoothstep(.39,.75,fleck);
	float clear_zone=clamp(.57+.36*fold+.10*root-.61*wisp-.36*trace,.04,.94);
	float exposure=max(natural_chip,.66*smoothstep(.69,.88,root)*smoothstep(.36,.72,fold));
	float skin=mix(.004+.005*fold+.001*silk,-.014,exposure);
	float dep=surface_mode==0?0.0:(surface_mode==2?.10:(use_mesh_depth?depth_m:min(extent_m.x,min(extent_m.y,extent_m.z))*(.94-length(n))));
	// Evaluate the original solid continuously at each fragment (not a fan
	// of interpolated vertex depths). This removes spokes around real cuts.
	if(surface_mode==1){
		float shape_base=pow(pow(abs(unit.x),4.)+pow(abs(unit.y),4.)+pow(abs(unit.z),4.),-.25);
		float radius=shape_base*(.98+.09*unit.x-.08*unit.z+.028*sin(unit.x*4.8+unit.z*2.2+stone_phase));
		radius=min(radius,(.67+.015*sin(stone_phase))/max(.12,dot(unit,normalize(vec3(-.41,.86,.31)))));
		radius=min(radius,(.80+.04*stone_skew)/max(.12,dot(unit,normalize(vec3(.43,.77,-.49)))));
		radius=min(radius,(.79+.06*stone_skew)/max(.12,dot(unit,normalize(vec3(-.81,-.17,.56)))));
		radius=min(radius,(.79+.02*sin(stone_phase))/max(.12,dot(unit,normalize(vec3(.75,-.46,.50)))));
		radius=min(radius,(.79+.02*cos(stone_phase))/max(.12,dot(unit,normalize(vec3(.17,-.96,-.18)))));
		float spall=smoothstep(-.13,.23,win);
		radius-=spall*(.17+.13*smoothstep(-.23,.24,dx)+.034*sin(unit.x*9.+stone_phase));
		float joint=unit.y+.58*unit.x-.15+.06*sin(unit.z*5.1+stone_phase);
		radius-=.22*exp(-sq(joint/.14))*smoothstep(.02,.73,-unit.x+.4*unit.z);
		vec3 delta=unit-normalize(vec3(-.51,.74,.40));
		radius-=.145*exp(-dot(delta,delta)*22.);
		radius+=.077*exp(-sq((win+.06)/.28))*smoothstep(.45,.74,unit.z);
		radius+=.02*sin(9.*unit.z+2.5*unit.y+stone_phase)*cos(7.*unit.y+4.*unit.x-.4*stone_phase)*(1.-.65*spall);
		dep=length(u)<.01?min(stone_axes.x,min(stone_axes.y,stone_axes.z)):max(0.,(radius-length(u))*length(unit*stone_axes));
	}
	float transition=smoothstep(skin-.0025,skin+.0025,dep);
	float core=smoothstep(skin+.002,skin+.007+.011*(1.0-exposure),dep);
	vec3 weather=mix(soil_shadow.rgb,sun_bleached.rgb,clamp(.14+.51*fold+.25*fleck+.10*grain,0.0,1.0));
	weather=mix(weather,iron_oxide.rgb,.35*smoothstep(.48,.79,fleck)*(1.0-root));
	weather*=.91+.18*sand+.09*(grain-.5);
	weather=mix(weather,vec3(.1095,.0723,.0395),.46*scuff);
	weather=mix(weather,vec3(.5583,.4735,.3278),.26*smoothstep(.65,.86,sand)*(.35+.65*fleck));
	vec3 inner=mix(pale_jade.rgb,green_jade.rgb,.10+.33*fold+.13*fleck);
	inner=mix(inner,deep_root.rgb,root*.92);
	inner=mix(inner,cotton_cream.rgb,wisp*.80);
	float inclusion=smoothstep(.64,.85,grain)*smoothstep(.43,.74,silk);
	inner*=1.0+(grain-.5)*(.030+.065*wisp);
	inner=mix(inner,dark_seam.rgb,clamp(trace*.65+.40*inclusion,0.0,1.0));
	float shallow=(1.0-smoothstep(.001,.019,dep))*(.29+.21*fleck)*(1.-.79*natural_chip);
	float rind_tooth=(1.-smoothstep(.05,.78,abs(chip_edge-.14)))*(.40+.60*grain);
	shallow=max(shallow,rind_tooth*(1.-smoothstep(.0005,.007,dep))*.49);
	inner=mix(inner,weather,shallow);
	vec3 clay=mix(weather,clay_edge.rgb,.09+.45*smoothstep(.003,.022,dep));
	float rim_wear=lip*(1.0-smoothstep(.0007,.009,dep))*.38;
	clay=mix(clay,vec3(.4287,.3005,.1651),rim_wear);
	// Broken crust leaves three-dimensional scales of pale oxidized skin,
	// partially embedded across fresh jade rather than a single clean decal.
	float edge_rock=(1.-smoothstep(.12,.88,abs(chip_edge-.19)))*(1.-smoothstep(.001,.009,dep));
	float chips=smoothstep(.46,.73,.64*fleck+.36*silk)*edge_rock;
	float silk_patch=smoothstep(.47,.76,.48*silk+.32*fleck+.20*grain);
	inner=mix(inner,cotton_cream.rgb,silk_patch*.24*(1.-root*.5));
	inner=mix(inner,mix(clay_edge.rgb,iron_oxide.rgb,.38),chips*.46);
	vec3 color=mix(mix(weather,clay,transition),inner,core);
	color=mix(color,clay_edge.rgb,.34*edge_rock*rind_tooth*(1.-core*.45));
	// A limited run of the physical spall exhibits three distinct exposures:
	// an occluded lower lip, a dry, feldspathic wall and fresh irregular grains.
	// These masks are locked to the same chisel-shaped gouge in the real solid.
	float splinter_face=smoothstep(-.54,-.35,dx)*(1.-smoothstep(.19,.37,dx));
	float shelf=chip_edge+.19*(silk-.5)+.055*(sand-.5);
	float split=(1.-smoothstep(.0,.145,abs(shelf-.11)))*splinter_face;
	float ledge_wall=(1.-smoothstep(.03,.19,abs(shelf-.36)))*splinter_face;
	float fresh=(1.-smoothstep(.15,.67,abs(shelf-.72)))*splinter_face;
	float angular_grit=n3(floor(fibre_axis*vec3(14.,24.,10.))*.37+vec3(.7,1.9,-.21));
	float cut_crystals=smoothstep(.52,.70,angular_grit)*smoothstep(.37,.67,silk)*fresh;
	if(surface_mode==0){
		color*=1.-.43*split*(.56+.44*grain);
		color=mix(color,mix(soil_shadow.rgb,clay_edge.rgb,.64),ledge_wall*(.63+.27*grain));
		color=mix(color,mix(pale_jade.rgb,deep_root.rgb,.26),cut_crystals*.43);
		vec3 g=cross(dFdx(VERTEX),dFdy(VERTEX));
		if(dot(g,g)>1.e-18){g=normalize(g);if(dot(g,NORMAL)<0.)g=-g;NORMAL=normalize(mix(NORMAL,g,.40*edge_rock+.19*core));}
		float ledge_ao=1.-.38*exp(-sq((win-.25)/.27))*smoothstep(.34,.69,unit.z);
		AO=ledge_ao;AO_LIGHT_AFFECT=.50;
	}
	float rough=mix(.81+.10*grain,.43+.16*wisp+.06*ribbon+.12*(1.-smoothstep(.001,.012,dep)),core);
	// Microrelief in physical metres with a screen footprint fade. No tiling
	// UVs: inverse screen Jacobian maps the 3D grain into the shaded normal.
	float pixel_m=max(length(dFdx(source_m)),length(dFdy(source_m)));
	float detail=1.0-smoothstep(.0011,.0036,pixel_m);
	float bump=(grain-.5)*mix(.00058,.000041,core)+(silk-.5)*mix(.00036,.000035,core)+(sand-.5)*mix(.00028,.000016,core)-scuff*.00026*(1.0-core)+lip*.00017*(1.-smoothstep(.0007,.009,dep));
	vec3 t=cross(dFdy(VERTEX),NORMAL), b=cross(NORMAL,dFdx(VERTEX));
	float det=dot(dFdx(VERTEX),t);
	vec3 micro=sign(det)*(dFdx(bump)*t+dFdy(bump)*b)/max(abs(det),1e-12);
	NORMAL=normalize(NORMAL-clamp(micro,vec3(-.25),vec3(.25))*detail);
	if (surface_mode!=0 && finish_stage>0) {
		// A reduction in micron-scale surface damage changes how much of the
		// real subsurface colour is seen. Coordinates are in metres on the
		// selected facet; disconnected rind and the second cut are untouched.
		rough=abrasion_roughness(finish_stage,core,grain);
		float final_gloss=finish_stage==3?1.:(finish_stage==2?finish_progress:0.);
		if(finish_stage==2)rough=mix(rough,abrasion_roughness(3,core,grain),final_gloss);
		float along=dot(source_m,finish_along),across=dot(source_m,finish_cross);
		float tide=n3(vec3(along*51.,across*82.,stone_phase))-.5;
		float angle=across*(finish_stage==1?1040.:2020.)+along*(finish_stage==1?177.:-96.)
			+2.7*tide+.37*sin(along*69.+stone_phase);
		float fade=1.-smoothstep(.80,2.7,fwidth(angle));
		float line=1.-smoothstep(.09,.60,abs(sin(angle*.5)));
		float remnant=smoothstep(.19,.67,n3(vec3(along*68.,across*126.,stone_phase+2.)));
		float churn=1.-smoothstep(.14,.63,abs(sin((across*.84+along*.49)*432.+2.8*tide)));
		float coarse=finish_stage==1?1.:0.;
		float fine=finish_stage==2?1.-final_gloss:0.;
		float scored=fade*remnant*(line*(.23*coarse+.079*fine)+churn*.07*coarse);
		// Rough frosting is light scattered by a damaged, dry surface layer,
		// not pigment in the mineral. Scratches have a dark trough and a
		// light shoulder; fine passes progressively erase the coarse tracks.
		float haze=(.49*coarse+.24*fine)*(.75+.25*fleck)*core;
		vec3 chalk=mix(vec3(.34,.37,.32),vec3(.49,.52,.47),grain);
		color=mix(color,chalk,haze);
		color*=1.-scored;
		float shoulder=(1.-smoothstep(.12,.62,abs(sin(angle*.5+.51))))*fade*remnant;
		color=mix(color,chalk,shoulder*(.19*coarse+.079*fine)*core);
		vec3 v=finish_cross_view-NORMAL*dot(NORMAL,finish_cross_view);
		float amp=.14*coarse+.044*fine;
		NORMAL=normalize(NORMAL-v/max(length(v),.001)*cos(angle)*amp*fade*remnant);
		if(finish_stage==3)rough=.175+.048*(1.-core)+.026*(grain-.5);
	}
	// A light path through a waxy aggregate, not an alpha-faded shell.
	// Thickness is measured into this retained solid along its worked facet.
	float lit=core*clear_zone;
	float polish=finish_stage==3?1.:(finish_stage==2?finish_progress*.55:0.);
	float transmit=lit*polish*exp(-max(piece_m,0.)*(21.+31.*wisp+18.*root));
	if (polish>.001) {
		vec3 dir=normalize(source_m-eye_local);
		// Project three shallow subsurface samples through the same folded lode.
		// Incidence and surviving geometry limit travel; no screen-space image.
		vec3 inward=normalize(cross(finish_along,finish_cross));
		if(dot(inward,dir)<0.)inward=-inward;
		vec3 ray=normalize(inward*.56+dir*.44);
		float travel=min(.014+.011*clear_zone,piece_m/max(.25,dot(ray,inward)));
		vec3 aggregate=vec3(0.);
		for(int i=1;i<=3;i++){
			vec3 h=(source_m+ray*travel*float(i)/3.)/stone_axes;
			vec3 hq=(source_m+ray*travel*float(i)/3.)/extent_m+seed_phase;
			float hf=n3(hq*1.88), hn=n3(hq*7.65+vec3(.36,-.18,.57)*hf);
			float hd=h.y+.32*(h.x-stone_skew)-.12+.065*sin(5.*(h.x-stone_skew)+stone_phase)+.23*(h.z-.81)+.27*(hf-.5)+.105*(hn-.5);
			float hr=(1.-smoothstep(.024,.29,abs(hd)))*(.69+.31*hn);
			aggregate+=mix(mix(pale_jade.rgb,green_jade.rgb,.10+.33*hf+.13*hn),deep_root.rgb,hr*.92)/3.;
		}
		color=mix(color,aggregate,core*polish*(.16+.23*clear_zone)*(1.-.66*trace));
	}
	ALBEDO=color;
	ROUGHNESS=rough;
	SPECULAR=mix(.25,.46,core);
	SSS_STRENGTH=lit*(.08+.25*polish);
	SSS_TRANSMITTANCE_COLOR=vec4(mix(vec3(.25,.53,.35),vec3(.59,.79,.55),clear_zone),transmit);
	SSS_TRANSMITTANCE_DEPTH=.006+.024*clear_zone;
	SSS_TRANSMITTANCE_BOOST=0.;
	BACKLIGHT=vec3(.10,.23,.15)*lit*.24+vec3(.18,.39,.24)*transmit;
#ifdef JADE_THIN_FINISHED
	// Only the worked facet uses this pass. Beer attenuation limits residual
	// visibility to clear, thin jade slivers; the rough shell is always opaque.
	float optical_mm=max(.4,piece_m*1000.)/max(.32,dot(NORMAL,VIEW));
	float thin=exp(-optical_mm*(.125+.15*wisp+.11*root));
	ALPHA=1.-.39*thin*clear_zone*core*polish;
#endif
}
