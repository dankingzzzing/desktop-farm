extends SceneTree
var checked:=0
var failed:=0

func _initialize() -> void:
 print("FARM_COURTYARD_PID ",OS.get_process_id())
 create_timer(130.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,subject:String)->void:
 checked+=1
 if not ok:
  failed+=1
  push_error(subject)

func run() -> void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.dir_exists_absolute(slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  push_error("Use --test and a fresh empty --save-dir")
  quit(2)
  return
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var world:Node3D=game.world
 var court:=world.find_children("CourtyardPaver_*","MeshInstance3D",false,false)
 var batched: Array[Dictionary]=[]
 var headless:=DisplayServer.get_name()=="headless"
 var expect:RefCounted=load("res://scripts/ranch_courtyard_pavers.gd").new()
 var geom:={}
 for y in 3:
  for x in 8:
   var model:ArrayMesh=expect.mesh_for(y,x)
   geom[hash(model.get_faces())]=model.resource_name
 for node:Node in world.find_children("*","MultiMeshInstance3D",false,false):
  var multi:MultiMesh=node.multimesh
  if not multi or not multi.mesh or not geom.has(hash(multi.mesh.get_faces())):continue
  for i in multi.instance_count:
   var position:Vector3=world.to_local(node.to_global(multi.get_instance_transform(i).origin))
   batched.append({"position":position,"mesh":multi.mesh,"node":node,"shape":geom[hash(multi.mesh.get_faces())],"claimed":false})
 var placements:Array=world.placements.filter(func(r):return r.asset=="courtyard_paver" and Rect2(1.24,-7.12,3.35,1.02).has_point(r.point))
 check(court.size()+batched.size()==24 and not batched.is_empty() and placements.size()==24 and world.details.polish.counts.get("courtyard_paver")==24,"original 3x8 stone placements stay present in production (%d originals, %d combined, %d placements, %d recorded)"%[court.size(),batched.size(),placements.size(),int(world.details.polish.counts.get("courtyard_paver",0))])
 check(Rect2(1.24,-7.12,3.35,1.02) in world.dressing_clearance,"same garden dressing and the same west passage")
 var meshes:={}
 for row in 3:
  for col in 8:
   var node:=world.get_node_or_null("CourtyardPaver_%02d"%(1+row*8+col)) as MeshInstance3D
   var p:=Vector2(1.49+col*.372+(.10 if row%2 else 0.),-6.98+row*.343)
   var authored:String=world.buildings.authored_site_at(p)
   var actual:=Vector3.ZERO
   var collider_root:Node
   var mesh:ArrayMesh
   if node:
    actual=node.position;collider_root=node;mesh=node.mesh as ArrayMesh
   else:
    var shape_name:String=expect.mesh_for(row,col).resource_name
    for entry in batched:
     # The dummy renderer keeps the instance count and mesh but returns
     # identity transforms; validate exact GPU transforms during RTX proof.
     if entry.claimed or entry.shape!=shape_name:continue
     if not headless and not Vector2(entry.position.x,entry.position.z).is_equal_approx(p):continue
     actual=entry.position if not headless else world.ground_position(p)-Vector3.UP*.008
     collider_root=entry.node;mesh=entry.mesh as ArrayMesh
     entry.claimed=true
     break
   if mesh==null or collider_root==null:
    check(false,"missing real world stone %s"%p)
    continue
   check(placements.any(func(r):return r.point.is_equal_approx(p)) and Vector2(actual.x,actual.z).is_equal_approx(p) and is_equal_approx(actual.y,world.ground_position(p).y-.008),"in-place existing authored cell %s"%p)
   check(collider_root.get_meta("ranch_building","")==authored and collider_root.find_children("*","CollisionObject3D",true,false).is_empty(),"F9 ownership and no collider change at %s"%p)
   meshes[mesh.get_instance_id()]=mesh
   var shape:=mesh.get_aabb()
   check(shape.size.x<=.341 and shape.size.z<=.301 and shape.end.y<=.052 and shape.position.y<-.020 and mesh.get_surface_count()==1,"ground seated, original envelope and a single material")
   # The upward tread must be genuinely mesh geometry. Without clockwise
   # winding the actual rendered surface could disappear even with these bounds.
   var arrays:=mesh.surface_get_arrays(0)
   var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
   var upward:=normals.size()-Array(normals).filter(func(n:Vector3):return n.y<=.65).size()
   check(upward>=48 and normals.size()<=270,"readable crown geometry within ~90 triangles and normals present")
 check(batched.all(func(entry):return entry.claimed),"every combined renderer instance belongs to a specific original stone")
 check(meshes.size()<=10,"at most five source meshes plus their merged rendering copies")
 var signatures:={}
 for mesh: ArrayMesh in meshes.values():
  signatures[hash(mesh.get_faces())]=true
 check(signatures.size()==5,"five nonidentical surface configurations")
 print("FARM_COURTYARD_RESULT ",checked-failed,"/",checked)
 game.queue_free();await process_frame;await process_frame
 quit(int(failed>0))
