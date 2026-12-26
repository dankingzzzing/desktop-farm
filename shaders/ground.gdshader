shader_type spatial;
render_mode diffuse_lambert_wrap,specular_disabled;
#define MEADOW_INK
#include "res://shaders/meadow_common.gdshaderinc"
varying vec3 world;
varying float terrain_up;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;terrain_up=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;}
void fragment(){
 // Only scenic foothill vertices carry this optional second UV. Beyond the valley
 // we need a horizon, not each of the interactive near-field bed and rut textures.
 float far_air=(UV2.y>8.0)?clamp(UV2.x,0.0,1.0):0.0;
 float ridge=0.;
 if(far_air>0.){ridge=meadow_noise(world.xz*.046)*.68+meadow_noise(world.xz*.087)*.32;}
 vec3 far_tone=mix(vec3(.200,.278,.187),vec3(.268,.322,.301),ridge);
 far_tone=mix(far_tone,vec3(.301,.359,.348),smoothstep(15.,36.,world.y)*.47);
 if(far_air>=.999){ALBEDO=far_tone;ROUGHNESS=1.;AO=1.;}else{
 // Use the actual rolling terrain normal, not the decorative colour field's RGB.
 float pixel_span=max(length(dFdx(world.xz)),length(dFdy(world.xz)));
 float near_paper=1.-smoothstep(.012,.06,pixel_span);
 vec2 fibre=mat2(vec2(.92,.39),vec2(-.39,.92))*world.xz;
 float stipple=(meadow_noise(fibre*vec2(19.,31.))-.5)*.039*near_paper;
 float road_distance=road_edge(world.xz);
 ALBEDO=meadow_color_at(world,road_distance)*(1.02+stipple);
 // Exposed mineral shoulders belong only to steep stream banks, rather than
 // painting dark circles over the meadow or changing its shared normals.
 float bank_distance=stream_shore(world.xz);
 float road_surface=1.-smoothstep(-.08,.10,road_distance);
 float valley_face=(1.-smoothstep(.38,.72,terrain_up))*smoothstep(.18,.52,bank_distance)*(1.-smoothstep(1.35,2.0,bank_distance))*(1.-road_surface);
 vec3 mineral=vec3(.27,.258,.195)*(.93+meadow_noise(world.xz*18.)*.10);
 ALBEDO=mix(ALBEDO,mineral,valley_face*.82);
 // Highland country: the ring of mountains added beyond the meadow. Altitude
 // alone drives it, so the farm at 0..4.5 m keeps its accepted palette.
 float highland=smoothstep(5.4,11.0,world.y);
 if(highland>0.0){
  float bare=1.0-smoothstep(.62,.92,terrain_up);
  float grain=meadow_noise(world.xz*7.0)*.5+meadow_noise(world.xz*23.0)*.5;
  vec3 stone=mix(vec3(.315,.305,.283),vec3(.375,.368,.352),grain);
  vec3 sod=mix(meadow_dark.rgb*1.08,meadow_light.rgb*.96,grain);
  // alpine turf holds well up the shoulders; only true cliffs go bare
  float verdant=smoothstep(.26,.62,terrain_up)*(1.0-smoothstep(17.0,25.0,world.y)*.55);
  vec3 high=mix(stone,sod,verdant);
  high=mix(high,stone,smoothstep(.62,.94,bare)*.80);
  ALBEDO=mix(ALBEDO,high,highland*.92);
  // snow settles only on the highest, flattest ground
  float snow=smoothstep(24.0,32.0,world.y)*(1.0-smoothstep(.80,.97,bare))*smoothstep(.28,.62,terrain_up);
  ALBEDO=mix(ALBEDO,vec3(.885,.905,.915)*(.97+grain*.03),snow*.90);
 }
 vec4 habitat=habitat_at(world.xz);vec4 craft=craft_at(world.xz);
 float grain_height=(meadow_noise(fibre*vec2(16.,23.))-.5)*.0011*(habitat.r+habitat.b);
 float dents=craft.r*.006+craft.g*.004;
 // Fade only the grain gradient. Differentiating a derivative-based fade
 // would give undefined second-order derivatives at grazing angles.
 vec2 slope=vec2(dFdx(grain_height),dFdy(grain_height))*near_paper-vec2(dFdx(dents),dFdy(dents));
 slope*=mix(.18,1.,smoothstep(-.02,.30,bank_distance));
 vec3 dp1=dFdx(VERTEX),dp2=dFdy(VERTEX);vec3 r1=cross(dp2,NORMAL),r2=cross(NORMAL,dp1);
 float det=dot(dp1,r1);
 if(abs(det)>.0000001)NORMAL=normalize(abs(det)*NORMAL-sign(det)*(slope.x*r1+slope.y*r2));
 ROUGHNESS=mix(mix(1.0,.63,wetness*max(habitat.r,craft.r)),mix(mix(.99,.72,wetness),mix(.93,.65,wetness),home_court_mask(world.xz)),road_surface);
 AO=mix(1.0-craft.a*.22,1.0,road_surface);
 ALBEDO=mix(ALBEDO,far_tone,far_air);
 }
}
