shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// Appearance over six composition fields. All positions are object-local
// meters shared across cuts; the thickness is a declared physical sample
// thickness, not an inferred ray depth. No screen textures or emissive pass.
uniform int mineral_kind = 0;
uniform float thickness_m = .036;
uniform bool backlit = false;
uniform bool rind = false;
uniform vec3 phase;
uniform vec4 stone_dark : source_color;
uniform vec4 stone_mid : source_color;
uniform vec4 stone_light : source_color;
uniform vec4 accent : source_color;
uniform vec3 absorption;
uniform float lamp_gain = .42;
uniform float surface_finish = .31;
varying vec3 local_m;

void vertex() {
    local_m = VERTEX;
}

float cell_hash(ivec3 c) {
    uint h = uint(c.x)*1597334677u ^ uint(c.y)*3812015801u ^ uint(c.z)*958689547u;
    h ^= h >> 16u;
    h *= 2246822519u;
    h ^= h >> 13u;
    return float(h & 65535u) / 65535.0;
}

float noise_vol(vec3 p) {
    ivec3 i = ivec3(floor(p));
    vec3 f = fract(p);
    vec3 t = f*f*(3.0-2.0*f);
    float a = mix(mix(cell_hash(i),cell_hash(i+ivec3(1,0,0)),t.x),
        mix(cell_hash(i+ivec3(0,1,0)),cell_hash(i+ivec3(1,1,0)),t.x), t.y);
    float b = mix(mix(cell_hash(i+ivec3(0,0,1)),cell_hash(i+ivec3(1,0,1)),t.x),
        mix(cell_hash(i+ivec3(0,1,1)),cell_hash(i+ivec3(1,1,1)),t.x), t.y);
    return mix(a,b,t.z);
}

float hex_distance(vec2 p) {
    vec2 v = abs(p);
    return max(v.y,v.x*.8660254+v.y*.5);
}

