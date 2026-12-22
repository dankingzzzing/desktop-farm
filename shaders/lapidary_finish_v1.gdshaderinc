// J4 abrasive finish coefficients. These change the direction and width of
// reflected light only; the mineral pigments and physical section stay put.
uniform int finish_stage = 0;
// Fraction of an acknowledged final felt pass, applied on the selected facet only.
uniform float finish_progress : hint_range(0.0,1.0) = 0.0;
uniform vec3 finish_along = vec3(1.0,0.0,0.0);
uniform vec3 finish_cross = vec3(0.0,0.0,1.0);
varying vec3 finish_cross_view;

float abrasion_roughness(int stage, float core, float grain) {
    if (stage == 1) { return .61+.085*(1.0-core)+.045*(grain-.5); }
    if (stage == 2) { return .335+.070*(1.0-core)+.025*(grain-.5); }
    return .145+.045*(1.0-core)+.015*(grain-.5);
}
