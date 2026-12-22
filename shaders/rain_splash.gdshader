shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
global uniform bool farm_weather_compact;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
void fragment(){
 // In transparent F8 mode, don't draw precipitation in the desktop cutout.
 if(farm_weather_compact&&textureLod(scene_depth,SCREEN_UV,0.).r<.00001)discard;
 float r=length(UV-.5)*2.;
 ALBEDO=vec3(.68,.82,.88);
 ALPHA=(1.-smoothstep(.18,.95,r))*.44*COLOR.a;
}
