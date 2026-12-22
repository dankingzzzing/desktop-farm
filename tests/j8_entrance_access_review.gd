extends "res://tests/lapidary_street_native.gd"
## A walkability census, not a claim that every interaction was invoked.
const STEP:=.36
const DIRS:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var targets:Dictionary={}
var heights:Dictionary={}
func _initialize()->void:
 print("J82_ACCESS_PID ",OS.get_process_id());create_timer(190.).timeout.connect(func():quit(90));call_deferred("run")
func add_stop(label:String,v:Vector3,r:float)->void:
 if v.is_finite():targets[label]=[Vector2(v.x,v.z),r]
func y(k:Vector2i)->float:
 if not heights.has(k):heights[k]=field.floor_height(Vector2(k)*STEP)
 return heights[k]
func run()->void:
 farm=root.get_node("Farm");var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 for i in [1,2,3,4]:
  if not checked(farm.lapidary.workshop_upgrade(i),"actual upgrade"):quit(4);return
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;var w:Node3D=game.world
 if not field.active:key(KEY_F7);await settle(4)
 if not field.first_person.active:key(KEY_C);await settle(4)
 check(field.active and field.first_person.active,"actual first person spawn")
 for g:Dictionary in w.gates.entries:
  add_stop("gate:"+str(g.zone),g.centre,1.50)
  if not w.gates._locked(g) and not farm.gates.get(g.zone,false):w.gates.use(g)
 for i in 24:w.gates._process(.10)
 for id:String in w.homestead.interaction_ids:
  if not w.homestead.interaction(id).is_empty():add_stop("homestead:"+id,w.homestead.point(id),1.47)
 for hive:Node3D in w.apiary.hives:
  if hive.is_visible_in_tree():add_stop("hive:"+str(hive.name),hive.global_position+hive.global_basis.z*.42,1.52)
 add_stop("forge",w.forge_workshop.interaction_point(),1.45)
 add_stop("lapidary-front",w.lapidary_workshop.approach_point(),.70)
 add_stop("lake-dock",w.lake_harbor.board_point(),1.5)
 if w.kitchen.visible:add_stop("kitchen",w.kitchen.position,1.45)
 if is_instance_valid(field.mailbox):add_stop("mailbox",field.mailbox.position,1.64)
 var start:=Vector2i((Vector2(field.position.x,field.position.z)/STEP).round());var q:Array[Vector2i]=[start]
 var seen:Dictionary={start:0};var discovered:Dictionary={};var bins:Dictionary={}
 for target:String in targets:
  var a:Array=targets[target];var pt:Vector2=a[0];var r:float=a[1]
  var lo:=Vector2i(((pt-Vector2.ONE*r)/STEP).floor());var hi:=Vector2i(((pt+Vector2.ONE*r)/STEP).ceil())
  for z in range(lo.y,hi.y+1):
   for x in range(lo.x,hi.x+1):
    var k:=Vector2i(x,z)
    if (Vector2(k)*STEP).distance_to(pt)<=r:
     if not bins.has(k):bins[k]=[]
     bins[k].append(target)
 var cursor:=0
 while cursor<q.size() and discovered.size()<targets.size():
  var k:Vector2i=q[cursor];cursor+=1
  for name_:String in bins.get(k,[]):
   if not discovered.has(name_):discovered[name_]=int(seen[k])
  var orig:=Vector2(k)*STEP
  for v:Vector2i in DIRS:
   var n:=k+v;var pos:=Vector2(n)*STEP
   if seen.has(n) or not Rect2(-45,-44,85,76).has_point(pos):continue
   var elev:=y(k)
   if absf(elev-y(n))>.28:continue
   # A half-step additionally checks narrow props rather than stepping through them.
   var mid:=pos.lerp(orig,.5)
   if not field._clear(mid,orig,elev) or not field._clear(pos,mid,elev):continue
   seen[n]=int(seen[k])+1;q.append(n)
  if cursor%350==0:await process_frame
 var missing:Array=[]
 for name_:String in targets:
  if discovered.has(name_):print("J82_ACCESS ",name_," trace_m=",snappedf(int(discovered[name_])*STEP,.01))
  else:missing.append(name_)
 print("J82_ACCESS_ARCHIVE reachable=",discovered.size(),"/",targets.size()," missing=",missing," sampled=",cursor)
 check(missing.is_empty(),"approach every registered active target (XZ distance; not a click/facing test): "+str(missing))
 print("RESULT J82_ACCESS ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
