extends Node3D
## Passive model. Only a persisted Farm batch changes the contents or the lid.
const Craft := preload("res://scripts/mesh_craft.gd")
const GRAIN := preload("res://assets/farm_compost/weathered_boards.gdshader")
const SOURCE := "res://assets/farm_compost/slatted_timber_compost_bin_cc0.glb"
const FOOT := preload("res://scripts/ranch_layout.gd").COMPOST
const DRESSING_HALF := Vector2(.72,.72)
const WOOD := Color("81694d")
const LIGHT := Color("a48861")
const IRON := Color("46554f")
const EDGE := Color("788275")
const STONE := Color("82765e")
const SOIL := Color("594431")
const HINGE := Vector3(0,.7568,-.44)
const HALF_FILL := .387

var _workface:=preload("res://scripts/compost_workface.gd").new()
var visual_stage := ""
var _lid: Node3D
var _raw: Node3D
var _curing: Node3D
var _finished: Node3D
var _empty: Node3D

func setup(land: Node3D) -> void:
 name="CompostYard"
 position=land.ground_position(FOOT)
 rotation.y=deg_to_rad(-52.)
 _raw=_part("RawLayers")
 _curing=_part("CuringMix")
 _finished=_part("FinishedCrumbs")
 _empty=_part("EmptyBinFloor")
 var shell:=_import_shell()
 if is_instance_valid(shell):
  add_child(shell)
  shell.scale*=.88
  var pivot:=shell.find_child("lid",true,false) as Node3D
  var boards:=shell.find_child("*slatted-timber",true,false) as MeshInstance3D
  if is_instance_valid(pivot) and is_instance_valid(boards):
   boards.material_override=_wood(false)
   pivot.reparent(self,true)
   pivot.name="Lid"
   _lid=pivot
   var lid_boards:=pivot.find_child("*timber",true,false) as MeshInstance3D
   if lid_boards:lid_boards.material_override=_wood(true)
   # Only keep the authored shell and lid: fitted fill replaces both original
   # stock dollops/leaves, and a through-bolted handle replaces the stock block.
   for pattern:String in ["*slatted-soil","*slatted-leaf"]:
    _discard(shell.find_child(pattern,true,false))
   _discard(pivot.find_child("*galv",true,false))
   for player:Node in shell.find_children("*","AnimationPlayer",true,false):
    _discard(player)
   set_meta("uses_cc0_shell",true)
  else:
   _discard(shell)
 if not is_instance_valid(_lid):
  _build_fallback()
  set_meta("uses_cc0_shell",false)
 add_child(_workface)
 _workface.setup()
 _hardware()
 _contents()
 # Maturing a batch commits without Farm.changed. Reflect the actual receipt even
 # while the world is paused; failed writes leave the committed readings intact.
 Farm.save_status_changed.connect(update_from_farm)
 update_from_farm()

func _import_shell() -> Node3D:
 if ResourceLoader.exists(SOURCE,"PackedScene"):
  return (load(SOURCE) as PackedScene).instantiate() as Node3D
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 if doc.append_from_file(SOURCE,state)!=OK:return null
 return doc.generate_scene(state) as Node3D

func _wood(cover: bool) -> ShaderMaterial:
 var mat:=ShaderMaterial.new()
 mat.shader=GRAIN
 mat.set_shader_parameter("cover",cover)
 return mat

func _discard(node: Node) -> void:
 if node:
  node.get_parent().remove_child(node)
  node.queue_free()

func _part(label: String) -> Node3D:
 var n:=Node3D.new()
 n.name=label
 add_child(n)
 return n

func _build_fallback() -> void:
 var timber:=Craft.new()
 for sx:float in [-1.,1.]:
  for sz:float in [-1.,1.]:
   timber.box(Vector3(sx*.405,.368,sz*.405),Vector3(.073,.736,.073),"BinPosts",LIGHT)
 for i in 6:
  var y:=.066+float(i)*.122
  for side:float in [-1.,1.]:
   timber.box(Vector3(0,y,side*.423),Vector3(.85,.095,.034),"Slats",WOOD)
   timber.box(Vector3(side*.423,y,0),Vector3(.034,.095,.85),"Slats",WOOD)
 timber.mount(self)
 _lid=_part("Lid")
 _lid.position=HINGE
 _fallback_boards(_lid)

