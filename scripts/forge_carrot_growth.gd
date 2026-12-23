
extends RefCounted

const MeshCraft=preload("res://scripts/mesh_craft.gd")
const RootSkin=preload("res://shaders/forge_carrot_skin.gdshader")
const Gardens=preload("res://scripts/forge_carrot_gardens.gd")
const SKY="res://scripts/forge_carrot_sky.gd"
const PLANET="res://scripts/forge_carrot_planet.gd"
const LENGTH: Array=[1.32,1.35,1.45,1.48,1.51,1.57,1.48,1.26]
const WIDTH: Array=[.170,.155,.120,.145,.170,.229,.247,.534]
const SHAPE: Array=[.19,.63,.88,1.,.985,.91,.795,.666,.531,.397,.255,.121,.003]
const TURNS: Array=[0.,1.52,3.02,3.06,3.06,3.06,2.48,1.20]
const OUTER: Array=[0.,.106,.218,.220,.198,.227,.247,.210]
const BELT: Array=[0.,.242,.207,.292,.294,.331,.240,.242]

static func has_custom_body(stage:int) -> bool:
 return (stage==6 and ResourceLoader.exists(SKY)) or (stage==7 and ResourceLoader.exists(PLANET))

static func _shape(stage: int,t: float) -> float:
 var q:=clampf(t,0.,1.)
 if stage==7:return sqrt(maxf(.000008,1.-pow(2.*q-1.,2.)))
 var u:=q*(SHAPE.size()-1)
 var i:=mini(floori(u),SHAPE.size()-2)
 var m:=u-i
 var a: float=SHAPE[maxi(0,i-1)]
 var b: float=SHAPE[i]
 var c: float=SHAPE[i+1]
 var d: float=SHAPE[mini(i+2,SHAPE.size()-1)]
 var root:=b+.50*m*(c-a+m*(2.*a-5.*b+4.*c-d+m*(3.*(b-c)+d-a)))
 return clampf(root,minf(b,c),maxf(b,c)+.025)

static func _core_point(stage: int,t: float,phi: float) -> Vector3:
 var root: float=WIDTH[stage]*_shape(stage,t)
 var trough:=0.
 for i in 7:
  var f:=float(i)
  var scar: float=.13+f*.104+.019*sin(f*4.1)+.017*sin(phi*2.+f*4.)+.009*sin(phi*4.-f)
  var window:=smoothstep(-.32,.20,cos(phi+.71*f))
  var valley:=exp(-pow((t-scar)/(.0064+.002*cos(f)),2.))
  trough=maxf(trough,window*valley*(.035+.025*sin(f*2.3)*sin(f*2.3)))
 var r:=root*(1.+.036*sin(phi*5.+t*8.3)+.019*sin(phi*3.-t*8.)+.013*sin(t*47.+phi*7.)-trough)
 var out:=Vector3(-.415+LENGTH[stage]*t,.040+(r*cos(phi))*(.82 if stage<7 else 1.),r*sin(phi))
 if stage<7:
  out.y+=.025*sin(PI*t)*sin(t*4.1)
  out.z+=.018*sin(PI*t)*sin(t*6.3)
 return out

static func body(stage: int,part: int=0) -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cuts:=72
 var sides:=28
 var start:=38 if part==2 else 0
 var end:=35 if part==1 else cuts
 for i in range(start,end):
  for j in sides:
   var a:=_body_vertex(stage,i,j,cuts,sides)
   var b:=_body_vertex(stage,i+1,j,cuts,sides)
   var c:=_body_vertex(stage,i+1,j+1,cuts,sides)
   var d:=_body_vertex(stage,i,j+1,cuts,sides)
   var phi:=TAU*(float(j)+.5)/sides
   var n:=Vector3(0.,cos(phi),sin(phi))
   if (i+j)%2==0:
    _tri(st,a,b,c,n,.59 if stage==0 else .43)
    _tri(st,a,c,d,n,.59 if stage==0 else .43)
   else:
    _tri(st,a,b,d,n,.59 if stage==0 else .43)
    _tri(st,b,c,d,n,.59 if stage==0 else .43)
 for i in [start,end]:
  for j in sides:
   var u:=float(i)/cuts
   var p:=Vector3(-.415+LENGTH[stage]*u,.04,0.)
   _tri(st,[p,Vector2(u,.5)],_body_vertex(stage,i,j,cuts,sides),_body_vertex(stage,i,j+1,cuts,sides),Vector3.LEFT if i==start else Vector3.RIGHT)
 st.index()
 return st.commit()

