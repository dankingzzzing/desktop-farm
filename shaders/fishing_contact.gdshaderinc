// Cast landing on the receiving water mesh. xy = world x,z; z = normalised
// simulation age; w = verified wet radius in metres, zero when inactive.
uniform vec4 fishing_contact = vec4(0.0);
uniform vec2 fishing_drift = vec2(0.0); // local downstream direction * m/s

uniform float fishing_strength : hint_range(0.0,1.0) = 0.0;

// Two short slopes trailing a near-surface swimmer. The CPU bounds the
// footprint by bank clearance and turns it off during dives and jumps.
uniform vec4 fish_trail = vec4(0.0);
uniform vec2 fish_heading = vec2(0.0);
vec2 fish_trail_slope(vec2 pos, float pixel_metres) {
 vec2 offset = pos - fish_trail.xy;
 float radius = fish_trail.z;
 if (radius <= 0.0 || dot(offset,offset) >= radius*radius) return vec2(0.0);
 vec2 across = vec2(-fish_heading.y,fish_heading.x);
 float aft = -dot(offset,fish_heading)/radius;
 float side = dot(offset,across)/radius;
 float width = .048 + pixel_metres/radius;
 float d = (abs(side)-.39*aft-.031)/width;
 float envelope = smoothstep(.0,.15,aft)*(1.0-smoothstep(.22,.88,aft));
 vec2 normal = across*sign(side)+.39*fish_heading;
 return normal*(d*exp(-d*d)*envelope*fish_trail.w*.29*(.048/width));
}

vec2 fishing_contact_slope(vec2 world_xz, float pixel_metres) {
 vec2 trail = fish_trail_slope(world_xz,pixel_metres);
 float extent = fishing_contact.w;
 vec2 from_hit = world_xz - fishing_contact.xy;
 if (extent <= 0.0 || dot(from_hit,from_hit) >= extent*extent) {
  return trail;
 }
 float age = fishing_contact.z;
 float seconds = age*1.05;
 // The centre travels a little with current, but the complete footprint is
 // confined to the original wet area even beside a sloping/narrow bank.
 vec2 local = from_hit - fishing_drift*min(seconds,extent*1.4);
 float r = length(local);
 vec2 heading = local/max(r,0.001);
 float width = extent*mix(.087,.146,age);
 float wavelength = extent*mix(.245,.292,age);
 float front = extent*(.058 + .75*age*(1.29-.29*age));
 float x = r-front;
 float phase = x*(6.2831853/wavelength);
 float u = x/width;
 // A damped height packet (Gaussian * cosine). Its signed derivative bends
 // both sides of one crest in opposite directions; view, light and bank
 // colour determine whether that reads dark, bright, or almost invisible.
 float envelope = exp(-.5*u*u);
 float slope = envelope*(-sin(phase)-cos(phase)*u*wavelength/(6.2831853*width));
 float onset = smoothstep(0.0,.048,age);
 float still = 1.0-smoothstep(.31,1.0,age);
 float inner = smoothstep(0.0,extent*.072,r);
 float shore_guard = 1.0-smoothstep(.78,1.0,length(from_hit)/extent);
 // Filter high-frequency crests in the aerial/grazing view. This is a
 // material slope only: no ALBEDO, ALPHA, EMISSION, or new screen copy.
 float resolved = 1.0-smoothstep(.23,.58,pixel_metres/wavelength);
 return trail + heading*slope*(.155*fishing_strength*onset*still*inner*shore_guard*resolved);
}