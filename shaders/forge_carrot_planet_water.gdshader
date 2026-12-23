shader_type spatial;
render_mode cull_disabled;
void fragment(){
 float streak=sin(UV.y*90.+sin(UV.x*29.)*2.-TIME*8.);
 float longline=sin(UV.x*22.+sin(UV.y*40.)*.5);
 float foam=smoothstep(.48,.97,streak*.64+longline*.38);
 foam=max(foam,smoothstep(.72,.96,abs(UV.x*2.-1.))*.57);
 ALBEDO=mix(vec3(.026,.34,.53),vec3(.59,.85,.89),foam);
 EMISSION=ALBEDO*.14;
 ROUGHNESS=.26;
}

