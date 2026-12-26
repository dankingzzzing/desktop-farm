shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 back : source_color;
uniform vec3 belly : source_color;
uniform vec3 fin : source_color;
uniform vec3 mark : source_color;
uniform int pattern;
uniform bool is_fin;
uniform bool is_light;
uniform bool is_dark;

// Soft, anti-aliased strokes in normalized body lengths.
float stroke(float d, float radius, float aa) {
 return 1.0-smoothstep(radius-aa, radius+aa, abs(d));
}
float oval(vec2 p, vec2 center, vec2 radii, float aa) {
 float d=length((p-center)/radii);
 return 1.0-smoothstep(1.0-aa/radii.y,1.0+aa/radii.y,d);
}

void fragment() {
 vec2 p=UV2;
 float u=p.x;
 float v=p.y;
 float aa=clamp(max(fwidth(u), fwidth(v))*.72,.002,.035);
 float detail=1.0-smoothstep(.007,.022,aa);
 float side=v-.017*sin((u-.08)*4.5);
 float flank=smoothstep(.16,.27,u)*(1.0-smoothstep(.66,.8,u));
 float y=side+.025;
 vec3 color=mix(belly,back,smoothstep(-.17,.094,side));
 // Fan ribs radiate from the caudal peduncle. Small fins follow the leading edge.
 if (is_fin || ((pattern==8 || pattern==12) && u>.79)) {
  bool tail=u>.752;
  float sweep=tail ? atan(v,max(.001,u-.72))*15.0 : (u-v*sign(v)*.44)*108.0;
  float ribs=.5+.5*cos(sweep);
  float rim=tail ? length(vec2(u-.724,v*.97))/.283 : abs(v)*3.7;
  float trim=smoothstep(.71,.98,rim);
  color=mix(back,fin,.48+.49*smoothstep(.05,.65,rim));
  color=mix(color,(pattern==7 || pattern==14 || pattern>=15) ? mark : belly,.56*trim);
  color*=.92+.08*detail+.18*(ribs-.5)*detail;
  color+=.15*pow(ribs,10.0)*detail*belly;
 } else {
  if (is_light) { color=mix(color,belly,.36); }
  if (is_dark) { color=mix(color,back,.82)*.63; }
  // Each family has a large identifying shape before fine scale detail is added.
  float motif=0.0;
  float bars=cos((u+.22*v)*46.0);
  if (pattern==0 || pattern==9) {
   color=mix(color,back*.46,stroke(y+.028,.021,aa)*flank);
   motif=stroke(y,.013,aa)*flank;
   if (pattern==9) {
    motif=max(motif,oval(p,vec2(.672,.001),vec2(.030,.034),aa));
   }
  } else if (pattern==1) {
   motif=.65*stroke(side+.083,.045,.026)*flank;
  } else if (pattern==2) {
   motif=.74*stroke(y-.021,.017,aa)*flank;
   color=mix(color,back*.53,.76*stroke(y+.012,.013,aa)*flank);
  } else if (pattern==3) {
   float disc=oval(p,vec2(.452,.045),vec2(.084,.105),aa);
   motif=disc*(1.0-oval(p,vec2(.482,.079),vec2(.071,.096),aa));
   motif=max(motif,oval(p,vec2(.589,.061),vec2(.015,.018),aa)*detail);
  } else if (pattern==4 || pattern==8) {
   motif=.74*smoothstep(-.2,.42,bars)*smoothstep(-.13,.086,y)*flank;
  } else if (pattern==5) {
   motif=is_light ? .79 : .03;
  } else if (pattern==6 || pattern==11) {
   vec2 grid=p*vec2(14.0,18.0);
   grid.x+=floor(grid.y)*.5;
   vec2 offset=fract(grid)-.5;
   if (pattern==6) {
    color=mix(color,mark,.68*stroke(y,.03,.025)*flank);
    float speckle=stroke(length(offset),.172,.052);
    color=mix(color,back*.32,speckle*smoothstep(.024,.063,y)*flank*detail);
   } else {
    motif=.82*stroke(length(offset*vec2(.65,1.25)),.205,.06)*flank*detail;
   }
  } else if (pattern==7) {
   motif=is_dark ? .84 : .0;
   motif=max(motif,stroke(y-.022,.009,aa)*flank);
  } else if (pattern==10) {
   motif=stroke(y-.063,.034,.019)*flank;
   color=mix(color,back*.44,.68*stroke(y+.005,.017,aa)*flank);
  } else if (pattern==12) {
   motif=.38*smoothstep(.62,.96,bars)*flank;
  } else if (pattern==13) {
   motif=.82*stroke(y-.016*sin(48.0*u),.032,aa)*flank;
  } else if (pattern==14) {
   motif=.67*stroke(y-.058,.023,.021)*flank;
  } else if (pattern==15) {
   motif=.78*stroke(y+.05,.013,aa)*flank;
   color=mix(color,fin,.78*smoothstep(.01,.19,-side));
  } else if (pattern==16) {
   motif=stroke(y-.038,.013,aa)*flank;
   color=mix(color,back*.44,stroke(y+.008,.015,aa)*flank);
   motif=max(motif,.85*smoothstep(.60,.82,cos(55.0*(u-.36*v)))*flank*smoothstep(.03,.09,y));
  } else if (pattern==17) {
   motif=oval(p,vec2(.34,.06),vec2(.09,.14),aa);
   motif=max(motif,oval(p,vec2(.54,-.09),vec2(.09,.105),aa));
   motif=max(motif,oval(p,vec2(.65,.045),vec2(.062,.061),aa));
  } else if (pattern==18) {
   float wave=y-.044*sin(18.0*u);
   motif=max(stroke(wave,.018,aa),.74*stroke(wave-.07,.009,aa))*flank;
  }
  color=mix(color,mark,motif);
  // Staggered scale glints fade before a fish becomes a few pixels wide.
  vec2 cells=p*vec2(25.0,31.0);
  cells.x+=floor(cells.y)*.5;
  vec2 q=fract(cells)-.5;
  float arc=stroke(length(q+vec2(.29,0.0))-.54,.056,.055);
  color+=belly*.058*arc*flank*detail;
 }
 ALBEDO=color;
 ROUGHNESS=is_fin ? .53 : .44;
 SPECULAR=is_fin ? .28 : .4;
 RIM=.085;
 RIM_TINT=.75;
}
