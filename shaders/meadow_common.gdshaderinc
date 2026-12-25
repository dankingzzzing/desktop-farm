uniform float breeze_time = 0.0;
uniform vec4 meadow_dark : source_color = vec4(.24,.40,.25,1.0);
uniform vec4 meadow_light : source_color = vec4(.49,.65,.31,1.0);
uniform sampler2D painter_field : filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_wear : filter_linear, repeat_disable;
uniform vec4 wear_bounds = vec4(-22.0,-17.0,44.0,34.0);
uniform sampler2D road_distance : filter_linear, repeat_disable;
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
uniform vec4 service_loop_axis;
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
 if(p.x< -8.5&&p.x> -49.&&p.y> -16.5&&p.y<19.1){
  for(int i=0;i<pasture_path_count;i++)edge=min(edge,linked_road(p,pasture_paths[i],pasture_half_widths[i]));
 }
 if(reclaimed_path_half>0.0&&p.x>-1.6&&p.x<8.8&&p.y>10.6&&p.y<15.6){
  for(int i=0;i<3;i++)edge=min(edge,linked_road(p,reclaimed_path[i],reclaimed_path_half));
 }
 if(p.x>5.8&&p.x<12.0&&p.y>12.1&&p.y<30.3){
  edge=min(edge,linked_road(p,public_street,public_street_half));
  edge=min(edge,linked_road(p,pickup_drive,pickup_drive_half));
  vec2 bay=abs(p-pickup_bay.xy)-pickup_bay.zw;
  edge=min(edge,max(bay.x,bay.y));
 }
 if(service_road_bounds.z>0.0 && all(greaterThanEqual(p,service_road_bounds.xy)) && all(lessThan(p,service_road_bounds.xy+service_road_bounds.zw))) {
  edge=min(edge,texture(service_road_field,(p-service_road_bounds.xy)/service_road_bounds.zw).r-.5);
 }
 if(p.x< -14.||p.x>.6||p.y< -10.5||p.y> -4.8)return edge;
 for(int i=0;i<forge_path_count;i++){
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
 vec2 edge=abs(q)-vec2(.86,.91);
 float distance=length(max(edge,vec2(0.)))+min(max(edge.x,edge.y),0.)-.09;
 return 1.-smoothstep(-.02,.17,distance+(grit-.5)*.045);
}
// World-locked gouache. Grass blades and soil share the same washes; only the
// solid surface takes the fine pencil marks (no crawling ink on moving tips).
#ifdef MEADOW_INK
// Main and cross roads share the meadow surface. These bounds only grade the
// existing dirt, never the grass mask, walkable ground or a player's paving.
// Each vector = fixed centre line, half-width, start and end along the route.
uniform vec4 cart_lane;
uniform vec4 cross_lane;
// This visual region follows the repositionable garden. Expansion lanes
// use their actual existing rectangles; no duplicate layout/physics layer.
float garden_lane_tint(vec2 p){
 vec2 local=p-garden_shift;
 float home=smoothstep(8.56,9.04,local.x)*(1.-smoothstep(15.96,16.24,local.x));
 home*=smoothstep(-3.23,-2.91,local.y)*(1.-smoothstep(7.,7.47,local.y));
 if(p.x>15.7 && p.x<34. && p.y>-1.47 && p.y<5.55){
  float bed_lane=0.;
  for(int i=0;i<8;i++){
   vec4 path=field_paths[i];
   vec2 q=abs(p-path.xy)-path.zw;
   bed_lane=max(bed_lane,1.-smoothstep(-.04,.12,max(q.x,q.y)));
  }
  home=max(home,bed_lane);
 }
 return home;
}
vec3 crossroads(vec3 soil,vec2 p,float wash,float crumbs,float sweep,float px){
 vec2 d=p-vec2(cart_lane.x,cross_lane.x);
 float x=abs(d.x);
 float z=abs(d.y);
 if(x<cart_lane.y && p.y>cart_lane.z && p.y<cart_lane.w){
  // Twin pressed clay runs frame a broken camber. Taper near intersections
  // so the main lane reads as a continuous width, instead of painted rails.
  float run=min(p.y-cart_lane.z,cart_lane.w-p.y);
  float wheel=smoothstep(.0,1.2,run)*smoothstep(.56,1.34,z);
  float stripe=x/cart_lane.y;
  float rut_side=stripe-.55+(wash-.5)*.098;
  float press=(1.-smoothstep(.11,.32,abs(rut_side)))*(1.-smoothstep(.76,.98,stripe));
  float chalk=(1.-smoothstep(.075,.245,abs(rut_side-.155)));
  float island=abs(d.x/cart_lane.y+(sweep-.5)*.22+(wash-.5)*.14);
  float crown=(1.-smoothstep(.08,.38,island+(crumbs-.5)*.09))*smoothstep(.26,.67,sweep*.72+wash*.28);
  soil=mix(soil,soil*vec3(.83,.80,.78),press*wheel*.74);
  soil=mix(soil,soil*vec3(1.17,1.22,1.25),chalk*wheel*.76);
  // Keep the grassy crown cool without making it deeper than the pressed
  // wheel channels. A player reads the two grooves even in monochrome.
  soil=mix(soil,soil*vec3(.85,1.055,.78),crown*wheel);
 }
 if(z>=cross_lane.y || p.x<cross_lane.z || p.x>cross_lane.w)return soil;
 float ends=min(p.x-cross_lane.z,cross_lane.w-p.x);
 float tread=(1.-smoothstep(.56,1.,z/cross_lane.y))*smoothstep(.0,.63,ends);
 soil=mix(soil,soil*vec3(.90,.91,.95),tread);
 if(x>2.26 || px>=.14)return soil;
 // Sunk sandstone bridge in two offset courses. The soft raised bevel is
 // painted into the true surface; there's never geometry over the lane.
 vec2 grid=d/vec2(.52,cross_lane.y*.82)+vec2(.50,1.00);
 grid+=vec2((wash-.5)*.17,(sweep-.5)*.12)+(crumbs-.5)*.071;
 grid.x+=.47*mod(floor(grid.y),2.);
 vec2 tile=floor(grid);
 float pick=meadow_hash(tile+vec2(22.,7.));
 float angle=(pick-.5)*.37;
 vec2 q=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*(fract(grid)-.5);
 q.x+=q.y*(pick-.5)*.27;
 vec2 ext=abs(q)-vec2(.30+pick*.042,.29-pick*.026);
 float slab=length(max(ext,vec2(0.)))+min(max(ext.x,ext.y),0.)-.102;
 float aa=clamp(px*1.53,.012,.16);
 float face=1.-smoothstep(-aa,aa,slab);
 float bevel=1.-smoothstep(.015,.074+aa,abs(slab+.057));
 float contour=1.-smoothstep(.014,.033+aa,abs(slab+.004));
 float age=(1.-smoothstep(.70,1.91,x+(pick-.5)*.61))*tread*(1.-smoothstep(.049,.14,px));
 vec3 stone=mix(vec3(.379,.306,.211),vec3(.608,.529,.388),pick)*(.91+.15*wash+.04*crumbs);
 stone+=vec3(.143,.119,.075)*bevel*clamp(-q.y-q.x*.58,-1.,1.);
 return mix(soil,mix(soil*(.82-.09*contour),stone,face),age);
}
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
vec3 meadow_color(vec3 p){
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
 float px=max(length(dFdx(p.xz)),length(dFdy(p.xz)));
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
  // Pale sand and toast-coloured patches like imperfect overprinting.
  float grain=mix(.5,tooth,.68);
  float chips=smoothstep(.67,.74,crumbs*.38+wash*.62);
  float rut=craft.r*(.65+wash*.35);
  float stamp=smoothstep(.42,.53,wash*.78+crumbs*.22);
  vec3 loam=mix(vec3(.391,.255,.150),vec3(.463,.331,.195),stamp);
  vec3 shoulder=mix(ground,loam,.67);
  vec3 soil=mix(shoulder,loam,.57+.43*firm)*(.95+grain*.10)+vec3(.058,.050,.031)*chips;
  // Broken pencil where the road meets the verge. Derive both strokes
  // from the worn alignment so moved garden lanes carry their own edge.
  float pencil=(1.-smoothstep(.009,.049,abs(edge-.003)))*smoothstep(.19,.51,wash);
  float lip=(1.-smoothstep(.012,.057,abs(edge+.075)))*smoothstep(.38,.66,crumbs*.45+wash*.55);
  soil*=1.-rut*.18;
#ifdef MEADOW_INK
  float line_detail=1.-smoothstep(.027,.092,px);
  pencil*=line_detail;
  lip*=line_detail;
  float dust=1.-smoothstep(.006,.028,px);
  float flecks=meadow_noise(axes*vec2(16.,32.));
  soil*=1.+dust*(smoothstep(.72,.80,flecks)*.085-(1.-smoothstep(.15,.21,flecks))*.11);
  float accent=.48+.52*smoothstep(.18,.51,crumbs);
  soil*=1.-pen.y*accent*.19;
  soil+=pen.z*accent*vec3(.132,.113,.077);
  float garden_lane=garden_lane_tint(p.xz);
  float swept=(1.-smoothstep(-.24,.053,edge))*(.79+wash*.18);
  soil=mix(soil,mix(vec3(.414,.328,.206),vec3(.506,.422,.274),swept),garden_lane*.83);
  soil=crossroads(soil,p.xz,wash,crumbs,sweep,px);
#endif
  soil*=mix(1.,.68,wetness*(.68+.32*crumbs));
  // The pickup court is packed gravel, not a second copy of the field loam.
  // Narrow, interrupted wear bands follow the actual turning radius.
  if(service_road_bounds.z>0. && all(greaterThanEqual(p.xz,service_road_bounds.xy)) && all(lessThan(p.xz,service_road_bounds.xy+service_road_bounds.zw))){
   float sd=texture(service_road_field,(p.xz-service_road_bounds.xy)/service_road_bounds.zw).r-.5;
   float centre=abs(length(p.xz-vec2(clamp(p.x,service_loop_axis.x,service_loop_axis.y),service_loop_axis.z))-service_loop_axis.w);
   float wheel=(1.-smoothstep(.055,.19,abs(centre-.77)))*(.32+.68*smoothstep(.15,.78,wash));
   float grains=smoothstep(.60,.74,meadow_noise(p.xz*23.0));
#ifdef MEADOW_INK
   grains*=1.-smoothstep(.03,.105,px);
#endif
   // This is a working farm yard: compacted clay toward the hauling spur,
   // cooler coarse shoulder on the east turn, and cart/foot scuff by the
   // dispatch pallet. These are ground materials, not road lines or obstacles.
   float fieldgrain=meadow_noise(p.xz*vec2(.44,.31)+vec2(31.6,9.8));
   float braid=smoothstep(.12,.75,fieldgrain*.65+wash*.26+crumbs*.09);
   float shoulderwear=smoothstep(1.03,1.95,centre+(fieldgrain-.50)*.79);
   float settle=smoothstep(.31,.82,fieldgrain)*shoulderwear;
   float loading=1.-smoothstep(.28,1.28,length((p.xz-vec2(13.10,23.35))/vec2(3.40,1.42))+.20*(wash-.5));
   float exitsoil=1.-smoothstep(12.2,18.5,p.x+(fieldgrain-.5)*1.8);
   vec3 gravel=mix(vec3(.226,.174,.109),vec3(.388,.313,.203),braid);
   gravel=mix(gravel,vec3(.215,.221,.148)*(.90+.18*wash),settle*.78);
   gravel=mix(gravel,mix(vec3(.268,.174,.098),vec3(.335,.243,.146),wash),.54*exitsoil);
   gravel=mix(gravel,vec3(.191,.150,.108)*(.82+.40*wash),loading*.81);
   gravel+=grains*vec3(.055,.049,.033);
   gravel*=1.-(.15+.06*wetness)*wheel;
   gravel*=1.-wetness*(.19+.11*fieldgrain);
   // The whole banked turning envelope stays rollable but the unused
   // shoulders grow back into meadow. Derive both wheel lines from the
   // actual shortened path; junctions and loading pads stay hard-wearing.
   float irregular=(fieldgrain-.5)*.81+(sweep-.5)*.26;
   float treadblend=smoothstep(.29,.80,abs(centre-.72)+irregular);
   float middle=(1.-smoothstep(.23,.63,centre))*smoothstep(.31,.69,fieldgrain);
   float regrowth=max(treadblend*.95,middle*.73);
   // Bed-side lane stays a dependable swept work surface. Toward the far
   // meadow a hay cart only presses two broken, narrow wheel bands.
   float fieldside=smoothstep(23.0,25.8,p.z+(fieldgrain-.5)*1.4);
   float tracks=(1.-smoothstep(.052,.18,abs(centre-.72)+.040*sin(p.x*1.6)))*(.38+.52*fieldgrain);
   regrowth=mix(regrowth,1.-tracks,max(fieldside,smoothstep(21.7,24.9,p.x))*.93);
   float shared=smoothstep(13.3,17.4,p.x+(sweep-.5)*.97);
   float ringzone=1.-smoothstep(2.1,2.43,centre);
   vec3 meadow_cover=mix(grass*.86,grass*vec3(1.03,.99,.88),smoothstep(.25,.66,fieldgrain));
   vec3 lane=mix(gravel,meadow_cover,regrowth*shared*ringzone*(1.-loading));
   soil=mix(mix(soil,ground,shared*ringzone*(1.-loading)),lane,(1.-smoothstep(-.08,.11,sd))*.99);
   pencil*=1.-shared*ringzone;lip*=1.-shared*ringzone;
  }
  // On the retained public workshop street the banks are porous rather
  // than a hard painted outline. Reuse sampled grain, no additional texture
  // fetch or collider. Keep the working core and vehicle turnaround untouched.
  if(public_street_half>0. && p.z>public_street.y && p.z<public_street.w){
   float verge=linked_road(p.xz,public_street,public_street_half);
   float seam=smoothstep(-.42,-.09,verge+(wash-.5)*.22)*(1.-smoothstep(.04,.25,verge));
   float tufts=smoothstep(.28,.72,.64*wash+.36*crumbs);
   soil=mix(soil,mix(ground,soil,.24),seam*(.28+.52*tufts));
   pencil*=1.-.73*seam;
  }
  // Raised bed margin: mossy shoulders blend back into the living field.
  // This shading follows the actual repositionable plot; no extra path is authored.
  vec2 local_plot=p.xz-garden_shift;
  if(local_plot.x>8.45&&local_plot.x<16.43&&local_plot.y>-3.70&&local_plot.y<7.82){
   float fringe=smoothstep(-.32,-.018,edge+(daub-.5)*.13);
   soil=mix(soil,mix(ground,vec3(.296,.276,.153),.19),fringe*.47);
  }
  ground=mix(ground,soil,travelled*.98);
  ground*=1.-pencil*.33;
  ground+=lip*vec3(.087,.073,.042)*(1.-.55*wetness);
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
