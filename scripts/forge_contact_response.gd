extends Node3D

# World-space surface accents and ballistic debris; no changes to blade geometry,
# material resources, gameplay RNG, clock, hit outcome or economy.
const MARK_CAP := 5
const PIECE_CAP := 14
const DECAL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform int kind = 0;
uniform float seed = 0.0;
float narrow(float d, float w) { return 1.0-smoothstep(w*.28,w,abs(d)); }
void fragment(){
 vec2 p=2.0*UV-1.0;
 float r=length(p);
 float angle=atan(p.y,p.x+0.00001);
 float fade=(1.0-age)*(1.0-age);
 float core=exp(-15.0*dot(p,p)) * exp(-4.2*age);
 float ring=narrow(r-(.13+.65*sqrt(age)), .076-.036*age);
 vec3 col=vec3(1.0,.55,.12); float a=core*.78+ring*.39*fade;
 if(kind==4 || kind==5){
  vec3 spectrum=.55+.36*cos(angle+vec3(.1,2.25,4.1)+seed);
  col=mix(spectrum,vec3(1.,.89,.70),.35+.52*core);
  a=(kind==5 ? .82 : .40)*ring*(1.-age)+.64*core;
 }
 ALBEDO=col;
 ALPHA=clamp(a*(1.-smoothstep(.83,1.,r)),0.,.90);
}
"""

const SURFACE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float age = 0.;
uniform int kind = 1;
uniform float seed = 0.;
uniform vec3 origin;
uniform vec3 tangent_x;
uniform vec3 tangent_y;
uniform vec3 normal_height;
varying vec3 at;
void vertex(){
 vec3 d=VERTEX-origin;
 at=vec3(dot(d,tangent_x),dot(d,tangent_y),dot(d,normal_height));
 // Place a render pass on the very same triangles; never draw through the hammer.
 POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 POSITION.z+=POSITION.w*.000012;
}
float band(float d,float width){return 1.-smoothstep(width*.43,width,abs(d));}
float segment(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a; return length(p-a-v*clamp(dot(p-a,v)/max(dot(v,v),.000001),0.,1.));
}
void fragment(){
 vec2 p=at.xy;
 float radius=length(p);
 vec3 col=vec3(0.); float a=0.;
 if(kind==1){
  if(abs(p.x)>.55||abs(p.y)>.16||abs(at.z)>.17)discard;
  // Two pulses run outward along the workpiece. A warm rim against pale steel
  // and a high-temperature white centre against red steel let both read.
  float dx=abs(p.x), f=clamp(age,0.,1.);
  float reach=.518*(1.-pow(1.-f,2.4))+.045;
  float tail=1.-smoothstep(.49,1.,f);
  float envelope=(1.-smoothstep(reach-.06,reach,dx))*(1.-smoothstep(.10,.535,dx));
  float signx=sign(p.x); float yaw=seed+.72*signx;
  float grain=sin(dx*32.+yaw)*(.002+dx*.015)+sin(dx*16.+yaw)*dx*.036;
  float central=abs(p.y-grain);
  float fork=abs(abs(p.y-grain)-(.019+dx*.086+sin(dx*25.+yaw)*.007));
  float filament=max(band(central,.0105),band(fork,.0065)*smoothstep(.025,.11,dx)*.84);
  float edge=max(band(central,.021),band(fork,.014)*smoothstep(.025,.11,dx)*.84);
  float wave=exp(-pow((dx-reach+.037)/.055,2.));
  float disc=length(p/vec2(.081,.061));
  float ignition=1.-smoothstep(.16,.38,f);
  float core=(1.-smoothstep(.10,1.,disc))*ignition;
  float kindle=(1.-smoothstep(.47,1.55,disc))*ignition;
  col=mix(vec3(.092,.029,.009),vec3(1.46,.89,.16),smoothstep(.17,.94,filament));
  col=mix(col,vec3(1.58,1.31,.71),clamp(wave*filament+core,0.,1.));
  a=max(edge*envelope*tail*(.90+.075*wave),max(core*.98,kindle*.77));
 }else{
  bool broken=kind==3;
  if(radius>(broken?.23:.155)||abs(at.z)>(broken?.11:.085))discard;
  float fade=1.-smoothstep(broken?.27:.62,1.,age);
  float u=(1.-pow(1.-age,4.));
  float spread=(broken?.026:.015)+u*(broken?.188:.137);
  float d=1.;
  for(int i=0;i<4;i++){
   float idx=float(i);
   float phi=seed+idx*1.616+.18*sin(seed*2.+idx);
   vec2 v=vec2(cos(phi),sin(phi)), t=vec2(-v.y,v.x);
   float reach=(broken?.19:.128)*(.74+.26*sin(seed+.95*idx));
   vec2 b=v*reach*.32;
   vec2 c=v*reach*.57+t*(.009+.006*sin(seed+idx));
   vec2 e=v*reach+t*(.012*sin(2.*seed+idx));
   float dl=min(segment(p,vec2(0.),b),min(segment(p,b,c),segment(p,c,e)));
   if(i<2){dl=min(dl,segment(p,c,c+v*reach*.24+t*reach*.17));}
   d=min(d,dl);
  }
  float m=1.-smoothstep(spread-.018,spread+.008,radius);
  float core=band(d,broken?.009:.0079);
  float rim=band(d,broken?.017:.014);
  float matte=.39*(1.-smoothstep(.012,.097,radius))*(1.-smoothstep(.05,.68,age));
  col=mix(vec3(.30,.072,.018),vec3(.037,.021,.024),core);
  if(broken){col=mix(vec3(.85,.29,.063),vec3(.083,.030,.019),core);}
  a=max(matte,max(rim*.73,core*.99)*m)*fade;
 }
 a*=1.-smoothstep(kind==1?.06:.035,kind==1?.17:.092,abs(at.z));
 if(a<.012)discard;
 ALBEDO=col; ALPHA=clamp(a,0.,.98);
}
"""

