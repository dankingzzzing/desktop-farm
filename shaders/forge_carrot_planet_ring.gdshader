shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float density=.72;
uniform float phase=0.;
uniform bool sparkle=false;
void fragment(){
 float a=UV.x*6.283185;
 float wave=.62+.38*sin(a*7.-TIME*1.95+phase);
 float rim=.48+.52*pow(sin(3.14159*UV.y),.61);
 float pulse=.69+.31*sin(a*17.+TIME*2.50+phase);
 if(sparkle){
  ALBEDO=vec3(.91,.44,.092)*(1.+pulse*.12);
  ALPHA=.64+pulse*.36;
 } else {
  ALBEDO=mix(vec3(.42,.092,.006),vec3(.78,.27,.025),rim*.64+wave*.24);
  float edge=smoothstep(0.,.17,UV.y)*(1.-smoothstep(.83,1.,UV.y));
  ALPHA=density*edge*(.64+.26*wave+.10*pulse);
 }
}

