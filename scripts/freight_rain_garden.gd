extends Node3D
## Compact dispatch stand with one small planted verge. No artificial oval or centre island.
const DESK:=Vector2(2.50,12.15)
const FURNITURE:=Rect2(2.11,11.80,.78,.70)
const BED:=Rect2(2.16,12.68,.68,.42)
const Yard=preload("res://scripts/farm_yard.gd")
var land:Node3D
var farm:Node
var garden:Node3D
var desk:Node3D
var packages:Node3D
var physics_body:StaticBody3D
var note:Node3D
var _materials:Dictionary={}
var _garden_ok:=false
var _desk_ok:=false
var _full:=true
var _state:=""
var _goods:=""
func build(world:Node3D)->void:
 name="FreightGarden";land=world;farm=get_node("/root/Farm")
 garden=Node3D.new();garden.name="RainGarden";add_child(garden)
 desk=Node3D.new();desk.name="DispatchPallet";add_child(desk)
 desk.position=land.ground_position(DESK)
 _planter()
 _loading()
 refresh()
 farm.changed.connect(refresh)
func _available(r:Rect2)->bool:
 if farm.yard.overlaps(r):return false
 for d:Dictionary in farm.progress_data.get("decor",[]):
  var radius:float=farm.journey.DECOR.get(d.get("key",""),{}).get("radius",.38)
  if r.grow(radius).has_point(Vector2(d.x,d.z)):return false
 for id:String in land.buildings.sites:
  if land.buildings.footprint(id).intersects(r):return false
 return true
func _visibility()->void:
 garden.visible=_garden_ok;desk.visible=_desk_ok
 physics_body.collision_layer=1 if _full and _desk_ok else 0
func refresh()->void:
 # Follow farm facts: no phantom stacks after selling, on an empty estate or en route.
 var key:=str([farm.yard.cells.hash(),farm.progress_data.get("decor",[]).hash(),farm.progress_data.get(land.buildings.SAVE_KEY,{}).hash(),farm.progress_data.get(land.buildings.TURN_KEY,{}).hash()])
 if key!=_state:
  _state=key;_garden_ok=_available(BED);_desk_ok=_available(FURNITURE)
  _visibility()
 var cargo:=str([farm.inventory.hash(),farm.delivery.is_empty(),farm.pickup.selected(),farm.pickup.capacity(),farm.inventory_lots.hash()])
 if cargo!=_goods:
  _goods=cargo;packages.visible=not farm.inventory.is_empty() and farm.delivery.is_empty() and int(farm.pickup.preview_bulk().get("units",0))>0
func set_full_view(enabled:bool)->void:
 _full=enabled;_visibility()
func offering()->Dictionary:
 if not _desk_ok or not _full or not is_visible_in_tree():return {}
 return {"kind":"freight_counter","id":"freight_counter","label":"核对运单与装车货物","point":note.global_position,"reach":1.78}
func blocks(p:Vector2,prior:Vector2,feet_y:float,radius:float)->bool:
 if not _full or feet_y>desk.position.y+.66:return false
 for rect:Rect2 in [FURNITURE,BED]:
  if (rect==BED and not _garden_ok) or (rect==FURNITURE and not _desk_ok):continue
  var r:=rect.grow(radius)
  if r.has_point(p) and not r.has_point(prior):return true
 return false
func _mat(c:String)->StandardMaterial3D:
 if _materials.has(c):return _materials[c]
 var m:=StandardMaterial3D.new();m.albedo_color=Color(c);m.roughness=.90;_materials[c]=m;return m
func _box(parent:Node3D,id:String,at:Vector3,size:Vector3,c:String)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.name=id;var m:=BoxMesh.new();m.size=size
 n.mesh=m;n.material_override=_mat(c);parent.add_child(n);n.position=at;return n
func _loading()->void:
 # Existing project models, scaled by their actual authored bounds. The crate is the
 # permanent writing stand, not a reward. The closed parcel follows the real quote.
 for z:float in [-.22,.22]:
  _box(desk,"Skid",Vector3(0,.039,z),Vector3(.70,.078,.105),"79684e")
 for i in 4:
  _box(desk,"OakSlat",Vector3(0,.093,-.240+.16*i),Vector3(.74,.041,.146),"ad8e67" if i%2==0 else "a38660")
 land.model("farm_crate",Vector3(-.048,.12,-.06),.79,.06,desk)
 var board:=_box(desk,"ManifestBoard",Vector3(.09,.492,-.036),Vector3(.37,.054,.28),"796747");board.rotation_degrees.z=-7.
 note=_box(board,"Paper",Vector3(0,.032,0),Vector3(.253,.008,.202),"dfd4b0")
 _box(note,"BrassClip",Vector3(-.095,.012,0),Vector3(.021,.016,.115),"a88651")
 for i in 3:_box(note,"ReceiptRule",Vector3(.025,.006,-.046+i*.047),Vector3(.12-.014*i,.002,.007),"8a8468")
 packages=Node3D.new();packages.name="ReadyParcel";desk.add_child(packages)
 var parcel:=_box(packages,"Parcel",Vector3(-.17,.226,.184),Vector3(.28,.218,.20),"bda177")
 _box(parcel,"CrossTie",Vector3(0,.112,0),Vector3(.018,.012,.206),"777953")
 _box(parcel,"LongTie",Vector3(0,.118,0),Vector3(.286,.008,.014),"777953")
 var shape:=BoxShape3D.new();shape.size=Vector3(FURNITURE.size.x,.57,FURNITURE.size.y)
 physics_body=StaticBody3D.new();physics_body.name="PalletBody";desk.add_child(physics_body)
 var collider:=CollisionShape3D.new();collider.shape=shape;physics_body.add_child(collider);collider.position.y=.285
func _planter()->void:
 # Existing plant assets, a low hand-built timber trough, no production claim.
 var base:=Node3D.new();garden.add_child(base)
 base.position=land.ground_position(BED.get_center())
 _box(base,"OakPlanter",Vector3(0,.12,0),Vector3(.63,.24,.37),"8d694b")
 _box(base,"DarkSoil",Vector3(0,.245,0),Vector3(.56,.015,.30),"746345")
 for x:float in [-.284,.284]:
  _box(base,"EndStrap",Vector3(x,.13,0),Vector3(.032,.26,.385),"667068")
 for x:float in [-.18,.0,.18]:
  land.model("woodland_flowers",base.global_position+Vector3(x,.245,0),.34,x*2.,garden)