var _sheet:=PlaneMesh.new()
var _marks: Array[Dictionary]=[]
var _pieces: Array[Dictionary]=[]
var _mark_i:=0
var _piece_i:=0
var _rng:=RandomNumberGenerator.new()
var _normal:=Vector3.UP
var _swing:=Vector3(.30,-1.,-.12).normalized()
var _long:=Vector3.RIGHT
var _frenzy:=false
var _last_point:=Vector3.ZERO
var _has_point:=false
var _workshop:Node3D
var _flint: Array[StandardMaterial3D]=[]
const PLATE_Y:=.921

func _ready()->void:
 _rng.randomize()
 _workshop=get_parent().get_parent() as Node3D
 top_level=true
 global_transform=Transform3D.IDENTITY
 var sh:=Shader.new()
 sh.code=DECAL_SHADER
 var ink_shader:=Shader.new()
 ink_shader.code=SURFACE_SHADER
 _sheet.size=Vector2.ONE
 for i in MARK_CAP:
  var mat:=ShaderMaterial.new()
  mat.shader=sh
  var node:=MeshInstance3D.new()
  node.name="ContactPatch%d"%i
  node.mesh=_sheet
  node.material_override=mat
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.hide()
  add_child(node)
  var ink:=ShaderMaterial.new()
  ink.shader=ink_shader
  ink.render_priority=4
  _marks.append({"node":node,"paint":mat,"ink":ink,"attached":null,"time":0.,"life":0.,"kind":0})
 for c in [Color("3b3432"),Color("78382b"),Color("af5e35"),Color("55525b"),Color("a7937b")]:
  var m:=StandardMaterial3D.new()
  m.albedo_color=c
  m.vertex_color_use_as_albedo=true
  m.vertex_color_is_srgb=true
  m.roughness=.71
  m.metallic=.50
  _flint.append(m)
 var geos:Array[ArrayMesh]=[]
 for i in 3:geos.append(_fragment_mesh(i))
 for i in PIECE_CAP:
  var n:=MeshInstance3D.new()
  n.name="MetalSpall%d"%i
  n.mesh=geos[i%geos.size()]
  n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(n)
  n.hide()
  _pieces.append({"node":n,"time":0.,"life":0.,"vel":Vector3.ZERO,"spin":Vector3.ZERO,"size":1.,"bounces":0})
 set_process(false)

func _fragment_mesh(i:int)->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var s:=1.+.13*i
 var verts:=PackedVector3Array([Vector3(-.55,0.,-.30),Vector3(.59,0.,-.21),Vector3(.40,.05,.38),Vector3(-.38,.03,.42),Vector3(-.20,.32*s,.01),Vector3(.19,-.33/s,-.04)])
 for f in [[1,0,4],[2,1,4],[3,2,4],[0,3,4],[0,1,5],[1,2,5],[2,3,5],[3,0,5]]:
  for k:int in [f[0],f[2],f[1]]:
   st.set_color(Color.WHITE if k==4 else (Color("bbb3a9") if k%2==0 else Color("897e74")))
   st.add_vertex(verts[k])
 st.generate_normals()
 return st.commit()

func set_frame(world_normal:Vector3,world_swing:Vector3,world_tangent:Vector3)->void:
 _normal=world_normal.normalized() if world_normal.length_squared()>.001 else Vector3.UP
 _swing=world_swing.normalized() if world_swing.length_squared()>.001 else Vector3.DOWN
 _long=world_tangent.normalized() if world_tangent.length_squared()>.001 else Vector3.RIGHT

