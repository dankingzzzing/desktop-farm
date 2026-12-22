shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
uniform vec3 streak_direction = vec3(-.25,-1.,0.);
uniform vec4 tint : source_color = vec4(.76,.85,.91,.4);
uniform vec4 eye_range=vec4(.65,2.15,120.,150.);
varying float near_fade;
void vertex(){
 vec3 down = normalize(streak_direction);
 vec3 across=cross(down,INV_VIEW_MATRIX[2].xyz);
 vec3 right=length(across)>.001?normalize(across):INV_VIEW_MATRIX[0].xyz;
 vec3 centre = (MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 // Keep world rain, but soften drops that would fill the eye-level view.
 float d=length(centre-INV_VIEW_MATRIX[3].xyz);
 near_fade=smoothstep(eye_range.x,eye_range.y,d)*(1.-smoothstep(eye_range.z,eye_range.w,d));
 vec3 p = centre+right*VERTEX.x+down*VERTEX.y;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
global uniform bool farm_weather_compact;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
void fragment(){
 // In transparent F8 mode, don't draw precipitation in the desktop cutout.
 if(farm_weather_compact&&textureLod(scene_depth,SCREEN_UV,0.).r<.00001)discard;
 float edge = 1.-abs(UV.x-.5)*2.;
 ALBEDO=tint.rgb;
 ALPHA=tint.a*near_fade*edge*smoothstep(0.,.15,UV.y)*(1.-smoothstep(.75,1.,UV.y));
}