static func _body_vertex(stage:int,i:int,j:int,cuts:int,sides:int) -> Array:
 var t:=float(i)/cuts
 var phi:=TAU*float(j)/sides
 if i not in [0,cuts]:t+=.0022*sin(i*3.8+j*4.486)
 var n:=(_core_point(stage,t,phi+.012)-_core_point(stage,t,phi-.012)).cross(
  _core_point(stage,minf(t+.003,1.),phi)-_core_point(stage,maxf(t-.003,0.),phi)).normalized()
 var r:=Vector3(0.,cos(phi),sin(phi))
 if n.dot(r)<0.:n=-n
 return [_core_point(stage,t,phi),Vector2(t,float(j)/sides),n]

static func _tri(st: SurfaceTool,a: Array,b: Array,c: Array,out: Vector3,blend: float=0.) -> void:
 var ca: Vector3=c[0]-a[0]
 var ba: Vector3=b[0]-a[0]
 var normal:=ca.cross(ba)
 if normal.length_squared()<.000000000005:return
 normal=normal.normalized()
 var order: Array=[a,b,c]
 if normal.dot(out)<0.:
  normal=-normal
  order=[a,c,b]
 for v in order:
  var lighting:=normal
  if blend>0. and v.size()>2:lighting=normal.lerp(v[2],blend).normalized()
  st.set_normal(lighting)
  st.set_uv(v[1])
  st.add_vertex(v[0])

static func _spiral(stage:int,u:float) -> float:
 return TAU*TURNS[stage]*u-1.30

static func _belt_point(stage: int,u: float,side: float,width: float,offset: float=0.) -> Vector3:
 var phi:=_spiral(stage,u)
 var t:=lerpf(.14,.91,u)
 var start_fade:=smoothstep(.0,.10,u)
 var end_fade:=1.-smoothstep(.80,1.0,u)
 var taper:=lerpf(1.05,.24,pow(u,1.42))*(.14+.86*start_fade)*(.26+.74*end_fade)
 var t_edge: float=t+side*BELT[stage]*taper
 var p:=_core_point(stage,t_edge,phi)
 var rise: float=width*OUTER[stage]*pow(1.-u*.79,.63)*(.14+.86*start_fade)*(.16+.84*end_fade)
 return p+Vector3(offset*.32,cos(phi)*(.82*rise+offset),sin(phi)*(rise+offset))

static func _ribbon_point(stage: int,u: float,j: int) -> Array:
 # A continuous solid wedge, not a tube: narrow inside and a definite angled outer edge.
 var side: float=[-.51,-.48,.08,.43,.50,-.37][j]
 var front: float=[-.09,.58,1.,.82,.10,-.12][j]
 return [_belt_point(stage,u,side,front),Vector2(u,float(j)/5.)]

static func _ribbon(parent: Node3D,stage: int) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var pieces:=112
 for i in pieces:
  var t:=float(i)/pieces
  var u:=float(i+1)/pieces
  var phi:=_spiral(stage,(t+u)*.5)
  var radial:=Vector3(0.,cos(phi),sin(phi))
  for j in 6:
   var k: int=(j+1)%6
   var normal:=radial if j in [0,1,2] else -radial
   if j==0:normal=(radial+Vector3.LEFT*.8).normalized()
   if j in [2,3]:normal=(radial+Vector3.RIGHT*.83).normalized()
   _tri(st,_ribbon_point(stage,t,j),_ribbon_point(stage,u,j),_ribbon_point(stage,u,k),normal)
   _tri(st,_ribbon_point(stage,t,j),_ribbon_point(stage,u,k),_ribbon_point(stage,t,k),normal)
 for u:float in [0.,1.]:
  for j in range(1,5):
   _tri(st,_ribbon_point(stage,u,0),_ribbon_point(stage,u,j),_ribbon_point(stage,u,j+1),Vector3.LEFT if u==0. else Vector3.RIGHT)
 st.index()
 var m:=ShaderMaterial.new()
 m.shader=RootSkin
 m.set_shader_parameter("growth",float(stage))
 m.set_shader_parameter("side_root",true)
 var model:=MeshInstance3D.new()
 model.name="CarrotPeelSpiral"
 model.mesh=st.commit()
 model.material_override=m
 parent.add_child(model)

static func _soil_point(stage:int,t:float,crosswise:float) -> Vector3:
 return _belt_point(stage,t,lerpf(.443,-.041,crosswise),lerpf(.85,.954,crosswise),.024)