func _basis_at()->Basis:
 var x:=_long.slide(_normal)
 if x.length_squared()<.02:x=Vector3.FORWARD.slide(_normal)
 if x.length_squared()<.02:x=Vector3.RIGHT.slide(_normal)
 x=x.normalized()
 return Basis(x,_normal,x.cross(_normal).normalized())

func spray_direction(side:float,wide:bool)->Vector3:
 var b:=_basis_at()
 var tangent:=_swing.slide(_normal)
 if tangent.length_squared()<.04:tangent=b.x
 tangent=tangent.normalized()
 var lateral:=side*(-.86 if wide else 1.)*b.x
 var v:=lateral+tangent*.30+_normal*_rng.randf_range(.27,.70)+b.z*_rng.randf_range(-.23,.23)
 return v.normalized()

# Match just the stroke's receiver, without changing picker state or growing
# gameplay caches. The engine already cached its triangle BVH for that strike.
func _receiver(p:Vector3,axis:Vector3)->MeshInstance3D:
 if not is_instance_valid(_workshop):return null
 var blade:=_workshop.get_node_or_null("WorkingBlade") as Node3D
 if not blade or not blade.is_visible_in_tree():return null
 var from:=p+axis*.075
 var to:=p-axis*.095
 var target:MeshInstance3D
 var best:=.075
 for part:MeshInstance3D in blade.find_children("*","MeshInstance3D",true,false):
  if not part.mesh or not part.is_visible_in_tree() or part.has_meta("forge_decoration"):continue
  var pose:=part.global_transform
  if absf(pose.basis.determinant())<.0000001:continue
  var box: AABB=(pose*part.get_aabb()).grow(.004)
  if not box.has_point(p) and box.intersects_segment(from,to)==null:continue
  var tree:=part.mesh.generate_triangle_mesh()
  if not tree:continue
  var inv:=pose.affine_inverse()
  var hit:=tree.intersect_segment(inv*from,inv*to)
  if hit.is_empty():continue
  var dist:=p.distance_to(pose*Vector3(hit.position))
  if dist<best:
   best=dist
   target=part
 return target

func _surface_bind(rec:Dictionary,p:Vector3,frame:Basis)->bool:
 var target:=_receiver(p,frame.y)
 if not target:return false
 var n:MeshInstance3D=rec.node
 var ink:ShaderMaterial=rec.ink
 n.mesh=target.mesh
 n.material_override=ink
 n.global_transform=target.global_transform
 var bt:=target.global_basis.transposed()
 ink.set_shader_parameter("origin",target.to_local(p))
 ink.set_shader_parameter("tangent_x",bt*frame.x)
 ink.set_shader_parameter("tangent_y",bt*frame.z)
 ink.set_shader_parameter("normal_height",bt*frame.y)
 ink.set_shader_parameter("seed",rec.salt)
 ink.set_shader_parameter("kind",rec.kind)
 ink.set_shader_parameter("age",float(rec.time)/float(rec.life))
 rec.attached=weakref(target)
 return true

func _stop_mark(rec:Dictionary)->void:
 rec.life=0.
 rec.attached=null
 rec.node.hide()
 # Do not prolong the lifetime of an old high-level mesh in an idle pool.
 rec.node.mesh=_sheet
 rec.node.material_override=rec.paint

func _mark(p:Vector3,kind:int,radius:float,life:float)->void:
 var rec:Dictionary=_marks[_mark_i]
 _mark_i=(_mark_i+1)%_marks.size()
 var n:MeshInstance3D=rec.node
 var paint:ShaderMaterial=rec.paint
 var frame:=_basis_at()
 rec.time=0.
 rec.life=life
 rec.kind=kind
 rec.anchor=p
 rec.frame=frame
 rec.salt=_rng.randf_range(0.,TAU)
 rec.attached=null
 if kind in [1,2,3]:
  # Contact frame includes a .003 world-normal offset for the older air sparks.
  rec.anchor=p-_normal*.003
  if not _surface_bind(rec,rec.anchor,frame):
   _stop_mark(rec)
   return
 else:
  n.mesh=_sheet
  n.material_override=paint
  n.transform=Transform3D(frame.scaled_local(Vector3(radius*2.,1.,radius*2.)),p+_normal*.003)
  paint.set_shader_parameter("kind",kind)
  paint.set_shader_parameter("age",0.)
  paint.set_shader_parameter("seed",rec.salt)
 n.show()
 set_process(true)

