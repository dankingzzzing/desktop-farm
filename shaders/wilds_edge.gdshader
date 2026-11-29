shader_type spatial;
render_mode cull_disabled, diffuse_burley;
void fragment() {
 float grain=sin(UV.x*3.21+UV.y*4.6)*sin(UV.x*6.63-UV.y*14.);
 float strata=sin(UV.y*18.+sin(UV.x*.34)*1.5+sin(UV.x*.96)*.46);
 float moss=1.-smoothstep(.06,.68,UV.y+grain*.11);
 vec3 stone=mix(vec3(.275,.263,.202),vec3(.145,.157,.125),smoothstep(.40,2.8,UV.y));
 stone*=.94+.085*strata+.041*grain;
 ALBEDO=mix(stone,vec3(.306,.402,.186)*(.95+.08*grain),moss);
 ROUGHNESS=.97;
}