static func _soil(parent:Node3D,stage:int) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 133:
  var a:=lerpf(.065,.944,float(i)/133.)
  var b:=lerpf(.065,.944,float(i+1)/133.)
  for j in 5:
   var c:=float(j)/5.
   var d:=float(j+1)/5.
   var ph:=_spiral(stage,(a+b)*.5)
   var n:=Vector3(.85,cos(ph)*.63,sin(ph)*.63)
   var p: Array=[_soil_point(stage,a,c),Vector2(a,c)]
   var q: Array=[_soil_point(stage,b,c),Vector2(b,c)]
   var r: Array=[_soil_point(stage,b,d),Vector2(b,d)]
   var s: Array=[_soil_point(stage,a,d),Vector2(a,d)]
   _tri(st,p,q,r,n)
   _tri(st,p,r,s,n)
 st.index()
 var dirt:=MeshInstance3D.new()
 dirt.name="ContinuousLoamTerraces"
 dirt.mesh=st.commit()
 var mat:=ShaderMaterial.new()
 var sh:=Shader.new()
 sh.code="shader_type spatial; render_mode cull_disabled; void fragment(){float u=UV.x;float v=UV.y;float grit=fract(sin(dot(floor(vec2(u*248.,v*38.)),vec2(12.9898,78.233)))*43758.5453);float seam=smoothstep(.1,.23,v)*(1.-smoothstep(.78,.99,v));ALBEDO=mix(vec3(.113,.048,.019),vec3(.252,.086,.027),grit*.48+seam*.22);ROUGHNESS=.94;}"
 mat.shader=sh
 dirt.material_override=mat
 parent.add_child(dirt)
 var g:=MeshCraft.new()
 for i in 54:
  var f:=float(i)
  var t:=.106+.0129*f+.003*sin(f*11.0)
  var col:=.25+float(i%2)*.51
  var p:=_soil_point(stage,t,col)
  var ph:=_spiral(stage,t)
  var n:=Vector3(.54,cos(ph)*.76,sin(ph)*.76).normalized()
  var tangent:=Vector3(0.,-sin(ph),cos(ph))
  var hue:=Color(["86a733","5a8029","7e9b29"][i%3])
  var h:=.037+.009*sin(i*6.6)
  var stem:=p+n*h
  g.egg(p+n*.011,Vector3(.026,.032,.025),"TerraceCarrots",Color("ec8119"),Basis(Quaternion(Vector3.UP,n)),6)
  for k in 3:
   var tip:=stem+n*(.024+.007*k)+tangent*(float(k)-1.)*.019
   _leaf(g,p+n*.008,tip,.010,"TerraceLeaf%d"%(i%3),hue,n)
  if i%3==0:
   var rock:=_soil_point(stage,t,1.)+n*.009
   g.egg(rock,Vector3(.026,.020,.022),"LoamStones",Color("876448"),Basis.IDENTITY,6)
 for part in g.mount(parent):part.set_meta("forge_decoration",true)

static func _path(phi: float,r: Vector2,center: Vector3,tilt: float) -> Vector3:
 return center+Vector3(cos(phi)*r.x,sin(phi)*tilt+.050*cos(phi),sin(phi)*r.y)

static func _effect(parent:Node3D,stage:int) -> void:
 var g:=MeshCraft.new()
 var center:=Vector3(.28,.09,0.)
 var span:=Vector2(.61,.272) if stage==2 else Vector2(.63,.389 if stage<5 else .445)
 for i in (9 if stage==2 else 13):
  var angle:=TAU*float(i)/(9. if stage==2 else 13.)+.22
  var rad:=span*(.94+.101*sin(float(i)*4.25))
  var rock:=MeshInstance3D.new()
  var crystal:=SphereMesh.new()
  crystal.radial_segments=5+i%3
  crystal.rings=3+i%2
  var size:=.014+.025*(.5+.5*sin(float(i)*4.36))
  crystal.radius=size
  crystal.height=size*(1.3 if i%3==0 else 2.5)
  rock.mesh=crystal
  rock.scale=Vector3(1.45,.79+float(i%3)*.24,1.25)
  rock.rotation=Vector3(i*.26,i*.46,i*.76)
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color(["7d563a","ac7e4d","a16c41"][i%3])
  mat.roughness=.88
  rock.material_override=mat
  rock.name="FloatingRock%d"%i
  rock.set_meta("forge_decoration",true)
  var tilt:=.18+float(i%3)*.015
  rock.position=_path(angle,rad,center,tilt)
  parent.add_child(rock)
  var travel:=rock.create_tween().set_loops()
  travel.tween_method(func(ph:float):rock.position=_path(angle+ph,rad,center,tilt),0.,TAU,23.+float(i%3)*5.)
 if stage>=3:
  for ring in (2 if stage==5 else 1):
   var orbit_span:=span+Vector2.ONE*float(ring)*.039
   for i in 80:
    if i%19 in [0,1,2,3,4]:continue
    var a:=TAU*float(i)/80.
    var b:=TAU*float(i+1)/80.
    g.rod(_path(a,orbit_span,center,.166+float(ring)*.063),_path(b,orbit_span,center,.166+float(ring)*.063),.0028+float(ring)*.001,"GoldenOrbit",Color("ffb945"),-1.,5)
  for m in g.mount(parent):
   m.set_meta("forge_decoration",true)
   var mat:=m.material_override as StandardMaterial3D
   mat.emission_enabled=true
   mat.emission=Color("ffa021")
   mat.emission_energy_multiplier=.42

