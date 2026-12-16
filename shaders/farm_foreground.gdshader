shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/valley_breeze.gdshaderinc"

void vertex() {
 // UV2 is the plant's foot in the authored plot. F9 translates the whole
 // enclosure, so sample wind on the new site, not the original parcel.
 vec3 gust = valley_breeze(UV2 + MODEL_MATRIX[3].xz, .16);
 float weight = smoothstep(.03, .94, UV.x);
 VERTEX.xz += gust.xy * (.072 * weight);
 COLOR.rgb *= mix(.67, 1.07 + .08 * gust.z, smoothstep(.0,.42, UV.x));
 NORMAL = vec3(0., 1., 0.);
}

void fragment() {
 NORMAL = normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz);
 ALBEDO = COLOR.rgb;
 ROUGHNESS = 1.;
}
