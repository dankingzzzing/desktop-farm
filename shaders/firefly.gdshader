shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
uniform float forest_time=0.0;
uniform float night_amount=0.0;
varying float phase;
void vertex(){
 phase=INSTANCE_CUSTOM.r*39.7;
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 float radius=length((UV-.5)*2.);
 float pulse=pow(.5+.5*sin(forest_time*(1.1+fract(phase)*1.4)+phase),3.);
 float halo=exp(-radius*radius*4.5);
 float core=exp(-radius*radius*70.);
 ALBEDO=vec3(.63,.85,.30)*halo+vec3(.48,.42,.18)*core;
 ALPHA=(halo*.36+core*.8)*pulse*night_amount*(1.-smoothstep(.75,1.,radius));
}
