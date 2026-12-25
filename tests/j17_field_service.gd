extends SceneTree
const Road=preload("res://scripts/road_clearance.gd")
var checks:=0
var failures:=0
func _initialize()->void:
 create_timer(140.).timeout.connect(func():quit(90))
 call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("J17 FIELD ART ",ok," ",label)

func run()->void:
 var farm:Node=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 farm.new_farm(false)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 var world:Node3D=game.world
 var landmarks:=world.get_node_or_null("FieldServiceLandmarks") as Node3D
 if landmarks==null:
  check(false,"field service module mounted");quit(1);return
 check(landmarks.installed.size()==2 and landmarks.rejected.is_empty(),"both structures installed without placement conflict "+str(landmarks.rejected))
 var player:Node3D=game.field_control
 player.refresh_solids()
 for spec:Dictionary in landmarks.CANDIDATES:
  var node:=landmarks.get_node_or_null(NodePath(spec.label)) as Node3D
  if node==null:
   check(false,"structure exists "+spec.label);continue
  var mesh:=node.get_node_or_null("HandmadeServiceStructure") as MeshInstance3D
  check(is_instance_valid(mesh) and mesh.mesh.get_surface_count()==1,"single real triangle batch "+spec.label)
  var pos:Vector2=spec.point
  var half:Vector2=spec.half
  var area:=Rect2(pos-half,half*2.)
  var bounds:AABB=world._geometry_bounds(node)
  var footprint:=Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z))
  check(area.grow(.02).encloses(footprint) and bounds.size.y>1.80 and bounds.size.y<2.60,"grounded tall structure within exact pad "+spec.label+" "+str(bounds))
  check(not Road.intersects(footprint,.12,true),"actual shape outside field road "+spec.label)
  check(world.dressing_clearance.has(area),"weather & grass reserve "+spec.label)
  var available:=0
  for r:Rect2 in landmarks.solid_rects():
   if area.grow(.03).encloses(r):
    var matched:=false
    for row:Dictionary in player.solids:
     if Rect2(row.rect).is_equal_approx(r.grow(player.RADIUS)):matched=true;break
    check(matched,"real blocking post / shelving "+spec.label+" "+str(r))
    available+=1
  check(available==5,"four supports and rear shelf, not a full invisible blocking box "+spec.label)
  var front:=Vector2(node.to_global(Vector3(0.,0.,.98)).x,node.to_global(Vector3(0.,0.,.98)).z)
  var inside:=Vector2(node.to_global(Vector3(0.,0.,.36)).x,node.to_global(Vector3(0.,0.,.36)).z)
  var clear:=true
  var last:=front
  for k in range(1,10):
   var p:=front.lerp(inside,float(k)/9.)
   if not player._clear(p,last,player.floor_height(last)):clear=false
   last=p
  check(clear,"actual open front and walkable shelter aisle "+spec.label)
 check(landmarks.solid_rects().size()==10,"exact real solids only, no artificial walls")
 game.queue_free()
 await process_frame
 print("J17_FIELD_ART_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
