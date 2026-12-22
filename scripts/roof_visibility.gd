extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
var world: Node3D
var _bounce_energy := -1.0
var groups: Array[Dictionary]=[]
var enabled:=true
var _query_clock:=0.0

func setup(land: Node3D) -> void:
 world=land
 name="ShelterVisibility"
 for zone in world.shelter_nodes:
  _register(world.shelter_nodes[zone],zone)
 for type in world.pet_home_nodes:_register(world.pet_home_nodes[type],"home_"+type)
 for node in world.get_children():
  if node is Node3D and node.get_meta("source_asset","") in ["cottage","windmill","farm_warehouse"]:_register(node,String(node.get_meta("source_asset")))

func _register(building: Node3D,zone: String) -> void:
 if zone=="cottage" or zone.begins_with("home_"):return
 var meshes: Array[MeshInstance3D]=[]
 var boxes: Array[AABB]=[]
 for node in building.find_children("*","MeshInstance3D",true,false):
  var roof:=false
  for i in node.mesh.get_surface_count():
   var material: Material=node.get_active_material(i)
   var label: String=material.resource_name.to_lower() if material else ""
   if "terracotta" in label or "sage_roof" in label or "thatch" in label:roof=true
  if roof:
   node.transparency=0.0
   node.set_instance_shader_parameter("roof_cutaway",0.0)
   meshes.append(node)
   boxes.append(node.global_transform*node.mesh.get_aabb())
 if meshes.is_empty():return
 var bounce:OmniLight3D=null
 if Layout.SHELTERS.has(zone):
  var d: Dictionary=Layout.SHELTERS[zone]
  bounce=OmniLight3D.new();bounce.name="SoftDayBounce_"+zone
  var p: Vector2=d["position"]+Vector2(0,d["depth"]*.72)+world.buildings.horizontal(zone)
  bounce.position=Vector3(p.x,building.position.y+d["clearance"]*.85+.40,p.y)
  bounce.light_color=Color("e1dcc5");bounce.light_energy=0;bounce.light_specular=0
  bounce.omni_range=minf(4.0,d["width"]*.86);bounce.omni_attenuation=1.8;bounce.shadow_enabled=false
  add_child(bounce)
 groups.append({"zone":zone,"meshes":meshes,"boxes":boxes,"bounce":bounce,"occluded":false,"hold":0.0,"coverage":0.0,"fade":0.})

func relocate(id: String,delta: Vector3) -> void:
 for group in groups:
  if group.zone!=id and not (id=="warehouse" and group.zone=="farm_warehouse"):continue
  for i in group.boxes.size():
   var mesh:MeshInstance3D=group.meshes[i]
   group.boxes[i]=mesh.global_transform*mesh.mesh.get_aabb()
  if group.bounce:group.bounce.position+=delta
  group.hold=0.
 _query_clock=0.

func _screen_box(box: AABB,camera: Camera3D) -> Rect2:
 var rectangle:=Rect2();var first:=true
 for corner in 8:
  var point:=camera.unproject_position(box.get_endpoint(corner))
  if first:rectangle=Rect2(point,Vector2.ZERO);first=false
  else:rectangle=rectangle.expand(point)
 return rectangle

# Warehouse upgrade trim is deliberately outside the imported model and its
# walk/pick bounds. Fetch the current active body; tier previews can rebuild it.
func _warehouse_roof() -> MeshInstance3D:
 if not is_instance_valid(world.homestead) or not world.homestead.sites.has("warehouse"):return null
 var variant:Node3D=world.homestead.sites.warehouse.variants
 return variant.get_node_or_null("DispatchBay/ThreeGradeWarehouseRoof") as MeshInstance3D

func _query() -> void:
 var camera:Camera3D=world.camera
 var viewport:=Rect2(Vector2.ZERO,get_viewport().get_visible_rect().size)
 var focus:=Rect2(viewport.size*Vector2(.22,.23),viewport.size*Vector2(.56,.53))
 var controller:Node3D=get_parent()
 var selected:Node3D=controller.get("selected")
 var aim:Vector3=controller.get("_camera_target")+controller.get("_pan")
 var targets:=PackedVector3Array()
 if is_instance_valid(selected):
  targets.append(selected.global_position+Vector3.UP*selected.height*.55)
  targets.append(selected.global_position+Vector3.UP*selected.height*.85)
 var allow_fade:bool=enabled and is_instance_valid(selected)
 for group in groups:
  var occluded:=false;var coverage:=0.0
  if allow_fade:
   var boxes: Array=group["boxes"]
   if group["zone"]=="farm_warehouse":
    var station:=_warehouse_roof()
    if is_instance_valid(station):
     boxes=boxes.duplicate()
     boxes.append(station.global_transform*station.mesh.get_aabb())
   for box in boxes:
    if camera.is_position_behind(box.get_center()):continue
    var screen:Rect2=_screen_box(box,camera).intersection(viewport)
    coverage=maxf(coverage,screen.get_area()/maxf(1.0,viewport.get_area()))
    # A selected target can be beyond the foreground building, in another pen.
    for point in targets:
     if box.grow(-.025).intersects_segment(camera.global_position,point)!=null:occluded=true;break
    if camera.size<19.0 and screen.intersects(focus) and coverage>.105 and camera.global_position.distance_to(box.get_center())<camera.global_position.distance_to(aim)-.30:occluded=true
    if occluded:break
  group["coverage"]=coverage
  if occluded:group["hold"]=.22
  else:group["hold"]=maxf(0.0,float(group["hold"])-.10)
  group["occluded"]=occluded or float(group["hold"])>0.0

func _process(delta: float) -> void:
 if not world:return
 _query_clock-=delta
 if _query_clock<=0.0:_query();_query_clock=.10
 var hour:=Farm.minute/60.0;var daylight:=smoothstep(5.5,8.,hour)*(1.-smoothstep(17.,21.,hour))
 var energy := .065*daylight*(.7 if Farm.weather=="rain" else 1.)
 for group in groups:
  var fade := 1.0 if group["occluded"] else 0.0
  if group["zone"]=="farm_warehouse":
   var station:=_warehouse_roof()
   if is_instance_valid(station) and station.get_instance_shader_parameter("roof_cutaway")!=fade:
    station.set_instance_shader_parameter("roof_cutaway",fade)
  if fade != group["fade"]:
   group["fade"]=fade
   if world.homestead:world.homestead.trades.set_cutaway(group["zone"],fade>0.)
   for mesh in group["meshes"]:mesh.set_instance_shader_parameter("roof_cutaway",fade)
  if group["bounce"] and energy != _bounce_energy:group["bounce"].light_energy=energy
 _bounce_energy=energy
