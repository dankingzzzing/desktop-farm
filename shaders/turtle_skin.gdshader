shader_type spatial;
render_mode diffuse_burley, cull_disabled;
instance uniform vec3 hip=vec3(0.,.12,0.);
instance uniform vec3 knee=vec3(.18,.10,0.);
instance uniform vec3 paw=vec3(.34,.025,.03);
instance uniform float paddle=0.;
varying float along;
void vertex() {
 float t=clamp(VERTEX.y/.38+.5,0.,1.);
 along=t;
 vec3 point=mix(mix(hip,knee,t),mix(knee,paw,t),t);
 vec3 forward=normalize(mix(knee-hip,paw-knee,t)+vec3(.0001,0.,.0001));
 vec3 axis=abs(forward.z)>.93 ? vec3(0.,1.,0.) : vec3(0.,0.,1.);
 vec3 side=normalize(cross(forward,axis));
 vec3 up=normalize(cross(side,forward));
 float flare=smoothstep(.54,.81,t);
 float tip=1.-smoothstep(.87,1.,t)*.92;
 float profile=mix(.070,.047,smoothstep(.16,.66,t))*tip;
 float broad=profile*(1.+flare*(.68+.29*paddle));
 float thickness=profile*(1.-flare*(.49+.30*paddle));
 VERTEX=point+side*(VERTEX.x/.12)*thickness+up*(VERTEX.z/.12)*broad;
 NORMAL=normalize(side*NORMAL.x+up*NORMAL.z+forward*NORMAL.y);
}
void fragment() {
 vec3 moss=mix(vec3(.185,.255,.128),vec3(.253,.310,.171),smoothstep(.42,.94,along));
 float shading=sin(UV.x*6.283)*.07+sin(along*37.+UV.x*12.56)*.025;
 ALBEDO=moss*(1.+shading);
 ROUGHNESS=.86;
}