func set_frenzy(on:bool,at:Vector3)->void:
 if _frenzy==on:return
 _frenzy=on
 if on:_mark(_last_point if _has_point else at,5,.27,.25)
 else:
  for r in _marks:
   if int(r.kind)>=4:
    _stop_mark(r)

func impact(p:Vector3,outcome:String,fast:bool,_low:bool)->void:
 _last_point=p
 _has_point=true
 # A hold result is an intact sword, no cracks or fragment ejection.
 if outcome=="chip":return
 var cc:=1 if outcome=="crit" else (3 if outcome=="shatter" else (4 if fast else 0))
 var radii:=[.110,.194,.132,.185,.115]
 var times:=[.135,.234,.310,.21,.136]
 _mark(p,cc,radii[cc],times[cc])
 # Terminal breaks use the real pre-hit weapon pieces, never generic spall.

func _spawn_pieces(p:Vector3,broken:bool,count:int)->void:
 var b:=_basis_at()
 for i in count:
  var rec:Dictionary=_pieces[_piece_i]
  _piece_i=(_piece_i+1)%_pieces.size()
  var n:MeshInstance3D=rec.node
  var a:=TAU*float(i)/count+_rng.randf_range(-.3,.3)
  var dir:=b.x*cos(a)+b.z*sin(a)
  var heavy:=broken and i%3==0
  var amt:=_rng.randf_range(.33,.63) if heavy else (_rng.randf_range(.78,1.46) if broken else _rng.randf_range(.42,.91))
  var size:=_rng.randf_range(.070,.098) if heavy else (_rng.randf_range(.032,.052) if broken else _rng.randf_range(.030,.051))
  var spin_speed:=3.6 if heavy else (11.5 if broken else 8.5)
  rec.time=0.
  rec.life=_rng.randf_range(.57,.69) if heavy else (_rng.randf_range(.39,.53) if broken else _rng.randf_range(.29,.39))
  rec.vel=dir*amt+b.y*(_rng.randf_range(.63,.91) if heavy else _rng.randf_range(.88,1.45))
  rec.spin=Vector3(_rng.randf_range(-1.,1.),_rng.randf_range(-1.,1.),_rng.randf_range(-1.,1.))*spin_speed
  rec.bounces=0
  rec.size=size
  n.material_override=_flint[(3+i%2) if broken else i%3]
  n.transform=Transform3D(Basis.from_euler(Vector3(a,a*.7,-a)).scaled_local(Vector3.ONE*size),p+b.y*.012)
  n.show()

func _process(delta:float)->void:
 var active:=false
 for rec in _marks:
  if rec.life<=0.:continue
  rec.time+=delta
  if rec.time>=rec.life:
   _stop_mark(rec)
  else:
   if int(rec.kind) in [1,2,3]:
    var t:=rec.attached.get_ref() as MeshInstance3D if rec.attached else null
    if not is_instance_valid(t) or not t.is_inside_tree() or not t.is_visible_in_tree():
     if not _surface_bind(rec,rec.anchor,rec.frame):
      _stop_mark(rec)
      continue
    else:rec.node.global_transform=t.global_transform
    rec.ink.set_shader_parameter("age",rec.time/rec.life)
   else:rec.paint.set_shader_parameter("age",rec.time/rec.life)
   active=true
 for rec in _pieces:
  if rec.life<=0.:continue
  var n:MeshInstance3D=rec.node
  rec.time+=delta
  if rec.time>=rec.life:
   rec.life=0.
   n.hide()
   continue
  active=true
  var before:Vector3=n.position
  var vel:Vector3=rec.vel
  vel.y-=7.8*delta
  var after:=before+vel*delta
  if _workshop and rec.bounces<2 and vel.y<0.:
   var old_local:=_workshop.to_local(before)
   var local:=_workshop.to_local(after)
   var floor_y:=PLATE_Y+float(rec.size)*.23
   if old_local.y>=floor_y-.003 and local.y<floor_y and absf(local.x)<=.93 and absf(local.z+.52)<=.329:
    local.y=floor_y
    after=_workshop.to_global(local)
    vel=Vector3(vel.x*.60,-vel.y*.31,vel.z*.60)
    rec.bounces+=1
  n.position=after
  rec.vel=vel
  n.rotation+=Vector3(rec.spin)*delta
  var fade:=1.-smoothstep(.73,1.,float(rec.time)/float(rec.life))
  n.scale=Vector3.ONE*float(rec.size)*maxf(.055,fade)
 if not active:set_process(false)

func clear()->void:
 for rec in _marks:
  _stop_mark(rec)
 for rec in _pieces:
  rec.life=0.
  rec.node.hide()
 _frenzy=false
 _has_point=false
 set_process(false)
