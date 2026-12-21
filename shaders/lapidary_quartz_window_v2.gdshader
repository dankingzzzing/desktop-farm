shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Use on one closed convex specimen only. Its culled back surface does not
// blend twice, and opaque physical inclusions render before this front layer.
uniform float thickness_m = .036;
uniform bool backlit = false;
uniform vec3 phase;
varying vec3 local_m;

void vertex() {
    local_m = VERTEX;
}

void fragment() {
    float facing = clamp(dot(NORMAL, VIEW),0.0,1.0);
    float fresnel = .042+.958*pow(1.0-facing,5.0);
    float path = thickness_m * mix(1.0,1.6,1.0-facing);
    // Thin transparent host, faint growth mist, darker grazing profile.
    // This is alpha compositing, not ray refraction or total reflection.
    float weather = .5+.5*sin(dot(local_m,vec3(7.4,17.0,-11.0))+.36*phase.y
        +.32*sin(dot(local_m,vec3(27.0,-10.0,18.0))));
    float haze = smoothstep(.62,.97,weather)*.13;
    float loss = 1.0-exp(-path*2.65);
    ALBEDO = mix(vec3(.68,.75,.79),vec3(.89,.91,.91),haze);
    ROUGHNESS = .19+.12*haze+.10*fresnel;
    SPECULAR = .44;
    BACKLIGHT = backlit ? .25*exp(-path*vec3(9.0,9.0,12.0)) : vec3(0.0);
    ALPHA = clamp(.065+.49*loss+.32*fresnel+haze*.52,.065,.54);
}
