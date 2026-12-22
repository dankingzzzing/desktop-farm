extends SceneTree
## No main-scene and no personal save; check actual meshes of the J4 finishing rig.
const Rig=preload("res://scripts/lapidary_finish_rig.gd")
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Finish=preload("res://scripts/lapidary_finish_geometry.gd")
var checks:=0
var failures:=0

func _initialize()->void:
 print("J4_RIG_PID ",OS.get_process_id())
 create_timer(35.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label_:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label_)

func closest(rig:Node3D,from:Vector3,to:Vector3)->Dictionary:
 var min_d:=INF
 var result:={}
 for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
  if not m.is_visible_in_tree() or m.mesh==null:continue
  var tr:=m.global_transform
  if not (tr*m.get_aabb()).grow(.0001).intersects_segment(from,to):continue
  var points:=m.mesh.get_faces()
  for i in range(0,points.size(),3):
   var hit:Variant=Geometry3D.segment_intersects_triangle(from,to,tr*points[i],tr*points[i+1],tr*points[i+2])
   if not hit is Vector3:continue
   var d:=from.distance_squared_to(hit)
   if d<min_d:
    min_d=d;result={"mesh":str(m.name),"point":rig.to_local(hit)}
 return result

func hit_local(rig:Node3D,from:Vector3,to:Vector3)->Dictionary:
 return closest(rig,rig.to_global(from),rig.to_global(to))

func align_piece(rig:Node3D,lot:String,seed:int,n:Vector3)->void:
 var rough:=Cut.root(seed,lot)
 var split:=Cut.split(rough,n,0.)
 if split.is_empty():
  check(false,"piece split");return
 var section:Dictionary=split.negative
 var facets:=Finish.faces(section)
 if facets.is_empty():
  check(false,"piece contains a verified sawn face");return
 var face:Dictionary=facets[0]
 var centre:Vector3=face.centroid
 var outward:Vector3=face.normal
 var physical_basis:=Basis(Quaternion(outward,Vector3.DOWN))
 var top:=Rig.PROCESS_POINT
 var lo:=INF
 var contact:=0
 for p:Vector3 in section.vertices:
  var v:=physical_basis*(p-centre)
  lo=minf(lo,v.y)
  if absf(v.y)<.00004 and Vector2(v.x,v.z).length()<Rig.LAP_RADIUS-.005:contact+=1
 var hit:=hit_local(rig,top+Vector3.UP*.021,top-Vector3.UP*.012)
 check(absf(lo)<.00004 and contact>0 and (hit.point as Vector3).distance_to(top)<.00006,
   "actual sawn face lies flat/down on working surface, not rind: "+lot+"/"+str(seed))

