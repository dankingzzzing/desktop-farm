shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
void fragment(){
 float radius=length((UV-vec2(.5))*2.);
 float contact=pow(1.-smoothstep(.12,1.,radius),1.7);
 ALBEDO=vec3(.07,.085,.055);
 ALPHA=contact*.14;
}
