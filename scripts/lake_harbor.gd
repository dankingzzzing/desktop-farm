extends Node3D

const Wilds=preload("res://scripts/wilds_terrain.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const LENGTH:=5.95
const DECK_HALF:=.94
const FLOOR_TOP:=.149
const FLOOR_SCALE:=.964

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
var clock:=0.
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
 if absf(at.x)>DECK_HALF+.07 or at.z<-.12 or at.z>LENGTH:return -INF
 return _height(at.z)

func board_point() -> Vector3:
 var point:=global_transform*Vector3(berth_side*.55,0.,4.95)
 point.y=pier_level
 return point

func _build_pier() -> void:
 var craft:=Craft.new()
 for i in 26:
  var z: float=(i+.5)*LENGTH/26.
  var board_mesh:=BoxMesh.new()
  board_mesh.size=Vector3(2.*DECK_HALF,.10,LENGTH/26.-.012)
  var slope:=atan2(_height(z-.1)-_height(z+.1),.20)
  craft.add(board_mesh,Transform3D(Basis(Vector3.RIGHT,slope),Vector3(0.,_height(z)-.052,z)),"DockPlanks%d"%(i%3),[Color("af8a58"),Color("bd9864"),Color("b99261")][i%3])
 for x in [-.80,.80]:
  for z in [.85,2.75,4.65,5.77]:
   var ground:=global_transform*Vector3(x,0.,z)
   var bottom: float=world.height_at(ground.x,ground.z)-.15
   var top:=_height(z)+(.43 if z<4. else .24)
   craft.rod(Vector3(x,bottom,z),Vector3(x,top,z),.088,"OakPiles",Color("745a3e"))
   craft.rod(Vector3(x,top-.20,z),Vector3(x,top-.12,z),.096,"Rope",Color("b6a77c"))
  var a:=Vector3(x,_height(.80)+.30,.80)
  var b:=Vector3(x,_height(2.75)+.30,2.75)
  craft.rod(a,b,.038,"HandRails",Color("b49163"))
  craft.rod(b,Vector3(x,_height(3.76)+.30,3.76),.038,"HandRails",Color("b49163"))
 for x in [-.67,.67]:
  craft.box(Vector3(x,pier_level+.025,5.50),Vector3(.22,.06,.08),"Cleats",Color("515849"))
 craft.mount(self)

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

func disembark(force: bool=false) -> void:
 if not field:return
 if not force and _point().distance_to(home)>1.15:
  returning=true
  return_align=false
  field.game.hud.show_toast("正在划回港口")
  return
 var player:=field
 var no_grips: Array[Marker3D]=[]
 player.avatar.oar_grips=no_grips
 field=null
 returning=false
 velocity=Vector2.ZERO
 boat.position.x=home.x
 boat.position.z=home.y
 heading=rotation.y
 _pose(0.,0.)
 player.position=board_point()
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
