extends RefCounted
## +30 model. A static handle meets a rotating spherical world at its south pole.
const Craft=preload("res://scripts/mesh_craft.gd")
const R:=.602
const CENTER:=Vector3(.230,.045,0.)
const ORANGE:=Color("ea6a10")
const LEAF:=Color("598f2d")
const YOUNG:=Color("8ab641")
const LOAM:=Color("834929")
const GRASS:=Color("7fa632")
const ROOF:=Color("a93c25")
const TIMBER:=Color("8c5533")
const STONE:=Color("a69778")
const SKIN=preload("res://shaders/forge_carrot_planet_skin.gdshader")
const RING=preload("res://shaders/forge_carrot_planet_ring.gdshader")
const WATER=preload("res://shaders/forge_carrot_planet_water.gdshader")

static func dress(parent: Node3D) -> void:
 var display:=Node3D.new()
 display.name="CarrotPlanet"
 display.position=CENTER
 parent.add_child(display)
 var world:=Node3D.new()
 world.name="RotatingWorld"
 display.add_child(world)
 var ball:=SphereMesh.new()
 ball.radius=R
 ball.height=R*2.
 ball.radial_segments=72
 ball.rings=42
 var mat:=ShaderMaterial.new()
 mat.shader=SKIN
 _mesh(world,"SphericalCarrotCore",ball,mat).rotation.z=-PI*.5
 _stitch(parent)
 _stratum(world)
 _crown(world)
 # Alternating latitudes bring villages and farms onto the front, flank and back.
 for i in 8:
  var a: float=[.51,1.34,2.22,2.93,3.73,4.56,5.33,6.02][i]
  var x: float=[.35,-.26,.32,-.37,.28,-.23,.23,-.37][i]
  var normal:=Vector3(x,cos(a)*sqrt(1.-x*x),sin(a)*sqrt(1.-x*x))
  _garden(world,normal,i)
 _river(world,.58)
 _river(world,3.26)
 _river(world,5.22)
 var sky:=Node3D.new()
 sky.name="InclinedOrbit"
 sky.basis=Basis(Vector3.RIGHT,deg_to_rad(54.))*Basis(Vector3.BACK,deg_to_rad(25.))
 display.add_child(sky)
 _rings(sky)
 _satellite(sky,.793,.78,14.5,1.)
 _satellite(sky,.856,3.91,22.,.74)
 _stars(sky)
 _spin(world,"rotation:x",38.)

static func _mesh(parent: Node3D,label: String,mesh: Mesh,mat: Material) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.name=label
 part.mesh=mesh
 part.material_override=mat
 parent.add_child(part)
 return part

static func _spin(node: Node3D,field: String,time: float) -> void:
 if not node.is_inside_tree():return
 var tween:=node.create_tween().set_loops()
 tween.tween_property(node,field,TAU,time).from(0.)

static func _stitch(parent: Node3D) -> void:
 var c:=Craft.new()
 var base:=Vector3(-.421,.038,0.)
 c.rod(base-Vector3.RIGHT*.034,base+Vector3.RIGHT*.085,.049,"PlanetRootNeck",Color("d36b1c"),.142,11)
 c.rod(base+Vector3.RIGHT*.065,base+Vector3.RIGHT*.143,.142,"PlanetRootFlare",Color("c85b16"),.194,13)
 c.mount(parent)

static func _band_point(u: float,v: float,height: float) -> Vector3:
 var phi:=u*TAU*2.22+.26
 var latitude:=lerpf(-1.01,1.00,u)+v
 return Vector3(sin(latitude),cos(latitude)*cos(phi),cos(latitude)*sin(phi))*(R+height)

static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tex: Array[Vector2]=[]) -> void:
 var n:=(c-a).cross(b-a).normalized()
 if n.length_squared()<.00001:return
 for i in 3:
  st.set_normal(n)
  if not tex.is_empty():st.set_uv(tex[i])
  st.add_vertex([a,b,c][i])

