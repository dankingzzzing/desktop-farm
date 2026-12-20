shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float life : hint_range(0.0, 1.0) = 1.0;

void fragment() {
 vec2 p = UV * 2.0 - 1.0;
 float radius = length(p);
 vec2 heading = p / max(radius, .01);
 // Broken, slightly uneven arcs read as water rather than a second target.
 float seams = heading.x * heading.y * 2.0;
 float edge = radius + .016 * seams + .007 * (heading.x * heading.x - .5);
 float t = clamp(life, 0.0, 1.0);
 float travel = .09 + .82 * (1.0 - pow(1.0 - t, 1.58));
 float aa = max(fwidth(edge), .002);
 float outer = 1.0 - smoothstep(.012, .025 + aa, abs(edge - travel));
 float inner = 1.0 - smoothstep(.009, .020 + aa, abs(edge * 1.02 - travel + .125));
 float outer_arc = smoothstep(-.89, -.44, dot(heading, vec2(.80, .60)));
 float inner_arc = smoothstep(-.40, .16, dot(heading, vec2(-.71, .70)) + .23 * seams);
 float light = (.20 + .62 * smoothstep(-.82, .67, heading.x + .48 * seams)) * outer_arc;
 float echo = inner * smoothstep(.06, .22, t) * inner_arc * .48;
 ALBEDO = vec3(.54, .79, .76);
 ALPHA = max(outer * light, echo) * (.67 * (1.0 - smoothstep(.34, 1.0, t)));
}
