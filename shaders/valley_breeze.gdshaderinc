// xy = accumulated travel (m), zw = local wind vector, shared across every LOD.
// Wave numbers are integer multiples of 1/32 so the CPU can wrap at 32 turns.
// Return planar bend and the crest of a soft, travelling band of reflected light.
// One project-global write per advancing weather tick, including distant materials
// created after the tick. No per-plant animation nodes or TIME that ignores pause.
global uniform vec4 valley_flow;
vec3 valley_breeze(vec2 xz,float lag){
 vec2 force=valley_flow.zw;
 vec2 p=(xz-valley_flow.xy+force*lag)/32.;
 float front=dot(p,vec2(-15.,7.));
 float flank=dot(p,vec2(9.,18.));
 float curl=sin(flank);
 float swell=sin(front+.76*curl);
 float ribbon=smoothstep(.04,.86,.74*swell+.33*curl);
 float flutter=sin(3.*front-2.*flank+.75*curl);
 float pressure=.115+.11*swell+.70*ribbon+(.05+.09*ribbon)*flutter;
 vec2 bend=force*pressure+vec2(-force.y,force.x)*(.07*curl+.085*flutter);
 // A still air field must not paint a moving light band on stationary blades.
 return vec3(bend,ribbon*smoothstep(.001,.12,dot(force,force)));
}
