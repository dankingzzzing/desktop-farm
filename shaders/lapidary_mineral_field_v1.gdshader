shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/lapidary_finish_v1.gdshaderinc"

// J1 appearance preview: true 3D stone-local pigments; intentionally opaque.
// Keep sampling mirrored with LapidaryMineralFieldV1.evaluate().
uniform int lithology = 0;
uniform int surface_mode = 0;
uniform bool use_mesh_depth = false;
uniform vec3 extent_m = vec3(.20,.13,.15);
uniform vec3 seed_phase;
uniform vec4 weather_a : source_color;
uniform vec4 weather_b : source_color;
uniform vec4 transition_color : source_color;
uniform vec4 mineral_a : source_color;
uniform vec4 mineral_b : source_color;
uniform vec4 fog_color : source_color;
uniform vec4 trace_color : source_color;
varying vec3 stone_position;
varying float shell_depth;

void vertex() {
    // Never use world, view, cut-plane, or screen position to determine minerals.
    stone_position = VERTEX;
    shell_depth = UV2.x;
    finish_cross_view = normalize(mat3(MODELVIEW_MATRIX) * finish_cross);
}

float lattice(ivec3 i) {
    uint h = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u ^ uint(i.z) * 958689547u;
    h = h ^ (h >> 16u);
    h *= 2246822519u;
    h = h ^ (h >> 13u);
    return float(h & 65535u) / 65535.0;
}

float noise3(vec3 p) {
    ivec3 i = ivec3(floor(p));
    vec3 f = fract(p);
    vec3 t = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(lattice(i), lattice(i+ivec3(1,0,0)), t.x),
            mix(lattice(i+ivec3(0,1,0)), lattice(i+ivec3(1,1,0)), t.x), t.y),
        mix(mix(lattice(i+ivec3(0,0,1)), lattice(i+ivec3(1,0,1)), t.x),
            mix(lattice(i+ivec3(0,1,1)), lattice(i+ivec3(1,1,1)), t.x), t.y),
        t.z);
}

