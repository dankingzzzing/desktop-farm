shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D water_flow : filter_linear_mipmap, repeat_enable;
uniform float breeze_time = 0.0;
uniform float wind_strength = 1.0;
uniform float daylight = 1.0;
varying vec3 world;

void vertex() {
 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 vec2 q = world.xz;
 float large = sin(dot(q,vec2(.34,.82)) + breeze_time*1.10);
 float crosswind = sin(dot(q,vec2(-.61,.23)) + breeze_time*.64);
 float fetch = textureLod(water_flow, q*.028 + vec2(.13,.29), 0.).r;
 VERTEX.y += (large*.026 + crosswind*.017) * (.42+fetch*.84) * smoothstep(.04,.39,COLOR.g);
}

void fragment() {
 vec2 p = world.xz;
 float t = breeze_time;
 vec2 across = vec2(dot(p,vec2(.83,.55)),dot(p,vec2(-.55,.83)));
 vec4 weather = texture(water_flow, p*.032 + vec2(t*.0026,.37));
 vec2 skew = mix(across,vec2(-across.y,across.x),smoothstep(.25,.87,weather.a)*.58);
 vec4 broad = texture(water_flow, skew * vec2(.10,.29) + vec2(t*.013,-t*.009) + weather.rg*.33);
 vec4 fine = texture(water_flow, vec2(dot(p,vec2(.42,-.91)),dot(p,vec2(.91,.42))) * vec2(.16,.62) + vec2(-t*.020,t*.006) + broad.rg*.21);
 float swell = sin(dot(p,vec2(.34,.82))+t*1.10 + weather.r*2.9);
 float chop = sin(dot(p,vec2(-.7,1.34))+t*1.42 + broad.g*3.4);
 float depth = COLOR.g * 2.5;
 float deep = smoothstep(.07,1.7,depth);
 float middle = smoothstep(.04,.52,depth);
 vec3 body = mix(vec3(.21,.44,.39),vec3(.064,.34,.34),middle);
 body = mix(body,vec3(.032,.136,.185),deep);
 body += vec3(.023,.041,.041)*(weather.b-.40) * (.55+deep*.9);
 float power = mix(.40,1.25,smoothstep(.24,.78,weather.r)) * (.66 + deep*.52);
 vec3 n = normalize(vec3((broad.r-.5)*.17+chop*.065,1.,(fine.g-.5)*.12+swell*.05)*vec3(power*wind_strength,1.,power*wind_strength));
 NORMAL = normalize((VIEW_MATRIX * vec4(n,0.)).xyz);
 float fresnel = pow(1.0-clamp(dot(n,normalize(CAMERA_POSITION_WORLD-world)),0.,1.),3.);
 float ripples = smoothstep(.67,.91,fine.b) * smoothstep(.28,.69,broad.a)*smoothstep(.28,.75,weather.a);
 float shore = smoothstep(.025,.09,depth)*(1.0-smoothstep(.12,.28,depth));
 float mouth = 1.0 - smoothstep(.6,3.4,length(p-vec2(-20.67,-21.97)));
 float foam = mouth * smoothstep(.63,.88,fine.r) * (.2+broad.b*.8);
 vec3 reflection = mix(vec3(.15,.26,.224),vec3(.40,.62,.63),smoothstep(.27,.79,weather.g + swell*.13));
 body = mix(body,reflection,fresnel*(.32+daylight*.24));
 float sparkle = smoothstep(.81,.97,broad.r + fine.b*.16 + swell*.06)*fresnel*daylight*power;
 ALBEDO = body + vec3(.18,.23,.20)*(ripples*.48+shore*fine.a*(.15+.42*swell*swell)+foam*.9+sparkle*.41);
 EMISSION = vec3(.13,.24,.22)*(ripples*.18+foam*.20)*daylight;
 ROUGHNESS = .29;
 ALPHA = smoothstep(.020,.080,depth) * mix(.28,.88,deep);
}

