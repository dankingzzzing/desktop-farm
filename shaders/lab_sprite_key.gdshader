shader_type canvas_item;

// The laboratory equipment atlas is painted on a near-black plate. Cut that
// plate away so the machines can sit on the panel without a black box.
uniform vec3 key_color : source_color = vec3(0.075, 0.102, 0.094);
uniform float key_near = 0.045;
uniform float key_far = 0.115;
uniform float lift = 0.06;

void fragment() {
 vec4 tex = texture(TEXTURE, UV);
 float dist = distance(tex.rgb, key_color);
 float alpha = smoothstep(key_near, key_far, dist);
 COLOR = vec4(tex.rgb + vec3(lift) * (1.0 - alpha) * 0.0, tex.a * alpha);
}
