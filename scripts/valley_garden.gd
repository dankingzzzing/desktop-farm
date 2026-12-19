extends Node3D

const Stream=preload("res://scripts/valley_stream.gd")
const Riffle:=preload("res://scripts/stream_riffle_art.gd")
const Land=preload("res://scripts/compact_land.gd")
var world: Node3D
var background_props: Array[Node3D]=[]
var blockers: Array[Vector3]=[]
var trees: Array[Vector3]=[]
var shrimp: Array[Dictionary]=[]
var _rng:=RandomNumberGenerator.new()
var wheel: Node3D
var wheel_support: Node3D
var wheel_angle:=0.0
var water_plants: Array[Vector3]=[]
var aquatic_roots: Array[Dictionary]=[]

func _place(asset: String,p: Vector2,s: float=1.,yaw: float=0.) -> Node3D:
 var node: Node3D=world.model(asset,world.ground_position(p),s,yaw)
 if p.x< -16.5 or p.y< -13.2:background_props.append(node)
 return node

func setup(land: Node3D) -> void:
 world=land;name="OrchardAndValleyLife";_rng.seed=13025
 _orchard();_valley();_shrimp();_aquatic_life();_stream_biotope();_waterwheel()
 blockers.append(Vector3(-23.9,-23.2,1.14))
 blockers.append(Vector3(12.0,-9.0,2.35))
 _source_rocks()
 var shingle:=Riffle.mount(world)
 # This is already a MultiMesh; the static-prop batch consumes individual GLBs.
 if is_instance_valid(shingle):world.expansion_nodes.append(shingle)

func _orchard() -> void:
 # A low, unenclosed kitchen orchard fills the unused east shoulder. Keep
 # the rear wildlife lane (z <= -11.9) and the farmhouse's east passage open.
 for row in [[Vector2(8.5,-10.35),.88,.20],[Vector2(15.6,-10.90),.86,-.7]]:
  var p: Vector2=row[0];var tree:=_place("orchard_apple_tree",p,row[1],row[2]);tree.name="KitchenOrchardTree"
  trees.append(Vector3(p.x,p.y,row[1]))
  world.dressing_clearance.append(Rect2(p-Vector2(.32,.32),Vector2(.64,.64)))
  blockers.append(Vector3(p.x,p.y,.24*row[1]))
  for j in 3:
   var q:=p+Vector2.from_angle(j*2.399)*(.45+j*.13)
   _place("leaf_litter",q,.62,_rng.randf()*TAU)
   if j!=1:_place("woodland_flowers",q+Vector2(.11,.1),.46,_rng.randf()*TAU)
 for i in 2:
  var p:=Vector2(14.40+i*.94,-6.25-i*.12)
  _place("orchard_beehive",p,.88,-.10+i*.15)
  world.dressing_clearance.append(Rect2(p-Vector2(.45,.55),Vector2(.90,1.10)))
 for row in [[Vector2(9.55,-6.90),.94],[Vector2(10.10,-6.48),.72],[Vector2(13.7,-6.25),.88],[Vector2(14.2,-6.35),1.06],[Vector2(14.7,-6.72),.76]]:
  _place("kitchen_herbs",row[0],row[1],_rng.randf()*TAU)
 # Keep the orchard props in the low verge between the stone lane and the field.
 _place("ranch_barrel",Vector2(9.05,-4.29),.65,.3)
 _place("farm_crate",Vector2(9.79,-4.24),.66,-.1)
 # Reuse the existing paving family as short, permeable working approaches.
 # They are not a new solid floor or another stone enclosure.
 for i in 5:
  var p:=Vector2(7.95,-6.35-i*.53)
  var stone:=_place("courtyard_paver",p,.76,.08*(i%2));stone.position.y+=.008
 for i in 7:
  var p:=Vector2(8.40+i*.78,-5.55+sin(i*1.5)*.06)
  var stone:=_place("courtyard_paver",p,.72,_rng.randf_range(-.12,.12));stone.position.y+=.008
 for p in [Vector2(15.9,-7.8),Vector2(16.4,-9.6),Vector2(15.4,-11.25)]:
  _place("bush",p,.58,_rng.randf()*TAU)
  _place("woodland_fern",p+Vector2(-.4,.3),.65,_rng.randf()*TAU)

