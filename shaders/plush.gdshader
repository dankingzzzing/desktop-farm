shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform vec4 fabric_color:source_color=vec4(.8,.75,.65,1.);
uniform vec4 thread_color:source_color=vec4(.32,.37,.31,1.);

void fragment(){
 // Tartan cut on the bias. Fade high frequencies before they become moire.
 vec2 uv = UV * 2.0 - 1.0;
 vec2 bias = vec2(uv.x + uv.y, uv.x - uv.y);
 vec2 band = abs(fract(bias * 2.4) - 0.5);
 vec2 blur = min(vec2(.21), fwidth(bias) * 1.2 + .001);
 vec2 checks = 1.0 - smoothstep(.14 - blur, .14 + blur, band);
 float border = dot(uv * uv, uv * uv);
 float piping = smoothstep(.64, .75, border);
 float stitches = smoothstep(.82, .87, border) * (1.0 - smoothstep(.93, .98, border));
 vec3 cloth = mix(fabric_color.rgb, thread_color.rgb, .26 * (checks.x + checks.y));
 cloth = mix(cloth, thread_color.rgb, piping * .88);
 cloth = mix(cloth, fabric_color.rgb, stitches * .74);
 float near_view = 1.0 - smoothstep(.001, .005, length(fwidth(UV)));
 float weave = sin(UV.x * 815.) * sin(UV.y * 815.);
 ALBEDO=cloth*(.99+.045*weave*near_view);
 ROUGHNESS=.99;SPECULAR=.08;
 RIM=.16;RIM_TINT=.7;
}
