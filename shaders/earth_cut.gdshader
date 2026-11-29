shader_type spatial;
render_mode diffuse_lambert_wrap,specular_disabled;
uniform float daylight=1.0;
varying vec3 world;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise21(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float depth=UV.y;
 float sediment=noise21(vec2(UV.x*1.7,depth*11.));
 float fine=noise21(world.xz*17.+vec2(depth*13.,0.));
 vec3 loam=vec3(.30,.211,.129);
 vec3 rock=vec3(.287,.272,.218);
 vec3 earth=mix(loam,rock,smoothstep(.30,.78,depth+sediment*.10));
 earth*=.94+sediment*.08+fine*.035;
 float seam=exp(-pow((depth-.26-sin(UV.x*2.4)*.018)/.014,2.));
 ALBEDO=earth*(1.-seam*.10);
 // Broad wrapped light and a small sky fill keep the exposed cut readable;
 // the soil remains brown, including on the side facing away from the sun.
 EMISSION=earth*(.07+.28*daylight);
 ROUGHNESS=1.;
}
