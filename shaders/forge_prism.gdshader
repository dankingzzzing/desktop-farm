shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;

uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float phase = 0.0;
uniform float heat_hint : hint_range(0.0, 1.0) = 0.0;
instance uniform float forge_rush_hot = 0.0;
uniform vec3 contact_origin = vec3(0.0);
uniform float pulse_age : hint_range(0.0, 1.0) = 1.0;
uniform float pulse_reach = 0.3;
uniform float pulse_gain = 0.3;
varying vec3 pattern_position;
void vertex(){
 pattern_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec3 p=pattern_position;
 float fold=sin(16.0*p.y+8.0*p.z+phase)*0.47;
 float wave=dot(p,vec3(9.3,19.0,8.2))+fold-TIME*4.7+phase;
 vec3 prism=0.55+0.41*cos(wave+vec3(0.0,2.09,4.19));
 float rim=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),1.9);
 float grain=smoothstep(0.80,0.995,sin(wave*1.83));
 float d=length(p-contact_origin);
 float front=abs(d-(0.012+pulse_reach*pulse_age));
 float pulse=(1.0-smoothstep(0.012,0.065,front))*(1.0-pulse_age)*pulse_gain;
 // A grazing glint and a thin moving vein, not a color wash on pale wool or milk.
 float warmth=clamp(heat_hint,0.,1.)*forge_rush_hot;
 float glaze=warmth*(.09+.22*warmth);
 vec3 alloy=mix(vec3(.94,.25,.045),vec3(1.0,.69,.27),warmth);
 ALBEDO=mix(mix(prism,vec3(1.0,.87,.60),0.12+pulse*.52),alloy,glaze*(1.-rim));
 EMISSION=alloy*glaze*.22+prism*(0.08+0.30*rim+0.14*grain)+vec3(1.,.81,.49)*pulse*.48;
 ALPHA=clamp(strength*(0.032+glaze*.60+rim*.34+grain*(.052+.10*rim)+pulse),0.0,.66);
}
