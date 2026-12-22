extends SceneTree
## Snapshot the running established farm; protected player files are never loaded.
const L=preload("res://scripts/ranch_layout.gd")
const W=preload("res://scripts/wilds_terrain.gd")
var game:Node3D
var world:Node3D
var report:Dictionary={}
var buildings:Array=[]
func _initialize()->void:
 print("J81_PID ",OS.get_process_id())
 create_timer(180.).timeout.connect(func():quit(90))
 call_deferred("run")
func v(p:Vector2)->Array:return [snappedf(p.x,.001),snappedf(p.y,.001)]
func box(r:Rect2)->Array:return v(r.position)+v(r.size)
func write_json(path:String,obj:Variant)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(obj,"\t")+"\n");f.close()
func add_site(id:String,title:String,n:Node3D,area:Rect2,role:String,yaw:float)->void:
 var p:=area.get_center()
 buildings.append({"id":id,"title":title,"type":role,"bounds":box(area),"center":v(p),"ground_y":snappedf(world.height_at(p.x,p.y),.001),"yaw":snappedf(yaw,.01),"node":str(n.get_path()) if n else ""})
func add_node(id:String,title:String,n:Node3D)->void:
 if not is_instance_valid(n):return
 var a:AABB=world._geometry_bounds(n)
 if not a.has_volume():
  buildings.append({"id":id,"title":title,"type":"inactive; no visible geometry","bounds":[null,null,null,null],"center":[null,null],"ground_y":null,"yaw":null,"node":str(n.get_path())});return
 add_site(id,title,n,Rect2(a.position.x,a.position.z,a.size.x,a.size.z),"mesh-envelope",n.global_rotation_degrees.y)
func run()->void:
 var farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or not farm.save_dir.is_absolute_path() or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 for i in [1,2,3,4]:
  if not farm.lapidary.workshop_upgrade(i):quit(3);return
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);world=game.world
 var reg:RefCounted=world.buildings
 for id:String in reg.sites:
  var s:Dictionary=reg.sites[id]
  var first:Node3D=null
  for m in s.members:
   if is_instance_valid(m.node):first=m.node;break
  if id=="farm":first=null # This parcel spans several crop beds, not its first tracked roadside pebble.
  var category:="registry footprint; distributed beds" if id=="farm" else "registry footprint; "+("instanced" if first else "reserved")
  add_site(id,s.title,first,reg.footprint(id),category,reg.turns(id)*90.)
 for id:String in world.shelter_nodes:add_node("shelter-"+id,id+" shelter",world.shelter_nodes[id])
 for id:String in world.pet_home_nodes:add_node("pet-"+id,id+" home",world.pet_home_nodes[id])
 for prop in ["kitchen","forge_workshop","lapidary_workshop","pickup_model","apiary","lake_harbor"]:add_node(prop,prop,world.get(prop))
 for n in world.get_children():
  if n is Node3D and ("mill" in str(n.name).to_lower() or "mill" in str(n.get_meta("source_asset",""))):add_node("windmill",str(n.name),n);break
 var paths:Array=[]
 for row:Array in L.road_sections():
  var p:Array=[]
  for pt:Vector2 in row[0]:p.append(v(pt))
  paths.append({"width":row[1],"polyline":p})
 var classes:Dictionary={}
 var navs:=world.find_children("*","NavigationRegion3D",true,false)
 var nodes:=game.find_children("*","",true,false)
 for n:Node in nodes:classes[n.get_class()]=int(classes.get(n.get_class(),0))+1
 var elevations:Array=[]
 for iz in range(-50,34,4):
  for ix in range(-52,46,4):
   if W.contains(Vector2(ix,iz)):elevations.append([ix,iz,snappedf(world.height_at(ix,iz),.01)])
 var cam:Camera3D=world.camera
 var rain:GPUParticles3D=world.rain
 var pick:Node3D=world.pickup_model
 var p0:Vector3=pick.position
 var samples:Array=[]
 for i in 13:
  var t:=i/12.
  var shipment:Dictionary=farm.pickup.manifest(90,{"tomato":2})
  farm.delivery=shipment;farm.delivery.seconds=float(shipment.duration)-t*1.05;world._update_pickup()
  samples.append({"t":snappedf(t*1.05,.001),"xz":v(Vector2(pick.position.x,pick.position.z)),"yaw":snappedf(pick.rotation_degrees.y,.1)})
 farm.delivery={};world._update_pickup()
 report={"baseline":"7990cf1","fixture":"established farm; level V lapidary; default parcel offsets","sites":buildings,"roads":paths,"elevations":elevations,"classes":classes,"world_navregions":navs.size(),"truck_at":v(Vector2(p0.x,p0.z)),"truck_departure":samples,"camera":{"height":cam.position.y,"fov":cam.fov,"near":cam.near,"far":cam.far},"rain":{"box":str(rain.visibility_aabb),"node":str(rain.get_path()),"lifetime":rain.lifetime,"amount":rain.amount},"camera_node":str(cam.get_path()),"nodes":nodes.size()}
 var coast:Array=[]
 for pt:Vector2 in W.rim():coast.append(v(pt))
 report["rim"]=coast
 var stops:Dictionary={}
 for fn in ["approach_point","intake_entry_point","saw_entry_point","finish_entry_point","settlement_entry_point","archive_entry_point"]:
  var q:Vector3=world.lapidary_workshop.call(fn)
  stops[fn]=[q.x,q.y,q.z] if q.is_finite() else null
 report["stations"]=stops
 var collision_rows:Array=[]
 for id in reg.sites:
  collision_rows.append({"id":id,"r":box(reg.footprint(id))})
 var n_obs:=0
 for r:Rect2 in reg._obstacles:
  collision_rows.append({"id":"fixed-"+str(n_obs),"r":box(r)});n_obs+=1
 report["planning_obstacles"]=collision_rows
 write_json("res://docs/j8-scene-census.json",report)
 print("J81_RESULT buildings=",buildings.size()," roads=",paths.size()," navregions=",navs.size()," height_samples=",elevations.size()," scene_nodes=",nodes.size()," rain=",report.rain)
 game.queue_free();await process_frame;await process_frame;quit(0)
