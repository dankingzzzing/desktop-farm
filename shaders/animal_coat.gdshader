shader_type spatial;
render_mode diffuse_lambert_wrap;
uniform sampler2D coat_texture : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 coat_color : source_color = vec4(1.0);
uniform bool has_coat_texture = true;
uniform bool patterned_coat=false;
uniform bool bird_coat=false;
uniform bool chicken_coat=false;
uniform float coat_roughness = .96;
uniform vec4 eye_left = vec4(0.0);
uniform vec4 eye_right = vec4(0.0);
uniform bool sideways_eyes = false;
uniform bool turned_eyes = false;
instance uniform float sheared_amount=0.;
instance uniform float eye_closure = 0.0;
instance uniform float woodland_coat=0.0;
instance uniform float coat_finish=.22;
instance uniform float coat_seed=1.0;
instance uniform vec4 palette_body : source_color=vec4(.8,.7,.5,1.);
instance uniform vec4 palette_patch : source_color=vec4(.4,.6,.65,1.);
instance uniform vec4 palette_face : source_color=vec4(.95,.86,.68,1.);
instance uniform vec4 palette_accent : source_color=vec4(.6,.4,.7,1.);
instance uniform vec4 palette_beak : source_color=vec4(.7,.5,.6,1.);
instance uniform vec4 palette_eye : source_color=vec4(.25,.5,.6,1.);
varying vec3 coat_position;
varying float shorn_fleece;

void vertex(){
 coat_position=CUSTOM0.rgb;
 // Alpha stores the same bind-pose mask used by the shearing blend shape.
 shorn_fleece=CUSTOM0.a*sheared_amount;
}

float patch_field(vec3 p){
 float seed=coat_seed*.0137;
 float marks=0.;
 for(int i=0;i<4;i++){
  float k=seed+float(i)*2.399;
  vec3 centre=vec3(.5+sin(k*1.7)*.43,.44+cos(k*1.3)*.19,.42+sin(k*2.1)*.30);
  vec3 radii=vec3(.20+sin(k)*.055,.23+cos(k)*.04,.20);
  float d=length((p-centre)/radii);
  marks=max(marks,1.-smoothstep(.80,1.06,d));
 }
 return marks;
}

vec3 regional_coat(vec3 original,vec2 uv){
 float luminance=dot(original,vec3(.299,.587,.114));
 float shading=.43+.65*sqrt(max(luminance,.0));
 float patch=patch_field(coat_position);
 vec3 pigment=mix(palette_body.rgb,palette_patch.rgb,patch);
 // A cream bib and muzzle are separate from the back/wing markings. Object
 // coordinates are bind-pose coordinates, so markings do not swim or split at UV seams.
 float head=smoothstep(.56,.77,coat_position.z)*smoothstep(.30,.53,coat_position.y);
 float bib=(1.-smoothstep(.23,.45,abs(coat_position.x-.5)))*(1.-smoothstep(.38,.63,coat_position.y))*smoothstep(.60,.79,coat_position.z);
 pigment=mix(pigment,palette_face.rgb,max(head,bib)*.96);
 float ear=smoothstep(.78,.92,coat_position.y)*smoothstep(.20,.35,abs(coat_position.x-.5));
 pigment=mix(pigment,palette_accent.rgb,ear*.78);
 if(bird_coat){
  float red=chicken_coat?smoothstep(.04,.16,original.r-max(original.g,original.b))*smoothstep(.54,.74,coat_position.z):0.;
  float feet=1.-smoothstep(.15,.23,coat_position.y);
  float tip=smoothstep(.81,.94,coat_position.z)*(1.-smoothstep(.73,.88,coat_position.y));
  red*=1.-tip;
  float gold=max(feet,tip);
  pigment=mix(pigment,palette_accent.rgb,red);
  pigment=mix(pigment,palette_beak.rgb,gold);
  // Keep a dark green duck's head as a designed coloured head, rather than
  // leaving it black or tinting the entire bird with one colour.
  pigment=mix(pigment,palette_accent.rgb,head*.40*(1.-red-gold));
 }
 // Authored dark markings survive as coloured flank patches. Face ink stays
 // dark and readable; eye irises are handled separately below.
 float dark=1.-smoothstep(.008,.065,luminance);
 float face_ink=smoothstep(.58,.73,coat_position.z)*dark;
 pigment=mix(pigment,palette_patch.rgb,dark*(1.-face_ink)*.78);
 return mix(pigment*shading,original,face_ink*.96);
}

