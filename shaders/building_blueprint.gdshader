shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.20, 0.68, 1.0, 1.0);
uniform bool footprint = false;
varying vec3 world_position;

void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
 vec3 lines = abs(fract(world_position * 2.0 + 0.5) - 0.5);
 vec3 width = max(fwidth(world_position * 2.0), vec3(0.005));
 vec3 ink = 1.0 - smoothstep(vec3(0.018), vec3(0.018) + width, lines);
 float grid = footprint ? max(ink.x, ink.z) : max(max(ink.x, ink.z), ink.y) * 0.65;
 vec2 margin = min(UV, 1.0 - UV);
 float rim = footprint ? 1.0 - smoothstep(0.005, 0.013, min(margin.x, margin.y)) : 0.0;
 ALBEDO = mix(tint.rgb, vec3(0.94, 0.98, 1.0), grid * 0.28 + rim * 0.20);
 ALPHA = footprint ? 0.17 + grid * 0.19 + rim * 0.58 : 0.42 + grid * 0.28;
}
