extends SceneTree
## Production J3 rig geometry: verify the actual blade vertices share the
## geometry plane, clamps move against it, and physical control faces are visible.
const Rig=preload("res://scripts/lapidary_free_saw_rig.gd")
var checks:=0
var fails:=0
var max_plane_error:=0.
var control_blockers:=[]

func _initialize()->void:
 print("J3_RIG_PID ",OS.get_process_id())
 create_timer(45.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label_:String)->void:
 checks+=1
 if not ok:
  fails+=1
  push_error(label_)

func closest(rig:Node3D,start:Vector3,end:Vector3)->Dictionary:
 var min_d:=INF
 var result:={}
 for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  var tr:=m.global_transform
  if not (tr*m.get_aabb()).grow(.0001).intersects_segment(start,end):continue
  var pts:=m.mesh.get_faces()
  for i in range(0,pts.size(),3):
   var hit:Variant=Geometry3D.segment_intersects_triangle(start,end,tr*pts[i],tr*pts[i+1],tr*pts[i+2])
   if not hit is Vector3:continue
   var d:=start.distance_squared_to(hit)
   if d<min_d:
    min_d=d;result={"name":str(m.name),"point":hit}
 return result

func run()->void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 var bench:=Node3D.new()
 root.add_child(bench)
 bench.position=Vector3(-2.,.8525,9.)
 bench.rotation.y=PI*.43
 var rig:=Rig.mount(bench)
 check(rig.find_children("*","CollisionObject3D",true,false).is_empty(),"no physics collisions change the existing bench walk-up")
 var marks:Dictionary=rig.get_meta("controls")
 check(marks.size()==9,"exactly 9 3D controls")
 for key:String in Rig.CONTROL_PLACES:
  var m:=marks.get(key) as Node3D
  check(is_instance_valid(m) and m.get_meta("j3_saw_action")==key and is_instance_valid(m.get_node_or_null("CapLegend")),"physical marker and printed cap "+key)
  var cap:Vector3=Rig.marker(rig,key)
  check(cap.distance_to(rig.to_global(Rig.CONTROL_PLACES[key]))<.00001,"same actual cap coordinates for input "+key)
 var triangles:=0
 var batches:=0
 for m:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
  triangles+=m.mesh.get_faces().size()/3
  batches+=1
 print("J3_RIG_MESHES ",batches," tris=",triangles)
 check(triangles<4200 and batches<=32,"procedural fixture within triangle and instance budget")
 var support:=closest(rig,rig.to_global(Vector3(0,.075,0)),rig.to_global(Vector3(0,.020,0)))
 check(support.get("name","")=="MatteBed" and absf(rig.to_local(support.point).y-Rig.DECK_TOP)<.0002,"sample support points to actual deck mesh")
 var head:=rig.get_node("BladeHead") as Node3D
 var blade:=head.get_node("Blade/BladeSteel") as MeshInstance3D
 var angle_visible:=0
 for step in 12:
  var angle:=deg_to_rad(float(step)*15.)
  var n:=Vector3(cos(angle),0,sin(angle))
  var centre:=Vector3(0,.182,.0)
  var bounds:=AABB(Vector3(-.215,-.127,-.160),Vector3(.430,.254,.320))
  var body:=PackedVector3Array()
  for i in 8:body.append(bounds.get_endpoint(i))
  Rig.set_pose(rig,n,0.,0.,false,centre,bounds,body)
  var clamp_rig:=rig.get_node("ClampFrame") as Node3D
  var jaw1:=clamp_rig.get_node("JawLeft") as Node3D
  var jaw2:=clamp_rig.get_node("JawRight") as Node3D
  var start_gap:=jaw2.position.x-jaw1.position.x
  Rig.set_pose(rig,n,0.,0.,true,centre,bounds,body)
  check(is_equal_approx(start_gap-(jaw2.position.x-jaw1.position.x),.144),"opposing jaw closure is geometry ("+str(step)+")")
  var clear_here:=true
  var eye:=rig.to_global(Vector3(.095,.68,1.27))
  for key:String in Rig.CONTROL_PLACES:
   var at:=Rig.marker(rig,key)
   var hit:=closest(rig,eye,at+(at-eye).normalized()*.016)
   var gap:float=(hit.get("point",Vector3(INF,INF,INF)) as Vector3).distance_to(at)
   if gap>.015:
    clear_here=false;control_blockers.append([step,key,hit.get("name","no hit"),gap])
  angle_visible+=int(clear_here)
  for offset_m:float in [-.073,0.,.061]:
   var a:=Vector3.ZERO
   for t:float in [0.,.25,.5,.75,1.]:
    Rig.set_pose(rig,n,offset_m,t,true,centre,bounds,body)
    check(absf((head.position-centre).dot(n)-offset_m)<.00001,"moving real saw stays on selected true cut plane")
    check(head.basis.z.dot(n)>.99999,"physical blade axis faces plane normal")
    var min_y:=INF
    var e:=0.
    for point:Vector3 in blade.mesh.get_faces():
     var p:=rig.to_local(blade.to_global(point))
     min_y=minf(min_y,p.y)
     e=maxf(e,absf((p-centre).dot(n)-offset_m))
    max_plane_error=maxf(max_plane_error,e)
    check(e<=Rig.KERF_HALF+.00005,"every actual blade triangle stays inside the same 1mm kerf as the real split")
    check(min_y>=Rig.DECK_TOP-.004,"blade does not pass through the cabinet")
    if is_zero_approx(t):a=head.position
   check(a.distance_to(head.position)>.50,"usable carriage travel not just spinning in place")
 print("J3_BLADE_PLANE_MAX_FEED ",max_plane_error," all_controls_angle_count=",angle_visible," blockers=",control_blockers)
 check(angle_visible==12,"all nine caps visible in all 12 parked non-cutting yaw angles")
 check(DirAccess.get_files_at(slot).is_empty(),"no save transaction")
 bench.queue_free();await process_frame
 print("RESULT J3_FREE_SAW_RIG ",checks-fails,"/",checks)
 quit(int(fails>0))
