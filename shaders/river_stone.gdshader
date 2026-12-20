shader_type spatial;
render_mode diffuse_lambert_wrap,specular_disabled;
uniform float waterline=-.17;
varying vec3 stone_point;
varying float up;

void vertex(){
 stone_point=VERTEX;
 up=NORMAL.y+dot(NORMAL.xz,vec2(-.42,-.33));
}

void fragment(){
 // The river turtles' basking stones are built in landscape coordinates.
 // Warm caps, blue-grey flanks and one broken quartz seam follow the rock.
 vec2 p=stone_point.xz;
 float grain=sin(p.x*8.+p.y*3.)*.061+sin(p.y*15.-p.x*7.)*.016;
 float cap=smoothstep(.85,.98,up+grain+.075*sin(p.y*4.+p.x*2.6));
 vec3 slate=mix(vec3(.225,.267,.254),vec3(.346,.357,.314),cap);
 float slope=dot(p,vec2(.72,.94))+.048*sin(p.x*9.+p.y*4.)+.014*sin(p.y*28.);
 float bed=abs(fract(slope*.97)-.5);
 float px=max(length(dFdx(p)),length(dFdy(p)));
 float detail=1.-smoothstep(.009,.042,px);
 float vein=(1.-smoothstep(.004,.021,bed))*smoothstep(-.03,.05,grain)*detail;
 float nib=(1.-smoothstep(.004,.015,abs(bed-.04)))*smoothstep(.023,.055,grain)*detail;
 float wet=1.-smoothstep(waterline-.025,waterline+.068,stone_point.y);
 vec3 dry=slate*(1.+grain*.55-nib*.18)+vec3(.085,.079,.058)*vein;
 ALBEDO=mix(dry,dry*vec3(.71,.88,.81),wet);
 ROUGHNESS=mix(.73,.98,1.-wet);
}
