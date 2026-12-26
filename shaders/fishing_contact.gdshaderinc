// Every path returns a signed slope (dh/dworld_xz) on the actual receiving
// water. The water shader handles Fresnel, reflections, light and weather.
// No colours, emission, layers of geometry or screen-space rings here.
uniform vec4 fishing_contact = vec4(0.0); // origin.xz, normalized age, wet radius
uniform vec2 fishing_drift = vec2(0.0);
uniform vec2 fishing_axis = vec2(0.0);    // incident horizontal motion, or zero for vertical
uniform float fishing_strength : hint_range(0.0,1.0) = 0.0;
uniform vec4 fishing_tail = vec4(0.0);   // at most one previously emitted packet
uniform vec4 fishing_tail_frame = vec4(0.0); // incident axis.xy, actual stream drift.zw
uniform float fishing_tail_strength : hint_range(0.0,1.0) = 0.0;
uniform vec4 fish_trail = vec4(0.0);     // origin.xz, verified wet radius, strength
uniform vec2 fish_heading = vec2(0.0);
uniform vec4 fish_wash = vec4(0.0);      // wake stays behind at its last wet point on a dive
uniform vec2 fish_wash_axis = vec2(0.0);
uniform vec4 float_skim = vec4(0.0);     // local bow meniscus around a moving stem only
uniform vec2 skim_axis = vec2(0.0);

vec2 fishing_swim_slope(vec2 pos,float pixel_metres,vec4 track,vec2 axis) {
 vec2 offset=pos-track.xy;
 float extent=track.z;
 if(extent<=0.0 || dot(offset,offset)>=extent*extent)return vec2(0.0);
 vec2 across=vec2(-axis.y,axis.x);
 float aft=-dot(offset,axis)/extent, side=dot(offset,across)/extent;
 // A pair of curved, progressively spreading surface shoulders, broken into
 // a few lobes as they decay. No bright line drawn at the animal's centre.
 float half_spread=.035+aft*(.23+.19*aft);
 float spread_slope=.23+.38*aft;
 float width=.042+.052*max(aft,0.0)+pixel_metres/extent;
 float u=(abs(side)-half_spread)/width;
 float gate=smoothstep(-.02,.10,aft)*(1.-smoothstep(.25,.91,aft));
 float lobes=.76+.24*cos(aft*20.0+side*8.0);
 vec2 grad=across*sign(side)+spread_slope*axis;
 return grad*(u*exp(-u*u)*gate*lobes*track.w*.29*.05/width);
}

vec2 fishing_skim_slope(vec2 pos,float pixel_metres) {
 vec2 delta=pos-float_skim.xy;
 float radius=float_skim.z;
 if(radius<=0.0 || dot(delta,delta)>=radius*radius)return vec2(0.0);
 vec2 xy=delta/radius;
 float r=length(xy);
 vec2 radial=xy/max(r,.001);
 // The stem draws a weak, forward crescent. The other side is quiet water,
 // not an oscillating halo. Fade the centimetric feature before it aliases.
 float facing=smoothstep(-.38,.88,dot(radial,skim_axis));
 float band=(r-.46)/(.20+pixel_metres/radius);
 float resolved=1.-smoothstep(.06,.27,pixel_metres/radius);
 return radial*(band*exp(-band*band)*smoothstep(.04,.18,r)*facing*float_skim.w*.075*resolved);
}

vec2 fishing_packet_slope(vec2 pos,float pixel_metres,vec4 hit,vec2 incident,vec2 drift,float strength) {
 float extent=hit.w;
 vec2 from_hit=pos-hit.xy;
 float d2=dot(from_hit,from_hit);
 if(extent<=.0 || d2>=extent*extent)return vec2(0.0);
 float age=hit.z, seconds=age*1.05;
 float directed=dot(incident,incident);
 vec2 heading=directed>.5 ? incident : vec2(1.,0.);
 vec2 side=vec2(-heading.y,heading.x);
 // Oblique entry displaces water forward; it relaxes toward a circular
 // gravity wave rather than staying a perfect concentric target.
 vec2 local=from_hit-drift*min(seconds,extent*1.4);
 local-=heading*(extent*.052*directed*age*(2.-age));
 float bias=directed*(1.-.52*age);
 vec2 stretch=vec2(1.+.16*bias,1.-.12*bias);
 vec2 q=vec2(dot(local,heading),dot(local,side))/stretch;
 float r=length(q);
 vec2 radial=q/max(r,.001);
 vec2 metric=radial/stretch;
 vec2 grad=heading*metric.x+side*metric.y;
 // One coherent, slightly dispersive packet; leading and trailing faces
 // bend light in opposite directions. The narrow capillary crest damps
 // first, so it doesn't read as a line whose width merely scales up.
 float front=extent*(.057+.75*age*(1.29-.29*age));
 float x=(r-front)/extent;
 float width=mix(.073,.14,age);
 float wavelength=mix(.265,.34,age);
 float k=6.2831853/wavelength;
 float u=x/width;
 float phase=x*k;
 float slope=exp(-.5*u*u)*(-sin(phase)-cos(phase)*u/(k*width));
 float resolve=1.-smoothstep(.24,.57,pixel_metres/(extent*wavelength));
 float onset=smoothstep(0.0,.042,age);
 float still=1.-smoothstep(.30,1.,age);
 float wet=1.-smoothstep(.78,1.,sqrt(d2)/extent);
 float centre=smoothstep(.0,.06,r/extent);
 float arc=mix(1.,.49+.61*smoothstep(-.82,.66,radial.x),bias);
 return grad*(slope*.184*strength*arc*centre*resolve*wet*onset*still);
}

vec2 fishing_contact_slope(vec2 pos,float pixel_metres) {
 vec2 surface=fishing_packet_slope(pos,pixel_metres,fishing_contact,fishing_axis,fishing_drift,fishing_strength);
 if(fishing_tail.w>0.)surface+=fishing_packet_slope(pos,pixel_metres,fishing_tail,fishing_tail_frame.xy,fishing_tail_frame.zw,fishing_tail_strength);
 if(fish_trail.z>0.)surface+=fishing_swim_slope(pos,pixel_metres,fish_trail,fish_heading);
 if(fish_wash.z>0.)surface+=fishing_swim_slope(pos,pixel_metres,fish_wash,fish_wash_axis);
 if(float_skim.z>0.)surface+=fishing_skim_slope(pos,pixel_metres);
 return clamp(surface,vec2(-.38),vec2(.38));
}
