shader_type spatial;
render_mode diffuse_lambert_wrap;
global uniform vec2 farm_surface_weather;
uniform float tile_size = 0.75;
uniform int paving_kind = 0;
varying vec2 world;
varying vec2 wood_uv;
varying float variation;

float hash2(vec2 p){
 return fract(sin(dot(p,vec2(43.7,95.9)))*15878.3);
}
float grain(vec2 p){
 vec2 a=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash2(a),hash2(a+vec2(1,0)),f.x),
            mix(hash2(a+vec2(0,1)),hash2(a+vec2(1,1)),f.x),f.y);
}
void vertex(){
 // Corner heights are relative to the tile's centre, in local vertex order.
 vec2 uv=VERTEX.xz/tile_size+0.5;
 vec4 h=INSTANCE_CUSTOM;
 VERTEX.y+=mix(mix(h.x,h.y,uv.x),mix(h.z,h.w,uv.x),uv.y);
 vec2 slope=vec2(mix(h.y-h.x,h.w-h.z,uv.y),mix(h.z-h.x,h.w-h.y,uv.x))/tile_size;
 NORMAL=normalize(NORMAL-vec3(slope.x,0.,slope.y)*NORMAL.y);
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 variation=hash2(MODEL_MATRIX[3].xz);
 wood_uv=VERTEX.xz+variation;
 // Vertex colours in the source meshes are stored as sRGB swatches.
 COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
 float mottling=grain(world*21.0);
 float tone=.91+.09*variation+.08*(mottling-.5);
 if(paving_kind==1){
  float fibres=grain(wood_uv*vec2(4.,73.)+mottling*.24);
  tone*=.90+fibres*.16;
 }else{
  tone*=.91+.09*grain(world*5.)+.05*hash2(floor(world*127.));
 }
 ALBEDO=COLOR.rgb*tone;
 // Only a saturated, irregular depression holds a film. Timber darkens but
 // sheds water along the grain; stone retains small, non-uniform pools.
 float wet=farm_surface_weather.x;
 float basin=grain(world*.88)*.64+grain(world*2.62)*.36;
 float pool=smoothstep(.76-wet*.27,.81-wet*.27,basin)*smoothstep(.34,.91,wet);
 pool*=paving_kind==1?.15:1.;
 ALBEDO*=1.-wet*(paving_kind==1?.23:.13)-pool*.10;
 ROUGHNESS=mix(.91,.64-.43*pool,wet);
 SPECULAR=mix(.04,.30+pool*.26,wet);
}
