extends SceneTree
# Phase-labelled actual scene startup. Never preload Main/World at top-level.
func _initialize()->void:
 print("J15_SMOKE initialized ",OS.get_process_id());call_deferred("run")
func run()->void:
 set_meta("j15_phase_smoke",true)
 var farm:=root.get_node_or_null("Farm")
 if farm==null or not bool(farm.test_mode):push_error("QA isolation missing");quit(2);return
 print("J15_SMOKE before fixture")
 # Current user's layout shape only; no private save is read or copied.
 farm.new_farm(false,true)
 var fixture:Dictionary=farm.save_snapshot()
 fixture.progress_data["pasture_layout_version"]=16
 fixture.progress_data["building_offsets"]={"farm":[.5,.020153496,0.]}
 # Exercise ALL actual saved plot indices, not just twelve initial beds.
 fixture.progress_data.homestead.levels.fields=3
 fixture.plots.clear()
 var bags:=[ "carrot","tomato","pumpkin","wheat" ]
 for i in 36:
  fixture.plots.append({"crop":bags[i%bags.size()],"progress":.12+i*.01,"watered":i%2==0,"care_clock":0.,"stage_tag":i+600})
 var network:Dictionary={}
 for i in 6:network[str(i)]={"installed":true,"open":false,"custom":true,"pipes":["5:0","5:2","6:0","6:1"],"nozzles":["5:0"]}
 fixture.irrigation={"sections":network}
 var roads:Array=[]
 for x in range(-4,0):
  for z in range(16,22):roads.append([x,z,"cobble"])
 fixture.progress_data["yard"]["roads"]=roads
 if not str(farm.save_dir).replace("\\","/").contains("/tmp/qa/"):push_error("refusing non-isolated fixture path");quit(11);return
 var out:=FileAccess.open(farm.save_dir.path_join("farm.json"),FileAccess.WRITE)
 if out==null:push_error("cannot create synthetic legacy fixture");quit(12);return
 out.store_string(JSON.stringify(fixture));out.close()
 if not farm.load_game(false,false) or not farm.layout_migration_pending or not farm.save_blocked():push_error("synthetic legacy load not protected");quit(13);return
 if farm.irrigation.settings().sections.size()!=6 or farm.plots.size()!=36:push_error("prepared old save lost a plot or paid network before migration");quit(30);return
 var saved_graph:Dictionary=farm.irrigation.settings().duplicate(true)
 var saved_coins:int=farm.coins
 var saved_seeds:int=farm.seeds
 farm.paused=true
 print("J15_SMOKE before dynamic scene load")
 await process_frame
 var scene:=load("res://scenes/main.tscn") as PackedScene
 if scene==null:push_error("main scene failed to load");quit(3);return
 print("J15_SMOKE after scene load")
 var game:=scene.instantiate()
 print("J15_SMOKE after instance allocation")
 if game==null:push_error("main instance failed");quit(4);return
 root.add_child(game);current_scene=game
 print("J15_SMOKE after scene tree attach")
 var started:=Time.get_ticks_msec();var last:=started
 while not game.get("_world_ready"):
  await process_frame
  var now:=Time.get_ticks_msec()
  if now-last>10000:print("J15_SMOKE waiting ",now-started,"ms");last=now
  if now-started>160000:push_error("world not ready");quit(5);return
 print("J15_SMOKE world ready ",Time.get_ticks_msec()-started,"ms")
 if farm.layout_migration_pending or farm.save_blocked():push_error("layout write gate did not complete");quit(6);return
 if int(farm.progress_data.get("pasture_layout_version",0))!=17:push_error("layout epoch not committed");quit(7);return
 var migration=preload("res://scripts/j15_layout_migration.gd")
 for id:String in migration.FIELD_OWNERS:
  if not game.world.buildings.horizontal(id).is_equal_approx(Vector2(.5,0.)):push_error("field template XZ shift missing: "+id);quit(8);return
  var area:Rect2=migration.field_support(id);area.position.x+=.5
  var check_ground:Dictionary=game.world.buildings._check_ground(id,area,Vector2(.5,0.),0)
  if check_ground.has("error") or not game.world.buildings.displacement(id).is_equal_approx(check_ground.get("shift",Vector3.INF)):push_error("per-parcel terrain height mismatch: "+id);quit(31);return
 if farm.yard.cells.size()!=24 or farm.irrigation.settings()!=saved_graph or farm.coins!=saved_coins or farm.seeds!=saved_seeds:push_error("paid road/pipe/currency count changed during migration");quit(32);return
 for row:Array in roads:
  if farm.yard.cells.get(Vector2i(row[0],row[1]),"")!=row[2]:push_error("road identity or paving changed");quit(33);return
 for i in 36:
  if farm.plots[i].crop!=bags[i%bags.size()] or int(farm.plots[i].get("stage_tag",-1))!=i+600:push_error("saved crop/metadata by stable plot id changed: "+str(i));quit(34);return
 var landmarks=game.world.get_node_or_null("FieldServiceLandmarks")
 if not is_instance_valid(landmarks) or landmarks.installed.size()!=2:push_error("two real field landmarks not installed: "+str(landmarks.rejected if is_instance_valid(landmarks) else "missing"));quit(35);return
 print("J17_STATE 36 saved crop identities, six paid graphs, five surveyed foundations, 24 individually checked paving cells, wallet/seeds and two field landmarks")
 for home in game.world.pet_home_nodes.values():
  if not is_instance_valid(home) or not home.is_inside_tree():push_error("active pet habitat was removed by background batching");quit(9);return
 for row:Dictionary in game.world.facilities:
  var node:Node3D=row.get("node")
  if not is_instance_valid(node) or not node.is_inside_tree():push_error("active feed/water facility removed: "+str(row.zone));quit(10);return
 if not game.world.pickup_uses_street:
  # Enumerate unique authored collisions so a bad display object can be
  # relocated at its source, never by suppressing vehicle collision checks.
  var blockers:Dictionary={}
  var box:=Rect2(Vector2(-1.18,-2.05),Vector2(2.36,4.10))
  var bay:=Rect2(preload("res://scripts/ranch_layout.gd").PICKUP-preload("res://scripts/ranch_layout.gd").PICKUP_HALF,preload("res://scripts/ranch_layout.gd").PICKUP_HALF*2.)
  var corners:=[box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]
  for j in 97:
   var pose:Vector3=game.world.pickup_street_pose(j/96.)
   var shape:=Rect2(Vector2(pose.x,pose.y)+Vector2(corners[0]).rotated(-pose.z),Vector2.ZERO)
   for c:Vector2 in corners:shape=shape.expand(Vector2(pose.x,pose.y)+c.rotated(-pose.z))
   for other:Rect2 in game.world.buildings._obstacles:
    if not other.is_equal_approx(bay) and other.intersects(shape):blockers[str(other)]=true
  push_error("compact pickup fell back from actual parking: "+game.world.pickup_street_issue+"; all fixed "+str(blockers.keys()));quit(14);return
 if not game.world.service_roads.installed:push_error("compact freight disabled: "+str(game.world.service_roads.withheld));quit(15);return
 if not game.world.home_pickup_shelter.installed:push_error("compact garage canopy withheld: "+str(game.world.home_pickup_shelter.withheld));quit(16);return
 var bridge:Node3D=game.world.creek_crossing
 if not bridge.owner_clear or not bridge.deck.visible or bridge.body.collision_layer!=1:
  push_error("compact bridge visual and physics owner gate disagreed");quit(17);return
 # Exact existing J15/J16 physical sampling method, no changed height,
 # collision mask or hit threshold. Native independent repeats it later.
 await physics_frame
 await physics_frame
 var hits:=0
 for i in range(1,24):
  var p:Vector2=bridge.centre+bridge.axis*lerpf(-bridge.REACH,bridge.REACH,i/24.)
  var h:float=bridge.deck_height(p)
  if not is_finite(h):continue
  var query:=PhysicsRayQueryParameters3D.create(Vector3(p.x,h+.19,p.y),Vector3(p.x,h-.19,p.y),1)
  var hit:Dictionary=game.world.get_world_3d().direct_space_state.intersect_ray(query)
  if hit.get("collider")==bridge.body:hits+=1
 if hits!=23:push_error("real compact bridge body support %d/23"%hits);quit(18);return
 var old_bench:Rect2=preload("res://scripts/j10_creek_verge.gd").seat_reservation()
 if not old_bench.encloses(bridge.seat_reservation):push_error("preflight bench protection smaller than actual imported bounds");quit(19);return
 var remapped:Dictionary=farm.progress_data.building_offsets.duplicate(true)
 if not farm.save_game() or not farm.load_game(false,false) or farm.save_blocked() or farm.progress_data.building_offsets.size()!=remapped.size() or farm.irrigation.settings()!=saved_graph:push_error("current save reload did not preserve migrated terrain positions or pipe ownership");quit(36);return
 for id:String in migration.FIELD_OWNERS:
  var restored:Array=farm.progress_data.building_offsets[id]
  for axis in 3:
   if not is_equal_approx(float(restored[axis]),float(remapped[id][axis])):push_error("saved position mismatch on real disk reload: "+id);quit(38);return
 for i in 36:
  if int(farm.plots[i].get("stage_tag",-1))!=600+i:push_error("crop identity lost on real disk reload");quit(37);return
 print("J17_SMOKE real bridge body support ",hits,"/23; isolated current save round-trip")
 print("J15_SMOKE actual compact freight and garage installed")
 print("J15_SMOKE success")
 quit(0)
