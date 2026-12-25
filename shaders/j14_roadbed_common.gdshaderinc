// Shared opaque and feathered roadbed surface; only the narrow outer strips
// need the alpha-blended pipeline. Keep actual rain strength tied to the farm.
global uniform vec2 farm_surface_weather;
varying vec2 world;
float hash2(vec2 p){
 return fract(sin(dot(p,vec2(43.7,95.9)))*15878.3);
}
float grain(vec2 p){
 vec2 a=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash2(a),hash2(a+vec2(1,0)),f.x),
            mix(hash2(a+vec2(0,1)),hash2(a+vec2(1,1)),f.x),f.y);
}
float roadbed_grit(vec2 p){
 return grain(p*26.);
}
vec3 roadbed_channels(vec2 p){
 float grit=roadbed_grit(p);
 float tone=.94+.16*(grit-.5)+.07*(grain(p*6.)-.5);
 float wet=clamp(farm_surface_weather.x,0.,1.);
 float basin=grain(p*.88)*.64+grain(p*2.62)*.36;
 float pool=smoothstep(.76-wet*.27,.81-wet*.27,basin)*smoothstep(.34,.91,wet);
 return vec3(tone*(1.-wet*.11-pool*.065),mix(.94,.75-.16*pool,wet),mix(.04,.19+pool*.12,wet));
}
