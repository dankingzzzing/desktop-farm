shader_type spatial;
render_mode cull_back;
uniform float cooling=0.;
varying vec3 coord;
void vertex(){ coord=normalize(VERTEX); }
float hash3(vec3 p){
 return fract(sin(dot(p,vec3(37.41,91.7,183.2)))*43758.5453);
}
float noise3(vec3 p){
 vec3 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(mix(hash3(i),hash3(i+vec3(1.,0.,0.)),f.x),mix(hash3(i+vec3(0.,1.,0.)),hash3(i+vec3(1.,1.,0.)),f.x),f.y),
            mix(mix(hash3(i+vec3(0.,0.,1.)),hash3(i+vec3(1.,0.,1.)),f.x),mix(hash3(i+vec3(0.,1.,1.)),hash3(i+vec3(1.,1.,1.)),f.x),f.y),f.z);
}
void fragment(){
 vec3 d=normalize(coord);
 float tide=TIME*.16;
 float f=noise3(d*4.+vec3(0.,0.,tide));
 float g=noise3(d*7.+vec3(f*1.67,f*1.23,tide*.63));
 float h=noise3(d*20.+vec3(g*.66,0.,0.));
 float storm=sin(d.y*16.+5.4*f+3.3*g+2.8*d.x);
 float arcs=pow(max(0.,1.-abs(storm)),6.);
 float plasma=smoothstep(.32,.80,f*.33+g*.50+h*.17);
 vec3 amber=mix(vec3(.36,.043,.004),vec3(.95,.302,.028),plasma);
 amber=mix(amber,vec3(1.,.57,.086),arcs*.60);
 float glow=.24+.17*plasma+.12*arcs;
 ALBEDO=mix(amber,vec3(.18,.043,.014),cooling*.64);
 EMISSION=amber*glow*(1.-cooling*.86);
 ROUGHNESS=.64;
}

