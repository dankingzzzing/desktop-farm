shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 paint;

void vertex() {
 // Custom data comes from the paused farm clock, not shader TIME.
 float angle = (INSTANCE_CUSTOM.r * 1.45 - 0.17) * UV.y;
 float side = sign(VERTEX.x);
 VERTEX.y += abs(VERTEX.x) * sin(angle);
 VERTEX.x *= cos(angle);
 NORMAL = vec3(-side * sin(angle), cos(angle), 0.0);
 bool blue = INSTANCE_CUSTOM.g < 0.43;
 vec3 base = blue ? vec3(0.19, 0.69, 0.93) : vec3(1.0, 0.89, 0.64);
 vec3 tip = blue ? vec3(0.09, 0.22, 0.58) : vec3(1.0, 0.25, 0.036);
 paint = UV.x < 0.5 ? vec3(0.055, 0.032, 0.045) : (UV.x < 1.5 ? base : tip);
}

void fragment() {
 ALBEDO = paint * 0.82;
 EMISSION = paint * 0.27;
 ROUGHNESS = 0.96;
}