vec3 coloured_eye(vec3 paint,vec2 uv,vec4 region){
 if(region.z<.001)return paint;
 vec2 local=(uv-region.xy)/region.zw;
 float r=length(local);
 vec3 original=texture(coat_texture,uv).rgb;
 float dark=1.-smoothstep(.015,.10,max(max(original.r,original.g),original.b));
 paint=mix(paint,original,dark*(1.-smoothstep(.95,1.10,r)));
 float iris=smoothstep(.32,.51,r)*(1.-smoothstep(.79,1.0,r))*dark;
 return mix(paint,palette_eye.rgb*(.7+.3*max(0.,1.-local.y)),iris*.92);
}

vec3 sleeping_eye(vec3 paint,vec2 uv,vec4 region){
 if(region.z<.001)return paint;
 vec2 local=(uv-region.xy)/region.zw;
 float mask=1.0-smoothstep(1.05,1.23,length(local));
 bool turn=sideways_eyes||turned_eyes;
 vec2 axis=turn?vec2(region.z*1.36,0.0):vec2(0.0,region.w*1.36);
 vec2 offset=(uv-region.xy)*.30;
 vec3 upper=texture(coat_texture,region.xy-axis+offset).rgb;
 vec3 lower=texture(coat_texture,region.xy+axis+offset).rgb;
 // Both sides of a dog's atlas eye border the white muzzle. Sample outward
 // onto the golden forehead so its eyelids retain the actual coat colour.
 if(sideways_eyes){upper=texture(coat_texture,region.xy+vec2(.055,-.006)+offset).rgb;lower=texture(coat_texture,region.xy+vec2(.055,.006)+offset).rgb;}
 if(turned_eyes){
  float outward=region.x<.5?-1.:1.;
  upper=texture(coat_texture,region.xy+vec2(outward*region.z*1.46,0.)+offset*.45).rgb;
  lower=upper;
 }
 vec2 lid=turn?local.yx:local;
 vec3 fur=mix(upper,lower,clamp(lid.y*.33+.5,0.0,1.0))*coat_color.rgb;
 if(patterned_coat){fur=palette_face.rgb*(.72+.30*sqrt(max(0.,dot(fur,vec3(.299,.587,.114)))));if(chicken_coat)fur=palette_accent.rgb*.89;}
 float arc=.20*(1.0-lid.x*lid.x);
 float aa=max(fwidth(lid.y)*.80,.018);
 float line=(1.0-smoothstep(.047,.047+aa,abs(lid.y-arc)))*(1.0-smoothstep(.78,.96,abs(lid.x)));
 return mix(paint,mix(fur,vec3(.045,.031,.024),line),mask*eye_closure);
}
void fragment(){
 vec3 paint = coat_color.rgb;
 if(has_coat_texture){paint *= texture(coat_texture,UV).rgb;}
 if(patterned_coat){paint=regional_coat(paint,UV);paint=coloured_eye(paint,UV,eye_left);paint=coloured_eye(paint,UV,eye_right);}
 paint*=COLOR.rgb;
 // Clipped fibres expose the warmer, darker undercoat. Broad curved passes
 // stay attached to the bind pose; fade only the fine relief at a distance.
 if(sheared_amount>.001){
  float row=8.0*coat_position.z+.64*sin(4.2*coat_position.y+1.1*coat_position.z);
  float visibility=1.0-smoothstep(.20,.52,fwidth(row));
  float nap=cos(TAU*row)*visibility;
  float dark_fur=1.-smoothstep(.025,.18,max(max(paint.r,paint.g),paint.b));
  vec3 clipped=paint*vec3(.65,.56,.52)+vec3(.022,.014,.010);
  clipped=mix(clipped,paint*.98+vec3(.050,.036,.026),dark_fur);
  paint=mix(paint,clipped*(1.+.070*nap),shorn_fleece);
 }
 if(eye_closure>.001){paint=sleeping_eye(paint,UV,eye_left);paint=sleeping_eye(paint,UV,eye_right);}
 // Preserve the authored face, markings and brushwork; avoid world-space grain
 // swimming across a skinned animal or extra displacement of the original rig.
 float protected_face=smoothstep(.035,.15,max(max(paint.r,paint.g),paint.b));
 float flecks=sin(UV.x*73.+coat_seed)*sin(UV.y*61.-coat_seed*.7);
 ALBEDO = paint*(1.+flecks*.025*coat_finish*protected_face);
 // Chocolate/charcoal coats retain their warm undertone in the shaded wood.
 // This per-instance setting is enabled only on the three dark forest animals.
 ALBEDO+=vec3(.075,.052,.034)*woodland_coat*(1.-smoothstep(.012,.11,max(max(paint.r,paint.g),paint.b)));
 ROUGHNESS = clamp(coat_roughness-.045*(1.-coat_finish)-.10*shorn_fleece,.80,1.);
 SPECULAR = .12;
}
