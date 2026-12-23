shader_type spatial;
render_mode cull_disabled;
uniform float cooling=0.;
uniform float muted=0.;
void fragment(){
 float w=sin(TIME*2.70+UV.y*8.1)*.06+sin(TIME*7.2+UV.x*9.0)*.028;
 float stripes=.5+.5*sin((UV.y*12.+w)*3.5+sin(UV.x*18.+TIME*2.6)*.60);
 vec3 copper=vec3(.45,.055,.005),honey=vec3(.92,.350,.036);
 vec3 warm=mix(copper,honey,.66+.20*stripes+w);
 ALBEDO=mix(warm,vec3(.32,.11,.029),cooling*.72);
 EMISSION=warm*(.45+w)*(1.-cooling*.82)*(1.-muted*.75);
 ROUGHNESS=.68;
}

