shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_disabled;

#include "res://shaders/lake_swell.gdshaderinc"
#include "res://shaders/fishing_contact.gdshaderinc"
uniform float breeze_time = 0.0;
uniform float wind_strength = 1.0;
uniform float daylight = 1.0;
uniform vec4 darter_ring = vec4(0.0); // world xz, elapsed seconds, touch strength
varying vec3 world;

void vertex() {
 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 VERTEX.y += lake_swell(world.xz,breeze_time) * smoothstep(.04,.39,COLOR.g);
}

void fragment() {
 vec2 p = world.xz;
 float t = breeze_time;
 vec3 view_ray = CAMERA_POSITION_WORLD-world;
 vec3 eye = normalize(view_ray);
 // At the swimmer's low eye height a pixel near the far bank covers many
 // more metres of lake. Keep the broad wash, not the compressed glitter.
 float grazing = 1.0-smoothstep(.045,.34,abs(eye.y));
 float across_lake = smoothstep(3.6,19.0,length(view_ray.xz))*grazing;
 vec2 across = vec2(dot(p,vec2(.83,.55)),dot(p,vec2(-.55,.83)));
 vec4 weather = texture(water_flow, p*.032 + vec2(t*.0026,.37));
 vec2 skew = mix(across,vec2(-across.y,across.x),smoothstep(.25,.87,weather.a)*.58);
 vec4 broad = texture(water_flow, skew * vec2(.10,.29) + vec2(t*.013,-t*.009) + weather.rg*.33);
 vec2 fine_uv = vec2(dot(p,vec2(.42,-.91)),dot(p,vec2(.91,.42))) * vec2(.16,.62) + vec2(-t*.020,t*.006) + broad.rg*.21;
 vec4 fine = texture(water_flow, fine_uv);
 float fine_footprint = max(length(dFdx(fine_uv)),length(dFdy(fine_uv)));
 float short_ripple = (1.0-smoothstep(.035,.16,fine_footprint))*mix(1.0,.23,across_lake);
 float swell = sin(dot(p,vec2(.34,.82))+t*1.10 + weather.r*2.9);
 float chop = sin(dot(p,vec2(-.7,1.34))+t*1.42 + broad.g*3.4);
 float depth = COLOR.g * 2.5;
 float deep = smoothstep(.07,1.7,depth);
 float middle = smoothstep(.04,.52,depth);
 vec3 body = mix(vec3(.21,.44,.39),vec3(.064,.34,.34),middle);
 body = mix(body,vec3(.032,.136,.185),deep);
 body += vec3(.023,.041,.041)*(weather.b-.40) * (.55+deep*.9);
 float power = mix(.40,1.25,smoothstep(.24,.78,weather.r)) * (.66 + deep*.52);
 vec2 slopes = vec2((broad.r-.5)*.17*mix(1.0,.67,across_lake)+chop*.065*mix(1.0,.32,across_lake),
                     (fine.g-.5)*.12*short_ripple+swell*.05*mix(1.0,.76,across_lake));
 vec2 base_xz=slopes*power*wind_strength;
 vec3 base_n=normalize(vec3(base_xz.x,1.,base_xz.y));
 float footprint=max(length(dFdx(p)),length(dFdy(p)));
 vec2 touch=fishing_contact_slope(p,footprint);
 // base_xz is already a normal component, whereas touch is dh/d(x,z).
 vec3 n = normalize(vec3(base_xz.x-touch.x,1.,base_xz.y-touch.y));
 NORMAL = normalize((VIEW_MATRIX * vec4(n,0.)).xyz);
 float fresnel = pow(1.0-clamp(dot(n,eye),0.,1.),3.);
 float ripples = smoothstep(.67,.91,fine.b)*smoothstep(.28,.69,broad.a)*smoothstep(.28,.75,weather.a)*short_ripple;
 float shore = smoothstep(.025,.09,depth)*(1.0-smoothstep(.12,.28,depth));
 float mouth = 1.0 - smoothstep(.6,3.4,length(p-vec2(-20.67,-21.97)));
 float foam = mouth * smoothstep(.63,.88,fine.r) * (.2+broad.b*.8);
 vec3 reflection = mix(vec3(.15,.26,.224),vec3(.40,.62,.63),smoothstep(.27,.79,weather.g + swell*.13));
 body = mix(body,reflection,fresnel*(.32+daylight*.24));
 // Tilt the same soft sky/horizon reflection, leaving bank, wildlife, wind
 // and material unchanged at rest. No opaque-screen copy or extra depth pass.
 if(dot(touch,touch)>.00000001){
  float a0=reflect(-eye,base_n).y,a1=reflect(-eye,n).y;
  float response=smoothstep(-.18,.92,a1)-smoothstep(-.18,.92,a0);
  body+=response*vec3(.24,.32,.34)*(.50+.50*fresnel)*(.50+.50*daylight);
 }
 float sparkle = smoothstep(.81,.97,broad.r + fine.b*.16 + swell*.06)*fresnel*daylight*power*mix(1.0,.48,across_lake);
 // Lake crests run in long spans across the available wind fetch, not
 // in the downstream arcs used by the creek. Preserve the shared displaced
 // surface for the landing, darter and boat; only the brush marks differ.
 // Wind changes strength, not the elapsed phase. Differentiate the
 // continuous phase before taking sine; at a crest fwidth(sin) can be
 // zero even when its projected wavelength is smaller than a pixel.
 // Irregular patches of short ripples interleave with quiet water. At map
 // scale they must not become a recurring diagonal white zebra pattern.
 // The second crossing set changes direction gradually, not time phase.
 float phase = across.x*1.76 + 1.28*sin(across.y*.31+weather.g*1.9) + weather.r*4.4 + broad.g*1.8 - t*.53;
 float angular_footprint = fwidth(phase);
 float ribbon_form = .5+.5*sin(phase);
 float crest = smoothstep(.70,.98,ribbon_form)*(1.0-smoothstep(.45,1.53,angular_footprint));
 vec4 fetch_patch = texture(water_flow,across*vec2(.184,.181)+vec2(t*-.008,.19)+weather.rg*.65);
 float fetch_length = smoothstep(.16,1.05,depth)*smoothstep(.30,.79,fetch_patch.a)*(1.-mouth*.84);
 float scattered = smoothstep(.43,.82,fetch_patch.b + broad.a*.15);
 float wind_ribbon = crest*fetch_length*scattered*clamp(wind_strength*.78,.4,1.)*mix(1.0,.55,across_lake);
 // Feather the slate band into the visible stone shallows with the shipped
 // depth samples, not a painted polygon flying above the shoreline.
 float shelf = smoothstep(.045,.19,depth)*(1.-smoothstep(.48,.83,depth));
 body = mix(body,vec3(.206,.431,.373),shelf*.24*(.57+.43*weather.b));
 ALBEDO = body + vec3(.18,.23,.20)*(ripples*.42+shore*fine.a*(.15+.42*swell*swell)+foam*.9+sparkle*.41);
 ALBEDO += vec3(.046,.076,.071)*wind_ribbon*(.43+daylight*.47);
 EMISSION = vec3(.13,.24,.22)*(ripples*.15+foam*.20+wind_ribbon*.045)*daylight;
 // Paint two receding brush marks directly on the displaced surface.
 if (darter_ring.w > 0.0) {
  float age = darter_ring.z;
  float radius = 0.036 + 0.47 * age;
  float strength = (1.0 - smoothstep(0.23,1.28,age)) * darter_ring.w;
  vec2 offset = p - darter_ring.xy;
  float r = length(offset);
  float width = max(0.006, fwidth(r));
  vec2 pen = offset / max(r,0.001);
  float skip = pen.x*pen.y + 0.23*pen.x - 0.07*pen.y;
  float wobble = (fine.g - 0.5)*radius*0.19;
  float stroke = 1.0 - smoothstep(0.001,width + 0.008,abs(r-radius+wobble));
  float echo = 1.0 - smoothstep(0.0,width + 0.003,abs(r-radius*0.68-wobble));
  stroke *= mix(0.12,1.0,smoothstep(-0.4,0.28,skip));
  echo *= smoothstep(-0.1,0.42,-skip+pen.x*0.6);
  EMISSION += vec3(.40,.56,.48)*(stroke + echo*.67)*strength;
 }
 ROUGHNESS = .29;
 // At the lake's lobe the stock creek surface continues below this rim.
 // Feather only the overlapping outer rows so they don't read as a shelf lip.
 float lobe_feather = 1.0 - mouth * smoothstep(.88,.998,COLOR.r) * .32;
 ALPHA = smoothstep(.020,.080,depth) * mix(.28,.88,deep) * lobe_feather;
}
