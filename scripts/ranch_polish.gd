extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
const Land=preload("res://scripts/compact_land.gd")
const Stream=preload("res://scripts/valley_stream.gd")
var world: Node3D
var counts: Dictionary={}
var background_props: Array[Node3D]=[]
var blockers: Array[Vector3]=[]
var stream_stones: Array[Vector3]=[]
var _rng:=RandomNumberGenerator.new()

func _place(asset: String,p: Vector2,s: float=1.0,yaw: float=0.0,flatten: float=1.0) -> Node3D:
 if not Land.contains(p):return null
 var node: Node3D=world.model(asset,world.ground_position(p),s,yaw)
 node.scale.y*=flatten;node.set_meta("batchable",true)
 counts[asset]=int(counts.get(asset,0))+1
 if p.x< -16.5 or p.y< -13.2 or p.x>16.5:background_props.append(node)
 if asset in ["ranch_barrel","firewood_stack","farm_crate","farm_tools","courtyard_paver","hay_bundle","forage_rack","scattered_straw","farm_scarecrow","crop_sign"]:
  world.buildings.track(world.buildings.authored_site_at(p),node)
 return node

func _furniture(asset: String,p: Vector2,s: float,yaw: float,half: Vector2) -> void:
 _place(asset,p,s,yaw)
 world.dressing_clearance.append(Rect2(p-half,half*2))
 for zone in ["cattle","sheep","pigs","poultry"]:
  if Rect2(Layout.ZONES[zone]["rect"]).has_point(p):world.dressing_obstacles.append({"zone":zone,"rect":Rect2(p-half,half*2)})

func setup(land: Node3D) -> void:
 world=land;name="FarmLifeAndHabitatDetails";_rng.seed=82210
 _homestead();_pens();_field_corner();_forest_layers();_stream();_boundary();_local_ground_details()

func _homestead() -> void:
 # These props sit along the east wall, leaving the west-side passage and steps clear.
 _furniture("ranch_barrel",Vector2(5.42,-7.42),1.0,.18,Vector2(.29,.29))
 _furniture("firewood_stack",Vector2(5.55,-10.05),1.0,PI*.5,Vector2(.34,.48))
 _furniture("farm_crate",Vector2(5.55,-8.36),.90,-.07,Vector2(.32,.25))
 _furniture("farm_tools",Vector2(5.58,-9.22),.92,PI*.5,Vector2(.19,.29))
 # A distinct limestone doorstep court; every paver follows the terrain height.
 for row in 3:
  for col in 8:
   var p:=Vector2(1.49+col*.372+(.10 if row%2 else 0.0),-6.98+row*.343)
   if p.x>4.40:continue
   var stone:=_place("courtyard_paver",p,1.0,_rng.randf_range(-.04,.04))
   stone.position.y-=.008;stone.scale.x=_rng.randf_range(.98,1.06)
 world.dressing_clearance.append(Rect2(1.24,-7.12,3.35,1.02))
 _furniture("farm_crate",Vector2(-6.42,-7.0),.67,.10,Vector2(.25,.18))

func _pens() -> void:
 # Bulky furnishings stay at the outside margins, beyond the animals' clear movement area.
 _furniture("hay_bundle",Vector2(-8.09,6.75),.56,PI*.5,Vector2(.17,.26))
 _furniture("firewood_stack",Vector2(-8.10,7.37),.42,PI*.5,Vector2(.14,.22))
 _furniture("forage_rack",Vector2(-9.65,-2.04),.62,PI*.5,Vector2(.19,.36))
 _furniture("hay_bundle",Vector2(-9.62,-3.15),.53,.20,Vector2(.25,.18))
 _furniture("farm_crate",Vector2(6.95,-1.98),.40,PI*.5,Vector2(.12,.15))
 # Loose straw is thin actual geometry and does not obstruct beds or doorways.
 for row in [[Vector2(-7.5,7.7),.85],[Vector2(-7.6,5.6),.65],[Vector2(-8.9,-2.3),.75],[Vector2(4.4,4.2),.70],[Vector2(5.4,4.7),.85],[Vector2(2.3,5.7),.6],[Vector2(6.45,2.1),.52]]:
  var p: Vector2=row[0];_place("scattered_straw",p,row[1],_rng.randf()*TAU)
 # Side-wall nest area already exists inside the coop; keep the accessible entrance open.
 _furniture("hay_bundle",Vector2(6.87,3.45),.40,PI*.5,Vector2(.13,.19))
 _furniture("farm_tools",Vector2(-10.25,-4.3),.65,-.4,Vector2(.25,.18))

func _field_corner() -> void:
 _furniture("farm_scarecrow",Vector2(15.76,6.67),.85,-.3,Vector2(.4,.25))
 _furniture("ranch_barrel",Vector2(9.12,6.95),.61,0,Vector2(.19,.19))
 _furniture("farm_tools",Vector2(9.64,7.08),.72,-.6,Vector2(.23,.17))
 for i in 12:
  var p:=Layout.plot_center(i)+Vector2(-.70,.73 if i<9 else .40)
  var sign:=_place("crop_sign",p,.74,-.10+(i%3)*.08)
  if sign:
   sign.set_meta("batchable",false)
   world.homestead.plot_signs[i]=sign

