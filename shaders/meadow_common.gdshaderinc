uniform float breeze_time = 0.0;
uniform vec4 meadow_dark : source_color = vec4(.24,.40,.25,1.0);
uniform vec4 meadow_light : source_color = vec4(.49,.65,.31,1.0);
uniform sampler2D painter_field : filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_wear : filter_linear, repeat_disable;
uniform vec4 wear_bounds = vec4(-22.0,-17.0,44.0,34.0);
uniform sampler2D compact_public_road : hint_default_white,filter_linear,repeat_disable;
uniform vec4 compact_public_bounds;
uniform sampler2D compact_field_road : hint_default_white,filter_linear,repeat_disable;
uniform vec4 compact_field_bounds;
uniform vec4 home_court_limits = vec4(0.0);
uniform vec4 field_envelopes[6];
uniform vec4 forge_path[6];
uniform int forge_path_count=0;
uniform float forge_path_half = .60;
uniform vec4 forge_apron = vec4(7.82,14.45,1.02,1.52);
uniform vec4 public_street;
uniform float public_street_half;
uniform vec4 reclaimed_path[3];
uniform float reclaimed_path_half;
uniform vec4 pickup_bay;
uniform sampler2D service_road_field : hint_default_white,filter_linear,repeat_disable;
uniform vec4 service_road_bounds;
uniform vec4 pickup_drive;
uniform float pickup_drive_half;

