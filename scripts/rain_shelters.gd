extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
var world: Node3D
var covers: Dictionary={}
const COOP_SLOTS:=[Vector2(4.16,2.55),Vector2(4.92,2.55),Vector2(5.68,2.55),Vector2(6.44,2.55),Vector2(4.16,3.65),Vector2(4.92,3.65),Vector2(5.68,3.65),Vector2(6.44,3.65)]
const COOP_ENTRY_ORDER:=[0,1,2,3,4,7,5,6]
var roost_points: Array[Vector2]=[]
var roost_root: Node3D
var _roost_signature:=""

func setup(land: Node3D) -> void:
 world=land;name="IndoorRestPlaces"
 for zone in Layout.SHELTERS:
  var data: Dictionary=Layout.SHELTERS[zone]
  var a: Vector2=data["position"]
  covers[zone]={"rect":Rect2(a-Vector2(data["width"]*.5,0),Vector2(data["width"],data["depth"])),"roof_y":world.height_at(a.x,a.y)+data["clearance"]}
 for id in Layout.OUTPOSTS:
  var anchor: Vector2=Layout.OUTPOSTS[id].shelter
  covers[id]={"rect":Layout.outpost_shelter(id),"roof_y":world.height_at(anchor.x,anchor.y)+2.2}
 covers["pond"]={"rect":Layout.duck_rect(Rect2(-Layout.DUCK_HOME.width*.5,0,Layout.DUCK_HOME.width,Layout.DUCK_HOME.depth))}
 covers["companions"]={"rect":Rect2(-4.15,-9.60,4.55,1.85)}
 roost_root=Node3D.new();roost_root.name="HenRoostBranches";add_child(roost_root)
 world.buildings.track("poultry",roost_root)
 Farm.changed.connect(_sync_roosts);_sync_roosts()

func _sync_roosts() -> void:
 var flock: Array=Farm.animals.filter(func(a):return Layout.zone_for(a["type"])=="poultry")
 var used: Dictionary={}
 for a in flock:
  var slot:=int(a.get("shelter_slot",-1))
  if slot>=0 and slot<8 and not used.has(slot):used[slot]=true
  else:a.erase("shelter_slot")
 for a in flock:
  if a.has("shelter_slot"):continue
  for slot in 8:
   if not used.has(slot):a["shelter_slot"]=slot;used[slot]=true;break
 var signature:=JSON.stringify(flock.map(func(a):return [a["id"],a["type"],a.get("shelter_slot",-1)]))
 if signature==_roost_signature:return
 _roost_signature=signature;roost_points.clear()
 for child in roost_root.get_children():roost_root.remove_child(child);child.queue_free()
 var timber: Material=world.material("low_hen_roost_oak",Color("ad8a54"))
 for a in flock:
  if a["type"]!="chicken":continue
  var p:Vector2=COOP_SLOTS[int(a["shelter_slot"])]+Layout.site_shift("poultry")
  var shift: Vector2=world.buildings.horizontal("poultry")
  p=world.animal_free_point("chicken",p+shift,float(Farm.CATALOG["chicken"]["radius"])*1.12*Layout.animal_scale("chicken"))-shift
  roost_points.append(p)
  var ground: float=world.height_at(Layout.SHELTERS["poultry"]["position"].x,Layout.SHELTERS["poultry"]["position"].y)+.4
  # Modular branches leave each ground sleeper's straw space unobstructed.
  world.cube(Vector3(p.x,ground+.105,p.y),Vector3(.60,.07,.095),timber,roost_root)
  for x in [-.24,.24]:world.cube(Vector3(p.x+x,ground+.045,p.y),Vector3(.055,.09,.075),timber,roost_root)

func tick(_delta: float) -> void:pass
func obstacles(_type: String,_radius: float) -> Array[Rect2]:return []

func entry_available(actor: Node3D) -> bool:
 # Fill the rear beds before the front beds, rather than sleeping across the
 # route of a neighbour who still needs to pass. Other habitats enter in
 # parallel. No animal is moved or removed to make this ordering work.
 var zone: String=world.animal_zone(actor.habitat_key)
 if zone=="companions":return true
 for other in actor.get_parent().get_children():
  if other==actor or world.animal_zone(other.habitat_key)!=zone:continue
  var first: int=other.data.get("shelter_slot",other.zone_ordinal) if zone=="poultry" else other.zone_ordinal
  var own: int=actor.data.get("shelter_slot",actor.zone_ordinal) if zone=="poultry" else actor.zone_ordinal
  if zone=="poultry":first=COOP_ENTRY_ORDER.find(first);own=COOP_ENTRY_ORDER.find(own)
  if first<own and other.state not in ["sleep","rain_rest"]:return false
 return true

