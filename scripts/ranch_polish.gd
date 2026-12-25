extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
const Land=preload("res://scripts/compact_land.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const Pavers=preload("res://scripts/ranch_courtyard_pavers.gd")
const Roads=preload("res://scripts/road_clearance.gd")
var world: Node3D
var counts: Dictionary={}
var background_props: Array[Node3D]=[]
var blockers: Array[Vector3]=[]
var stream_stones: Array[Vector3]=[]
var _rng:=RandomNumberGenerator.new()

func _place(asset: String,p: Vector2,s: float=1.0,yaw: float=0.0,flatten: float=1.0) -> Node3D:
 if not Land.contains(p) and not Layout.in_west_pasture(p):return null
 var node: Node3D=world.model(asset,world.ground_position(p),s,yaw)
 node.scale.y*=flatten;node.set_meta("batchable",true)
 counts[asset]=int(counts.get(asset,0))+1
 if not Layout.in_west_pasture(p) and (p.x< -16.5 or p.y< -13.2 or p.x>16.5):background_props.append(node)
 if asset in ["ranch_barrel","firewood_stack","farm_crate","farm_tools","courtyard_paver","hay_bundle","forage_rack","scattered_straw","farm_scarecrow"]:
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
 var paving:=Pavers.new()
 for row in 3:
  for col in 8:
   var p:=Vector2(1.49+col*.372+(.10 if row%2 else 0.0),-6.98+row*.343)
   if p.x>4.40:continue
   var stone:=MeshInstance3D.new()
   stone.name="CourtyardPaver_%02d"%(1+row*8+col)
   stone.mesh=paving.mesh_for(row,col)
   world.add_child(stone)
   stone.position=world.ground_position(p)-Vector3.UP*.008
   stone.rotation.y=_rng.randf_range(-.04,.04)
   stone.scale.x=_rng.randf_range(.98,1.06)
   stone.set_meta("source_asset","courtyard_paver")
   stone.set_meta("batchable",true)
   world.placements.append({"asset":"courtyard_paver","point":p})
   counts["courtyard_paver"]=int(counts.get("courtyard_paver",0))+1
   world.buildings.track(world.buildings.authored_site_at(p),stone)
 world.dressing_clearance.append(Rect2(1.24,-7.12,3.35,1.02))
 _furniture("farm_crate",Vector2(-6.42,-7.0),.67,.10,Vector2(.25,.18))

func _pens() -> void:
 # Bulky furnishings stay at the outside margins, beyond the animals' clear movement area.
 _furniture("hay_bundle",Vector2(-8.09,6.75)+Layout.site_shift("cattle"),.56,PI*.5,Vector2(.17,.26))
 _furniture("firewood_stack",Vector2(-8.10,7.37)+Layout.site_shift("cattle"),.42,PI*.5,Vector2(.14,.22))
 _furniture("forage_rack",Vector2(-9.65,-2.04)+Layout.site_shift("sheep"),.62,PI*.5,Vector2(.19,.36))
 _furniture("hay_bundle",Vector2(-9.62,-3.15)+Layout.site_shift("sheep"),.53,.20,Vector2(.25,.18))
 _furniture("farm_crate",Vector2(6.95,-1.98)+Layout.site_shift("pigs"),.40,PI*.5,Vector2(.12,.15))
 # Loose straw is thin actual geometry and does not obstruct beds or doorways.
 for row in [[Vector2(-7.5,7.7)+Layout.site_shift("cattle"),.85],[Vector2(-7.6,5.6)+Layout.site_shift("cattle"),.65],[Vector2(-8.9,-2.3)+Layout.site_shift("sheep"),.75],[Vector2(4.4,4.2)+Layout.site_shift("poultry"),.70],[Vector2(5.4,4.7)+Layout.site_shift("poultry"),.85],[Vector2(2.3,5.7)+Layout.site_shift("poultry"),.6],[Vector2(6.45,2.1)+Layout.site_shift("poultry"),.52]]:
  var p: Vector2=row[0];_place("scattered_straw",p,row[1],_rng.randf()*TAU)
 # Side-wall nest area already exists inside the coop; keep the accessible entrance open.
 _furniture("hay_bundle",Vector2(6.87,3.45)+Layout.site_shift("poultry"),.40,PI*.5,Vector2(.13,.19))
 _furniture("farm_tools",Vector2(-10.25,-4.3)+Layout.site_shift("sheep"),.65,-.4,Vector2(.25,.18))

func _field_corner() -> void:
 # The old barrel and tools stood on the new crop crowns and picking lanes.
 # The six real reservoirs and eastern tool shelter serve those purposes now.
 # Retain one characterful scarecrow outside the north fence, on soil rather
 # than a road; it follows the owning home parcel during a legal F9 move.
 var at:=Vector2(11.05,-4.12)
 var half:=Vector2(.42,.28)
 var node:=_place("farm_scarecrow",at,.85,-.3)
 if is_instance_valid(node):
  world.buildings.track("farm",node)
  var rect:=Rect2(at-half,half*2.)
  world.dressing_clearance.append(rect)
  world.homestead.clearance_owner[rect]="farm"

func _forest_layers() -> void:
 # A spreading old oak above the brook, then two fir peaks either side of
 # the lake view. The last birch grows away from its twin by the rabbit yard.
 var trees: Array=[
  [Vector2(-13.3,-19.9),Vector3(.95,1.08,.94),0,1.09,1.11,Vector2(-.06,.015)],
  [Vector2(-6.4,-22.2),Vector3(.92,1.02,.88),2,1.08,.92,Vector2(.035,-.03)],
  [Vector2(1.5,-22.1),Vector3(.88,1.08,.82),2,1.15,.93,Vector2(-.06,-.02)],
  [Vector2(11.7,-20.7),Vector3(.94,1.04,.93),2,1.07,.98,Vector2(.04,.03)],
  [Vector2(-13.7,-18.7),Vector3(.43,.62,.48),1,.81,.91,Vector2(-.12,.06)],
  [Vector2(-6.1,-17.9),Vector3(.45,.58,.49),1,.95,.84,Vector2(.05,.04)],
  [Vector2(7.2,-18.2),Vector3(.49,.66,.51),0,.70,.86,Vector2(-.09,.015)],
  [Vector2(13.3,-18.8),Vector3(.54,.69,.49),1,.79,.80,Vector2(.14,.08)]]
 for row in trees:
  var p: Vector2=row[0]
  var t:=_place("oak_%d"%row[2],p,1.0,_rng.randf()*TAU)
  if not t:continue
  t.scale=row[1]
  Wilds.tree_habit(t,row[3],row[4],row[5])
  blockers.append(Vector3(p.x,p.y,.43*maxf(t.scale.x,t.scale.z)))
 for centre in [Vector2(-13.6,-19.6),Vector2(-6.6,-21.7),Vector2(1.8,-21.5),Vector2(11.1,-20.4),Vector2(14.6,-18.7)]:
  for j in 1+posmod(roundi(centre.x*3.),4):
   var p: Vector2=centre+Vector2.from_angle(j*2.399)*_rng.randf_range(1.0,1.7)
   if not Land.contains(p) or Stream.sample(p).x<1.0:continue
   var shrub:=_place(["forest_berry_bush","forest_berry_blue","forest_berry_black","forest_berry_amber"][posmod(j+roundi(centre.x),4)],p,_rng.randf_range(.78,1.15),_rng.randf()*TAU)
   blockers.append(Vector3(p.x,p.y,.40*shrub.scale.x))
   # Ferns follow the outer edge of each berry thicket; leaf fall drifts
   # inward. Equal RNG consumption keeps all registered shrub centres fixed.
   var edge: Vector2=centre.direction_to(p)
   var size:=.70+.52*absf(edge.x)
   _place("woodland_fern",p+edge.rotated(.64)*(.42+size*.20),size,_rng.randf()*TAU)
   _place("leaf_litter",p-edge.rotated(-.44)*.53,1.12+size*.39,_rng.randf()*TAU)
   var rock:=_place("rock_%d"%(j%3),p+Vector2(.3,-.4),.35,_rng.randf()*TAU)
   if rock:rock.position.y-=.055

 # Small mats of fern at the old roots, honey caps at the fallen trunk.
 # A long empty patch between them keeps the view to the water open.
 for row in [
  [Vector2(-14.82,-13.28),1.21,1.6],[Vector2(-15.06,-13.20),.75,-.3],
  [Vector2(-13.91,-18.43),.95,.4],[Vector2(-13.72,-18.22),.57,-1.1],
  [Vector2(2.22,-17.95),1.32,.63],[Vector2(2.03,-17.81),.85,-.38],
  [Vector2(2.12,-18.35),.54,2.1],[Vector2(3.02,-18.34),.74,1.5],
  [Vector2(5.84,-17.52),.89,.32],[Vector2(5.95,-17.79),.56,-1.3]]:
  _place("woodland_fern",row[0],row[1],row[2])
 _place("forest_mushrooms",Vector2(4.72,-17.59),.78,1.2)
 _place("forest_mushrooms",Vector2(4.56,-17.51),.46,-.6)
 _place("leaf_litter",Vector2(4.51,-17.76),1.32,-.72)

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
 # The old log occupied the masonry crossing. It now rests on the outer
 # upstream bank; the landscape and animal exclusion use this same anchor.
 var p:=Vector2(-20.24,-10.21)
 _place("forest_log",p,.78,-.62);blockers.append(Vector3(p.x,p.y,.65))
 for p2 in [Vector2(-14.9,5.7),Vector2(-14.6,1.1),Vector2(-10.8,7.2)]:_place("bank_reeds",p2,.82,_rng.randf()*TAU)

func _boundary() -> void:
 # Low rocky banks and shrub groups conceal the cut without extending the land.
 var outline: Array=Land.data()["outline"]
 # Old east/southeast shoreline anchors are now the working field and
 # logistics access. Do not generate detached rock piles on that retired rim.
 for anchor in [Vector2(-9.9,12.6),Vector2(-4.7,12.3),Vector2(17.6,-9.5)]:
  var nearest:=Vector2.ZERO;var distance:=INF
  for raw in outline:
   var p:=Vector2(raw[0],raw[1]);var d:=p.distance_squared_to(anchor)
   if d<distance:distance=d;nearest=p
  var inward:=Vector2(-nearest.x,-4-nearest.y).normalized();var along:=Vector2(inward.y,-inward.x)
  for j in 4:
   var p: Vector2=nearest+inward*_rng.randf_range(.28,.60)+along*((j-1.5)*.40+_rng.randf_range(-.15,.15))
   if not Land.contains(p) or Roads.all_edge(p)<.52:continue
   var rock:=_place("rock_%d"%(j%3),p,_rng.randf_range(.32,.85),_rng.randf()*TAU,.62)
   if rock:rock.position.y-=.12
  var q:=nearest+inward*.85
  if Roads.all_edge(q)>.45:
   _place("bush",q,_rng.randf_range(.40,.65),_rng.randf()*TAU)
   _place("woodland_flowers",q+inward*.20,.65,_rng.randf()*TAU)

func _local_ground_details() -> void:
 # A few clusters at bases and fence feet, not an even decorative scatter.
 for centre in [Vector2(5.46,-11.1),Vector2(6.1,-10.6),Vector2(-7.0,-8.7),Vector2(-9.9,-4.85),Vector2(-8.85,9.5),Vector2(7.65,7.6),Vector2(7.45,-4.9)]:
  for j in 3:
   var p: Vector2=centre+Vector2.from_angle(j*2.399)*_rng.randf_range(.15,.40)
   if not Land.contains(p) or Roads.all_edge(p)<.20:continue
   _place("leaf_litter",p,_rng.randf_range(.7,1.5),_rng.randf()*TAU)
   if j==0:_place("woodland_flowers",p,.6,_rng.randf()*TAU)
   elif j==1:_place("woodland_fern",p,.6,_rng.randf()*TAU)
