shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
void fragment(){
 float r=length(UV-.5)*2.;
 ALBEDO=vec3(.68,.82,.88);
 ALPHA=(1.-smoothstep(.18,.95,r))*.44*COLOR.a;
}