func _valley() -> void:
 # Exposed rock shoulders read as a valley at grazing angles. Larger rock
 # groups belong upstream, while the pond mouth stays low and unobstructed.
 for row in [[Vector2(-23.8,-22.7),1.45,.12],[Vector2(-23.45,-21.25),1.06,.48],[Vector2(-18.3,-23.6),1.23,-.4],[Vector2(-18.8,-21.9),.88,.5],[Vector2(-23.3,-16.3),1.14,-.5],[Vector2(-22.8,-14.8),.78,.1],[Vector2(-22.48,-25.44),.57,.1],[Vector2(-21.12,-25.38),.48,-.3]]:
  var p: Vector2=row[0]
  if p.distance_to(preload("res://scripts/ranch_layout.gd").MILL)<1.65:continue
  if not Land.contains(p):continue
  var rock:=_place("rock_%d"%(_rng.randi()%3),p,row[1],row[2]);rock.scale*=Vector3(1.,1.28,.78);rock.position.y-=.20
  blockers.append(Vector3(p.x,p.y,.65*row[1]))
  _place("woodland_fern",p+Vector2(.6,.2),.86,_rng.randf()*TAU)
 var rows: Array=Stream.data()["samples"]
 for i in [16,38,68,96,129,157,182]:
  var a: Dictionary=rows[i];var b: Dictionary=rows[i+1]
  var tangent:=Vector2(b["x"]-a["x"],b["z"]-a["z"]).normalized();var bank:=Vector2(tangent.y,-tangent.x)
  for j in 4:
   var p:=Vector2(a["x"],a["z"])+bank*float(a["width"])*(.50 if j%2==0 else -.56)+tangent*((j-1.5)*.22)
   var stone:=_place("rock_%d"%(j%3),p,.14+(j%2)*.08,_rng.randf()*TAU)
   stone.scale.y*=.50;stone.position.y-=.018
  for side in [-1,1]:
   var p: Vector2=Vector2(a["x"],a["z"])+bank*(float(a["width"])+.44)*side
   if not Land.contains(p):continue
   _place("bank_reeds",p,.60+_rng.randf()*.30,_rng.randf()*TAU)
   _place("woodland_flowers",p+tangent*.36,.54,_rng.randf()*TAU)

func _shrimp() -> void:
 var rows: Array=Stream.data()["samples"]
 for i in 10:
  var index:=22+i*16;var a: Dictionary=rows[index];var b: Dictionary=rows[index+1]
  var tangent:=Vector2(b["x"]-a["x"],b["z"]-a["z"]).normalized();var bank:=Vector2(tangent.y,-tangent.x)
  var p:=Vector2(a["x"],a["z"])+bank*(.29 if i%2==0 else -.26)
  var node: Node3D=world.model("river_shrimp",world.ground_position(p),.68+i%3*.10,atan2(tangent.x,tangent.y)+.3,self)
  node.set_meta("batchable",false);node.name="StreamBottomShrimp_%d"%i
  shrimp.append({"node":node,"home":p,"forward":tangent,"phase":i*2.17,"scale":node.scale})

func tick(time: float) -> void:
 if wheel and not Farm.paused:wheel.rotation.x=-time*.44
 var truck: Node3D=world.get_node_or_null("DeliveryPickup")
 if truck:
  truck.rotation.z=sin(time*10.)*.004 if not Farm.delivery.is_empty() else .0
  truck.position.y=world.height_at(truck.position.x,truck.position.z)-.075+(.004*sin(time*8.) if not Farm.delivery.is_empty() else 0.)

 for item in shrimp:
  var home: Vector2=item["home"];var direction: Vector2=item["forward"]
  # Slow independent bottom crawls, with a short pause on each small shoal.
  var travel:=sin(time*.18+float(item["phase"]))* .12
  var p:=home+direction*travel
  var node: Node3D=item["node"]
  node.position=world.ground_position(p)+Vector3(0,.025,0)
  node.visible=world.background_land.visible or (p.x>=-16.5 and p.y>=-13.2)

func _source_rocks() -> void:
 # Layered outcrops enclose the spring; small stones join the source to the
 # stream bed without another floating pool or a ring of identical rocks.
 for row in [[Vector2(-22.48,-26.0),1.1],[Vector2(-21.22,-26.1),.75],[Vector2(-22.80,-24.95),.56],[Vector2(-20.9,-24.75),.48]]:
  var rock:=_place("rock_1",row[0],row[1],.25)
  rock.scale*=Vector3(1.22,.66,.80);rock.position.y-=.16
 for row in [[Vector2(-22.10,-26.25),.91,3.0]]:
  var rock:=_place("valley_strata_outcrop",row[0],row[1],row[2]);rock.position.y-=.24