func _forest_layers() -> void:
 # Large rear crowns overlap, with mid-height saplings on the forest's inward edge.
 var trees: Array=[
  [Vector2(-13.3,-19.9),Vector3(.95,1.08,.94)],
  [Vector2(-6.4,-22.2),Vector3(.92,1.02,.88)],
  [Vector2(1.5,-22.1),Vector3(.88,1.08,.82)],
  [Vector2(11.7,-20.7),Vector3(.94,1.04,.93)],
  [Vector2(-13.7,-18.7),Vector3(.43,.62,.48)],
  [Vector2(-6.1,-17.9),Vector3(.45,.58,.49)],
  [Vector2(7.2,-18.2),Vector3(.49,.66,.51)],
  [Vector2(13.3,-18.8),Vector3(.54,.69,.49)]]
 for i in trees.size():
  var p: Vector2=trees[i][0];var t:=_place("oak_%d"%[0,2,0,2,0,1,0,0][i],p,1.0,_rng.randf()*TAU)
  if not t:continue
  t.scale=trees[i][1];blockers.append(Vector3(p.x,p.y,.43*maxf(t.scale.x,t.scale.z)))
 for centre in [Vector2(-13.6,-19.6),Vector2(-6.6,-21.7),Vector2(1.8,-21.5),Vector2(11.1,-20.4),Vector2(14.6,-18.7)]:
  for j in 1+posmod(roundi(centre.x*3.),4):
   var p: Vector2=centre+Vector2.from_angle(j*2.399)*_rng.randf_range(1.0,1.7)
   if not Land.contains(p) or Stream.sample(p).x<1.0:continue
   var shrub:=_place(["forest_berry_bush","forest_berry_blue","forest_berry_black","forest_berry_amber"][posmod(j+roundi(centre.x),4)],p,_rng.randf_range(.78,1.15),_rng.randf()*TAU)
   blockers.append(Vector3(p.x,p.y,.40*shrub.scale.x))
   _place("woodland_fern",p+Vector2(.52,.35),1.25,_rng.randf()*TAU)
   _place("leaf_litter",p+Vector2(-.35,.4),1.6,_rng.randf()*TAU)
   var rock:=_place("rock_%d"%(j%3),p+Vector2(.3,-.4),.35,_rng.randf()*TAU)
   if rock:rock.position.y-=.055

func _stream() -> void:
 var rows: Array=Stream.data()["samples"]
 # Visible submerged shoals follow the existing continuously sloping stream bed.
 for i in range(20,rows.size()-28,17):
  var a: Dictionary=rows[i];var b: Dictionary=rows[i+1]
  var tangent:=Vector2(b["x"]-a["x"],b["z"]-a["z"]).normalized()
  var bank:=Vector2(tangent.y,-tangent.x)
  for j in 3:
   var bank_point: Vector2=Vector2(a["x"],a["z"])+bank*a["width"]*(.56 if j%2==0 else -.55)+tangent*(j-1)*.18
   var rock:=_place("rock_%d"%(j%3),bank_point,_rng.randf_range(.12,.23),_rng.randf()*TAU,.43)
   if rock:
    rock.position.y=minf(float(a["y"])-.10,world.height_at(bank_point.x,bank_point.y)-.015)
    stream_stones.append(rock.position)
  var edge_point: Vector2=Vector2(a["x"],a["z"])+bank*(a["width"]+.26)
  _place("bank_reeds",edge_point,_rng.randf_range(.65,1.03),_rng.randf()*TAU)
 # The ill-fitting bridge was removed; the creek remains open and continuous.
 # A broken trunk lies along the bank; it never dams the water or blocks the drink stations.
 var p:=Vector2(-19.45,-8.10)
 _place("forest_log",p,.78,-.62);blockers.append(Vector3(p.x,p.y,.65))
 for p2 in [Vector2(-14.9,5.7),Vector2(-14.6,1.1),Vector2(-10.8,7.2)]:_place("bank_reeds",p2,.82,_rng.randf()*TAU)

func _boundary() -> void:
 # Low rocky banks and shrub groups conceal the cut without extending the land.
 var outline: Array=Land.data()["outline"]
 for anchor in [Vector2(-9.9,12.6),Vector2(-4.7,12.3),Vector2(5.9,11.1),Vector2(13.9,9.2),Vector2(17.6,-9.5)]:
  var nearest:=Vector2.ZERO;var distance:=INF
  for raw in outline:
   var p:=Vector2(raw[0],raw[1]);var d:=p.distance_squared_to(anchor)
   if d<distance:distance=d;nearest=p
  var inward:=Vector2(-nearest.x,-4-nearest.y).normalized();var along:=Vector2(inward.y,-inward.x)
  for j in 4:
   var p: Vector2=nearest+inward*_rng.randf_range(.28,.60)+along*((j-1.5)*.40+_rng.randf_range(-.15,.15))
   if not Land.contains(p):continue
   var rock:=_place("rock_%d"%(j%3),p,_rng.randf_range(.32,.85),_rng.randf()*TAU,.62)
   if rock:rock.position.y-=.12
  var q:=nearest+inward*.85
  _place("bush",q,_rng.randf_range(.40,.65),_rng.randf()*TAU)
  _place("woodland_flowers",q+inward*.20,.65,_rng.randf()*TAU)

func _local_ground_details() -> void:
 # A few clusters at bases and fence feet, not an even decorative scatter.
 for centre in [Vector2(5.46,-11.1),Vector2(6.1,-10.6),Vector2(-7.0,-8.7),Vector2(-9.9,-4.85),Vector2(-8.85,9.5),Vector2(7.65,7.6),Vector2(7.45,-4.9),Vector2(16.7,3.5),Vector2(16.8,-2.0)]:
  for j in 3:
   var p: Vector2=centre+Vector2.from_angle(j*2.399)*_rng.randf_range(.15,.40)
   if not Land.contains(p):continue
   _place("leaf_litter",p,_rng.randf_range(.7,1.5),_rng.randf()*TAU)
   if j==0:_place("woodland_flowers",p,.6,_rng.randf()*TAU)
   elif j==1:_place("woodland_fern",p,.6,_rng.randf()*TAU)
