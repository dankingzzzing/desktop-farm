extends SceneTree
## Independent archive/tray fit, exact geometry and native viewport cap sight rays.
## No main scene, no purchase or sale, no writes to player saves.
const Stand=preload("res://scripts/lapidary_collection_stand.gd")
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Finish=preload("res://scripts/lapidary_finish_geometry.gd")
const PieceArt=preload("res://scripts/lapidary_free_piece_art.gd")
const Fitout=preload("res://scripts/lapidary_workshop_fitout.gd")
var checks:=0
var fails:=0
var max_overrun:=0.

func _initialize()->void:
 print("J6_STAND_PID ",OS.get_process_id())
 create_timer(55.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label_:String)->void:
 checks+=1
 if not ok:
  fails+=1
  push_error(label_)

func hit_in(rig:Node3D,from_local:Vector3,to_local:Vector3)->Dictionary:
 var from:=rig.to_global(from_local)
 var to:=rig.to_global(to_local)
 var min_d:=INF
 var result:={}
 for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
  if not m.is_visible_in_tree() or m.mesh==null:continue
  var tr:=m.global_transform
  if not (tr*m.get_aabb()).grow(.0001).intersects_segment(from,to):continue
  var p:=m.mesh.get_faces()
  for i in range(0,p.size(),3):
   var q:Variant=Geometry3D.segment_intersects_triangle(from,to,tr*p[i],tr*p[i+1],tr*p[i+2])
   if not q is Vector3:continue
   var d:=from.distance_squared_to(q)
   if d<min_d:
    min_d=d;result={"name":str(m.name),"p":rig.to_local(q)}
 return result

func test_pose(holder:Node3D,mesh:Mesh,normal:Vector3,extent:Vector3,label_:String)->void:
 var stone:=MeshInstance3D.new()
 holder.add_child(stone)
 var ok:=Stand.seat(stone,mesh,normal,extent)
 check(ok,label_+" exact mesh physically fits")
 if ok:
  var lo:=Vector3.INF
  var hi:=-Vector3.INF
  for p:Vector3 in mesh.get_faces():
   var v:=stone.transform*p
   lo=lo.min(v);hi=hi.max(v)
  check(stone.mesh==mesh and absf(stone.basis.determinant()-1.)<.00005,label_+" identity/no resize")
  check(absf(lo.y)<.00004 and hi.y<extent.y+.00004 and hi.x<extent.x*.5+.00004 and hi.z<extent.z*.5+.00004,label_+" lowest exact vertex touches authored pad")
 holder.remove_child(stone);stone.queue_free()

func run()->void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 var loaded:=load("res://scripts/lapidary_exchange_session.gd") as GDScript
 check(is_instance_valid(loaded) and loaded.can_instantiate(),"production input/session script compiles after Farm")
 var world:=Node3D.new()
 root.add_child(world)
 world.position=Vector3(-4,.23,18.)
 world.rotation.y=PI
 var rig:=Stand.mount(world)
 var eye:=Camera3D.new()
 rig.add_child(eye)
 eye.make_current()
 var controls:Dictionary=rig.get_meta("controls")
 check(controls.size()==9,"nine tactile controls with individual caps")
 var from:=Vector3(.101,.742,1.20)
 eye.look_at_from_position(rig.to_global(from),rig.to_global(Vector3(.012,.128,.035)))
 for size_:Vector2i in [Vector2i(1280,800),Vector2i(900,600)]:
  root.size=size_
  await process_frame;await process_frame
  var v:=root.get_visible_rect().size
  eye.fov=55. if v.y>0. and v.x/v.y<1.56 else 49.
  for key:String in Stand.PLACES:
   var marker:=controls.get(key) as Node3D
   var at:Vector3=Stand.PLACES[key]
   var p:=eye.unproject_position(marker.global_position)
   check(is_instance_valid(marker.get_node_or_null("CapMotion/CapLegend")) and marker.get_meta("j6_exchange_action")==key,"physical cap and target "+key)
   check(p.x>=8. and p.x<v.x-8. and p.y>8. and p.y<v.y-138.,"control clears quote card at "+str(v)+" "+key+" p="+str(p))
   var first:=hit_in(rig,from,at+(at-from).normalized()*.011)
   check(first.get("name","")=="Cap" and (first.get("p",Vector3.INF) as Vector3).distance_to(at)<.012,"camera ray actually hits "+key)
 var cap:=controls["Confirm"].get_node("CapMotion") as Node3D
 Stand.hold(rig,true);check(absf(cap.position.y+.004)<.00001,"confirmation key physically depresses")
 Stand.hold(rig,false);check(absf(cap.position.y)<.00001,"released confirmation key returns")
 var tray:=rig.get_node("TradeTray") as Node3D
 var top:=Stand.TRAY_POINT
 var hit:=hit_in(rig,top+Vector3.UP*.070,top-Vector3.UP*.024)
 check(hit.get("name","")=="FeltBed" and absf(float(hit.p.y)-top.y)<.00004,"candidate actual tray top")
 var showcase:=Fitout.build(world,5)
 var shelf:=Fitout.display_shelf(showcase)
 var lower:=Stand.mount_lower(world)
 check(is_instance_valid(shelf),"stage V display shelf exists")
 var lower_hit:=hit_in(lower,Vector3.UP*.041,Vector3.DOWN*.02)
 check(lower_hit.get("name","")=="FeltBed" and absf(float(lower_hit.p.y))<.00004,"lower display seat uses actual felt top")
 for lot:String in ["dew","apricot","violet"]:
  for index in 12:
   var seed:=832841+index*937
   var source:=Cut.root(seed,lot)
   var split:=Cut.split(source,Vector3(.598,0,.801).normalized(),.010)
   if split.is_empty():
    check(false,"source signed stone has valid cut");continue
   var leaf:Dictionary=split.negative
   var faces:=Finish.faces(leaf)
   if faces.is_empty():
    check(false,"sawn face available starting from exact vertices");continue
   var face:Dictionary=faces[0]
   var trimmed:=Finish.trim(leaf,face.normal,face.offset_m,.00055)
   if not trimmed.is_empty() and trimmed.has("piece"):
    leaf=trimmed.piece;face=trimmed.get("face",face)
   face["stage"]=3
   var model:=PieceArt.mesh(leaf,seed,lot,face)
   test_pose(tray,model,face.normal,Stand.BENCH_LIMIT,"bench/"+lot+"/"+str(seed))
   test_pose(shelf,model,face.normal,Stand.ARCHIVE_LIMIT,"V shelf/"+lot+"/"+str(seed))
   test_pose(lower,model,face.normal,Stand.LOWER_LIMIT,"lower shelf/"+lot+"/"+str(seed))
 var count:=0
 var tris:=0
 for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
  count+=1;tris+=m.mesh.get_faces().size()/3
 print("J6_STAND_MESHES ",count," tris=",tris)
 check(count<=23 and tris<1900,"low cost settlement stand")
 check(DirAccess.get_files_at(slot).is_empty(),"fixture never wrote to either save")
 world.queue_free();await process_frame
 print("RESULT J6_COLLECTION_STAND ",checks-fails,"/",checks)
 quit(int(fails>0))