static func _leaf(g: RefCounted,a: Vector3,b: Vector3,w: float,name: String,tint: Color,up: Vector3=Vector3.UP) -> void:
 g.leaf(a,a.lerp(b,.49)+up*w*1.55,b,w,name,tint)

static func embellish(parent: Node3D,stage: int) -> void:
 if has_custom_body(stage):
  var script:Script=load(SKY if stage==6 else PLANET)
  script.dress(parent)
  return
 if stage>=1:_ribbon(parent,stage)
 if stage>=2:_effect(parent,stage)
 if stage>=3:_soil(parent,stage)
 if stage>=4 and stage<=5:
  var set:=Node3D.new()
  set.name="FarmDiorama"
  set.position=Vector3(0.,.027,.025)
  parent.add_child(set)
  Gardens.dress(set,stage)

static func _mini_pommel(g: RefCounted) -> void:
 var root:=Color("df6f12")
 var points: Array=[[-.867,.005],[-.853,.022],[-.824,.037],[-.801,.042],[-.782,.030],[-.777,.022]]
 for i in range(points.size()-1):
  var a: Array=points[i]
  var b: Array=points[i+1]
  g.rod(Vector3(a[0],0.,0.),Vector3(b[0],0.,0.),a[1],"CarrotPommel",root,b[1],9)
 var c:=Vector3(-.867,0.,0.)
 for i in 5:
  var phi:=float(i)*TAU/5.
  _leaf(g,c,c+Vector3(-.041,.019*cos(phi),.019*sin(phi)),.009,"PommelSprout",Color("718e33"))

static func fittings(parent: Node3D,stage: int,_cracked: bool) -> void:
 var g:=MeshCraft.new()
 var a:=Vector3(-.775,0.,0.)
 var b:=Vector3(-.446,0.,0.)
 g.rod(a,b,.050,"LeatherCore",Color("593722"),.048,12)
 for wrap in 2:
  for i in 40:
   var t:=float(i)/40.
   var q:=float(i+1)/40.
   var theta:=TAU*(3.5 if wrap==0 else -3.5)
   var first:=a.lerp(b,t)+Vector3(0.,cos(t*theta),sin(t*theta))*(.052+float(wrap)*.003)
   var next:=a.lerp(b,q)+Vector3(0.,cos(q*theta),sin(q*theta))*(.052+float(wrap)*.003)
   g.rod(first,next,.0062,"LeatherCross%d"%wrap,Color("a4663a") if wrap==0 else Color("86512e"),.006,5)
 for x in [-.777,-.465]:
  g.rod(Vector3(x-.016,0.,0.),Vector3(x+.016,0.,0.),.055,"BrassLeatherCollar",Color("a16633"),.057,10)
 _mini_pommel(g)
 var crown:=Vector3(-.418,.031,0.)
 var palette: Array=["3c6427","5c8732","79a341","4e7f2d","8bac47"]
 for i in 22:
  var phi:=float(i)*2.399963
  var r:=.115+.087*pow(.50+.50*sin(float(i)*4.35),1.43)
  var side:=sin(phi)
  var tip:=crown+Vector3(cos(phi)*r*.76,.037+.073*absf(cos(phi*.72))-.084*sin(phi)*sin(phi),side*r)
  var width:=.018+.018*(.5+.5*sin(float(i)*3.95))
  var color:=Color(palette[i%palette.size()])
  _leaf(g,crown,tip,width,"CarrotCrown%d"%(i%5),color)
  if i%3==0:g.rod(crown+Vector3.UP*.010,crown.lerp(tip,.79)+Vector3.UP*.024,.0039,"CrownLeafVeins",color.lightened(.22),.0017,5)
 if stage>=6:
  for i in 4:
   var tip:=crown+Vector3(-.081+.01*i,.066,(float(i)-1.5)*.058)
   _leaf(g,crown,tip,.019,"PeakCrown",Color("6b9437"))
 g.mount(parent)