void fragment() {
    vec3 n = stone_position / max(extent_m, vec3(.025));
    vec3 q = n + seed_phase;
    float warp = noise3(q*2.4);
    float grain = noise3(q*12.0);
    float dust = noise3(q*27.0);
    float depth = 0.0;
    if (surface_mode == 1) {
        // Main cuts supply shape-aware depths in meters on tessellated caps.
        // The ellipsoid estimate exists only for previews without UV2 data.
        depth = use_mesh_depth ? shell_depth : min(extent_m.x,min(extent_m.y,extent_m.z))*(.94-length(n));
    }
    float skin = .0045+.007*warp;
    float blend_skin = smoothstep(skin-.002,skin+.003,depth);
    float blend_core = smoothstep(skin+.004, skin+.021,depth);
    vec3 weather = mix(weather_a.rgb,weather_b.rgb,.18+.39*warp+.22*grain+.14*dust);
    // Shallow weathering marks, never a preview of the interior field.
    // Their interrupted edges stay in stone space on both stock and rind.
    float cue;
    if (lithology == 0) {
        cue = 1.0-smoothstep(.020,.069,abs(n.z-.24*n.x+.09*n.y+.19*(warp-.5)-.02));
    } else if (lithology == 1) {
        float bed = n.z+.24*n.x-.14*n.y+.23*(warp-.5);
        float d = min(abs(bed+.40),min(abs(bed+.05),abs(bed-.31)));
        cue = 1.0-smoothstep(.014,.062,d);
    } else {
        float offset = n.z-.29*n.x+.11*n.y+.17*(warp-.5);
        float opened = .13*max(0.0,1.0-abs(n.x+.06));
        cue = 1.0-smoothstep(.012,.045,min(abs(offset-opened),abs(offset+opened)));
    }
    cue *= smoothstep(.18,.64,.56*grain+.44*warp);
    vec3 mark = lithology == 2 ? trace_color.rgb*.66 :
        (lithology == 1 ? mix(weather_b.rgb,fog_color.rgb,.54)*1.20 : mix(weather_b.rgb,mineral_b.rgb,.45)*1.18);
    weather = mix(weather,mark,cue*(lithology == 2 ? .54 : .46));
    vec3 middle = transition_color.rgb * (.82+.26*grain);
    vec3 color = mix(weather,middle,blend_skin);
    float roughness = mix(.78+.12*grain,.59+.08*dust,blend_skin);
    if (surface_mode == 1) {
        float body = noise3(q*4.8+vec3(.25,1.3,-.43)*warp);
        float mist = noise3(q*vec3(7.6,12.0,7.1)+vec3(3.7,-1.2,.6));
        float root, wisp, trace;
        if (lithology == 0) {
            float seam_a = abs(.72*n.y+.45*n.z-.33*n.x+.50*(warp-.5)+.044*seed_phase.x);
            float seam_b = abs(.60*n.y-.31*n.z+.29*n.x-.145+.62*(body-.5));
            root = max((1.0-smoothstep(.034,.23,seam_a))*(.48+.52*body),
                       (1.0-smoothstep(.017,.105,seam_b))*smoothstep(.36,.76,warp)*.72);
            wisp = smoothstep(.42,.79,.69*mist+.31*grain)*(.68-.27*root);
            trace = (1.0-smoothstep(.003,.023,seam_b))*smoothstep(.58,.81,mist)*.52;
        } else if (lithology == 1) {
            float flow = 7.2*(n.y+.27*n.z-.18*n.x+.53*(warp-.5))+1.66*body+.38*seed_phase.y;
            root = smoothstep(.19,.89,.51+.30*sin(flow)+.15*sin(1.73*flow+.84));
            wisp = smoothstep(.44,.78,mist)*(.26+.39*root);
            trace = smoothstep(.76,.91,grain)*smoothstep(.63,.79,mist)*.60;
        } else {
            float a = abs(.58*n.x+.39*n.y-.51*n.z+.37*(warp-.5));
            float b = abs(.46*n.x-.61*n.y+.49*n.z-.15+.34*(body-.5));
            float fold = max(.82*a,b);
            root = clamp(.38+.49*(1.0-smoothstep(.12,.53,fold))+.22*(body-.5),0.0,1.0);
            wisp = (1.0-smoothstep(.038,.18,abs(fold-.27)))*(.29+.35*mist);
            trace = smoothstep(.75,.90,grain)*smoothstep(.52,.80,body)*.49;
        }
        float concentration = clamp(.24+.40*body+.48*root-.28*wisp,0.0,1.0);
        vec3 core = mix(mineral_a.rgb,mineral_b.rgb,concentration);
        core = mix(core,fog_color.rgb,.76*wisp);
        core = mix(core,trace_color.rgb,trace);
        color = mix(color,core,blend_core);
        roughness = mix(roughness,.40+.14*grain+.08*wisp,blend_core);
    }
    // The stage-zero path above is the unchanged appearance of old cuts.
    // A finished facet keeps identical pigment at every inherited 3D point.
    if (surface_mode == 1 && finish_stage > 0) {
        roughness = abrasion_roughness(finish_stage,blend_core,grain);
        if (finish_stage == 2) roughness=mix(roughness,abrasion_roughness(3,blend_core,grain),finish_progress);
        if (finish_stage <= 2) {
            float across = dot(stone_position,finish_cross);
            float along = dot(stone_position,finish_along);
            float cadence = finish_stage == 1 ? 1120.0 : 2360.0;
            float amplitude = finish_stage == 1 ? .10 : .033*(1.0-finish_progress);
            float phase = across*cadence + .29*sin(along*58.0+.73*warp) + .33*(grain-.5);
            float coverage = 1.0-smoothstep(1.0,2.65,fwidth(phase));
            float secondary = 1.0-smoothstep(1.0,2.65,fwidth(phase*1.83));
            float slope = amplitude*(cos(phase)*coverage + .24*cos(phase*1.83+1.6)*secondary);
            vec3 tangent = normalize(finish_cross_view-NORMAL*dot(NORMAL,finish_cross_view));
            NORMAL = normalize(NORMAL-tangent*slope);
        }
    }
    ALBEDO = color;
    ROUGHNESS = roughness;
    SPECULAR = mix(.25,.43,blend_core);
}
