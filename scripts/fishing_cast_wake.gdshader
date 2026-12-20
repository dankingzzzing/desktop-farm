shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float life : hint_range(0.0, 1.0) = 1.0;

void fragment() {
 vec2 p = UV * 2.0 - 1.0;
 float radius = length(p);
 vec2 heading = p / max(radius, .01);
 // Broken, slightly uneven arcs read as water rather than a second target.
 float seams = heading.x * heading.y * 2.0;
 float edge = radius + .012 * seams;
 float t = clamp(life, 0.0, 1.0);
 float travel = .09 + .82 * (1.0 - pow(1.0 - t, 1.58));
 float aa = max(fwidth(edge), .002);
 float outer = 1.0 - smoothstep(.012, .025 + aa, abs(edge - travel));
 float inner = 1.0 - smoothstep(.009, .020 + aa, abs(edge * 1.02 - travel + .125));
 float light = .54 + .46 * smoothstep(-.7, .7, heading.x + .48 * seams);
 float echo = inner * smoothstep(.06, .22, t) * (.29 + .32 * (1.0 - light));
 ALBEDO = vec3(.68, .91, .86);
 ALPHA = max(outer * light, echo) * (.73 * (1.0 - smoothstep(.36, 1.0, t)));
}