static func _stratum(parent: Node3D) -> void:
 var builder:=SurfaceTool.new()
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 var trace:=SurfaceTool.new()
 trace.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 144:
  var u:=float(i)/144.
  var v:=float(i+1)/144.
  var x:=.065+.021*sin(PI*u)+.008*sin(u*34.)
  var y:=.065+.021*sin(PI*v)+.008*sin(v*34.)
  var a:=_band_point(u,-x,.003)
  var b:=_band_point(v,-y,.003)
  var c:=_band_point(v,-y*.70,.034)
  var d:=_band_point(u,-x*.70,.034)
  var e:=_band_point(u,x,.020)
  var f:=_band_point(v,y,.020)
  _face(builder,a,b,c)
  _face(builder,a,c,d)
  _face(builder,d,c,f)
  _face(builder,d,f,e)
  var g:=_band_point(u,x*1.04,.003)
  var h:=_band_point(v,y*1.04,.003)
  _face(builder,e,f,h)
  _face(builder,e,h,g)
  _face(trace,d,c,_band_point(v,-y*.51,.035))
  _face(trace,d,_band_point(v,-y*.51,.035),_band_point(u,-x*.51,.035))
 var clay:=StandardMaterial3D.new()
 clay.albedo_color=Color("db5716")
 clay.roughness=.74
 clay.cull_mode=BaseMaterial3D.CULL_DISABLED
 var rim:=clay.duplicate() as StandardMaterial3D
 rim.albedo_color=Color("f2a14c")
 _mesh(parent,"SphericalSoilSpiral",builder.commit(),clay)
 _mesh(parent,"SpiralCutLip",trace.commit(),rim)

static func _crown(world: Node3D) -> void:
 var c:=Craft.new()
 var hub:=Vector3(R-.012,0.,0.)
 for i in 10:
  var a:=float(i)*2.399
  var outer:=Vector3(.186+.035*float(i%3),cos(a)*(.185+.017*(i%3)),sin(a)*(.185+.017*(i%3)))
  var b:=hub+outer*.57+Vector3.RIGHT*.056
  var tip:=hub+outer
  var tint:=LEAF.lerp(YOUNG,float(i%4)/3.)
  c.leaf(hub,b,tip,.044+float(i%3)*.007,"CrownLeaf%d"%(i%3),tint,1.45)
  c.rod(hub,b,.008,"CrownStems",Color("678e27"),.005,6)
  for j in 3:
   var t:=.35+.18*float(j)
   var root:=hub.lerp(tip,t)+Vector3.RIGHT*.031
   for side in [-1.,1.]:
    var sprig: Vector3=root+outer*.22+Vector3(0.,-sin(a),cos(a))*side*.048
    c.leaf(root,root.lerp(sprig,.49)+Vector3.RIGHT*.018,sprig,.015,"CrownLeaflets",YOUNG,1.09)
 c.mount(world)

static func _island_basis(normal: Vector3) -> Basis:
 var tangential_x: Vector3=(Vector3.RIGHT-normal*normal.x).normalized()
 return Basis(tangential_x,normal,tangential_x.cross(normal)).orthonormalized()