func _aquatic_life() -> void:
 var rows: Array=Stream.data()["samples"]
 for i in range(18,187,11):
  var r: Dictionary=rows[i];var n: Dictionary=rows[i+1]
  var tangent:=Vector2(n["x"]-r["x"],n["z"]-r["z"]).normalized();var bank:=Vector2(tangent.y,-tangent.x)
  for side in [-1,1]:
   var p: Vector2=Vector2(r["x"],r["z"])+bank*r["width"]*.53*side
   var bed: float=world.height_at(p.x,p.y)
   var surface: float=Stream.sample(p).y
   var s:=clampf((surface-bed-.08)/.33,.26,.78)
   var plant:=_place("stream_pondweed",p,s,_rng.randf()*TAU)
   plant.position.y=bed-.012
   water_plants.append(Vector3(p.x,plant.position.y+.32*s,p.y))
   if i%3==0:
    var mussel:=_place("stream_mussels",p+tangent*.18,.90,_rng.randf()*TAU);mussel.position.y=world.height_at(mussel.position.x,mussel.position.z)+.006

func _waterwheel() -> void:
 var rows: Array=Stream.data()["samples"];var r: Dictionary=rows[126];var n: Dictionary=rows[127]
 var tangent:=Vector2(n["x"]-r["x"],n["z"]-r["z"]).normalized();var bank:=Vector2(tangent.y,-tangent.x)
 var p: Vector2=Vector2(r["x"],r["z"])-bank*(float(r["width"])-.14)
 var yaw:=atan2(tangent.x,tangent.y)
 wheel=_place("stream_waterwheel",p,1.,yaw);wheel.name="TurningStreamWaterwheel";wheel.position.y=float(r["y"])+.62;wheel.set_meta("batchable",false)
 wheel_support=_place("waterwheel_support",p,1.,yaw);wheel_support.position.y=wheel.position.y-.79;wheel_support.set_meta("batchable",false)
 var bounds: AABB=world._geometry_bounds(wheel).merge(world._geometry_bounds(wheel_support))
 world.aquatic_obstacles.append(Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)).grow(.12))
 blockers.append(Vector3(p.x,p.y,1.05))

func _stream_biotope() -> void:
 # Clusters follow sheltered bends and gravel bars. The open middle of the
 # channel stays readable, and all five wildlife drinking approaches stay free.
 var rows: Array=Stream.data()["samples"]
 for index in [23,48,85,113,145,175]:
  var r: Dictionary=rows[index];var n: Dictionary=rows[index+1]
  var tangent:=Vector2(n["x"]-r["x"],n["z"]-r["z"]).normalized();var bank:=Vector2(tangent.y,-tangent.x)
  var centre:=Vector2(r["x"],r["z"]);var side: float=-1. if index%2==0 else 1.
  for j in 24:
   var p:=centre+tangent*_rng.randf_range(-.65,.65)+bank*side*_rng.randf_range(.10,float(r["width"])*.88)
   var field:=Stream.sample(p);var bed: float=world.height_at(p.x,p.y)
   if field.x>-.05 or field.y-bed<.09:continue
   var pebble:=_place("verge_pebble_%d"%(j%3),p,_rng.randf_range(.33,.88),_rng.randf()*TAU)
   pebble.position.y=bed-.006
  for j in 5:
   var p:=centre+tangent*_rng.randf_range(-.45,.45)+bank*side*_rng.randf_range(float(r["width"])*.34,float(r["width"])*.66)
   var bed: float=world.height_at(p.x,p.y);var surface: float=Stream.sample(p).y
   var asset: String="stream_starwort" if j%2==0 else "stream_ribbon_grass"
   var h: float=.276 if j%2==0 else .354
   var s:=clampf((surface-bed-.10)/h,.25,.90)
   var plant:=_place(asset,p,s,_rng.randf()*TAU);plant.position.y=bed-.008
   water_plants.append(Vector3(p.x,bed+h*s,p.y));aquatic_roots.append({"asset":asset,"p":p,"top":bed+h*s,"surface":surface})
   if j%2==0:
    var q:=p+tangent*.14
    var snail:=_place("stream_snail",q,.90,_rng.randf()*TAU);snail.position.y=world.height_at(q.x,q.y)+.004