func run()->void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 var station:=Node3D.new()
 root.add_child(station)
 station.position=Vector3(-2,.8525,9)
 station.rotation.y=PI*.43
 var rig:=Rig.mount(station)
 var controls:Dictionary=rig.get_meta("controls")
 check(controls.size()==9,"all nine physical buttons mounted")
 check(rig.find_children("*","CollisionObject3D",true,false).is_empty(),"no route collider changes")
 var triangle_all:=0
 var mesh_all:=0
 for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
  mesh_all+=1;triangle_all+=m.mesh.get_faces().size()/3
 for key:String in Rig.PLACES:
  var at:Vector3=Rig.PLACES[key]
  var cap:=controls.get(key) as Node3D
  check(is_instance_valid(cap) and cap.get_meta("j4_finish_action")==key and is_instance_valid(cap.get_node_or_null("CapLegend")),"exact physical cap, input and engraving for "+key)
  check(Rig.marker(rig,key).distance_squared_to(rig.to_global(at))<.00000001,"physical aim anchor on actual cap "+key)
  var eye:=Vector3(.09,.67,1.23)
  var hit:=hit_local(rig,eye,at+(at-eye).normalized()*.020)
  check((hit.get("point",Vector3.INF) as Vector3).distance_to(at)<.020,"cap is unobstructed by visible tools "+key)
 check(Rig.mount_point(rig).distance_to(rig.to_global(Rig.PROCESS_POINT))<.00001,"production mount point uses physical wheel platen")
 var hub:=rig.get_node("LapRotor") as Node3D
 var signature:Dictionary={}
 for key in ["coarse","fine","polish"]:
  Rig.set_stage(rig,key)
  var active:=0
  var visible_tri:=0
  var visible_batches:=0
  for body:Node3D in hub.get_children():active+=int(body.is_visible_in_tree())
  check(active==1 and hub.get_node(key).is_visible_in_tree(),"only chosen real disc visible")
  for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
   if m.is_visible_in_tree():
    visible_tri+=m.mesh.get_faces().size()/3
    visible_batches+=1
  print("J4_RIG_STAGE ",key," visible tris=",visible_tri)
  check(visible_tri<4100 and visible_batches<=26,"active station budget "+key)
  var steel:=hub.get_node(key).get_node("WorkingFace") as MeshInstance3D
  signature[key]=[hub.get_node(key).get_child_count(),steel.material_override.albedo_color,steel.material_override.roughness]
  for x in [-.058,0.,.058]:
   var base:Vector3=Rig.PROCESS_POINT+Vector3.RIGHT*float(x)
   var hit:=hit_local(rig,base+Vector3.UP*.025,base-Vector3.UP*.025)
   check(hit.get("mesh","") in ["WorkingFace","Aggregate","CoarseFlutes","FineGrooves","Fibre"] and absf((hit.point as Vector3).y-base.y)<.0013,"actual "+key+" face seat remains flat")
  for lot in ["dew","apricot","violet"]:
   align_piece(rig,lot,981044+int(lot.length()),Vector3(.44,.093,.893).normalized())
 check(signature.coarse!=signature.fine and signature.fine!=signature.polish and signature.coarse!=signature.polish,"three distinct physical top/carrier/abrasive layouts")
 print("J4_RIG_MESHES ",mesh_all," all tris=",triangle_all)
 check(mesh_all<=32 and triangle_all<6800,"packed whole station reference budget")
 Rig.set_progress(rig,.33,true,rig.to_global(Rig.PROCESS_POINT+Vector3.RIGHT*.045))
 var carriage:=rig.get_node("FeedRail/FeedCarriage") as Node3D
 check(absf(carriage.position.x-.045)<.00003 and rig.get_meta("finish_contact_active"),"feed carriage follows actual user contact point")
 var angle:=hub.rotation.y
 Rig.set_progress(rig,.33,false,rig.to_global(Rig.PROCESS_POINT+Vector3.RIGHT*.045))
 check(is_equal_approx(angle,hub.rotation.y) and not rig.get_meta("finish_contact_active"),"releasing feed does not fake advance")
 var lamp:=rig.get_node("RakingFixture/ShadePivot/RakingLamp") as SpotLight3D
 check(not lamp.visible and lamp.light_cull_mask==Rig.LAMP_LAYER and (lamp.light_cull_mask&1)==0 and not lamp.shadow_enabled and lamp.light_indirect_energy==0. and lamp.light_volumetric_fog_energy==0.,"scoped raking lamp off by default and no scene spill")
 var face_pos:=Rig.INSPECT_POINT+Vector3.UP*.032
 Rig.set_sample_rest(rig,.122,face_pos,.53)
 var rest:=rig.get_node("InspectionTurntable") as Node3D
 var level:=Vector3(rest.position.x,.122,rest.position.z)
 var seat:=hit_local(rig,level+Vector3.UP*.01,level-Vector3.UP*.008)
 check(seat.get("mesh","")=="Pad" and (seat.get("point",Vector3.INF) as Vector3).distance_to(level)<.00006,"raised physical pad supports actual specimen bottom")
 check(is_equal_approx(rest.rotation.y,.53),"physical turntable follows original-face selection")
 var source:Vector3=(rig.to_local(lamp.global_position)-face_pos).normalized()
 var view_from:Vector3=(Vector3(.09,.67,1.23)-face_pos).normalized()
 var normal:=Rig.INSPECT_NORMAL.normalized()
 var ideal:Vector3=2.*view_from.dot(normal)*normal-view_from
 check(source.dot(normal)>.2 and source.dot(ideal)>.92,"lamp strikes the correct side and enters test-camera reflection lobe")
 check((-lamp.global_basis.z).dot((rig.to_global(face_pos)-lamp.global_position).normalized())>.999,"raking light aims actual selected face centre")
 Rig.set_inspect(rig,true)
 check(lamp.visible,"real local lamp turns on")
 Rig.set_inspect(rig,false)
 check(not lamp.visible,"real local lamp turns off")
 check(DirAccess.get_files_at(slot).is_empty(),"no save transaction")
 station.queue_free();await process_frame
 print("RESULT J4_FINISH_RIG ",checks-failures,"/",checks)
 quit(int(failures>0))
