shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform float night_amount = 0.0;
void fragment(){
 ALBEDO = mix(vec3(.035,.095,.085),vec3(.72,.39,.10),night_amount);
 EMISSION = vec3(1.0,.57,.18)*night_amount*1.2;
 ROUGHNESS = .4;
}
