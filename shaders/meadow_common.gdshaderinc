uniform float breeze_time = 0.0;
uniform vec4 meadow_dark : source_color = vec4(.24,.40,.25,1.0);
uniform vec4 meadow_light : source_color = vec4(.49,.65,.31,1.0);
uniform sampler2D painter_field : filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_wear : filter_linear, repeat_disable;
uniform vec4 wear_bounds = vec4(-22.0,-17.0,44.0,34.0);
uniform sampler2D road_distance : filter_linear, repeat_disable;
uniform vec4 forge_path[6];
uniform float forge_path_half = .60;
uniform vec4 forge_apron = vec4(7.82,14.45,1.02,1.52);
uniform float wetness = 0.0;
uniform vec4 cultivated_beds[36];
uniform float cultivated_yaws[36];
uniform vec4 cultivated_regions[6];
uniform int cultivated_count = 12;
uniform vec4 relocated_ground[15];
uniform int relocated_ground_count=0;
uniform vec2 pig_wallow_shift;
uniform vec2 hen_yard_shift;
uniform vec2 garden_shift;
uniform vec4 field_paths[8];
uniform vec4 outpost_paths[9];
// World-space habitat data follows paths, buildings, pens and tree roots.
uniform sampler2D ground_habitat : filter_linear_mipmap,repeat_disable;
uniform sampler2D ground_craft : filter_linear_mipmap,repeat_disable;
vec4 habitat_at(vec2 p){return texture(ground_habitat,(p-vec2(-27.,-29.))/vec2(47.,44.));}
vec4 craft_at(vec2 p){return texture(ground_craft,(p-vec2(-27.,-29.))/vec2(47.,44.));}
uniform vec2 pond_centre=vec2(-12.2,4.1);
uniform vec2 pond_radii=vec2(3.25,3.40);
uniform sampler2D pond_distance : filter_linear,repeat_disable;
uniform sampler2D stream_field : filter_linear,repeat_disable;
uniform sampler2D inlet_field : filter_linear,repeat_disable;
// The wilderness lake: same analytic outline as wilds_terrain.gd, so the bed
// pigment follows the actual water edge instead of a second approximation.
uniform vec2 lake_centre=vec2(-12.0,-38.0);
uniform vec3 lake_axes=vec3(34.0,13.5,-0.10);
uniform vec4 wilds_trails[12];
float trail_distance(vec2 p) {
 if(p.y>-4.8)return 6.0;
 float nearest=6.0;
 for(int i=0;i<12;i++){
  vec4 segment=wilds_trails[i];
  vec2 span=segment.zw-segment.xy;
  float u=clamp(dot(p-segment.xy,span)/max(dot(span,span),.001),0.,1.);
  nearest=min(nearest,length(p-segment.xy-u*span));
 }
 return nearest;
}
float lake_distance(vec2 p){
 vec2 d=p-lake_centre;
 if(abs(d.x)>43.0||abs(d.y)>22.0)return 30.0;
 float th=atan(d.y,d.x);
 float phi=th-lake_axes.z;
 float span=1.0/sqrt(pow(cos(phi)/lake_axes.x,2.0)+pow(sin(phi)/lake_axes.y,2.0));
 span*=1.0+0.085*sin(3.0*th+1.1)+0.042*sin(5.0*th-0.4)+0.022*sin(7.0*th+2.2);
 return length(d)-span;
}
float inlet_shore(vec2 p){vec2 uv=(p-vec2(-18.,-2.5))/vec2(7.,6.);if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))return 2.;return (texture(inlet_field,uv).r-.5)*4.;}
float stream_shore(vec2 p){vec2 uv=(p-vec2(-26.0,-30.0))/vec2(15.0,34.0);if(any(lessThan(uv,vec2(0.0)))||any(greaterThan(uv,vec2(1.0))))return inlet_shore(p);return min((texture(stream_field,uv).r-.5)*4.0,inlet_shore(p));}
float stream_bed_presence(vec2 p){
 // The local inlet field ends inside the pond. Blend its pigment as well as
 // its excavation, so a rectangular sand/stone boundary cannot show through.
 float influence=0.;
 vec2 uv=(p-vec2(-26.,-30.))/vec2(15.,34.);
 if(all(greaterThanEqual(uv,vec2(0.)))&&all(lessThanEqual(uv,vec2(1.)))){
  vec2 edge=min(uv,1.-uv)*vec2(15.,34.);
  float d=(texture(stream_field,uv).r-.5)*4.;
  influence=(1.-smoothstep(-.12,.40,d))*smoothstep(0.,.90,min(edge.x,edge.y));
 }
 uv=(p-vec2(-18.,-2.5))/vec2(7.,6.);
 if(all(greaterThanEqual(uv,vec2(0.)))&&all(lessThanEqual(uv,vec2(1.)))){
  vec2 edge=min(uv,1.-uv)*vec2(7.,6.);
  float d=(texture(inlet_field,uv).r-.5)*4.;
  influence=max(influence,(1.-smoothstep(-.12,.40,d))*smoothstep(0.,.90,min(edge.x,edge.y)));
 }
 return influence;
}
float pond_shore(vec2 p){vec2 uv=(p-vec2(-17.2,-.70))/vec2(9.60);if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))return 2.5;return (texture(pond_distance,uv).r-.5)*5.0;}
float vegetation_amount(vec2 p){
 vec2 uv=(p-wear_bounds.xy)/wear_bounds.zw;
 float field=smoothstep(.045,.34,stream_shore(p));
 for(int i=0;i<relocated_ground_count;i++){
  vec4 rect=relocated_ground[i];
  vec2 edge=abs(p-rect.xy)-rect.zw;
  field*=smoothstep(-.10,.18,max(edge.x,edge.y));
 }
 if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))return field;
 return texture(ground_wear,uv).a*field;
}
float road_edge(vec2 p){
 vec2 uv=(p-vec2(-16.5,-13.2))/vec2(33.0,26.4);
 float edge=.4;
 if(all(greaterThanEqual(uv,vec2(0.)))&&all(lessThanEqual(uv,vec2(1.))))edge=(texture(road_distance,uv).r-.5)*.8;
 if(dot(garden_shift,garden_shift)>.001){
  vec4 garden=vec4(8.75,-3.45,16.20,7.55);
  if(all(greaterThanEqual(p,garden.xy))&&all(lessThanEqual(p,garden.zw)))edge=.4;
  vec2 local=p-garden_shift;
  if(all(greaterThanEqual(local,garden.xy))&&all(lessThanEqual(local,garden.zw))){
   edge=(texture(road_distance,(local-vec2(-16.5,-13.2))/vec2(33.0,26.4)).r-.5)*.8;
  }
 }
 if(p.x>15.65&&p.x<33.92&&p.y>-1.35&&p.y<5.4){
  for(int i=0;i<8;i++){
   vec4 path=field_paths[i];
   vec2 q=abs(p-path.xy)-path.zw;
   edge=min(edge,max(q.x,q.y));
  }
 }
 if(p.x>16.45&&p.x<27.70&&p.y>-8.70&&p.y<13.78){
  for(int i=0;i<9;i++){
   vec4 segment=outpost_paths[i];
   vec2 span=segment.zw-segment.xy;
   float t=clamp(dot(p-segment.xy,span)/max(dot(span,span),.001),0.,1.);
   edge=min(edge,length(p-segment.xy-span*t)-.39);
  }
 }
 if(p.x<6.42||p.x>9.8||p.y<6.72||p.y>16.24)return edge;
 for(int i=0;i<6;i++){
  vec4 segment=forge_path[i];
  vec2 span=segment.zw-segment.xy;
  float u=clamp(dot(p-segment.xy,span)/max(.001,dot(span,span)),0.0,1.0);
  edge=min(edge,length(p-segment.xy-span*u)-forge_path_half);
 }
 edge=min(edge,(length((p-forge_apron.xy)/forge_apron.zw)-1.0)*forge_apron.z);
 return edge;
}
vec4 meadow_field(vec3 p){return texture(painter_field,p.xz*.043+vec2(.17,.29));}
vec3 meadow_normal(vec3 p){return normalize(meadow_field(p).rgb*2.0-1.0);}
float meadow_hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float meadow_noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(meadow_hash(i),meadow_hash(i+vec2(1,0)),f.x),mix(meadow_hash(i+vec2(0,1)),meadow_hash(i+vec2(1,1)),f.x),f.y);
}
float turned_soil(vec2 p,int index,float grit){
 vec4 bed=cultivated_beds[index];float angle=cultivated_yaws[index];
 vec2 d=p-bed.xy;
 vec2 q=vec2(cos(angle)*d.x-sin(angle)*d.y,sin(angle)*d.x+cos(angle)*d.y)/max(bed.zw,vec2(.2));
 vec2 edge=abs(q)-vec2(.86,.91);
 float distance=length(max(edge,vec2(0.)))+min(max(edge.x,edge.y),0.)-.09;
 return 1.-smoothstep(-.02,.17,distance+(grit-.5)*.045);
}
vec3 meadow_color(vec3 p){
 // Large-scale pigment changes are deliberately quiet; real geometry and shadows
 // provide the volumes, while sub-metre details carry the surface information.
 float patches=.49+(meadow_field(p).a-.5)*.10;
 float middle=meadow_noise(p.xz*2.8)*.028+meadow_noise(p.xz*9.0)*.016;
 vec3 grass=mix(meadow_dark.rgb,meadow_light.rgb,patches+middle);
 vec2 wear_uv=(p.xz-wear_bounds.xy)/wear_bounds.zw;
 float wear=0.0;
 float mud=0.0;
 float sand=0.0;
 if(all(greaterThanEqual(wear_uv,vec2(0.0))) && all(lessThanEqual(wear_uv,vec2(1.0)))){
  vec3 marks=texture(ground_wear,wear_uv).rgb;
  wear=marks.r;
  mud=marks.g;
  sand=marks.b;
 }
 if(dot(pig_wallow_shift,pig_wallow_shift)>.001){
  vec2 q=p.xz-pig_wallow_shift;
  float d=length((q-vec2(1.65,-3.55))/vec2(.79,.89));
  mud=1.0-smoothstep(.80,1.12,d*(1.0+.035*sin(q.x*4.1-q.y*3.0)));
 }
 if(dot(hen_yard_shift,hen_yard_shift)>.001){
  vec2 q=p.xz-hen_yard_shift;
  float d=length((q-vec2(2.75,3.75))/vec2(1.18,.85));
  sand=1.0-smoothstep(.80,1.01,d*(1.0+.11*sin(q.x*4.3+q.y*3.7)+.06*sin(q.x*8.7-q.y*6.2)));
 }
 vec4 habitat=habitat_at(p.xz);
 vec4 craft=craft_at(p.xz);
 float loam_grain=meadow_noise(p.xz*43.0);
 float local_wear=smoothstep(.24,.88,wear)*(.70+.30*meadow_noise(p.xz*8.));
 vec3 ground=mix(grass,vec3(.295,.264,.184),local_wear*.28);
 float worn=smoothstep(.17,.84,habitat.r+(meadow_noise(p.xz*15.)-.5)*.15);
 ground=mix(ground,vec3(.33,.295,.196)*(.96+loam_grain*.10),worn*.62);
 ground=mix(ground,vec3(.258,.229,.150),smoothstep(.15,.90,habitat.b)*.36);
 ground=mix(ground,vec3(.39,.39,.29),habitat.g*.75);
 ground=mix(ground,vec3(.275,.335,.15),habitat.a*.12);
 ground=mix(ground,vec3(.345,.273,.185)*(.96+loam_grain*.08),mud*.70);
 float pond_floor=pond_shore(p.xz);
 ground=mix(vec3(.195,.185,.120),ground,smoothstep(-.35,.24,pond_floor));
 float bank=(1.0-smoothstep(.04,.25,pond_floor))*smoothstep(-.12,.02,pond_floor);
 ground=mix(ground,vec3(.25,.228,.155),bank*.40);
 // Lake bed: pale pebbles in the shallows, quiet blue-grey silt in the deep,
 // so clear water has something to show through it.
 float lake_floor=lake_distance(p.xz);
 float lake_deep=1.0-smoothstep(-3.4,-0.20,lake_floor);
 vec3 lake_bed=mix(vec3(.44,.415,.305),vec3(.215,.265,.270),lake_deep);
 ground=mix(ground,lake_bed,1.0-smoothstep(-.10,.30,lake_floor));
 float lake_bank=(1.0-smoothstep(.02,.55,lake_floor))*smoothstep(-.34,.03,lake_floor);
 ground=mix(ground,vec3(.355,.325,.235),lake_bank*.45);
 float trail=trail_distance(p.xz)+(meadow_noise(p.xz*4.3)-.5)*.20;
 float tread=(1.0-smoothstep(.39,.79,trail))*smoothstep(.1,.45,lake_floor)*smoothstep(.25,.75,stream_shore(p.xz));
 ground=mix(ground,vec3(.46,.371,.235)*(.86+.19*loam_grain),tread*.92);
 vec3 sand_colour=vec3(.43,.341,.205)*(.93+.12*meadow_noise(p.xz*36.));
 ground=mix(ground,sand_colour,sand*.92);
 float stream_edge=stream_shore(p.xz);
 // Bed stones carry the large forms. Low-contrast crossed pigment scales
 // prevent the old 8-per-metre value field reading as a square waffle grid.
 vec2 gravel_axes=mat2(vec2(.83,.56),vec2(-.56,.83))*p.xz;
 float river_gravel=meadow_noise(gravel_axes*43.0)*.025+meadow_noise(p.xz*71.0)*.014;
 float river_presence=stream_bed_presence(p.xz);
 ground=mix(ground,mix(vec3(.27,.253,.182),vec3(.205,.225,.167),meadow_noise(p.xz*2.1))+vec3(river_gravel*.8),river_presence);
 float wet_bank=(1.-smoothstep(.07,.38,stream_edge))*smoothstep(-.04,.055,stream_edge);
 ground=mix(ground,vec3(.25,.222,.160),wet_bank*(.40+meadow_noise(p.xz*17.)*.15)*smoothstep(-.30,.10,pond_floor));
 float silt=(1.-smoothstep(.02,.20,stream_edge))*smoothstep(-.24,-.10,stream_edge);
 ground=mix(ground,vec3(.35,.31,.22),silt*.30*river_presence);
 float distance=road_edge(p.xz);
 if(distance<.19){
  // Only change the visual edge; grass exclusion, navigation and the road's
  // shared distance map still use the exact original alignment.
  float wash=meadow_noise(p.xz*vec2(2.15,1.45)+vec2(24.7,18.4));
  float crumbs=meadow_noise(p.xz*8.9+vec2(7.1,-2.6));
  float fray=(wash-.5)*.166+(crumbs-.5)*.085;
  float edge=distance+fray*smoothstep(-.30,-.055,distance);
  float travelled=1.-smoothstep(-.084,.118,edge);
  float firm=(1.-smoothstep(-.28,-.047,edge))*(.64+.36*wash);
  float grit=meadow_noise(p.xz*vec2(47.,33.));
  float stones=pow(meadow_noise(p.xz*20.),6.);
  float rut=craft.r*(.65+wash*.35);
  vec3 loam=mix(vec3(.342,.270,.174),vec3(.418,.335,.226),smoothstep(.17,.83,wash));
  vec3 shoulder=mix(ground,loam,.60);
  vec3 soil=mix(shoulder,loam,.57+.43*firm)*(.93+grit*.14)+vec3(.075,.063,.041)*stones;
  soil*=1.-rut*.18;
  soil*=mix(1.,.68,wetness*(.68+.32*crumbs));
  ground=mix(ground,soil,travelled*.98);
 }
 ground*=1.0-craft.g*.18-craft.a*.09;
 for(int section=0;section*6<cultivated_count;section++){
  vec4 bounds=cultivated_regions[section];
  if(any(lessThan(p.xz,bounds.xy))||any(greaterThan(p.xz,bounds.zw)))continue;
  float soil_grit=meadow_noise(p.xz*34.);
  float spill=0.0;
  for(int i=0;i<6 && section*6+i<cultivated_count;i++)spill=max(spill,turned_soil(p.xz,section*6+i,soil_grit));
  ground=mix(ground,vec3(.234,.156,.088)*(.93+soil_grit*.10),spill*.78);
 }
 // Exposed alpine stone is painted into the actual raised terrain. This
 // shares the walking surface and cannot intersect a second thin rock plane.
 float cap=0.;
 cap=max(cap,1.-smoothstep(.88,.97,length((p.xz-vec2(-16.4,-18.5))/vec2(.68,.49))+(meadow_noise(p.xz*13.)-.5)*.13));
 cap=max(cap,1.-smoothstep(.88,.97,length((p.xz-vec2(-17.0,-19.25))/vec2(.57,.42))+(meadow_noise(p.xz*13.)-.5)*.13));
 cap=max(cap,1.-smoothstep(.88,.97,length((p.xz-vec2(-15.5,-18.9))/vec2(.49,.36))+(meadow_noise(p.xz*13.)-.5)*.13));
 float alpine_moss=smoothstep(.30,.67,meadow_noise(p.xz*5.3+vec2(19.,7.)));
 cap*=.30+.70*alpine_moss;
 ground=mix(ground,vec3(.285,.300,.225)*(.96+meadow_noise(p.xz*38.)*.08),cap*.78);
 return ground;
}
