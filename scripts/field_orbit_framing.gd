extends RefCounted

## Free outdoor third-person orbit only. These buildings intentionally do not have
## physics bodies for every visible board/tile. Test their rendered triangles,
## not rectangular construction reservations or a collision plane across a doorway.
const Layout=preload("res://scripts/ranch_layout.gd")
const CLEARANCE:=.16
const FIELD_PITCH:=51.
const FIELD_MAX_EXTENT:=125.

class OrbitSurface:
 var node:MeshInstance3D
 var bounds:AABB
 var inverse:Transform3D
 var bvh:TriangleMesh
 var cutaway:bool

class OrbitBuilding:
 var root:Node3D
 var panels:Array[OrbitSurface]=[]
 var local_bounds:AABB
 var frame:=Transform3D.IDENTITY
 var inverse:=Transform3D.IDENTITY
 var world_bounds:AABB

var _shells:Array[OrbitBuilding]=[]
var _world_id:=0
var _revision:=-1

func _add(root:Node3D,nodes:Array)->void:
 if root==null:return
 var shell:=OrbitBuilding.new()
 shell.root=root
 var local:=root.global_transform.affine_inverse()
 for item in nodes:
  var node:=item as MeshInstance3D
  if not node or not node.mesh:continue
  var mesh_box:=node.mesh.get_aabb()
  var frame:=local*node.global_transform
  var bounds:AABB=frame*mesh_box
  # Ignore tiny dressing, glazing, and floor-only meshes. Keep tall walls,
  # posts and low-profile eaves. Geometry inside an open bay stays traversable.
  if bounds.size.length_squared()<.55 or bounds.end.y<.60:continue
  var label:=String(node.name).to_lower()
  if "glass" in label or "glazing" in label:continue
  var panel:=OrbitSurface.new()
  panel.node=node;panel.bounds=mesh_box;panel.inverse=frame.affine_inverse()
  panel.cutaway="roof" in label or "terracotta" in label
  shell.local_bounds=bounds if shell.panels.is_empty() else shell.local_bounds.merge(bounds)
  shell.panels.append(panel)
 if shell.panels.is_empty():return
 shell.frame=root.global_transform
 shell.inverse=shell.frame.affine_inverse()
 shell.world_bounds=shell.frame*shell.local_bounds
 _shells.append(shell)

func _refresh(world:Node3D)->void:
 if _world_id==world.get_instance_id() and _revision==world.homestead.revision:return
 _world_id=world.get_instance_id();_revision=world.homestead.revision
 _shells.clear()
 for path in ["Farmhouse","FarmWarehouse"]:
  var house:=world.get_node_or_null(path) as Node3D
  if house:_add(house,house.find_children("*","MeshInstance3D",true,false))
 if is_instance_valid(world.kitchen):
  var kitchen:Node3D=world.kitchen._shell
  if is_instance_valid(kitchen):
   _add(kitchen,[kitchen.get_node_or_null("ShellWoodBrickAndRoof")])
 var forge:Node3D=world.forge_workshop
 if is_instance_valid(forge):
  var panels:Array=[]
  for child in forge.get_children():
   var label:=String(child.name)
   if child is MeshInstance3D and (label in ["Mortar","WallCap","Oak","Sill","Rail"] or label.begins_with("Cedar")):
    panels.append(child)
   elif label=="WorkshopRoof" or label.begins_with("ForgeTimber"):
    panels.append_array(child.find_children("*","MeshInstance3D",true,false))
  _add(forge,panels)

