
extends RefCounted
## Four visual milestones. +X is the root-to-tip axis.

const Craft := preload("res://scripts/mesh_craft.gd")
const BODY_X: Array[float] = [-.445,-.399,-.317,-.207,-.079,.072,.218,.374,.528,.674,.805,.920,1.020,1.079]
const BODY_R: Array[float] = [.034,.092,.148,.171,.163,.149,.127,.109,.086,.066,.044,.026,.011,.0017]
const SIDE_TAPER: Array[float] = [.043,.067,.091,.102,.104,.100,.091,.078,.065,.050,.037,.024,.012,.0017]

static func dress(parent: Node3D,stage: int,fractured: bool=false) -> void:
 if stage<0 or stage>3:return
 var root:=Node3D.new()
 root.name=["WholePepper","FissuredPepper","SplitEmberCapsule","FerociousFurnace"][stage]
 parent.add_child(root)
 if stage<2:
  var skin:=_glaze(stage,false)
  if fractured:
   _mount(root,"RootHalf",_peel(stage,0,0),skin)
   var part:=_mount(root,"TipHalf",_peel(stage,0,1),skin)
   part.position=Vector3(.077,.019,.155)
   part.rotation.y=-.22
  else:
   _mount(root,"PepperPeel",_peel(stage,0),skin)
  return
 var skin:=_glaze(stage,true)
 for side in [-1,1]:
  var jaw:=Node3D.new()
  jaw.name="UpperFlameJaw" if side==1 else "LowerFlameJaw"
  root.add_child(jaw)
  _mount(jaw,"CarvedPepperLobe",_peel(stage,side),skin)
  var detail:=Craft.new()
  _line_interior(detail,stage,side)
  detail.mount(jaw)
  if fractured and side==1:
   jaw.position=Vector3(.044,.018,.12)
   jaw.rotation.y=-.21
  elif stage==3 and jaw.is_inside_tree() and not fractured:
   var t:=jaw.create_tween().set_trans(Tween.TRANS_SINE).set_loops()
   t.tween_property(jaw,"position:z",float(side)*.042,1.15).from(float(side)*-.012)
   t.tween_property(jaw,"position:z",float(side)*-.012,1.15)
 if fractured:return
 _crystal(root,stage)
 _embers(root,stage)

static func _center(stage: int,side: int,t: float) -> Vector3:
 var x:=lerpf(-.445,1.079,t)
 if side==0:
  return Vector3(x,.028*sin(t*PI)+.038*t*t, .053*sin(t*3.7)-.207*t*t*t)
 var d: float=side
 if stage==2:
  return Vector3(x,.032*sin(t*PI)+.039*d,d*(.015+.195*pow(sin(t*PI),1.04))-.048*t*t)
 return Vector3(x,.036+.045*d*cos(.6+t*1.9),d*(.031+.252*pow(sin(t*PI*.88),.90))-.076*t*t)

static func _peel(stage: int,side: int,part: int=-1) -> ArrayMesh:
 var sides:=14 if side==0 else 12
 var rings:Array[PackedVector3Array]=[]
 for i in BODY_X.size():
  var t:=inverse_lerp(BODY_X[0],BODY_X[-1],BODY_X[i])
  var center:=_center(stage,side,t)
  var ring:=PackedVector3Array()
  for j in sides:
   var phi:=TAU*float(j)/sides
   var dim:=1.+.062*sin(phi*3.+t*3.)+.031*sin(phi*5.+t*13.)
   var rz:=BODY_R[i] if side==0 else SIDE_TAPER[i]*(1.04 if stage==2 else 1.29)
   var ry:=rz*(.77 if side==0 else (.89 if stage==2 else 1.03))
   if side!=0 and sin(phi)*side<0.:rz*=.68
   var scroll:=.004*sin(t*14.+phi*2.) if i>1 and i<BODY_X.size()-2 else 0.
   ring.append(center+Vector3(scroll,cos(phi)*ry*dim,sin(phi)*rz*dim))
  rings.append(ring)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var first:=8 if part==1 else 0
 var last:=7 if part==0 else rings.size()-1
 for i in range(first,last):
  var ta:=inverse_lerp(BODY_X[0],BODY_X[-1],BODY_X[i])
  var tb:=inverse_lerp(BODY_X[0],BODY_X[-1],BODY_X[i+1])
  for j in sides:
   var k:=(j+1)%sides
   var a:=rings[i][j]
   var b:=rings[i+1][j]
   var c:=rings[i+1][k]
   var d:=rings[i][k]
   var ua:=float(j)/sides
   var ub:=float(j+1)/sides
   var n:=(a+c)*.5-_center(stage,side,(ta+tb)*.5)
   n.x=0.
   _tri(st,a,b,c,Vector2(ua,ta),Vector2(ua,tb),Vector2(ub,tb),n)
   _tri(st,a,c,d,Vector2(ua,ta),Vector2(ub,tb),Vector2(ub,ta),n)
 for i in [first,last]:
  var t:=inverse_lerp(BODY_X[0],BODY_X[-1],BODY_X[i])
  var mid:=_center(stage,side,t)
  for j in sides:
   _tri(st,mid,rings[i][j],rings[i][(j+1)%sides],Vector2(.49,t),Vector2(float(j)/sides,t),Vector2(float(j+1)/sides,t),Vector3.LEFT if i==first else Vector3.RIGHT)
 st.generate_normals()
 st.index()
 return st.commit()

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ta: Vector2,tb: Vector2,tc: Vector2,n: Vector3) -> void:
 if (c-a).cross(b-a).dot(n)>0.:
  for pair in [[a,ta],[b,tb],[c,tc]]:
   st.set_uv(pair[1]);st.add_vertex(pair[0])
 else:
  for pair in [[a,ta],[c,tc],[b,tb]]:
   st.set_uv(pair[1]);st.add_vertex(pair[0])

