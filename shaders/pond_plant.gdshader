shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec4 base_color : source_color = vec4(.3,.5,.3,1.0);
uniform float breeze_time = 0.0;
uniform float wind_strength = 1.0;
varying vec3 local_point;
void vertex(){
 vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 local_point=VERTEX;
 float above=smoothstep(-.025,.025,VERTEX.y);
 float height=clamp(VERTEX.y+.03,0.0,.60);
 float gust=sin(breeze_time*1.45+dot(world.xz,vec2(1.6,.8)))+.35*sin(breeze_time*2.1+world.z*2.0);
 VERTEX.x+=gust*.027*wind_strength*above*(.36+height*1.3);
 VERTEX.z+=sin(breeze_time*1.21+world.x*1.7)*.017*wind_strength*above*(.30+height);
 VERTEX.y+=sin(breeze_time*1.5+world.z*2.1)*.0055*wind_strength*above*(1.0-smoothstep(.055,.16,VERTEX.y));
}
void fragment(){
 float grain=.97+.025*sin(local_point.x*42.0+local_point.z*23.0)*sin(local_point.z*31.0);
 ALBEDO=base_color.rgb*grain;
 ROUGHNESS=.88;
 SPECULAR=.16;
}