func _fallback_boards(parent: Node3D) -> void:
 var boards:=Craft.new()
 for i in 5:
  boards.box(Vector3(0,.019,-.018+.187*(i+.5)),Vector3(.947,.036,.183),"LidBoards",LIGHT)
 boards.mount(parent)

func _hardware() -> void:
 var kit:=Craft.new()
 # Feet sit UNDER the four posts; never project beyond the working face.
 for side:float in [-1.,1.]:
  for end:float in [-1.,1.]:
   kit.box(Vector3(side*.394,.011,end*.394),Vector3(.129,.054,.129),"FootPads",STONE)
  # Cut-out guides hold the removable front bottom boards. Pins face the player.
  kit.box(Vector3(side*.366,.197,.444),Vector3(.043,.263,.017),"SlideChannels",IRON)
  for y:float in [.092,.295]:
   kit.rod(Vector3(side*.366,y,.449),Vector3(side*.366,y,.459),.012,"BoltHeads",EDGE,.012,6)
  var x:=side*.27
  kit.box(Vector3(x,HINGE.y-.033,HINGE.z+.005),Vector3(.078,.064,.016),"HingePlates",IRON)
  kit.rod(Vector3(x-.058,HINGE.y,HINGE.z),Vector3(x+.058,HINGE.y,HINGE.z),.018,"HingePins",EDGE,.018,8)
 kit.mount(self)
 # The two underside battens, handle and hinge leaves follow the source pivot.
 # Define details in bin metres and compensate for the imported 0.88 scale.
 var mount:=Node3D.new()
 mount.name="LidJoinery"
 _lid.add_child(mount)
 mount.scale=Vector3.ONE / _lid.scale
 var lid_kit:=Craft.new()
 for side:float in [-1.,1.]:
  var x:=side*.27
  lid_kit.box(Vector3(x,-.012,.438),Vector3(.047,.025,.79),"UnderBattens",WOOD)
  lid_kit.box(Vector3(x,.040,.091),Vector3(.051,.010,.166),"HingeLeaves",IRON)
  lid_kit.rod(Vector3(x,.044,.153),Vector3(x,.051,.153),.010,"HingeTacks",EDGE,.010,6)
  var foot:=side*.085
  lid_kit.box(Vector3(foot,.039,.727),Vector3(.047,.012,.062),"PullPlates",IRON)
  lid_kit.rod(Vector3(foot,.041,.728),Vector3(foot,.082,.728),.012,"BentPull",IRON,.012,7)
 lid_kit.rod(Vector3(-.086,.082,.728),Vector3(.086,.082,.728),.017,"OakGrip",LIGHT,.017,9)
 lid_kit.mount(mount)
 # The floor remains under every batch; an open state is not a floating basket.
 var base:=Craft.new()
 for i in 5:
  base.box(Vector3(-.316+i*.158,.072,0),Vector3(.155,.043,.795),"DrainageBoards",WOOD)
 base.mount(self)
 var empty_kit:=Craft.new()
 for i in 5:
  var p:=Vector3(-.23+.113*i,.095,.26*sin(i*3.78))
  empty_kit.rod(p,p+Vector3(.034,.004,.014),.004,"SweptFibres",LIGHT,.002,5)
 empty_kit.mount(_empty)

func _surface_y(x: float,z: float,ready: bool) -> float:
 var u:=x/HALF_FILL
 var v:=z/HALF_FILL
 var crown:=maxf(0.,(1.-u*u)*(1.-v*v))
 return (.505 if ready else .552)+(.113 if ready else .090)*crown-.028*v-.017*u+.008*sin(4.*u+1.4*v)*cos(3.*v)

