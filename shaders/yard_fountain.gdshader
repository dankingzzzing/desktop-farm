shader_type spatial;
render_mode diffuse_lambert_wrap;

varying vec3 local_point;

void vertex() {
 local_point = VERTEX;
}

void fragment() {
 float radius = length(local_point.xz);
 float height = local_point.y;
 float top = step(0.945, height);
 float pool = max(top, 1.0 - step(0.28, height));
 float phase = mix((1.0 - height) * 39.0, radius * 38.0, pool) - TIME * 4.5;
 float swirl = sin(local_point.x * 13.0 + TIME * 1.8) * sin(local_point.z * 16.0 - TIME);
 float highlights = pow(0.5 + 0.5 * cos(phase + 0.62 * swirl), 7.0);
 float impact = (1.0 - smoothstep(0.00, 0.075, abs(radius - 0.605))) * (1.0 - top);
 vec3 lagoon = mix(vec3(0.067, 0.41, 0.43), vec3(0.20, 0.61, 0.58), radius);
 ALBEDO = mix(lagoon, vec3(0.82, 1.0, 0.94), clamp(highlights * mix(0.76, 0.18, pool) + impact * 0.25, 0.0, 1.0));
 ROUGHNESS = 0.26;
 SPECULAR = 0.35;
}
