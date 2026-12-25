shader_type spatial;
render_mode diffuse_lambert_wrap;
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
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
 float grit=grain(world*26.);
 float tone=.94+.16*(grit-.5)+.07*(grain(world*6.)-.5);
 float wet=farm_surface_weather.x;
 float basin=grain(world*.88)*.64+grain(world*2.62)*.36;
 float pool=smoothstep(.76-wet*.27,.81-wet*.27,basin)*smoothstep(.34,.91,wet);
 ALBEDO=COLOR.rgb*tone*(1.-wet*.13-pool*.10);
 ROUGHNESS=mix(.94,.70-.30*pool,wet);
 SPECULAR=mix(.04,.25+pool*.22,wet);
 // Only the outer 0.105 m of the occupied parcel fades away. All internal
 // shared edges stay solid; the pavers remain opaque in their own batches.
 float edge=clamp(COLOR.a,0.,1.);
 ALPHA=clamp(edge+(grit-.5)*.5*4.*edge*(1.-edge),0.,1.);
}
