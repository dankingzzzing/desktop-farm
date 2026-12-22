shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/lapidary_finish_v1.gdshaderinc"

// The premium jade is opaque, waxy and mottled, not transparent glass.
// Local scattering and back-light react to actual light. No blended shells,
// emission, screen reads, UV art, random glitter or per-frame texture upload.
uniform vec3 window_axis = vec3(0.,.38,.925);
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
	vec3 bed=normalize(vec3(.38,-.64,.44));
	float d=dot(n-window_axis*.72,bed)+warp+.12*sin(n.x*3.2+seed_phase.x)-.08;
	vec3 unit=n/max(.0001,length(n));
	float shear=dot(unit-window_axis,vec3(.87,-.35,.24));
	float chip_edge=min(dot(unit,window_axis)-.896+.042*(fleck-.5),.092-shear+.075*(silk-.5));
	chip_edge+=.012*(grain-.5)+.009*(sand-.5);
	float natural_chip=smoothstep(-.009,.017,chip_edge);
	float lip=(1.-smoothstep(.001,.026,abs(chip_edge)))*smoothstep(.28,.74,silk);
	float ribbon=n3(fibre_axis*vec3(7.2,18.6,9.1)+vec3(.77,fold,-.28));
	float fork=n.y*.57+n.z*.69-n.x*.11+.29*(fold-.5)+.12*sin(n.x*2.1+seed_phase.y)-.16;
	float lode=1.0-smoothstep(.024,.29,abs(d));
	float root=clamp(max(lode*(.61+.39*fleck),(1.0-smoothstep(.028,.12,abs(fork)))*smoothstep(.32,.69,fold)*.70),0.0,1.0);
	float wisp=smoothstep(.43,.75,.24*fleck+.49*silk+.27*ribbon)*(.67-.29*root);
	float seam=abs(.68*n.x-.22*n.y+.57*n.z+.24*fold+.048*(silk-.5)-.11);
	float trace=(1.0-smoothstep(.0035,.016,seam))*smoothstep(.39,.75,fleck);
	float clear_zone=clamp(.57+.36*fold+.10*root-.61*wisp-.36*trace,.04,.94);
	float exposure=max(natural_chip,smoothstep(.63,.89,root+.15*(grain-.5)+.07*(sand-.5))*smoothstep(.43,.72,.65*fold+.35*fleck));
	float skin=mix(.0055+.007*fold+.0018*silk,-.008,exposure);
	float dep=surface_mode==0?0.0:(surface_mode==2?.10:(use_mesh_depth?depth_m:min(extent_m.x,min(extent_m.y,extent_m.z))*(.94-length(n))));
	float transition=smoothstep(skin-.0025,skin+.0025,dep);
	float core=smoothstep(skin+.002,skin+.007+.011*(1.0-exposure),dep);
	vec3 weather=mix(soil_shadow.rgb,sun_bleached.rgb,clamp(.14+.51*fold+.25*fleck+.10*grain,0.0,1.0));
	weather=mix(weather,iron_oxide.rgb,.35*smoothstep(.48,.79,fleck)*(1.0-root));
	weather*=.85+.31*sand+.16*(grain-.5);
	weather=mix(weather,vec3(.1095,.0723,.0395),.46*scuff);
	weather=mix(weather,vec3(.5583,.4735,.3278),.26*smoothstep(.65,.86,sand)*(.35+.65*fleck));
	vec3 inner=mix(pale_jade.rgb,green_jade.rgb,.21+.44*fold+.15*fleck);
	inner=mix(inner,deep_root.rgb,root*.92);
	inner=mix(inner,cotton_cream.rgb,wisp*.80);
	float inclusion=smoothstep(.64,.85,grain)*smoothstep(.43,.74,silk);
	inner*=1.0+(grain-.5)*(.030+.065*wisp);
	inner=mix(inner,dark_seam.rgb,clamp(trace*.65+.40*inclusion,0.0,1.0));
	float shallow=(1.0-smoothstep(.001,.019,dep))*(.29+.21*fleck)*(1.-.79*natural_chip);
	inner=mix(inner,weather,shallow);
	vec3 clay=mix(weather,clay_edge.rgb,.09+.45*smoothstep(.003,.022,dep));
	float rim_wear=lip*(1.0-smoothstep(.0007,.009,dep))*.38;
	clay=mix(clay,vec3(.4287,.3005,.1651),rim_wear);
	vec3 color=mix(mix(weather,clay,transition),inner,core);
	float rough=mix(.81+.11*grain,.40+.17*wisp+.06*ribbon,core);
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
		rough=abrasion_roughness(finish_stage,core,grain);
        if (finish_stage == 2) rough=mix(rough,abrasion_roughness(3,core,grain),finish_progress);
		if (finish_stage<=2) {
			float freq=finish_stage==1?1100.0:2150.0;
			float angle=dot(source_m,finish_cross)*freq+.31*sin(dot(source_m,finish_along)*44.0)+.22*grain;
			vec3 v=finish_cross_view-NORMAL*dot(NORMAL,finish_cross_view);
			float amp=finish_stage==1?.082:.027*(1.0-finish_progress);
			NORMAL=normalize(NORMAL-v/max(length(v),.001)*cos(angle)*amp*(1.0-smoothstep(.8,2.5,fwidth(angle))));
		}
	}
	float lit=core*clear_zone;
	ALBEDO=color;
	ROUGHNESS=rough;
	SPECULAR=mix(.23,.38,core);
	SSS_STRENGTH=.105*lit;
	BACKLIGHT=vec3(.10,.21,.13)*lit*(study_lamp?1.0:.40);
}
