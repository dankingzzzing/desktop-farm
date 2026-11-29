shader_type spatial;
render_mode diffuse_lambert_wrap;
varying vec3 stone_point;
void vertex(){stone_point=VERTEX;}
void fragment(){
 float grain=sin(stone_point.x*43.+sin(stone_point.z*51.))*sin(stone_point.z*37.+stone_point.x*17.);
 float cloud=sin(stone_point.x*4.3+sin(stone_point.z*3.1));
 vec3 slate=vec3(.32,.36,.33)*(1.+cloud*.045+grain*.018);
 ALBEDO=slate;ROUGHNESS=.97;SPECULAR=.12;
}
