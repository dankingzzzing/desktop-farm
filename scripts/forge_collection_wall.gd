extends Node3D
## Physical wall mounts for finished, owned weapons. No forge inventory is created here.
const Gallery := preload("res://scripts/forge_collection.gd")
const Blade := preload("res://scripts/forge_blade.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
const CENTERS := [Vector3(7.775,1.27,-.56),Vector3(7.775,1.27,1.84),
 Vector3(4.46,1.27,-2.225),Vector3(6.25,1.27,-2.225),
 Vector3(4.46,1.27,3.505),Vector3(6.25,1.27,3.505)]
const NORMALS := [Vector3.LEFT,Vector3.LEFT,Vector3.BACK,Vector3.BACK,Vector3.FORWARD,Vector3.FORWARD]
const REACH := 1.82
# The actual leather grip axis of the previously approved +30 chilli exhibit,
# measured from PepperLeather's mesh at its existing gallery scale. Exclude
# ornaments, guards and pommels: these differ intentionally between families.
const DISPLAY_GRIP_LENGTH := .189921352348323
const GRIP_CORES := ["PepperLeather","PumpkinChestnutGrip","TeaChestnut","EggLeather",
 "BurnishedLeather","LeatherCore","LeatherWoodCore","StreamOakCore","Wood"]
var mounts: Array[Node3D] = []
var shown: Array[String]=[]

func build(roof:Node3D) -> void:
 name="SwordCollectionRoom"
 var hall:=preload("res://assets/environment/forge_collection/CollectionHall.glb").instantiate() as Node3D
 hall.transform=Layout.GALLERY_FRAME*hall.transform;add_child(hall)
 var cap:=preload("res://assets/environment/forge_collection/CollectionRoof.glb").instantiate() as Node3D
 cap.transform=Layout.GALLERY_FRAME*cap.transform;roof.add_child(cap)
 for i in CENTERS.size():
  var holder:=Node3D.new()
  holder.name="SwordMount%d"%(i+1)
  holder.position=Layout.GALLERY_FRAME*Vector3(CENTERS[i])
  holder.basis=Basis.looking_at(_inward(i),Vector3.UP,true)
  add_child(holder)
  mounts.append(holder)
  shown.append("")
 for z:float in [-2.06,3.34]:
  var lamp:=OmniLight3D.new()
  lamp.name="GalleryLantern"
  lamp.position=Layout.GALLERY_FRAME*Vector3(5.355,1.99,z)
  lamp.light_color=Color("ffdba2")
  lamp.light_energy=.71
  lamp.omni_range=2.85
  lamp.light_specular=.11
  add_child(lamp,true)
 
func activate() -> void:
 if Farm.changed.is_connected(refresh):return
 Farm.changed.connect(refresh)
 refresh()

func refresh() -> void:
 var ids:Array[String]=Gallery.slots(Farm)
 if ids==shown:return
 for i in mini(ids.size(),mounts.size()):
  if ids[i]==shown[i]:continue
  var holder:Node3D=mounts[i]
  for old in holder.get_children():
   holder.remove_child(old)
   old.queue_free()
  if not ids[i].is_empty():
   var piece:=Gallery.item_at(Farm,i)
   if not piece.is_empty():_show_piece(holder,piece)
  shown[i]=ids[i]

func _show_piece(holder:Node3D,piece:Dictionary) -> void:
 var item:=Blade.new()
 item.name="OwnedWeapon"
 item.set_meta("owned_uid",piece.uid)
 holder.add_child(item)
 item.display_record(piece)
 _size_final_exhibit_body(item,piece)
 # Same official front as the encyclopedia. The WHOLE exhibit is uniformly
 # scaled using only grip length; silhouette bounds merely center it and clear
 # the wall, never shrink larger blades, wings, rings or decorative pommels.
 var grip_length:=_grip_axis_length(item)
 item.basis=(Basis(Vector3.RIGHT,-.82)*Basis(Vector3.FORWARD,PI*.5)).inverse()
 var inv:=holder.global_transform.affine_inverse()
 var bounds:=AABB()
 var found:=false
 for mesh:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
  if not mesh.mesh or not mesh.is_visible_in_tree() or mesh.has_meta("forge_fit_ignore"):continue
  var box:AABB=(inv*mesh.global_transform)*mesh.mesh.get_aabb()
  bounds=bounds.merge(box) if found else box
  found=true
 if not found:return
 var size_factor:=DISPLAY_GRIP_LENGTH/grip_length if grip_length>.001 else 1.
 item.scale=Vector3.ONE*size_factor
 item.position=Vector3(-bounds.get_center().x,-bounds.get_center().y,-bounds.position.z)*size_factor+Vector3.BACK*.025

# Gallery art-direction applies only to these two finished forms. Keep the
# wrapped grip, guard and pommel in WeaponGrip at their canonical dimensions.
func _size_final_exhibit_body(item:Node3D,piece:Dictionary) -> void:
 if int(piece.get("hits",0))!=30:return
 var body:Node3D
 var joint:Vector3
 var factor:float
 match String(piece.get("id","")):
  "world_tree_blade":
   body=item.find_child("WorldTreeBody",true,false) as Node3D
   joint=Vector3(0.,-.015,0.) # first heartwood section inside the brass rim
   factor=1.32
  "pumpkin_blade":
   body=item.find_child("PumpkinCastle",true,false) as Node3D
   joint=Vector3(-.481,0.,0.) # stem collar base, overlapping the hilt socket
   factor=1.40
  _:return
 if body==null:return
 # Uniform local scale about the authored joint, not the item/AABB center.
 # Animators below this node keep their original local transforms and timing.
 var t:=body.transform
 body.transform=Transform3D(t.basis.scaled(Vector3.ONE*factor),t.origin+t.basis*(joint*(1.-factor)))

func _grip_axis_length(item:Node3D) -> float:
 # Models share the longitudinal local X axis before the upright turn.
 # Mesh-local AABBs must include any parent transform (e.g. shortened iron grips).
 var grip:=item.find_child("WeaponGrip",true,false) as Node3D
 if grip==null:return 0.
 for core_name:String in GRIP_CORES:
  var core:=grip.find_child(core_name,true,false) as MeshInstance3D
  if core==null or core.mesh==null:continue
  var local:Transform3D=item.global_transform.affine_inverse()*core.global_transform
  return (local*core.mesh.get_aabb()).size.x
 return 0.

func _inward(slot:int)->Vector3:
 return (Layout.GALLERY_FRAME.basis*Vector3(NORMALS[slot])).normalized()

func reaches(feet:Vector3,slot:int) -> bool:
 if slot<0 or slot>=mounts.size():return false
 var p:=to_local(feet)
 if not Layout.FORGE_GALLERY_DECK.grow(-.07).has_point(Vector2(p.x,p.z)) or absf(p.y-.09)>.28:return false
 var d:Vector3=p-mounts[slot].position
 return d.dot(_inward(slot))>.03 and Vector2(d.x,d.z).length()<=REACH

func aim_targets(feet:Vector3) -> Array[Dictionary]:
 var result:Array[Dictionary]=[]
 for i in mounts.size():
  if not reaches(feet,i):continue
  # _hit uses a world-axis-aligned box; the workshop faces west.
  var normal:Vector3=(global_basis*_inward(i)).normalized().abs()
  var half:=Vector3(lerpf(.52,.095,normal.x),.67,lerpf(.52,.095,normal.z))
  var item:={"kind":"collection","id":i,"point":mounts[i].global_position,"half":half,"reach":REACH,
   "label":"布置藏剑位 %d"%(i+1) if shown[i].is_empty() else "查看藏剑位 %d"%(i+1)}
  result.append(item)
 return result

func nearest_target(feet:Vector3) -> Dictionary:
 var best:Dictionary={}
 var nearest:=INF
 for option in aim_targets(feet):
  var distance:=feet.distance_squared_to(option.point)
  if distance<nearest:best=option;nearest=distance
 return best