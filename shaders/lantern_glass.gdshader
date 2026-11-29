shader_type spatial;
render_mode diffuse_burley;
uniform float night_amount=0.0;
uniform vec4 base_color : source_color=vec4(.91,.73,.43,1.0);
void fragment(){
 ALBEDO=base_color.rgb*mix(.66,1.0,night_amount);
 ROUGHNESS=.55;SPECULAR=.18;
 EMISSION=vec3(1.0,.59,.21)*night_amount*1.75;
}