func _soil_triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color,top_state: int=-1) -> void:
 var n:=(c-a).cross(b-a).normalized()
 for p:Vector3 in [a,b,c]:
  if top_state>=0:
   var ready:=top_state==1
   var h:=.008
   var dx:=(_surface_y(p.x+h,p.z,ready)-_surface_y(p.x-h,p.z,ready))/(2.*h)
   var dz:=(_surface_y(p.x,p.z+h,ready)-_surface_y(p.x,p.z-h,ready))/(2.*h)
   st.set_normal(Vector3(-dx,1.,-dz).normalized())
   var grain:=.968+.023*sin(7.*p.x+2.1*p.z)*sin(4.1*p.z-1.6*p.x)
   st.set_color(Color(grain,grain,grain))
  else:
   st.set_normal(n)
   st.set_color(tint)
  st.add_vertex(p)

func _soil(parent: Node3D,ready: bool) -> void:
 # One filled volume with walls from the drainage floor to the crown. The outer
 # edge is just inside the slats, so low slots show real earth, not daylight.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var grid:=7
 for iz in grid:
  for ix in grid:
   var x0:=lerpf(-HALF_FILL,HALF_FILL,float(ix)/grid)
   var x1:=lerpf(-HALF_FILL,HALF_FILL,float(ix+1)/grid)
   var z0:=lerpf(-HALF_FILL,HALF_FILL,float(iz)/grid)
   var z1:=lerpf(-HALF_FILL,HALF_FILL,float(iz+1)/grid)
   var a:=Vector3(x0,_surface_y(x0,z0,ready),z0)
   var b:=Vector3(x1,_surface_y(x1,z0,ready),z0)
   var c:=Vector3(x1,_surface_y(x1,z1,ready),z1)
   var d:=Vector3(x0,_surface_y(x0,z1,ready),z1)
   _soil_triangle(st,a,b,c,Color.WHITE,int(ready))
   _soil_triangle(st,a,c,d,Color.WHITE,int(ready))
   for edge:Array in [[a,b,iz==0],[b,c,ix==grid-1],[c,d,iz==grid-1],[d,a,ix==0]]:
    if not edge[2]:continue
    var p:Vector3=edge[0]
    var q:Vector3=edge[1]
    var lo:=Vector3(p.x,.082,p.z)
    var hi:=Vector3(q.x,.082,q.z)
    _soil_triangle(st,lo,hi,q,Color(.72,.72,.72))
    _soil_triangle(st,lo,q,p,Color(.72,.72,.72))
 var m:=MeshInstance3D.new()
 m.name="FinishedEarth" if ready else "PackedMixture"
 m.mesh=st.commit()
 var material:=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.albedo_color=SOIL if ready else Color("756048")
 material.roughness=1.
 m.material_override=material
 parent.add_child(m)

func _contents() -> void:
 _soil(_curing,false)
 _soil(_finished,true)
 var coarse:=Craft.new()
 var crumbs:=Craft.new()
 # Fixed placement: nothing twinkles, rerolls, or drifts when a save reopens.
 for i in 25:
  var phi:=i*2.39996
  var r:=.35*sqrt((i+.4)/25.)
  var x:=r*cos(phi)
  var z:=r*sin(phi)
  var y:=_surface_y(x,z,true)
  if i%3!=0 and i%5!=0:
   var size:=.018+.003*(i%4)
   crumbs.egg(Vector3(x,y-.001,z),Vector3(size*1.5,size*.32,size*.74),"CuredGranules",Color("63503b"),Basis(Vector3.UP,phi),6)
  if i%4==1:
   var a:=Vector3(x,_surface_y(x,z,false),z)
   var v:=Vector3(.045*cos(phi),.008,.045*sin(phi))
   coarse.rod(a-v,a+v,.008,"DryStraw",Color("ac9061"),.004,5)
 coarse.mount(_raw)
 crumbs.mount(_finished)

func update_from_farm() -> void:
 if not Farm.has_method("compost_status"):return
 var state:Dictionary=Farm.compost_status()
 _workface.apply_stock(int(state.manure),int(state.fertilizer))
 var stage:=str(state.get("stage","idle"))
 if stage not in ["idle","processing","ready"]:stage="idle"
 if stage==visual_stage:return
 visual_stage=stage
 _empty.visible=stage=="idle"
 _raw.visible=stage=="processing"
 _curing.visible=stage=="processing"
 _finished.visible=stage=="ready"
 _lid.rotation.x={"idle":deg_to_rad(-66.),"processing":0.,"ready":deg_to_rad(-54.)}[stage]
