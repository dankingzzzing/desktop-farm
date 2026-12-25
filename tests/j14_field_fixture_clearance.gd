extends SceneTree
const Layout:=preload("res://scripts/ranch_layout.gd")
const Art:=preload("res://scripts/crop_meshes.gd")
const Catalog:=preload("res://scripts/crop_catalog.gd")
var checks:=0
var failures:=0
var tray:=PackedVector3Array()
var tri_bounds:Array[AABB]=[]
var rack_bounds:=AABB()
var mesh_faces:Dictionary={}

func _initialize()->void:
 print("J14_RACK_PID ",OS.get_process_id())
 create_timer(175.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("J14_RACK_CHECK ",ok," ",label)

func tri_box(a:Vector3,b:Vector3,c:Vector3)->AABB:
 return AABB(a,Vector3.ZERO).expand(b).expand(c).grow(.00001)

func crossings(a:PackedVector3Array,t:Transform3D)->int:
 var hit:=0
 for i in range(0,a.size(),3):
  var pts:Array[Vector3]=[t*a[i],t*a[i+1],t*a[i+2]]
  var box:=tri_box(pts[0],pts[1],pts[2])
  if not box.intersects(rack_bounds):continue
  for j in tri_bounds.size():
   if not box.intersects(tri_bounds[j]):continue
   var q:=j*3
   for e in 3:
    if Geometry3D.segment_intersects_triangle(pts[e],pts[(e+1)%3],tray[q],tray[q+1],tray[q+2])!=null or Geometry3D.segment_intersects_triangle(tray[q+e],tray[q+(e+1)%3],pts[0],pts[1],pts[2])!=null:
     hit+=1
     break
 return hit

func run()->void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.fields.state().upgrades["0"]={"level":3,"specialty":"quality"}
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var garden:Node3D=game.world.garden
 var centre:=Layout.plot_center(4)
 var ground:Vector3=game.world.ground_position(centre)
 var detail:MeshInstance3D=garden.field_trim.models[0].get_node("QualityBedDetails")
 # Isolate the exact southern shoulder assembly of one of the real rendered
 # beds, not a synthetic geometric proxy. The same mirrored local model is
 # authored at every quality bed across the six sections.
 var real:PackedVector3Array=(garden._sections[Layout.field_building(0)].global_transform.affine_inverse()*detail.global_transform)*detail.mesh.get_faces()
 var region:=AABB(Vector3(-.9,-.025,.55),Vector3(1.8,.42,.39))
 for i in range(0,real.size(),3):
  var a:=real[i]-ground
  var b:=real[i+1]-ground
  var c:=real[i+2]-ground
  var box:=tri_box(a,b,c)
  if not box.intersects(region):continue
  tray.append_array([a,b,c])
  rack_bounds=box if tri_bounds.is_empty() else rack_bounds.merge(box)
  tri_bounds.append(box)
 check(not tray.is_empty() and rack_bounds.position.z>.86 and rack_bounds.end.z<.901 and rack_bounds.size.x>.68 and rack_bounds.end.y<.25,"real shared quality sampling rack fits an outer sliver of the original soil shoulder")
 var tested:=0
 var hits:=0
 var potential:=0
 for index in Layout.MAX_PLOTS:
  var section:=Layout.field_for_plot(index)
  var sign_z:float=-1. if index-section*Layout.PLOTS_PER_FIELD<3 else 1.
  var base:Vector3=game.world.ground_position(Layout.plot_center(index))
  var to_fixture:=Transform3D(Basis(Vector3.RIGHT,Vector3.UP,Vector3.BACK*sign_z),Vector3(-base.x,-base.y,-base.z*sign_z))
  for key:String in Catalog.DATA:
   for giant:bool in [false,true]:
    if giant and key not in ["pumpkin","moonpumpkin","corn","tomato","strawberry"]:continue
    for stage:float in [.12,.38,.63,1.]:
     var poses:Array[Transform3D]=garden._planting(index,key,stage,giant)
     for near:bool in [false,true]:
      var count:=0
      tested+=1
      for part:Dictionary in Art.parts(key,near,giant,Art.shape_stage(stage)):
       var mesh:Mesh=part.mesh
       for j in poses.size():
        var pose:Transform3D=poses[j]
        if key=="carrot" and part.key in ["MAT_Carrot_petiole","MAT_Carrot_pinna","MAT_Carrot_terminal"]:
         var p:=pose.origin
         var phase:=.5+.5*sin(p.x*8.3+p.z*4.7+j*1.7)
         var shoulder:=Vector3.UP*.185
         var fan:=Basis(Vector3.FORWARD,(phase-.5)*.49).scaled_local(Vector3(1.04+phase*.31,1.08-phase*.18,1.19-phase*.17))
         pose*=Transform3D(fan,shoulder-fan*shoulder)
        var t:Transform3D=to_fixture*pose*part.transform
        var bounds:=t*mesh.get_aabb()
        if not bounds.grow(.00002).intersects(rack_bounds):continue
        potential+=1
        if not mesh_faces.has(mesh):mesh_faces[mesh]=mesh.get_faces()
        count+=crossings(mesh_faces[mesh],t)
      hits+=count
      if count:
       failures+=1
       push_error("actual fixture/plant contact: %s plot %d growth %.2f giant %s near %s crossing %d"%[key,index,stage,str(giant),str(near),count])
  if index%6==5:print("J14_RACK_SECTION ",section," combinations=",tested," crossings=",hits)
 check(tested==Layout.MAX_PLOTS*19*4*2 and hits==0,"all %d dated, real crop mesh combinations near and far; candidate parts %d, exact rack crossings %d"%[tested,potential,hits])
 print("J14_RACK_RESULT ",checks," claims, fail=",failures," combos=",tested," crossings=",hits)
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
