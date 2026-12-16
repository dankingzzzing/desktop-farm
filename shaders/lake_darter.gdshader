shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://shaders/lake_swell.gdshaderinc"

uniform vec2 fold;
uniform vec4 surface_tip; // touch xz, same clock as the lake, dive weight

void vertex() {
 if (UV.x > 0.5) {
  float a = UV.x < 1.5 ? fold.x : fold.y;
  float span = max(0.0, abs(VERTEX.x) - 0.009);
  VERTEX.y += span * sin(a);
  VERTEX.x += sign(VERTEX.x) * span * (cos(a) - 1.0);
 }
 if (surface_tip.w > 0.0) {
  // Pitch changes during the dip. Translate the whole insect along world up.
  float lift = lake_swell(surface_tip.xy, surface_tip.z) * surface_tip.w;
  vec3 up = MODEL_MATRIX[1].xyz;
  VERTEX += transpose(mat3(MODEL_MATRIX)) * vec3(0.0,lift,0.0) / max(dot(up,up),0.0001);
 }
}

void fragment() {
 ALBEDO = COLOR.rgb * 0.79;
 EMISSION = COLOR.rgb * 0.30;
 ROUGHNESS = 0.88;
}