static func _mount(parent: Node3D,id: String,mesh: Mesh,mat: Material) -> MeshInstance3D:
 var n:=MeshInstance3D.new()
 n.name=id
 n.mesh=mesh
 n.material_override=mat
 parent.add_child(n)
 return n

static func _glaze(stage: int,split: bool) -> ShaderMaterial:
 var mat:=ShaderMaterial.new()
 var s:=Shader.new()
 s.code="""shader_type spatial;
 uniform float grade=0.;
 uniform bool split=false;
 float hash(vec2 v){return fract(sin(dot(v,vec2(17.19,94.37)))*15467.1);}
 void fragment(){
  float u=UV.x*6.28318;
  float v=UV.y;
  float warm=clamp(.55+.16*cos(u*2.+v*6.8)+.10*sin(v*13.+u*4.)+.10*hash(floor(UV*vec2(22.,34.))),0.,1.);
  vec3 glaze=mix(vec3(.15,.012,.019),vec3(.69,.053,.022),warm);
  glaze*=mix(.61,1.,smoothstep(.015,.145,v));
  glaze=mix(glaze,vec3(.79,.13,.026),smoothstep(.72,.97,v)*.62);
  float sway=sin(v*13.)*.18+sin(v*31.+.3)*.070+sin(v*77.)*.020;
  float fork=sin(v*23.+u*.42)*.084+sin(v*58.)*.021;
  float seams=1.-smoothstep(.011,.036,abs(sin((UV.x+sway)*12.566)*.42));
  float branches=(1.-smoothstep(.008,.027,abs(sin((UV.x+fork)*18.850+v*.39)*.69)))*smoothstep(.18,.84,sin(v*21.-u*.7));
  float active=step(.5,grade)*(1.-smoothstep(.89,.99,v))*smoothstep(.06,.18,v);
  float heat=clamp((seams+branches*.69)*active,0.,1.);
  float pulse=.82+.16*sin(TIME*2.3+v*11.+u*2.)+.08*sin(TIME*5.2-v*30.);
  ALBEDO=mix(glaze,vec3(1.,.27,.016),heat*.92);
  EMISSION=mix(vec3(.78,.12,.012),vec3(1.,.54,.022),pulse*.63)*heat*pulse*(.54+grade*.28);
  ROUGHNESS=.31+.10*heat+.032*sin(17.*u);
  METALLIC=.035;
 }"""
 mat.shader=s
 mat.set_shader_parameter("grade",float(stage))
 mat.set_shader_parameter("split",split)
 return mat

static func _line_interior(c: RefCounted,stage: int,side: int) -> void:
 var rim:=Color("e75c25")
 var ivory:=Color("f7c481")
 for i in range(7 if stage==2 else 9):
  var t:=.19+float(i)*(.083 if stage==2 else .077)
  var mid:=_center(stage,side,t)
  var end:=_center(stage,side,t+.058)
  var r:=lerpf(.080,.027,t)
  var a:=mid+Vector3(.0,.049+sin(t*PI)*.010,-float(side)*r)
  var b:=end+Vector3(.0,.051,-float(side)*r*.94)
  c.rod(a,b,.014 if stage==2 else .020,"RedInnerMembrane",rim,.013,6)
  if stage==2:
   c.egg(a+Vector3(.018,.016,-float(side)*.010),Vector3(.044,.022,.025),"CapsaicinSeeds",ivory,Basis(Vector3.UP,float(side)*.49),7)
  else:
   var taper:=lerpf(.064,.039,t)+float(i%2)*.011
   var tip:=a+Vector3(.012,-.005,-float(side)*taper)
   c.rod(a,tip,.019 if i<6 else .013,"PointedSeedTeeth",ivory,.0012,7)

