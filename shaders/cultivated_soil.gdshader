shader_type spatial;
render_mode diffuse_lambert_wrap;
varying vec3 local;
uniform float moisture=0.0;
uniform float bed_seed=0.0;
uniform bool enriched=false;
uniform bool planted=false;
uniform bool prepared=false;
// Local positions from actual displayed plant transforms; a maximum of nine.
uniform int root_contact_count=0;
uniform vec4 root_contacts[9];

float hash21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float grain(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
void vertex(){local=VERTEX;}

void fragment(){
 vec2 p=local.xz;
 vec2 seed=vec2(bed_seed,bed_seed*.73);
 float broad=grain(p*4.1+seed);
 float crumb=grain(p*23.5+seed*1.7);
 float fleck=grain(p*51.0+seed*.91);
 float shoulder=1.0-smoothstep(.02,.106,local.y);
 float valley=.5-.5*cos(p.x*6.283185/.53);
 // Soft tonal bands across each furrow with no lengthwise razor lines.
 float furrow=smoothstep(.52,.97,valley)*smoothstep(.013,.096,local.y);
 float moist=smoothstep(.10,.96,moisture);
 float pooled=moist*smoothstep(.4,.74,broad*.78+furrow*.22+moist*.14);
 vec3 dry=mix(vec3(.322,.175,.084),vec3(.423,.249,.132),broad);
 vec3 damp=mix(vec3(.177,.087,.048),vec3(.242,.13,.071),broad);
 vec3 soil=mix(dry,damp,moist*.72+pooled*.20);
 float fresh=(!planted ? .12 : .055);
 soil*=1.0-furrow*(fresh+moist*.10);
 soil*=.91+crumb*.16;
 soil=mix(soil,soil*vec3(1.08,1.04,.96)+vec3(.019,.012,.006),shoulder*.69);
 // Fine grain sits under the large matte clay form; it is never loose stones
 // or white highlights across every pixel.
 float sand=smoothstep(.64,.87,fleck)*smoothstep(.43,.69,crumb);
 soil+=vec3(.041,.025,.013)*sand*(1.0-pooled*.68);
 if(enriched){
  soil=mix(soil,soil*vec3(.72,.65,.66),.77);
  soil+=vec3(.054,.036,.019)*smoothstep(.62,.84,crumb);
 }
 // A work-in-progress bed reads as pale, pressed soil without implying it
 // is watered or accessible before its construction really completes.
 if(prepared){soil=mix(soil,vec3(.424,.294,.163),.49);pooled=0.0;}
 // A slight disturbance around real roots connects stems to the soil without
 // inventing contact disks or flattening genuine directional shadows. Dense
 // seed-drill wheat keeps the existing furrows (no 48-sample fragment loop).
 if(planted && root_contact_count>0){
  float contact=0.0;
  for(int i=0;i<root_contact_count;i++){
   vec4 root=root_contacts[i];
   vec2 d=(p-root.xy)/max(root.z,.001);
   float pocket=max(0.0,1.0-dot(d,d));
   contact=max(contact,pocket*pocket*(.75+.25*crumb));
  }
  soil*=1.0-contact*.18;
 }
 ALBEDO=soil;
 // Lower the high-frequency relief that made the cloth-like highlights and
 // shimmer at the bed edge. Retain the actual 3D soil profile and wet response.
 float sample_span=max(length(dFdx(p)),length(dFdy(p)));
 float fine=1.0-smoothstep(.018,.072,sample_span);
 float relief=broad*.0037+(crumb*.00125+fleck*.00011)*fine;
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 rx=cross(dy,NORMAL),ry=cross(NORMAL,dx);
 float det=dot(dx,rx);
 if(abs(det)>.0000001)NORMAL=normalize(abs(det)*NORMAL-sign(det)*(dFdx(relief)*rx+dFdy(relief)*ry));
 AO=.89+.11*smoothstep(.003,.08,local.y);
 ROUGHNESS=.98-pooled*.38;
 SPECULAR=.11+pooled*.20;
}