func type_ordinal(type: String,zone_ordinal: int) -> int:
 var seen:=0;var count:=0
 for animal in Farm.animals:
  if world.animal_zone(animal["type"])!=world.animal_zone(type):continue
  if seen==zone_ordinal:return count
  if animal["type"]==type:count+=1
  seen+=1
 return count

func target(type: String,ordinal: int,radius: float) -> Vector3:
 var zone: String=world.animal_zone(type)
 if Layout.OUTPOSTS.has(zone):
  var anchor: Vector2=Layout.OUTPOSTS[zone].shelter+world.buildings.horizontal(zone)
  var spot:=anchor+Vector2(-.84 if ordinal%2==0 else .84,1.54)
  return world.walk_position(world.animal_free_point(type,spot,radius))
 var slots: Array=[]
 if type in ["cat","dog"]:
  var home: Dictionary=Layout.PET_HOMES[type]
  var a: Vector2=home["position"]
  var index:=type_ordinal(type,ordinal)
  var count:=0
  for animal in Farm.animals:
   if animal["type"]==type:count+=1
  var offset: float=.0 if count==1 else (-.41 if index%2==0 else .41)
  var p:=a+Vector2(offset,home["depth"]*.50)
  return world.ground_position(world.animal_free_point(type,p,radius))
 if Layout.REST_SLOTS.has(zone):
  for offset in Layout.REST_SLOTS[zone]:slots.append(Vector2(Layout.SHELTERS[zone]["position"])+offset)
 elif zone=="poultry":
  slots=COOP_SLOTS.map(func(p):return p+Layout.site_shift("poultry"))
  var flock: Array=Farm.animals.filter(func(a):return Layout.zone_for(a["type"])==zone)
  if ordinal<flock.size():ordinal=int(flock[ordinal].get("shelter_slot",ordinal))
 elif zone=="pond":
  for z in [.55,1.55]:
   for x in [-1.14,-.38,.38,1.14]:slots.append(Layout.duck_world(Vector2(x,z)))
 elif zone=="meadow":slots=[Vector2(-9.72,-7.90)+Layout.site_shift("meadow"),Vector2(-8.08,-7.90)+Layout.site_shift("meadow")]
 var chosen: Vector2=slots[ordinal%slots.size()]+world.buildings.horizontal(zone)
 return world.walk_position(world.animal_free_point(type,chosen,radius))

func covered(type: String,p: Vector3) -> bool:
 var point:=Vector2(p.x,p.z)
 if type in ["cat","dog"]:
  var home: Dictionary=Layout.PET_HOMES[type]
  var a: Vector2=home["position"]
  return Rect2(a+Vector2(-home["width"]*.5+.09,.12),Vector2(home["width"]-.18,home["depth"]-.24)).has_point(point)
 var zone: String=world.animal_zone(type)
 var rectangle: Rect2=covers[zone]["rect"]
 return world.buildings.translated_rect(zone,rectangle.grow(-.18)).has_point(point)

func safely_covered(type: String,p: Vector3,radius: float) -> bool:
 if not covered(type,p) or not world.animal_point_clear(type,Vector2(p.x,p.z),radius):return false
 # A free bed inside the same house is valid when a neighbour occupies a
 # preferred bed. No outdoor location is treated as rain shelter.
 var zone: String=world.animal_zone(type)
 if zone=="pond":return Layout.duck_local(Vector2(p.x,p.z)).y<Layout.DUCK_HOME.depth-.16
 if zone=="poultry":return p.z<Layout.SHELTERS["poultry"]["position"].y+Layout.SHELTERS["poultry"]["depth"]+world.buildings.horizontal(zone).y-.16
 if zone=="cattle":
  var body: Rect2=preload("res://scripts/rest_presentation.gd").footprint(type,p)
  var shelter:Dictionary=Layout.SHELTERS[zone];var anchor:Vector2=shelter["position"]
  var floor_area:=Rect2(anchor+Vector2(-shelter["width"]*.5+.15,.20),Vector2(shelter["width"]-.30,shelter["depth"]-.25))
  return world.buildings.translated_rect(zone,floor_area).encloses(body.grow(.035))
 return true
