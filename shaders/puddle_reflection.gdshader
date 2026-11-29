shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform vec4 base_colour : source_color = vec4(1.);
uniform sampler2D paint_texture : source_color,filter_linear_mipmap,repeat_enable;
uniform bool textured=false;
uniform float daylight=1.;
uniform float reflection_plane=.16;
varying float mirrored_height;
void vertex(){mirrored_height=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
void fragment(){
 if(mirrored_height>reflection_plane+.006)discard;
 ALBEDO=base_colour.rgb*(texture(paint_texture,UV).rgb*float(textured)+vec3(float(!textured)))*mix(.28,.84,daylight);
}
