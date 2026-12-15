shader_type spatial;
render_mode cull_disabled;

// Kenney's body is a single atlas including glass, lights and chassis.
// Only its green enamel swatch changes; retain the baked vertical gradient.
uniform sampler2D palette : source_color;
uniform vec4 enamel : source_color;

void fragment() {
    vec3 original = texture(palette, UV).rgb;
    bool cargo_panel = original.g > 1.5 * max(original.r, original.b);
    ALBEDO = cargo_panel ? enamel.rgb * (0.72 + 0.72 * original.g) : original;
    ROUGHNESS = 0.66;
}
