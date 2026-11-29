shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec4 fabric_color:source_color=vec4(.8,.75,.65,1.);
void fragment(){
 vec2 stitch=UV*130.;
 float fibre=.5+.5*sin(stitch.x*6.28+sin(stitch.y*3.14));
 float pile=.5+.5*sin(stitch.y*6.28+cos(stitch.x*2.1));
 ALBEDO=fabric_color.rgb*(.96+.035*fibre+.025*pile);
 ROUGHNESS=.99;SPECULAR=.08;
 RIM=.16;RIM_TINT=.7;
}
