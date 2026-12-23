shader_type spatial;
render_mode cull_back;
float line_at(float t,float offset,float amplitude,float phase,float a){
 float k=offset+amplitude*t+.05*sin(t*26.+phase)+.019*sin(t*58.+phase);
 float d=abs(atan(sin(a-k),cos(a-k)));
 return 1.-smoothstep(.013,.043,d);
}
void fragment(){
 float t=UV.y;
 float a=UV.x*6.283185;
 float south=smoothstep(.54,.76,t);
 vec3 core=mix(vec3(.68,.112,.006),vec3(.35,.038,.002),south);
 float pigment=.86+.08*sin(a*12.+t*32.)+.08*sin(t*43.-a*5.);
 float ring=1.-smoothstep(.09,.46,abs(sin(t*36.+.33*sin(a*4.))));
 core*=pigment-ring*.10;
 float latitude=1.-t;
 float veins=0.;
 for(int i=0;i<6;i++){
  float f=float(i),sector=f*1.047+.23;
  float main=line_at(latitude,sector,(mod(f,2.)*2.-1.)*1.04,f,a);
  main*=1.-smoothstep(.25,.42+.031*mod(f,3.),latitude);
  float v=max(0.,latitude-.16);
  float fork=line_at(latitude,sector,(mod(f,2.)*2.-1.)*1.04+1.47*v,f,a);
  fork*=smoothstep(.115,.187,latitude)*(1.-smoothstep(.26,.33+.03*mod(f,2.),latitude));
  float fork2=line_at(latitude,sector,(mod(f,2.)*2.-1.)*1.04-1.47*max(0.,latitude-.27),f,a);
  fork2*=smoothstep(.24,.29,latitude)*(1.-smoothstep(.34,.405,latitude));
  veins=max(veins,max(main,max(fork*.76,fork2*.67)));
 }
 float heart=smoothstep(.94,.998,t);
 float pulse=.76+.24*sin(TIME*1.95);
 ALBEDO=mix(core,vec3(1.,.51,.04),clamp(veins*.79+heart*.44,0.,1.));
 EMISSION=vec3(1.,.40,.027)*(veins*.75+heart*.23)*pulse;
 ROUGHNESS=.73;
}