static func _garden(world: Node3D,up: Vector3,index: int) -> void:
 var garden:=Node3D.new()
 garden.name="RadialGarden%d"%index
 garden.transform=Transform3D(_island_basis(up),up*(R-.016))
 world.add_child(garden)
 var c:=Craft.new()
 var w: float=[.365,.340,.323,.303,.361,.344,.307,.310][index]
 var d: float=[.319,.272,.258,.294,.330,.287,.271,.257][index]
 c.egg(Vector3(0.,.002,0.),Vector3(w,.095,d),"RaisedOrangeGround",Color("d37625"),Basis.IDENTITY,10)
 c.egg(Vector3(0.,.030,0.),Vector3(w*.97,.072,d*.97),"GreenSod",GRASS,Basis.IDENTITY,12)
 c.egg(Vector3(-.062,.045,-.046),Vector3(w*.47,.059,d*.43),"Hummocks",Color("8fb248"),Basis.IDENTITY,9)
 _field(c,Vector3(-.066,.061,.029),.122,.100,index)
 for k in 7:
  var t:=float(k)*.19
  c.egg(Vector3(cos(t*3.)*.036+.037,.065,sin(t*1.5-.8)*.098),Vector3(.038,.013,.026),"SandTrack",Color("c9aa72"),Basis.IDENTITY,6)
 for k in 4:
  var a:=float(k)*1.96+float(index)
  c.egg(Vector3(cos(a)*w*.42,.038,sin(a)*d*.43),Vector3(.027,.022,.023),"EdgeRocks",STONE,Basis.IDENTITY,6)
 _tree(c,Vector3(.099,.050,-.055),.81)
 _tree(c,Vector3(-.098,.050,-.091),.66)
 if index in [0,2,4,6]:
  _house(c,Vector3(.067,.064,.043),.89 if index<3 else .74,index)
 if index in [1,5]:
  _mill(garden,c,Vector3(.064,.069,.035),.93)
 if index in [3,7]:
  _house(c,Vector3(.051,.065,.037),.67,index)
  _fence(c,Vector3(-.071,.061,.075),.125)
 c.mount(garden)

static func _field(c: RefCounted,p: Vector3,width: float,depth: float,seed: int) -> void:
 c.egg(p,Vector3(width+.018,.031,depth+.017),"CultivatedSoil",LOAM,Basis.IDENTITY,9)
 for i in 3:
  var rz:=(float(i)-1.)*depth*.30
  c.rod(p+Vector3(-width*.39,.013,rz),p+Vector3(width*.39,.013,rz),.009,"EarthFurrows",Color("aa673c"),.010,6)
  for j in 4:
   var start:=p+Vector3((float(j)-1.5)*width*.218,.020,rz+.003*sin(seed+j*1.4))
   c.egg(start+Vector3.UP*.006,Vector3(.012,.020,.012),"BabyCarrots",Color("f98b33"),Basis.IDENTITY,6)
   for k in 3:
    var a:=float(k)*2.09+float(j)
    var end:=start+Vector3(cos(a)*.009,.031+float(k)*.002,sin(a)*.009)
    c.leaf(start+Vector3.UP*.012,start.lerp(end,.7)+Vector3.UP*.007,end,.005,"FieldSprouts",YOUNG)

static func _tree(c: RefCounted,p: Vector3,s: float) -> void:
 c.rod(p,p+Vector3.UP*.061*s,.007*s,"TreeTrunks",TIMBER,.004*s,6)
 for i in 4:
  var a:=float(i)*2.39
  var offset:=Vector3(cos(a)*.025,.064+.009*float(i),sin(a)*.025)*s
  c.egg(p+offset,Vector3(.055,.051,.057)*s,"TreeLeaves%d"%(i%2),LEAF if i%2==0 else YOUNG,Basis.IDENTITY,7)

static func _box(c: RefCounted,p: Vector3,s: Vector3,rot: Basis,label: String,tint: Color) -> void:
 var b:=BoxMesh.new()
 b.size=s
 c.add(b,Transform3D(rot,p),label,tint)

static func _house(c: RefCounted,p: Vector3,s: float,i: int) -> void:
 var wall:=Color("e0aa64") if i%2==0 else Color("c98447")
 c.box(p+Vector3(0.,.035,0.)*s,Vector3(.103,.070,.087)*s,"VillageWalls",wall)
 c.box(p+Vector3(0.,.002,0.)*s,Vector3(.116,.015,.105)*s,"StoneFoundations",STONE)
 for side: float in [-1.,1.]:
  var slant:=Basis(Vector3.RIGHT,-side*.54)
  _box(c,p+Vector3(0.,.080,side*.022)*s,Vector3(.133,.015,.062)*s,slant,"ClayRoofs",ROOF)
  for j in 3:
   var x:=(float(j)-1.)*.034
   _box(c,p+Vector3(x,.088,side*.027)*s,Vector3(.004,.006,.051)*s,slant,"TerracottaRibs",Color("d36a48"))
  c.box(p+Vector3(.032*side,.040,.045)*s,Vector3(.018,.023,.006)*s,"AmberWindows",Color("f5be5d"))
  c.box(p+Vector3(.048*side,.034,.045)*s,Vector3(.008,.068,.007)*s,"HalfTimber",TIMBER)
 c.box(p+Vector3(0.,.022,.047)*s,Vector3(.024,.039,.007)*s,"CottageDoor",Color("70432d"))
 c.box(p+Vector3(-.034,.110,-.016)*s,Vector3(.017,.039,.017)*s,"Chimneys",STONE)
 c.box(p+Vector3(-.034,.131,-.016)*s,Vector3(.023,.008,.023)*s,"ChimneyCaps",Color("baa786"))