static func _crystal(root: Node3D,stage: int) -> void:
 var gem:=Node3D.new()
 gem.name="FloatingEmberHeart"
 root.add_child(gem)
 gem.position=Vector3(.305,.099,-.015)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var n:=6
 var rx:=.104 if stage==2 else .054
 var rr:=.066 if stage==2 else .033
 for i in n:
  var a:=float(i)*TAU/n
  var b:=float(i+1)*TAU/n
  var p:=Vector3(0.,cos(a)*rr,sin(a)*rr)
  var q:=Vector3(0.,cos(b)*rr,sin(b)*rr)
  _tri(st,Vector3.RIGHT*rx,p,q,Vector2(.52,0.),Vector2(.10,.67),Vector2(.89,.67),(p+q)*.5)
  _tri(st,Vector3.LEFT*rx,q,p,Vector2(.50,1.),Vector2(.89,.54),Vector2(.10,.54),(p+q)*.5)
 st.generate_normals()
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color("ffad24")
 mat.emission_enabled=true
 mat.emission=Color("ff7c15")
 mat.emission_energy_multiplier=.55
 mat.roughness=.29
 _mount(gem,"FacetedEmberGem",st.commit(),mat)
 if gem.is_inside_tree():
  var t:=gem.create_tween().set_loops()
  t.tween_property(gem,"rotation:x",TAU,4.7).from(0.)
  var lift:=gem.create_tween().set_trans(Tween.TRANS_SINE).set_loops()
  lift.tween_property(gem,"position:y",.137,1.08).from(.092)
  lift.tween_property(gem,"position:y",.092,1.08)

static func _embers(root: Node3D,stage: int) -> void:
 var pulse:=ShaderMaterial.new()
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
 render_mode cull_disabled, unshaded, blend_add, depth_draw_never, shadows_disabled;
 uniform float fierce=0.;
 void fragment() {
  vec2 u=UV;
  float f=sin(u.y*29.+TIME*5.5)+.52*cos(u.y*48.-TIME*8.3+u.x*14.);
  float contour=clamp(1.-abs((u.x-.5)*2.+f*.13),0.,1.);
  float flow=smoothstep(.12,.80,contour)*smoothstep(.00,.19,u.y)*(1.-smoothstep(.67,1.,u.y));
  float hot=pow(flow,2.2);
  ALBEDO=mix(vec3(.84,.091,.004),vec3(1.,.79,.14),hot+fierce*.1);
  ALPHA=flow*(.29+fierce*.26)*(.84+.16*sin(TIME*9.+u.y*15.));
 }"""
 pulse.shader=shader
 pulse.set_shader_parameter("fierce",float(stage-2))
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var center:=Vector3(.239,.084,-.028) if stage==2 else Vector3(.190,.066,-.020)
 for i in (4 if stage==2 else 7):
  var a:=float(i)*2.41
  var spread:=Vector3(sin(a)*.070,0.,cos(a)*.088)
  var low:=center+spread*.28+Vector3(0.,-.046,0.)
  var high:=center+spread*1.26+Vector3(-.044,.155+float(i%3)*.022,0.) if stage==2 else Vector3(.32+.032*i,.184+float(i%3)*.051,spread.z*1.03)
  var lateral:=Vector3(cos(a)*.043,0.,sin(a)*.043)*(1.0 if stage==2 else 1.55)
  _tri(st,low-lateral,high-lateral*.39,high+lateral*.39,Vector2(0.,0.),Vector2(0.,1.),Vector2(1.,1.),Vector3.UP)
  _tri(st,low-lateral,high+lateral*.39,low+lateral,Vector2(0.,0.),Vector2(1.,1.),Vector2(1.,0.),Vector3.UP)
 st.generate_normals()
 var curtains:=_mount(root,"FlowingFireCurtains",st.commit(),pulse)
 curtains.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 curtains.set_meta("forge_decoration",true)
 curtains.set_meta("forge_fit_ignore",true)
 var spark_mesh:=SphereMesh.new()
 spark_mesh.radial_segments=5
 spark_mesh.rings=3
 spark_mesh.radius=.010
 spark_mesh.height=.020
 var spark_mat:=StandardMaterial3D.new()
 spark_mat.albedo_color=Color("ffb135")
 spark_mat.emission_enabled=true
 spark_mat.emission=Color("ff961a")
 spark_mat.emission_energy_multiplier=1.18
 for i in (6 if stage==2 else 10):
  var a:=float(i)*2.399
  var p:=center+Vector3(cos(a)*.23,.048+float(i%3)*.060,sin(a)*.132)
  var spark:=_mount(root,"EmberSpark",spark_mesh,spark_mat)
  spark.position=p
  spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if spark.is_inside_tree():
   var t:=spark.create_tween().set_loops()
   var speed:=.93+float(i%4)*.18
   t.tween_property(spark,"position",p+Vector3(-.051,.160,.019),speed).from(p)
   t.parallel().tween_property(spark,"scale",Vector3.ONE*.20,speed).from(Vector3.ONE)
   t.tween_interval(float(i%3)*.111)

