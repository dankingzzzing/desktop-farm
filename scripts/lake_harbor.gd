extends Node3D

const Wilds=preload("res://scripts/wilds_terrain.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const LENGTH:=5.95
const DECK_HALF:=.94
const FLOOR_TOP:=.149
const FLOOR_SCALE:=.964
const OAK:=Color("76543c")
const IRON:=Color("455954")
const HEMP:=Color("e3c591")

var world: Node3D
var boat: Node3D
var oars: Array[Node3D]=[]
var grips: Array[Marker3D]=[]
var wakes: Array[MeshInstance3D]=[]
var wake_ages: Array[float]=[]
var wake_clock:=0.
var wake_index:=0
var field: Node3D
var home:=Vector2.ZERO
var inward:=Vector2.ZERO
var berth_side:=-1.
var velocity:=Vector2.ZERO
var heading:=0.
var pier_level:=0.
var darter_roost:=Vector3.ZERO
var clock:=0.
var row_arms:=preload("res://scripts/water_sleeves.gd").new()
var returning:=false
var return_align:=false

func setup(land: Node3D) -> void:
 world=land
 name="WillowHarbor"
 var shore:=Wilds.shore_point()
 inward=-Vector2.from_angle(Wilds.LANDING_ANGLE)
 var across:=Vector2(inward.y,-inward.x)
 position=Vector3(shore.x,0.,shore.y)
 rotation.y=atan2(inward.x,inward.y)
 pier_level=Wilds.landing_deck(LENGTH)

 var berth_centre:=shore+inward*5.27
 var left:=berth_centre-across*1.81
 var right:=berth_centre+across*1.81
 berth_side=-1. if Wilds.signed_shore(left)<=Wilds.signed_shore(right) else 1.
 home=berth_centre+across*1.81*berth_side
 clear_profile(land)
 _build_pier()
 _trail_pebbles()
 _build_boat()
 _build_wake()
 heading=rotation.y
 var marker:=global_transform*Vector3(0.,0.,.8)
 world.model("bench",world.ground_position(Vector2(marker.x,marker.z)+across*1.85),.72,rotation.y)
 _pose(0.,0.)

static func clear_profile(land: Node3D) -> void:
 var shore:=Wilds.shore_point()
 var forward:=-Vector2.from_angle(Wilds.LANDING_ANGLE)
 var across:=Vector2(forward.y,-forward.x)
 var route:=Wilds.harbor_route()
 for prop in land.get_children():
  if not prop is Node3D or prop.has_meta("cleared_harbor"):continue
  var asset:=String(prop.get_meta("source_asset",""))
  var tree:=asset.begins_with("oak_")
  var movable:=asset in ["ranch_barrel","farm_crate","garden_cart"]
  var solid:=tree or movable or asset.begins_with("rock_") or asset in ["forest_log","forest_stump","bush"]
  if not solid and asset not in ["bank_reeds","woodland_fern","woodland_flowers"]:continue
  var at: Vector3=prop.global_position
  var offset:=Vector2(at.x,at.z)-shore
  var local:=Vector2(offset.dot(across),offset.dot(forward))
  var on_pier: bool=absf(local.x)<2.10 and local.y>=-.65 and local.y<=LENGTH+.6
  # Open the canopy near the landing as well as clearing the walkable trunk.
  var clearance:=1.52 if tree else .81
  if tree and local.y>-12. and local.y<LENGTH+2.:
   clearance=maxf(clearance,2.65*maxf(prop.scale.x,prop.scale.z))
  if asset.begins_with("rock_"):
   var bounds: AABB=land._geometry_bounds(prop)
   at=bounds.get_center()
   clearance+=maxf(bounds.size.x,bounds.size.z)*.57
  var on_path: bool=(at.z<-7. or movable) and Wilds.harbor_route_distance(Vector2(at.x,at.z),route)<clearance
  var blocks_landing_view: bool=tree and absf(local.x)<3.4 and local.y>-6.6 and local.y<LENGTH+.75
  if not on_path and not on_pier and not blocks_landing_view:continue
  prop.hide()
  prop.set_meta("cleared_harbor",true)
  prop.set_meta("batchable",false)

func _height(z: float) -> float:
 return Wilds.landing_deck(z)

func deck_height(point: Vector2) -> float:
 var at:=to_local(Vector3(point.x,0.,point.y))
 # Float32 round trips at this shore can put the last board 3 microns
 # past LENGTH. Keep exact edge contacts on the timber, not the lake bed.
 const EDGE_EPS:=.00001
 if absf(at.x)>DECK_HALF+.07+EDGE_EPS or at.z<-.12-EDGE_EPS or at.z>LENGTH+EDGE_EPS:return -INF
 return _height(at.z)

# A wader is not on the boarding deck or in the seated rowing controller.
# Reserve the actual moving hull's shoulders, bow and stowed oars, with
# body clearance. X/Z use the berth heading, not the decorative bob/roll.
func protects_swimmer(point:Vector2,clearance:float)->bool:
 if not is_instance_valid(boat):return false
 var delta:=point-Vector2(boat.global_position.x,boat.global_position.z)
 if delta.length_squared()>pow(1.85+clearance,2.):return false
 var sideways:=delta.dot(Vector2(cos(heading),-sin(heading)))
 var forward:=delta.dot(Vector2(sin(heading),cos(heading)))
 return absf(sideways)<.87+clearance and forward> -1.34-clearance and forward<1.61+clearance

func board_point() -> Vector3:
 var point:=global_transform*Vector3(berth_side*.55,0.,4.95)
 point.y=pier_level
 return point

# One chamfered plank shared by both grades. UV runs across the board so
# surface_detail's long timber fibres follow the cut, not the world's axes.
func _pier_board() -> ArrayMesh:
 var half:=LENGTH/52.-.005
 var profile:=PackedVector2Array([
  Vector2(-half,-.10),Vector2(half,-.10),Vector2(half,-.013),
  Vector2(half-.012,0.),Vector2(-half+.012,0.),Vector2(-half,-.013)
 ])
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 tool.set_smooth_group(-1)
 for i in profile.size():
  var j:=(i+1)%profile.size()
  for vertex: Vector2i in [Vector2i(i,-1),Vector2i(j,-1),Vector2i(j,1),Vector2i(i,-1),Vector2i(j,1),Vector2i(i,1)]:
   var uv:=profile[vertex.x]
   tool.set_uv(Vector2(uv.x+uv.y,vertex.y*DECK_HALF))
   tool.add_vertex(Vector3(vertex.y*DECK_HALF,uv.y,uv.x))
 for side in [-1,1]:
  for i in range(1,profile.size()-1):
   for index in ([0,i,i+1] if side>0 else [0,i+1,i]):
    var uv:=profile[index]
    tool.set_uv(uv)
    tool.add_vertex(Vector3(side*DECK_HALF,uv.y,uv.x))
 tool.generate_normals()
 tool.index()
 return tool.commit()

func _build_pier() -> void:
 var craft:=Craft.new()
 var board:=_pier_board()
 var peg:=CylinderMesh.new()
 peg.bottom_radius=.015;peg.top_radius=.013;peg.height=.012
 peg.rings=0;peg.radial_segments=6;peg.cap_bottom=false
 var tones:=[Color("af8658"),Color("bd9864"),Color("b59060")]
 var materials:={}
 for i in tones.size():
  var wood:=ShaderMaterial.new()
  wood.shader=preload("res://shaders/surface_detail.gdshader")
  wood.set_shader_parameter("base_color",tones[i])
  wood.set_shader_parameter("surface_kind",1)
  wood.set_shader_parameter("has_painted_uv",true)
  materials["DockPlanks%d"%i]=wood
 for i in 26:
  var z: float=(i+.5)*LENGTH/26.
  var pitch:=atan2(_height(z-.1)-_height(z+.1),.20)
  var frame:=Transform3D(Basis(Vector3.RIGHT,pitch),Vector3(0.,_height(z)-.002,z))
  var tone:=roundi(1.+sin(1.93*i+.40))
  craft.add(board,frame,"DockPlanks%d"%tone,tones[tone])
  for side in [-1.,1.]:
   craft.add(peg,frame.translated_local(Vector3(side*.726,-.003,0.)),"OakPiles",OAK)
 # Joists sit under both runs of pegs. Tie beams carry the outboard posts,
 # not the walk surface; keep the entire boarding side open past the last rope.
 for side in [-1.,1.]:
  var x: float=side*.726
  for span in [Vector2(0.,3.65),Vector2(3.65,LENGTH)]:
   var a:=Vector3(x,_height(span.x)-.144,span.x)
   var b:=Vector3(x,_height(span.y)-.144,span.y)
   var beam:=BoxMesh.new()
   beam.size=Vector3(.109,.10,a.distance_to(b))
   craft.add(beam,Transform3D(Basis(Quaternion(Vector3.BACK,a.direction_to(b))),(a+b)*.5),"OakPiles",OAK)
  var previous:=Vector3.ZERO
  for z in [2.93,3.79,5.75]:
   if side==berth_side and z>4.:continue
   var base:=Vector3(side*1.14,_height(z),z)
   var lamp: bool=side!=berth_side and z<3.
   _pier_post(craft,base,lamp)
   if previous!=Vector3.ZERO:_hand_line(craft,previous,base)
   previous=base
  _mooring(craft,side)
 for z in [.76,2.93,3.79,5.75]:
  var cut: bool=z>4.
  var reach:=.91 if z<1. else 1.20
  var shift:=-berth_side*.145 if cut else 0.
  craft.box(Vector3(shift,_height(z)-.183,z),Vector3(2.*reach-2.*absf(shift),.103,.118),"OakPiles",OAK)
  if z<1. or cut:
   for side in [-1.,1.]:
    if cut and side!=berth_side:continue
    var foot:=Vector3(side*.78,_height(z)-.20,z)
    var point:=global_transform*foot
    craft.rod(Vector3(foot.x,world.height_at(point.x,point.z)-.15,z),foot,.072,"OakPiles",OAK)
 craft.mount(self,materials)

func _pier_post(craft: Craft,base: Vector3,lamp: bool) -> void:
 var ground:=global_transform*base
 var foot:=Vector3(base.x,world.height_at(ground.x,ground.z)-.15,base.z)
 var cap:=base+Vector3.UP*(.665 if lamp else .463)
 if base.x*berth_side<0. and base.z>darter_roost.z:darter_roost=cap+Vector3.UP*.005
 craft.rod(foot,cap,.096,"OakPiles",OAK,.084,10)
 craft.rod(cap-Vector3.UP*.032,cap+Vector3.UP*.005,.096,"DockPlanks1",Color("bd9864"),.082,10)
 craft.rod(base+Vector3.UP*.041,base+Vector3.UP*.092,.095,"Cleats",IRON,.095,10)
 for y in [.322,.356,.390]:
  _hoop(craft,base+Vector3.UP*y,.092,.017)
 if not lamp:return
 # This is the farm's normal lantern: shared day/night glass, no new lights.
 var at:=global_transform*(cap+Vector3.UP*.004)
 world.model("night_lantern",at,.88,rotation.y)
 var centre:=base+Vector3(signf(base.x)*.095,.306,-.156)
 var peg:=base+Vector3.UP*.497
 craft.rod(peg,centre+Vector3(0.,.19,-.064),.019,"Cleats",IRON)
 var buoy:=TorusMesh.new()
 buoy.inner_radius=.114;buoy.outer_radius=.204
 buoy.rings=32;buoy.ring_segments=8
 craft.add(buoy,Transform3D(Basis(Vector3.RIGHT,PI*.5),centre),"LifeBuoy",Color("dc5939"))
 for i in 4:
  var direction:=Vector3.RIGHT.rotated(Vector3.BACK,PI*.25+i*PI*.5)
  var stripe:=centre+direction*.157
  var tangent:=direction.cross(Vector3.BACK)*.032
  craft.rod(stripe-tangent,stripe+tangent,.049,"Hemp",HEMP,.049,10)

func _hand_line(craft: Craft,a: Vector3,b: Vector3) -> void:
 var rope:=CylinderMesh.new()
 rope.rings=0;rope.radial_segments=6
 rope.bottom_radius=.024;rope.top_radius=.024
 rope.cap_top=false;rope.cap_bottom=false
 var previous:=a+Vector3.UP*.356
 var drop:=a.distance_to(b)*.084
 for i in range(1,9):
  var t:=float(i)/8.
  var point:=a.lerp(b,t)+Vector3.UP*(.356-4.*drop*t*(1.-t))
  rope.height=previous.distance_to(point)+.005
  var axis:=Basis(Quaternion(Vector3.UP,previous.direction_to(point)))
  craft.add(rope,Transform3D(axis,(previous+point)*.5),"Hemp",HEMP)
  previous=point

func _hoop(craft: Craft,centre: Vector3,radius: float,cord: float) -> void:
 var hoop:=TorusMesh.new()
 hoop.inner_radius=radius-cord;hoop.outer_radius=radius+cord
 hoop.rings=14;hoop.ring_segments=5
 craft.add(hoop,Transform3D(Basis.IDENTITY,centre),"Hemp",HEMP)

func _mooring(craft: Craft,side: float) -> void:
 var base:=Vector3(side*.743,pier_level,5.49)
 craft.box(base+Vector3.UP*.009,Vector3(.142,.024,.088),"Cleats",IRON)
 for end: float in [-1.,1.]:
  var post:=base+Vector3.RIGHT*end*.038
  craft.rod(post,post+Vector3.UP*.063,.018,"Cleats",IRON)
  craft.rod(base+Vector3.UP*.058,base+Vector3(end*.116,.073,0.),.022,"Cleats",IRON,.013)
 if side==berth_side:return
 var coil:=base+Vector3(0.,.012,-.26)
 for i in 3:_hoop(craft,coil,.065+.027*i,.014)
 craft.rod(coil+Vector3(.109,.002,.043),base+Vector3(.04,.035,0.),.014,"Hemp",HEMP)

func _build_boat() -> void:
 boat=Node3D.new()
 boat.name="LakeRowboat"
 world.add_child(boat)
 var craft:=Craft.new()
 var shape:=PackedVector2Array([Vector2(-.38,-1.28),Vector2(.38,-1.28),Vector2(.56,-.96),Vector2(.67,-.48),Vector2(.69,.05),Vector2(.62,.53),Vector2(.49,.95),Vector2(.26,1.33),Vector2(0.,1.55),Vector2(-.26,1.33),Vector2(-.49,.95),Vector2(-.62,.53),Vector2(-.69,.05),Vector2(-.67,-.48),Vector2(-.56,-.96)])
 _strake(craft,shape,.65,-.135,.92,.065,"LowerPlanking",Color("315950"))
 _strake(craft,shape,.92,.065,.978,.160,"PaintedPlanking",Color("4e8a7d"))
 _strake(craft,shape,.978,.160,1.,.287,"UpperPlanking",Color("729b88"))
 _hull_cap(craft,shape,.65,-.135,false,"KeelPlate",Color("244e48"))
 _strake(craft,shape,FLOOR_SCALE,FLOOR_TOP,.986,.287,"InnerPlanking",Color("b4895d"))
 _hull_cap(craft,shape,FLOOR_SCALE,FLOOR_TOP,true,"SealedDeck",Color("ad845d"))
 for i in shape.size():
  var a:=shape[i]
  var b:=shape[(i+1)%shape.size()]
  craft.rod(Vector3(a.x,.289,a.y),Vector3(b.x,.289,b.y),.036,"MapleGunwale",Color("d2a873"),.036,10)
  craft.rod(Vector3(a.x*.962,.114,a.y*.962),Vector3(b.x*.962,.114,b.y*.962),.008,"PlankInlay",Color("d5caa1"))
 # Inlaid joints suggest separate boards over the continuous inner deck.
 for i in 6:
  var x: float=(i-2.5)*.168
  var edge:=1.-absf(x)*.70
  craft.rod(Vector3(x,FLOOR_TOP+.001,-1.24*edge),Vector3(x,FLOOR_TOP+.001,1.37*edge),.0045,"PlankJoints",Color("89684b"))
 for side in [-1.,1.]:
  craft.rod(Vector3(side*.23,.156,-1.10),Vector3(side*.23,.156,1.04),.011,"DeckTrims",Color("c2986f"))
 for z in [-.76,-.08,.70]:
  var span:=.88 if z!=-.08 else 1.09
  craft.rounded_box(Vector3(0.,.191,z),Vector3(span,.070,.242),.026,"CarvedSeats",Color("c59c69"))
  for side in [-1.,1.]:
   craft.box(Vector3(side*span*.5,.173,z),Vector3(.11,.062,.275),"BenchBrackets",Color("845d41"))
   craft.rod(Vector3(side*.52,FLOOR_TOP,z),Vector3(side*.615,.266,z),.028,"HullRibs",Color("9b7252"))
 craft.rounded_box(Vector3(0,.214,1.15),Vector3(.518,.10,.43),.027,"BowCap",Color("b9925f"))
 craft.rod(Vector3(0,.265,1.20),Vector3(0,.336,1.20),.041,"BowCleat",Color("5c645c"))
 craft.rod(Vector3(-.089,.330,1.20),Vector3(.089,.330,1.20),.030,"BowCleat",Color("5c645c"))
 for side in [-1.,1.]:
  var at:=Vector3(side*.649,.322,.170)
  craft.rod(at-Vector3.UP*.071,at,.042,"OarlockBronze",Color("ad8b55"))
  for z in [-.041,.041]:
   craft.rod(at+Vector3(0.,-.012,z),at+Vector3(0.,.077,z),.017,"OarlockBronze",Color("ad8b55"))
  var pivot:=Node3D.new()
  pivot.name="PortOar" if side<0. else "StarboardOar"
  boat.add_child(pivot)
  pivot.position=at
  var wood:=Craft.new()
  wood.rod(Vector3(-side*.39,0.,0.),Vector3(side*.86,0.,0.),.024,"AshShaft",Color("bd9864"),.022)
  wood.rod(Vector3(-side*.445,0.,0.),Vector3(-side*.267,0.,0.),.030,"LeatherGrip",Color("66533f"))
  wood.rod(Vector3(-side*.048,0.,0.),Vector3(side*.047,0.,0.),.032,"OarCollar",Color("677871"))
  wood.egg(Vector3(side*.965,0.,0.),Vector3(.39,.045,.211),"SageBlade",Color("83a89b"))
  wood.egg(Vector3(side*.859,.012,0.),Vector3(.21,.026,.054),"BladeSpine",Color("bb9b65"))
  wood.mount(pivot)
  var grip:=Marker3D.new()
  grip.name="HandGrip"
  grip.position=Vector3(-side*.357,0.,0.)
  pivot.add_child(grip)
  grips.append(grip)
  oars.append(pivot)
 craft.mount(boat)

func _hull_cap(craft: RefCounted,outline: PackedVector2Array,factor: float,height: float,up: bool,label: String,tint: Color) -> void:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for index in outline.size():
  var a:=outline[index]*factor
  var b:=outline[(index+1)%outline.size()]*factor
  var one:=Vector3(a.x,height,a.y)
  var next:=Vector3(b.x,height,b.y)
  var reverse: bool=((one.cross(next)).y>0.)==up
  surface.add_vertex(Vector3(0.,height,0.))
  surface.add_vertex(next if reverse else one)
  surface.add_vertex(one if reverse else next)
 surface.generate_normals()
 craft.add(surface.commit(),Transform3D.IDENTITY,label,tint)

func _trail_pebbles() -> void:
 var route:=Wilds.harbor_route()
 var rng:=RandomNumberGenerator.new()
 rng.seed=28417
 var craft:=Craft.new()
 var tones:=[Color("b9b4a0"),Color("93928a"),Color("c8b79a")]
 for i in range(2,route.size()-1):
  var segment:=route[i+1]-route[i]
  var edge:=segment.normalized().orthogonal()
  var count:=maxi(1,roundi(segment.length()/.69))
  for j in count:
   var centre:=route[i]+segment*((j+.5)/count)
   for side in [-1.,1.]:
    if rng.randf()<.21:continue
    var p: Vector2=centre+edge*side*rng.randf_range(.73,.99)
    if Wilds.in_lake_margin(p,.66):continue
    var size:=rng.randf_range(.12,.25)
    var stone: Vector3=world.ground_position(p)+Vector3.UP*.012
    craft.egg(stone,Vector3(size,size*.37,size*.79),"TrailPebble%d"%(j%3),tones[j%3],Basis(Vector3.UP,rng.randf()*TAU),8)
 var cluster:=Node3D.new()
 cluster.name="HarborTrailPebbles"
 world.add_child(cluster)
 for stone in craft.mount(cluster):
  stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _strake(craft: RefCounted,shape: PackedVector2Array,low: float,bottom: float,high: float,top: float,key: String,tint: Color) -> void:
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 mesh.set_smooth_group(-1)
 for i in shape.size():
  var a:=shape[i]
  var b:=shape[(i+1)%shape.size()]
  var p:=Vector3(a.x*low,bottom,a.y*low)
  var q:=Vector3(b.x*low,bottom,b.y*low)
  var r:=Vector3(a.x*high,top,a.y*high)
  var t:=Vector3(b.x*high,top,b.y*high)
  for vertex in ([r,t,p,t,q,p] if key=="InnerPlanking" else [r,p,t,t,p,q]):mesh.add_vertex(vertex)
 mesh.generate_normals()
 craft.add(mesh.commit(),Transform3D.IDENTITY,key,tint)

func _build_wake() -> void:
 var ring:=TorusMesh.new()
 ring.inner_radius=.24
 ring.outer_radius=.262
 ring.rings=24
 ring.ring_segments=5
 for index in 8:
  var wake:=MeshInstance3D.new()
  var foam:=StandardMaterial3D.new()
  foam.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  foam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  wake.mesh=ring
  wake.material_override=foam
  wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(wake)
  wake.hide()
  wakes.append(wake)
  wake_ages.append(2.)

func _wake(delta: float,speed: float) -> void:
 wake_clock-=delta
 if speed>.65 and wake_clock<=0.:
  var side:=1. if wake_index%2==0 else -1.
  var wake:=wakes[wake_index]
  var point:=boat.global_transform*Vector3(side*.86,0.,-.58)
  point.y=Wilds.level(Vector2(point.x,point.z))+.049
  wake.global_position=point
  wake.show()
  wake_ages[wake_index]=0.
  wake_index=(wake_index+1)%wakes.size()
  wake_clock=.21
 for i in wakes.size():
  if not wakes[i].visible:continue
  wake_ages[i]+=delta
  var t:=clampf(wake_ages[i]/1.46,0.,1.)
  wakes[i].scale=Vector3(.74+t*1.42,.51,.88+t*1.19)
  wakes[i].material_override.albedo_color=Color(.79,.94,.83,(1.-t)*.27)
  if t>=1.:wakes[i].hide()

func board(player: Node3D) -> void:
 if field or Farm.paused:return
 field=player
 velocity=Vector2.ZERO
 player.velocity=Vector2.ZERO
 returning=false
 for wake in wakes:wake.hide()
 player.avatar.reset_feet()
 player.avatar.oar_grips=grips
 _seat_player()
 player.game.hud.set_field_mode(player.active,player.first_person.active)
 if player.first_person.active:
  player.first_person.enter_boat()
  player.first_person.sync_camera()
  player._update_prompt()

# The camera looks freely across the bow; WASD retains the same compass as on
# land. Anchor it to still water, not the roll or heave of the hull.
func sync_row_camera(walk: RefCounted) -> void:
 var seat:=boat.global_position-Basis(Vector3.UP,heading).z*.27
 seat.y=Wilds.level(_point())+.80
 walk.camera.global_transform=Transform3D(Basis(Vector3.UP,deg_to_rad(field.game._camera_yaw))*Basis(Vector3.RIGHT,-deg_to_rad(walk.pitch)),seat)
 row_arms.pose(field.avatar,grips,boat.global_transform)

func hide_row_gloves() -> void:
 row_arms.hide()

func disembark(force: bool=false) -> void:
 if not field:return
 if not force and _point().distance_to(home)>1.15:
  returning=true
  return_align=false
  field.game.hud.show_toast("正在划回港口")
  return
 var player:=field
 var no_grips: Array[Marker3D]=[]
 hide_row_gloves()
 player.avatar.oar_grips=no_grips
 field=null
 returning=false
 velocity=Vector2.ZERO
 boat.position.x=home.x
 boat.position.z=home.y
 heading=rotation.y
 _pose(0.,0.)
 player.position=board_point()
 player.game.hud.set_field_mode(player.active,player.first_person.active)
 if player.first_person.active:
  player.first_person.pitch=10.
  player.first_person.sync_camera()
 for wake in wakes:wake.hide()
 player.avatar.reset_feet()

func fishing_spot() -> Dictionary:
 if returning or not field or _point().distance_to(home)<2.1:return {}
 var p:=_point()
 var aim:=Vector2(sin(heading),cos(heading))
 var water:=p+aim*3.55
 if Wilds.signed_shore(water)>-1.:water=p.direction_to(Wilds.LAKE_CENTRE)*3.55+p
 if Wilds.signed_shore(water)>-.8:return {}
 return {"kind":"lake","stand":field.position,"water":Vector3(water.x,Wilds.level(water)+.025,water.y)}

func _point() -> Vector2:
 return Vector2(boat.position.x,boat.position.z)

func tick(delta: float,axis: Vector2=Vector2.ZERO) -> void:
 clock+=delta
 if not field:
  _pose(delta,0.)
  return
 var point:=_point()
 if returning and point.distance_to(home)<.32:
  disembark(true)
  return
 var camera_basis: Basis=world.camera.global_basis
 var forward:=Vector2(-camera_basis.z.x,-camera_basis.z.z).normalized()
 var right:=Vector2(camera_basis.x.x,camera_basis.x.z)
 var direction: Vector2=(right*axis.x+forward*axis.y).limit_length()
 if returning:
  var approach:=home+inward*2.65
  var local:=to_local(Vector3(point.x,0.,point.y))
  if not return_align and (point.distance_to(approach)<.60 or (local.x*berth_side>1.55 and local.z<5.65)):return_align=true
  direction=point.direction_to(home if return_align else approach)
  if not return_align and _deck_obstructs(point+direction*.70):direction=inward
 velocity=velocity.move_toward(direction*3.55,delta*(2.8 if direction!=Vector2.ZERO else 4.))
 var next:=point+velocity*minf(delta,.05)
 if Wilds.signed_shore(next)<-.94 and not _deck_obstructs(next):
  boat.position.x=next.x
  boat.position.z=next.y
 else:
  velocity=Vector2.ZERO
 if velocity.length_squared()>.045:
  heading=lerp_angle(heading,atan2(velocity.x,velocity.y),1.-exp(-delta*4.))
 _pose(delta,velocity.length())
 _wake(delta,velocity.length())
 _seat_player()
 field.avatar.animate(delta,Vector3.ZERO,false,"rowboat",sin(clock*6.)*minf(1.,velocity.length()),world)

func float_during_fishing(delta: float) -> void:
 clock+=delta
 _pose(delta,0.,true)
 _wake(delta,0.)
 field.position=boat.position+Vector3.UP*.018

func _deck_obstructs(point: Vector2) -> bool:
 var at:=to_local(Vector3(point.x,0.,point.y))
 return absf(at.x)<1.49 and at.z<LENGTH+1.15

func _pose(_delta: float,speed: float,stowed: bool=false) -> void:
 if not field:
  boat.position.x=home.x
  boat.position.z=home.y
 boat.position.y=Wilds.level(_point())+.04+sin(clock*2.1)*.035+sin(clock*1.14)*.018
 boat.rotation=Vector3(sin(clock*1.47)*.034,heading,sin(clock*1.92)*.041)
 for i in oars.size():
  var side:=float(i*2-1)
  var stroke:=smoothstep(0.,3.5,speed)
  var sweep:=sin(clock*6.+i*.12)
  var dip:=maxf(0.,cos(clock*6.+i*.12))*stroke
  oars[i].rotation=Vector3(0.,side*(-1.39 if stowed or not field else .13+sweep*.47*stroke),side*(.012 if stowed or not field else -.08-dip*.25))

func _seat_player() -> void:
 field.position=boat.position+Vector3.UP*.018
 field.heading=heading
 field.rotation.y=heading
