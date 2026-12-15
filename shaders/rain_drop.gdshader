shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
uniform vec3 streak_direction = vec3(-.25,-1.,0.);
uniform vec4 tint : source_color = vec4(.76,.85,.91,.4);
varying float near_fade;
void vertex(){
 vec3 down = normalize(streak_direction);
 vec3 right = normalize(cross(down,INV_VIEW_MATRIX[2].xyz));
 vec3 centre = (MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 // Keep world rain, but soften drops that would fill the eye-level view.
 near_fade = smoothstep(.65, 2.15, length(centre-INV_VIEW_MATRIX[3].xyz));
 vec3 p = centre+right*VERTEX.x+down*VERTEX.y;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 float edge = 1.-abs(UV.x-.5)*2.;
 ALBEDO=tint.rgb;
 ALPHA=tint.a*near_fade*edge*smoothstep(0.,.15,UV.y)*(1.-smoothstep(.75,1.,UV.y));
}