static func _fence(c: RefCounted,p: Vector3,width: float) -> void:
 for i in range(5):
  var x:=width*(float(i)/4.-.5)
  c.rod(p+Vector3(x,0.,0.),p+Vector3(x,.026,0.),.004,"FencePosts",TIMBER,.004,6)
 for y: float in [.009,.019]:
  c.rod(p+Vector3(-width*.5,y,0.),p+Vector3(width*.5,y,0.),.003,"FenceRails",Color("ab7043"),.003,6)

static func _mill(garden: Node3D,craft: RefCounted,p: Vector3,s: float) -> void:
 craft.rod(p,p+Vector3.UP*.104*s,.039*s,"MillStone",Color("e7d5ad"),.027*s,10)
 craft.rod(p+Vector3.UP*.093*s,p+Vector3.UP*.142*s,.036*s,"MillRoof",ROOF,.004*s,10)
 craft.box(p+Vector3(0.,.024,.036)*s,Vector3(.020,.043,.007)*s,"MillDoors",TIMBER)
 var wheel:=Node3D.new()
 wheel.name="WorkingWindmill"
 wheel.position=p+Vector3(0.,.097,.044)*s
 garden.add_child(wheel)
 var c:=Craft.new()
 c.rod(Vector3.ZERO,Vector3(0.,0.,.013*s),.012*s,"WindHub",TIMBER,.01*s,8)
 for i in 4:
  var a:=(float(i)+.55)*PI*.5
  var dir:=Vector3(cos(a),sin(a),0.)
  var across:=Vector3(-dir.y,dir.x,0.)
  c.rod(Vector3.ZERO,dir*.081*s,.0042*s,"SailArms",TIMBER,.0042*s,6)
  _box(c,(dir*.058+across*.008)*s,Vector3(.058,.021,.006)*s,Basis(Vector3.BACK,a),"LinenSails",Color("ffdeb4"))
  for j in 3:
   var k:=(.036+float(j)*.018)*s
   c.rod(dir*k-across*.007*s,dir*k+across*.021*s,.0023*s,"SailBraces",TIMBER,.0023*s,5)
 c.mount(wheel)
 _spin(wheel,"rotation:z",5.+s)

static func _river(world: Node3D,around: float) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 36:
  var t:=float(i)/36.
  var u:=float(i+1)/36.
  var left:=_river_pt(t,-1.,around)
  var right:=_river_pt(t,1.,around)
  var nextl:=_river_pt(u,-1.,around)
  var nextr:=_river_pt(u,1.,around)
  _face(st,left,nextl,nextr,[Vector2(0.,t),Vector2(0.,u),Vector2(1.,u)])
  _face(st,left,nextr,right,[Vector2(0.,t),Vector2(1.,u),Vector2(1.,t)])
 var mat:=ShaderMaterial.new()
 mat.shader=WATER
 var water:=_mesh(world,"RiverAndFalls",st.commit(),mat)
 water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _river_pt(t: float,s: float,around: float) -> Vector3:
 var mouth:=.32+.68*smoothstep(0.,.055,t)*(1.-smoothstep(.94,1.,t))
 var a:=around+sin(t*5.1+.52)*.19+t*.18+s*(.034+.012*sin(t*PI))*mouth
 var x:=lerpf(.60,-.60,t)
 var radial:=Vector3(x,cos(a)*sqrt(1.-x*x),sin(a)*sqrt(1.-x*x))
 var cascade:=smoothstep(.66,.79,t)*(1.-smoothstep(.84,1.,t))
 return radial*(R+.041+.092*cascade)

