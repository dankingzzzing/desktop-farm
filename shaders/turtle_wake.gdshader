shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Filigree surface wake painted behind, never attached to the camera or UI.
instance uniform float strength=0.0;
instance uniform float stroke=0.0;
void fragment(){
 vec2 p=UV-vec2(.5,.09);
 float x=abs(p.x);
 float z=p.y;
 float edge=sin(PI*clamp(z/.84,0.0,1.0))*smoothstep(.0,.09,z);
 float line=exp(-pow((x-(.058+.242*z-.023*cos(z*11.0-stroke*6.283)))/.018,2.0));
 float inner=exp(-pow((x-(.036+.132*z+.010*sin(z*19.0)))/.013,2.0));
 ALBEDO=vec3(.71,.90,.79);
 ALPHA=(line*.14+inner*.048)*edge*strength;
}
