shader_type spatial;
render_mode diffuse_lambert_wrap;
global uniform vec2 farm_surface_weather;
varying vec2 xz;
void vertex(){xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 float w=smoothstep(.12,.84,farm_surface_weather.x);
 float rain=farm_surface_weather.y;
 float fine=sin(xz.x*53.+xz.y*24.)*sin(xz.x*21.-xz.y*47.);
 vec3 dry=vec3(.247,.225,.17)*(1.+fine*.045);
 vec3 pool=mix(vec3(.147,.174,.153),vec3(.225,.253,.218),.5+.5*sin(xz.x*2.1+xz.y));
 ALBEDO=mix(dry,pool,w);
 ROUGHNESS=mix(.93,.23,w);SPECULAR=mix(.21,.75,w);
 NORMAL=normalize(NORMAL+vec3(.013*sin(xz.x*14.+TIME*2.7),.011*cos(xz.y*20.-TIME*1.8),0.)*w*rain);
}