static func _rings(sky: Node3D) -> void:
 for k in 3:
  var st:=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var r: float=[.726,.778,.827][k]
  var w: float=[.026,.0125,.0075][k]
  for j in 126:
   var a:=float(j)/126.
   var b:=float(j+1)/126.
   var d:=Vector3(0.,cos(a*TAU),sin(a*TAU))
   var e:=Vector3(0.,cos(b*TAU),sin(b*TAU))
   var p:=d*(r-w)
   var q:=d*(r+w)
   var s:=e*(r-w)
   var t:=e*(r+w)
   _face(st,p,s,t,[Vector2(a,0.),Vector2(b,0.),Vector2(b,1.)])
   _face(st,p,t,q,[Vector2(a,0.),Vector2(b,1.),Vector2(a,1.)])
  var shader:=ShaderMaterial.new()
  shader.shader=RING
  shader.set_shader_parameter("density",[.68,.49,.33][k])
  shader.set_shader_parameter("phase",float(k)*1.9)
  var ring:=_mesh(sky,"GoldenRing%d"%k,st.commit(),shader)
  ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _satellite(sky: Node3D,r: float,phase: float,period: float,size: float) -> void:
 var orbit:=Node3D.new()
 orbit.name="CarrotSatelliteOrbit"
 sky.add_child(orbit)
 var moon:=Node3D.new()
 moon.name="MiniCarrotMoon"
 moon.position=Vector3(0.,cos(phase)*r,sin(phase)*r)
 moon.rotation.y=phase*.47
 orbit.add_child(moon)
 var c:=Craft.new()
 c.egg(Vector3(.006,0.,0.),Vector3(.100,.078,.077)*size,"SatelliteRoot",ORANGE,Basis.IDENTITY,12)
 c.rod(Vector3(-.026,0.,0.)*size,Vector3(-.091,0.,0.)*size,.031*size,"SatelliteTaper",Color("d96614"),.001*size,10)
 for i in 5:
  var a:=float(i)*TAU/5.
  var b:=Vector3(.086+.009*(i%2),cos(a)*.022,sin(a)*.022)*size
  var p:=Vector3(.042,0.,0.)*size
  c.leaf(p,p.lerp(b,.50)+Vector3.RIGHT*.016,b,.009*size,"SatelliteLeaves",YOUNG)
 c.mount(moon)
 _spin(orbit,"rotation:x",period)

static func _stars(sky: Node3D) -> void:
 var craft:=Craft.new()
 for i in 15:
  var a:=float(i)*2.399
  var radius:=.831+.064*sin(float(i)*1.51)
  var p:=Vector3(.069*cos(float(i)*1.81),cos(a)*radius,sin(a)*radius)
  var n:=.009+.008*float(i%3)
  if i%4==0:
   craft.rod(p-Vector3.RIGHT*n,p+Vector3.RIGHT*n,.0019,"StationaryStars",Color("ffca63"),.002,5)
   var t:=Vector3(0.,-sin(a),cos(a))*n
   craft.rod(p-t,p+t,.0019,"StationaryStars",Color("ffca63"),.002,5)
  else:
   craft.egg(p,Vector3.ONE*n*.50,"StationaryStars",Color("ffca63"),Basis.IDENTITY,6)
 var stars:=Node3D.new()
 stars.name="OrbitalSparks"
 sky.add_child(stars)
 for instance in craft.mount(stars):
  var material:=ShaderMaterial.new()
  material.shader=RING
  material.set_shader_parameter("sparkle",true)
  instance.material_override=material
  instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _spin(stars,"rotation:x",31.)

