// Sample the same displacement on the lake and the darter's open-water route.
uniform sampler2D water_flow : filter_linear_mipmap, repeat_enable;
float lake_swell(vec2 q, float clock_time) {
 float large = sin(dot(q,vec2(.34,.82)) + clock_time*1.10);
 float crosswind = sin(dot(q,vec2(-.61,.23)) + clock_time*.64);
 float fetch = textureLod(water_flow, q*.028 + vec2(.13,.29), 0.).r;
 return (large*.026 + crosswind*.017) * (.42+fetch*.84);
}