void fragment() {
    vec3 n = local_m * 5.6;
    vec3 p = n + phase;
    float drift = noise_vol(p*2.4);
    float cloud = noise_vol(p*7.3+vec3(.44,-.13,.64)*drift);
    // The texture's smallest structures are muted at distant screen scales.
    // Broad zones remain shared and stable across different plane normals.
    float pixel_m = max(length(dFdx(local_m)),length(dFdy(local_m)));
    float detail = 1.0-smoothstep(.0018,.0075,pixel_m);
    float fine = mix(.5,noise_vol(p*27.0),detail);
    vec3 color;
    float local_density = 1.0;
    float roughness = surface_finish;
    BACKLIGHT = vec3(0.0);

    if (rind) {
        float grain = noise_vol(p*12.1);
        vec3 weather = mix(vec3(.085,.070,.057),vec3(.37,.31,.235),.26+.37*drift+.22*grain);
        color = mix(weather,mix(stone_dark.rgb,stone_mid.rgb,.23),.12+.18*drift);
        roughness = .77+.16*fine;
    } else if (mineral_kind == 0) {
        // Jadeite: folded forest-color roots, pale cloud-like texture and
        // narrow low-contrast discontinuities. No green glass appearance.
        float root_d = abs(.72*n.y+.56*n.z-.25*n.x+.57*(drift-.5)+.038*phase.x);
        float branch_d = abs(.55*n.y-.43*n.z+.49*n.x-.145+.41*(cloud-.5));
        float root = max((1.0-smoothstep(.042,.29,root_d))*(.48+.52*drift),
            (1.0-smoothstep(.015,.115,branch_d))*smoothstep(.29,.78,drift)*.59);
        // Rotate and stretch the shallow wisps across the coarse lattice.
        // Blending two scales prevents visible square interpolation cells.
        vec3 cross_grain = vec3(dot(p,vec3(.81,.42,.40)),
            dot(p,vec3(-.51,.85,.12)),dot(p,vec3(-.29,-.31,.905)));
        float fibres = noise_vol(cross_grain*vec3(8.5,15.2,6.7)+vec3(1.55,-.83,.86)*drift);
        float cotton = smoothstep(.43,.76,.41*cloud+.47*fibres+.12*fine)*(.65-.26*root);
        float crack = (1.0-smoothstep(.002,.016,branch_d))*smoothstep(.54,.84,cloud)*detail;
        color = mix(stone_mid.rgb,stone_dark.rgb,root);
        color = mix(color,stone_light.rgb,.64*cotton);
        color = mix(color,accent.rgb,.24*crack);
        local_density = .76+.62*root+.83*cotton+.35*crack;
        roughness += .06*cotton+.03*fine;
    } else if (mineral_kind == 1) {
        // Purple quartz: hexagonal growth sectors which follow 3D crystal
        // coordinates, not painted pyramids on the skimmed surface.
        vec2 tilted = (n.xz+vec2(.13,-.08))*vec2(1.2,1.05);
        float rad = hex_distance(tilted);
        float climb = n.y+.17*n.x-.10*n.z;
        float z = rad + .61*climb + .19*(drift-.5);
        float layers = smoothstep(-.32,.41,z);
        float zoning = smoothstep(.23,.90,.5+.5*sin(18.6*z+1.49*phase.y));
        float crystal = smoothstep(.09,.81,.60*layers+.29*zoning+.15*drift);
        float wisps = smoothstep(.58,.81,cloud)*(.46-.30*zoning);
        float growth_gate = .28+.72*layers;
        color = mix(stone_light.rgb,stone_mid.rgb,crystal);
        color = mix(color,stone_dark.rgb,.77*zoning*growth_gate);
        color = mix(color,accent.rgb,wisps);
        local_density = .73+.80*crystal+.34*wisps;
        roughness += .05*wisps+.022*fine;
    } else if (mineral_kind == 2) {
        // Agate: several buried, off-center deformed shells. Arbitrary
        // oblique planes intersect these shells differently but coherently.
        vec3 q = n-vec3(-.15,.095,-.027);
        q = vec3(q.x+.22*q.y,q.y+.14*q.z,q.z-.28*q.x)*vec3(1.02,1.43,.94);
        float radius = length(q)+.27*(drift-.5)+.07*(cloud-.5);
        float band = .50+.29*sin(25.0*radius+1.7*drift)+.19*sin(43.0*radius+1.52*phase.z);
        float chalcedony = smoothstep(.38,.72,band);
        float rich = smoothstep(.67,.89,band);
        float seam = (1.0-smoothstep(.02,.10,abs(band-.31)))*detail;
        color = mix(stone_mid.rgb,stone_light.rgb,chalcedony);
        color = mix(color,stone_dark.rgb,.61*rich);
        color = mix(color,accent.rgb,.22*seam);
        roughness += .075*chalcedony+.021*fine;
        local_density = .76+.68*chalcedony+.18*rich;
    } else if (mineral_kind == 3) {
        // Rock crystal: neutral host and bounded angular negative crystal
        // cavities; visual proxies, not drawn floating dots or glass.
        vec3 fold = n-vec3(.15,-.11,.17)+vec3(.14,-.07,.11)*(drift-.5);
        float cavity_d = hex_distance(fold.xz*vec2(2.4,1.72))+.93*abs(fold.y+.35*fold.x);
        float cavity = (1.0-smoothstep(.13,.35,cavity_d))*.53;
        float veil = smoothstep(.55,.82,cloud)*(.54+.16*fine);
        float shift = n.x-.38*n.y+.28*n.z+.34*(drift-.5);
        float fluid_plane = (1.0-smoothstep(.015,.064,abs(shift+.28)))*smoothstep(.42,.83,cloud)*detail;
        color = mix(stone_light.rgb,stone_mid.rgb,.25+.26*veil);
        color = mix(color,accent.rgb,.47*cavity+.54*fluid_plane);
        color = mix(color,stone_dark.rgb,veil*.28);
        roughness += .13*veil+.028*fine;
        local_density = .71+.85*veil+.82*cavity;
    } else if (mineral_kind == 4) {
        // Opaque to cloudy amber: warped resin flow and muted gas-bubble
        // haze. Amber is not crystalline; no sparkle stars assigned.
        float flow = 8.2*(n.y+.31*n.z-.19*n.x+.59*(drift-.5))+1.65*cloud+.28*phase.y;
        float sheets = smoothstep(.21,.83,.49+.32*sin(flow)+.17*sin(1.69*flow+1.41));
        float honey = .18+.70*sheets;
        float bubbles = smoothstep(.69,.91,fine)*smoothstep(.41,.76,cloud)*detail;
        color = mix(stone_dark.rgb,stone_mid.rgb,honey);
        color = mix(color,stone_light.rgb,.60*sheets*(.55+.45*drift));
        color = mix(color,accent.rgb,.46*bubbles);
        roughness += .05*sheets+.037*cloud;
        local_density = .73+.66*sheets+.58*bubbles;
    } else {
        // Turquoise: predominantly opaque host with dark spatial matrix
        // around two bent families of discontinuities in 3D.
        // Several crossing narrow laminae with spatially varying widths.
        // Two subordinate families bridge or break, avoiding a lone S stripe.
        float axis_a = 7.9*(.77*n.x+.25*n.y-.31*n.z)+3.60*(drift-.5)+.47*phase.x;
        float axis_b = 9.8*(.23*n.x-.62*n.y+.63*n.z)+2.85*(cloud-.5)+.45*phase.y;
        float axis_c = 9.0*(.47*n.x+.29*n.y+.57*n.z)+3.24*(drift-.5)-.35*phase.z;
        float wide = (1.0-smoothstep(.033,.184,abs(sin(axis_a))))*(.54+.38*cloud);
        float fork = (1.0-smoothstep(.022,.122,abs(sin(axis_b))))*(.19+.76*smoothstep(.26,.72,drift));
        float link = (1.0-smoothstep(.020,.111,abs(sin(axis_c))))*(.22+.55*smoothstep(.27,.72,cloud));
        float matrix = clamp(max(wide,max(fork,link))*(.83+.18*fine),0.0,1.0);
        color = mix(stone_mid.rgb,stone_light.rgb,.17+.48*drift+.21*cloud);
        color = mix(color,stone_dark.rgb,matrix);
        color = mix(color,accent.rgb,.19*wide*.56*cloud);
        roughness += .14*matrix+.06*fine;
        local_density = .94+.68*matrix;
    }

    if (backlit && !rind) {
        // Beer-Lambert-inspired art model, single effective path with a
        // capped grazing factor. The engine adds it to incident light,
        // so no back lamp (or room light) cannot create a lit specimen.
        float path_m = thickness_m * mix(1.0,1.55,1.0-max(.15,clamp(dot(NORMAL, VIEW),0.0,1.0)));
        BACKLIGHT = lamp_gain * exp(-absorption*path_m*local_density);
    }
    ALBEDO = clamp(color,vec3(0.0),vec3(.94));
    ROUGHNESS = clamp(roughness,.14,.98);
    SPECULAR = rind ? .22 : .37;
}