float linked_road(vec2 p,vec4 segment,float half_width){
 vec2 span=segment.zw-segment.xy;
 float t=clamp(dot(p-segment.xy,span)/max(dot(span,span),.001),0.,1.);
 return length(p-segment.xy-span*t)-half_width;
}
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
uniform vec4 pasture_paths[32];
uniform float pasture_half_widths[32];
uniform int pasture_path_count=0;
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
 for(int i=0;i<6;i++){
  vec4 rect=field_envelopes[i];
  if(rect.z>0.0){
   vec2 edge=abs(p-rect.xy)-rect.zw;
   field*=smoothstep(-.04,.12,max(edge.x,edge.y));
  }
 }
 for(int i=0;i<relocated_ground_count;i++){
  vec4 rect=relocated_ground[i];
  vec2 edge=abs(p-rect.xy)-rect.zw;
  field*=smoothstep(-.10,.18,max(edge.x,edge.y));
 }
 if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))return field;
 return texture(ground_wear,uv).a*field;
}
float compact_field_edge(vec2 p){
 if(compact_field_bounds.z<=0.0)return .5;
 vec2 uv=(p-compact_field_bounds.xy)/compact_field_bounds.zw;
 if(any(lessThan(uv,vec2(0.)))||any(greaterThanEqual(uv,vec2(1.))))return .5;
 return texture(compact_field_road,uv).r-.5;
}
float road_edge(vec2 p){
 float edge=compact_field_edge(p);
 if(compact_public_bounds.z>0.0){
  vec2 uv=(p-compact_public_bounds.xy)/compact_public_bounds.zw;
  if(all(greaterThanEqual(uv,vec2(0.)))&&all(lessThan(uv,vec2(1.))))
   edge=min(edge,texture(compact_public_road,uv).r-.5);
 }
 // Physical freight road mask is the service-road owner's exact authored
 // circuit, enabled/disabled together with its mesh and NavigationRegion.
 if(service_road_bounds.z>0.0 && all(greaterThanEqual(p,service_road_bounds.xy)) && all(lessThan(p,service_road_bounds.xy+service_road_bounds.zw))) {
  edge=min(edge,texture(service_road_field,(p-service_road_bounds.xy)/service_road_bounds.zw).r-.5);
 }
 return edge;
}
vec4 meadow_field(vec3 p){return texture(painter_field,p.xz*.043+vec2(.17,.29));}
vec3 meadow_normal(vec3 p){return normalize(meadow_field(p).rgb*2.0-1.0);}
float meadow_hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
// Hash integer corners before interpolation. Adjacent cells must agree on
// their shared colour even if a driver fuses the neighbouring float ops.
// meadow_hash stays independent: it also controls the existing grass layout.
float meadow_noise(vec2 p){
 uvec2 cell=uvec2(ivec2(floor(p)));
 uint x=1597334677u;
 uint y=3812015801u;
 uvec4 k=uvec4(cell.x*x+cell.y*y)+uvec4(0u,x,y,x+y);
 k=(k^(k>>uvec4(16u)))*2246822519u;
 k=(k^(k>>uvec4(13u)))*3266489917u;
 vec4 corner=vec4(k>>uvec4(8u))*(1./16777216.);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 vec2 stripe=mix(corner.xz,corner.yw,f.x);
 return mix(stripe.x,stripe.y,f.y);
}
float turned_soil(vec2 p,int index,float grit){
 vec4 bed=cultivated_beds[index];float angle=cultivated_yaws[index];
 vec2 d=p-bed.xy;
 vec2 q=vec2(cos(angle)*d.x-sin(angle)*d.y,sin(angle)*d.x+cos(angle)*d.y)/max(bed.zw,vec2(.2));
 vec2 edge=abs(q)-vec2(.76,.81);
 float distance=length(max(edge,vec2(0.)))+min(max(edge.x,edge.y),0.)-.09;
 return 1.-smoothstep(-.02,.17,distance+(grit-.5)*.045);
}
// World-locked gouache. Grass blades and soil share the same washes; only the
// solid surface takes the fine pencil marks (no crawling ink on moving tips).
#ifdef MEADOW_INK
uniform vec4 cart_lane;
uniform vec4 cross_lane;
float leaf_stroke(vec2 p,float tilt,float aa){
 // One tapered nib, bent at its tip. Units are fractions of a scatter cell.
 float t=clamp(p.y,0.,1.);
 float width=(1.-.35*t)*(1.-t*t)*.14;
 return (1.-smoothstep(width-aa,width+aa,abs(p.x-t*(tilt+.30*t))))*
        smoothstep(-aa,aa,p.y)*(1.-smoothstep(.92-aa,1.+aa,p.y));
}
vec3 meadow_ink(vec2 axes,float px){
 // Randomise both the centre and the hand; keep each silhouette inside its
 // own cell. Far away / at grazing angles dissolve into just the colour wash.
 float detail=1.-smoothstep(.012,.048,px);
 if(detail<=0.)return vec3(0.);
 vec2 cell=axes*1.54;
 vec2 id=floor(cell);
 float pick=meadow_hash(id+vec2(71.,-4.));
 if(pick<.56)return vec3(0.);
 vec2 seed=vec2(meadow_hash(id),meadow_hash(id+vec2(19.,81.)));
 vec2 d=fract(cell)-.5-(seed-.5)*.48;
 float size=mix(.105,.176,fract(pick*9.));
 vec2 q=d/size;
 q.y=.41-q.y;
 q.x*=(seed.y<.5?-1.:1.);
 float aa=clamp(px*.95/size,.025,.33);
 float blades=max(leaf_stroke(q,.20,aa),leaf_stroke(vec2(q.x+.15,q.y*1.37),-.84,aa));
 if(seed.x>.53)blades=max(blades,leaf_stroke(vec2(q.x-.20,q.y*1.72),.64,aa));
 // The same scatter in the road is a broken chip or a shorter dash with
 // a neighbouring crumb, rather than another painted grass stem.
 vec2 chip=d/size;
 chip.x*=seed.x<.5?-1.:1.;
 chip.y+=chip.x*(seed.y-.5)*1.4;
 chip.y*=.97+.66*seed.x;
 float broken=length(chip*vec2(.66,1.))+.21*clamp(chip.y*chip.x,-.5,.5);
 float dark=1.-smoothstep(.29-aa,.38+aa,broken);
 float fleck=1.-smoothstep(.12-aa,.17+aa,length((chip-vec2(-.12,-.075))*vec2(.57,1.)));
 float pair=1.-smoothstep(.10-aa,.16+aa,length((chip-vec2(.63,-.26))*vec2(.67,1.)));
 return vec3(blades,max(dark,pair*step(.53,seed.y)),fleck*dark)*detail;
}
#endif
// J21: the house has a carefully laid sandstone courtyard. Outside its
// thresholds a farm, forest and herding trail retain natural compacted earth.
// Both finishes use the same world road boundary; the mask only selects
// a material, never introduces a new path or intrudes upon the owner's tiles.
float court_bank(vec2 p){
 vec2 sides=max(home_court_limits.xy-p,p-home_court_limits.zw);
 return max(sides.x,sides.y);
}
float home_court_mask(vec2 p){
 if(home_court_limits.z<=home_court_limits.x)return 0.;
 // Final hand-set course settles into earth on its INNER side. No cobbles
 // bleed out into the farming, pasture or forest paths.
 return 1.-smoothstep(-.115,0.,court_bank(p));
}
vec3 unified_earth_surface(vec2 position_xz,float edge,vec3 meadow,float pixel){
 // Fine, stable aggregate rather than large cloudy spots. Stones are inset
 // pigment in the dirt, not new objects or a repeating grid of road decals.
 vec2 axes=mat2(vec2(.891,.454),vec2(-.454,.891))*position_xz;
 float wash=meadow_noise(axes*vec2(.95,1.7)+vec2(24.7,18.4));
 float crumbs=meadow_noise(axes*vec2(9.5,15.)+vec2(7.1,-2.6));
 vec3 earth=mix(vec3(.370,.279,.186),vec3(.437,.336,.226),wash);
 vec2 cell=axes*vec2(15.,20.);
 vec2 id=floor(cell);
 float seed=meadow_hash(id+vec2(81.,39.));
 vec2 centre=vec2(.25+.5*fract(seed*57.7),.25+.5*fract(seed*17.1));
 vec2 peb=(fract(cell)-centre)*vec2(1.,1.25);
 peb.x+=peb.y*(seed-.5);
 float radius=.08+.10*fract(seed*11.83);
 // Pixel footprint is evaluated before any road/grass material branches.
 float aa=clamp(pixel*15.,.025,.22);
 float grit=(1.-smoothstep(radius-aa,radius+aa,length(peb)))*smoothstep(.51,.73,seed)*(1.-smoothstep(.015,.055,pixel));
 // Mixed chips have a quiet, earth-coloured rim; avoid bright polka dots
 // driving attention away from doorways and the actual material join.
 float pigment=mix(-.21,.19,fract(seed*39.7));
 earth+=vec3(.059,.050,.037)*(crumbs-.5)+earth*(pigment+.035*clamp(-peb.y*8.,-1.,1.))*grit;
 // The firm centre ends in an uneven, roughly palm-width trodden shoulder.
 // Pigment can fade at its margin; the route/footfalls keep their exact width.
 float shoulder=edge+(wash-.5)*.085+(crumbs-.5)*.057;
 float fringe=smoothstep(-.21,.08,shoulder);
 vec3 shoulder_colour=mix(earth,meadow,.33)+vec3(.014,.011,.005)*crumbs;
 earth=mix(earth,shoulder_colour,fringe);
 earth*=1.-wetness*.26;
 float soft=1.-smoothstep(-.095,.112,shoulder);
 float broken=1.-smoothstep(-.028,.044,shoulder+(crumbs-.5)*.077);
 return mix(meadow,earth,mix(soft,broken,.48));
}
vec3 unified_road_surface(vec2 position_xz,float pixel_span,float edge,vec3 meadow){
 const float tile_size=.75;
 vec2 cell=position_xz/tile_size+.5;
 vec2 id=floor(cell);
 vec2 tile_local=fract(cell)-.5;
 float pick=meadow_hash(id+vec2(23.7,-9.2));
 // Two existing noise samples: stone-scale bedding and fine mineral grains.
 // Their low-frequency part softly mottles each dressed face. The same
 // samples produce sparse chipped arrises instead of a perfectly moulded grid.
 float broad=meadow_noise(position_xz*vec2(3.8,5.7)+vec2(8.2,3.4));
 float grain=meadow_noise(position_xz*20.0);
 float corner=.033;
 vec2 q=abs(tile_local)-(vec2(.490)-corner);
 float slab=(length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-corner)*tile_size;
 float chip=smoothstep(.62,.84,broad)*smoothstep(.56,.82,grain);
 slab+=(broad-.5)*.008+chip*.010;
 float aa=clamp(pixel_span*.62,.0035,.07);
 float tile_detail=1.-smoothstep(.070,.32,pixel_span);
 float fine_detail=1.-smoothstep(.020,.075,pixel_span);
 float face=1.-smoothstep(-aa,aa,slab);
 float bevel=1.-smoothstep(.007+aa,.019+aa,abs(slab+.016));
 // Natural warm grey sandstone: subtle variation between slabs, with a
 // clearly visible cloudy mineral pattern even under diffuse midday light.
 float mineral=smoothstep(.23,.78,broad*.85+grain*.15);
 vec3 face_color=mix(vec3(.358,.326,.267),vec3(.442,.409,.333),pick);
 face_color*=.90+.20*mineral;
 face_color+=vec3(.064,.052,.040)*(grain-.5)*fine_detail;
 vec3 grout=vec3(.338,.309,.249);
 vec3 stone=mix(grout,face_color,face);
 stone+=vec3(.041,.036,.027)*bevel*face*clamp(-tile_local.y-tile_local.x*.37,-1.,1.)*tile_detail;
 stone=mix(vec3(.402,.369,.300),stone,tile_detail);
 // A flush, staggered row of short dressed headers finishes the laid slabs.
 // It only exists where the actual road intersects the courtyard boundary.
 // Chips and shallow bedding remain within this row, not a ruler-straight decal.
 vec2 sides=max(home_court_limits.xy-position_xz,position_xz-home_court_limits.zw);
 float lip=-max(sides.x,sides.y);
 if(lip>=0. && lip<.35){
  float across=sides.x>sides.y?position_xz.y:position_xz.x;
  float u=across/.375+.5;
  float k=meadow_hash(vec2(floor(u),sides.x>sides.y?41.:62.));
  float inner=.292+.028*(k-.5);
  vec2 hq=abs(vec2((fract(u)-.5)*.375,lip-(inner+.018)*.5))-vec2(.181,(inner-.018)*.5-.007);
  float hd=length(max(hq,vec2(0.)))+min(max(hq.x,hq.y),0.)-.003+(grain-.5)*.007;
  float header_face=1.-smoothstep(-aa,aa,hd);
  vec3 header=mix(vec3(.350,.300,.223),vec3(.414,.368,.284),k);
  header*=.91+.19*mineral;
  vec3 dressed=mix(vec3(.315,.258,.175),header,header_face);
  dressed+=vec3(.031,.025,.016)*header_face*(1.-smoothstep(.011,.028,abs(hd+.012)))*fine_detail;
  float remaining=1.-smoothstep(inner+.002,inner+.028,lip);
  stone=mix(stone,dressed,remaining*tile_detail);
 }
 // A narrow, continuous joint where paving meets the bank, never a second
 // wider road shadow. When a route joins another, the union has no seam.
 float border=1.-smoothstep(.018,.060,abs(edge+.055));
 stone=mix(stone,vec3(.337,.309,.242),border*.36*tile_detail);
 stone*=1.-wetness*.25;
 float coverage=1.-smoothstep(-.045,.035,edge);
 return mix(meadow,stone,coverage);
}
vec3 meadow_color_at(vec3 p,float distance){
 float px=max(length(dFdx(p.xz)),length(dFdy(p.xz)));
 // Overlapping cool and warm cut-paper shapes, not an all-screen tint.
 vec2 axes=mat2(vec2(.839,.545),vec2(-.545,.839))*p.xz;
 float daub=meadow_noise(axes*vec2(1.3,2.3)+vec2(8.,3.));
 float tooth=meadow_noise(axes*vec2(6.1,9.7));
 float sweep=meadow_noise(p.xz*vec2(.44,.32)+vec2(3.7,1.3));
 float bloom=meadow_noise(axes*vec2(.31,.55))*.56+sweep*.16+daub*.19+tooth*.09;
 float cool=1.-smoothstep(.27,.46,bloom);
 float sun=smoothstep(.535,.738,bloom);
 float patches=.50+(meadow_field(p).a-.5)*.21+daub*.048+tooth*.022;
 vec3 grass=mix(meadow_dark.rgb,meadow_light.rgb,patches+sun*.21-cool*.16);
 grass*=vec3(.90,1.09,1.035);
 grass=mix(grass,grass*vec3(.76,.99,1.26),cool);
 grass=mix(grass,grass*vec3(1.11,1.03,.89),sun);
#ifdef MEADOW_INK
 vec3 pen=meadow_ink(axes,px);
 grass*=1.+pen.x*mix(-.30,.45,smoothstep(.42,.57,bloom));
#endif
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
 ground*=1.0-craft.g*.18-craft.a*.09;
 for(int section=0;section*6<cultivated_count;section++){
  vec4 bounds=cultivated_regions[section];
  if(any(lessThan(p.xz,bounds.xy))||any(greaterThan(p.xz,bounds.zw)))continue;
  float soil_grit=meadow_noise(p.xz*34.);
  float spill=0.0;
  for(int i=0;i<6 && section*6+i<cultivated_count;i++)spill=max(spill,turned_soil(p.xz,section*6+i,soil_grit));
  ground=mix(ground,vec3(.234,.156,.088)*(.93+soil_grit*.10),spill*.78*smoothstep(-.025,.11,compact_field_edge(p.xz)));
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
 // Apply the two deliberate finishes last. Shared SDF width and wet
 // response always remain; only at a courtyard threshold do materials meet.
 if(distance<.19){
  float stone_zone=home_court_mask(p.xz);
  if(stone_zone<=0.){
   ground=unified_earth_surface(p.xz,distance,ground,px);
  }else{
   vec3 stone=unified_road_surface(p.xz,px,distance,ground);
   ground=stone_zone>=1.?stone:mix(unified_earth_surface(p.xz,distance,ground,px),stone,stone_zone);
  }
 }
 return ground;
}
vec3 meadow_color(vec3 p){return meadow_color_at(p,road_edge(p.xz));}