## Cast through the centre and four *real near-plane* corners. First broad-reject
## each building in world space, then query the mesh's cached BVH in local space.
## No per-frame scene traversal, physics state, visual hiding, or save data.
func guard(world:Node3D,pivot:Vector3,goal:Vector3,near_plane:float,aspect:float)->Vector3:
 var travel:=goal-pivot
 var total:=travel.length()
 if total<.04:return goal
 _refresh(world)
 var back:=travel/total
 var right:=Vector3.UP.cross(back).normalized()
 if right.is_zero_approx():right=Vector3.RIGHT
 var rise:=back.cross(right)
 var half_h:=near_plane*tan(deg_to_rad(float(Layout.VIEW_FOV)*.5))
 var half_w:=half_h*aspect
 var margin:=Vector2(half_w,half_h).length()+.005
 var distance:=total
 for shell:OrbitBuilding in _shells:
  if not is_instance_valid(shell.root) or not shell.root.is_visible_in_tree():continue
  var frame:=shell.root.global_transform
  if frame!=shell.frame:
   shell.frame=frame;shell.inverse=frame.affine_inverse();shell.world_bounds=frame*shell.local_bounds
  if shell.world_bounds.grow(margin).intersects_segment(pivot,pivot+back*distance)==null:continue
  var local_from:=shell.inverse*pivot
  var path_length:=distance
  var local_to:=shell.inverse*(pivot+back*path_length)
  var local_h:=shell.inverse.basis*(right*half_w)
  var local_v:=shell.inverse.basis*(rise*half_h)
  for panel:OrbitSurface in shell.panels:
   if not is_instance_valid(panel.node) or not panel.node.is_visible_in_tree():continue
   var start:Vector3=panel.inverse*local_from
   var end:Vector3=panel.inverse*local_to
   var side:Vector3=panel.inverse.basis*local_h
   var up:Vector3=panel.inverse.basis*local_v
   if panel.bounds.grow((side.abs()+up.abs()).length()+.001).intersects_segment(start,end)==null:continue
   if panel.cutaway:
    var fade:Variant=panel.node.get_instance_shader_parameter("roof_cutaway")
    if fade!=null and float(fade)>.5:continue
   if not panel.bvh:panel.bvh=panel.node.mesh.generate_triangle_mesh()
   if not panel.bvh:continue
   var along:Vector3=end-start
   var length_sq:float=along.length_squared()
   if length_sq<.0000001:continue
   for i in 5:
    var offset:=Vector3.ZERO
    if i>0:offset=side*(1. if i<3 else -1.)+up*(1. if i%2 else -1.)
    var from:Vector3=start+offset
    var hit:Dictionary=panel.bvh.intersect_segment(from,end+offset)
    if hit.is_empty():continue
    var fraction:=clampf((Vector3(hit.position)-from).dot(along)/length_sq,0.,1.)
    distance=minf(distance,maxf(.035,fraction*path_length-CLEARANCE))
 return pivot+back*distance if distance<total else goal

## Fit actual, possibly F9-translated, unlocked field envelopes into the central
## 82% width / 72% height. Perspective-near corners require more room than far
## corners: include their depth, not just a top-down width/height estimate.
static func fields_frame(world:Node3D,aspect:float,orthogonal:bool=false)->Dictionary:
 var points:=PackedVector3Array()
 for section in Layout.FIELD_SECTIONS.size():
  if section>0 and not Farm.construction.plot_open(section*Layout.PLOTS_PER_FIELD):continue
  var area:Rect2=world.buildings.translated_rect(Layout.field_building(section),Layout.field_rect(section)).grow(.18)
  for x:float in [area.position.x,area.end.x]:
   for z:float in [area.position.y,area.end.y]:
    var floor_y:float=world.walk_height_at(x,z)
    points.append(Vector3(x,floor_y,z))
    points.append(Vector3(x,floor_y+1.20,z))
 var bounds:=AABB(points[0],Vector3.ZERO)
 for p in points:bounds=bounds.expand(p)
 var centre:=bounds.get_center()
 var pitch:=deg_to_rad(FIELD_PITCH)
 var back:=Vector3(0.,sin(pitch),cos(pitch))
 var up:=Vector3(0.,cos(pitch),-sin(pitch))
 var half_tan:=tan(deg_to_rad(float(Layout.VIEW_FOV)*.5))
 var distance:=0.
 for p in points:
  var r:=p-centre
  var extent:=maxf(absf(r.x)/(.82*maxf(.1,aspect)),absf(r.dot(up))/.72)
  distance=maxf(distance,(0. if orthogonal else r.dot(back))+extent/half_tan)
 return {"target":centre,"size":clampf(2.*distance*half_tan,4.2,FIELD_MAX_EXTENT)}
