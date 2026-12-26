extends SceneTree
## Isolated regression: conservative frustum culling, re-entry, miniature,
## drying and unchanged/detached mirror instances. No player's data or scene writes.
class Garden extends Node3D:
 var detailed:=true
class Land extends Node3D:
 var _miniature:=false
 var camera:Camera3D
 var background_land:Node3D
 var garden:Garden
var problems:Array[String]=[]
var count:=0

func check(ok:bool,label:String)->void:
 count+=1
 if not ok:problems.append(label);push_error("J20_REFLECT "+label)

func _initialize()->void:
 create_timer(45.).timeout.connect(func():quit(90))
 call_deferred("run")

func run()->void:
 var farm:Node=root.get_node("Farm")
 if not farm.test_mode or not OS.get_cmdline_user_args().has("--save-dir="+farm.save_dir) or not farm.save_dir.is_absolute_path() or farm.save_dir==OS.get_user_data_dir():quit(2);return
 var Mirror:Script=load("res://scripts/puddle_reflections.gd")
 var Weather:Script=load("res://scripts/weather_effects.gd")
 if Mirror==null or Weather==null:quit(3);return
 var world:=Land.new();root.add_child(world)
 world.background_land=Node3D.new();world.add_child(world.background_land)
 world.garden=Garden.new();world.add_child(world.garden)
 var cam:=Camera3D.new();world.add_child(cam);world.camera=cam;cam.current=true;cam.near=.1;cam.far=80.
 var residents:=Node3D.new();world.add_child(residents)
 var mirror:Node3D=Mirror.new();world.add_child(mirror);mirror.world=world;mirror.residents=residents
 mirror.viewport=SubViewport.new();mirror.viewport.size=Vector2i(200,125);mirror.add_child(mirror.viewport)
 mirror.camera=Camera3D.new();mirror.viewport.add_child(mirror.camera);mirror.sky=Environment.new()
 var proxy:=MeshInstance3D.new();proxy.mesh=BoxMesh.new();world.add_child(proxy);proxy.position=Vector3(0,1.,-5.)
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=proxy.mesh;mm.instance_count=1
 var record:Dictionary={"source":proxy,"local":Transform3D.IDENTITY,"index":0,"prior":null}
 var group:Dictionary={"entries":[record],"moving_indices":[0],"mm":mm}
 mirror.groups.append(group);mirror._moving_groups.append(group)
 mirror._sync_static();check(mirror.static_uploads==1 and record.prior==mirror.mirror*proxy.global_transform,"first mirror upload")
 mirror._sync_static();check(mirror.static_uploads==1,"stationary moving source does not re-upload")
 proxy.position.x+=.0005;mirror._sync_static();check(mirror.static_uploads==2 and record.prior==mirror.mirror*proxy.global_transform,"submillimetre motion is not quantized")
 proxy.hide();mirror._sync_static();check(mirror.static_uploads==3 and record.prior.basis==Basis.from_scale(Vector3.ZERO),"hide visible proxy")
 mirror._sync_static();check(mirror.static_uploads==3,"already hidden proxy does not re-upload")
 proxy.show();mirror._sync_static();check(mirror.static_uploads==4,"visible proxy recovers")
 world.remove_child(proxy);mirror._sync_static();check(mirror.static_uploads==5 and record.prior.basis==Basis.from_scale(Vector3.ZERO),"detached cached nodes stay hidden")
 proxy.free()
 var inside:=AABB(Vector3(-.5,-.5,-8.),Vector3.ONE)
 var side:=AABB(Vector3(45.,-.5,-8.),Vector3.ONE)
 var behind:=AABB(Vector3(-.2,-.2,.2),Vector3.ONE*.4)
 for ortho:bool in [false,true]:
  if ortho:cam.set_orthogonal(10.,.1,80.)
  else:cam.set_perspective(62.,.1,80.)
  var planes:=cam.get_frustum()
  check(planes.size()==6,"six camera planes "+str(ortho))
  check(mirror.box_in_view(inside,planes),"box in front "+str(ortho))
  check(not mirror.box_in_view(side,planes),"box beyond side "+str(ortho))
  check(not mirror.box_in_view(behind,planes),"box behind camera "+str(ortho))
  check(mirror.box_in_view(AABB(Vector3(-120.,-120.,-5.1),Vector3(240.,240.,.2)),planes),"huge receiving sheet enclosing frustum "+str(ortho))
  check(mirror.box_in_view(AABB(Vector3(-.3,-.3,-.14),Vector3(.6,.6,.1)),planes),"near-plane crossing "+str(ortho))
  check(not mirror.box_in_view(AABB(Vector3(-1.,-1.,-94.),Vector3(2.,2.,2.)),planes),"far clip "+str(ortho))
 check(mirror._visible_receiver(),"unregistered pass conservatively stays enabled")
 mirror.add_receiver(inside)
 mirror._frame=3;mirror.tick(1.,.6);check(mirror.captures==1,"visible pass captured")
 for i in 3:mirror.tick(1.,.6)
 check(mirror.captures==1,"unchanged four-frame cadence")
 mirror.tick(1.,.6);check(mirror.captures==2,"visible cadence repeats")
 cam.rotation.y=PI
 for i in 8:mirror.tick(1.,.6)
 check(mirror.captures==2 and mirror.skipped_offscreen>=1,"no updates facing away")
 cam.rotation.y=0.;mirror.tick(1.,.6)
 check(mirror.captures==3,"return refreshes on first frame")
 mirror.tick(.01,.6);check(mirror.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"original dry capture threshold retained")
 var local:Node3D=Weather.new();local.world=world;world.add_child(local)
 for i in 14:
  var mesh:=MeshInstance3D.new();mesh.mesh=BoxMesh.new();local.add_child(mesh);local._puddle_meshes.append(mesh)
  if i>=11:local._outer_puddles.append(mesh)
 for mini:bool in [false,true,false]:
  world._miniature=mini
  for water:float in [0.,.00001,.3,1.,.00001,0.]:
   local.wetness=water;local._sync_puddle_draws()
   for i in 14:check(local._puddle_meshes[i].visible==(water>0. and (not mini or i<11)),"patch %d wet=%f mini=%s"%[i,water,mini])
 world.free();print("J20_REFLECTIONS ",count-problems.size(),"/",count);quit(int(not problems.is_empty()))
