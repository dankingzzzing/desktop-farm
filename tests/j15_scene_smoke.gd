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
 fixture.progress_data.erase("pasture_layout_version")
 fixture.progress_data["building_offsets"]={"farm":[.5,.0625002086,0.]}
 var roads:Array=[]
 for x in range(-4,0):
  for z in range(16,22):roads.append([x,z,"cobble"])
 fixture.progress_data["yard"]["roads"]=roads
 if not str(farm.save_dir).replace("\\","/").contains("/tmp/qa/"):push_error("refusing non-isolated fixture path");quit(11);return
 var out:=FileAccess.open(farm.save_dir.path_join("farm.json"),FileAccess.WRITE)
 if out==null:push_error("cannot create synthetic legacy fixture");quit(12);return
 out.store_string(JSON.stringify(fixture));out.close()
 if not farm.load_game(false,false) or not farm.layout_migration_pending or not farm.save_blocked():push_error("synthetic legacy load not protected");quit(13);return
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
 if int(farm.progress_data.get("pasture_layout_version",0))!=16:push_error("layout epoch not committed");quit(7);return
 if not game.world.buildings.horizontal("farm").is_equal_approx(Vector2(.5,0.)):push_error("original field horizontal shift missing");quit(8);return
 for home in game.world.pet_home_nodes.values():
  if not is_instance_valid(home) or not home.is_inside_tree():push_error("active pet habitat was removed by background batching");quit(9);return
 for row:Dictionary in game.world.facilities:
  var node:Node3D=row.get("node")
  if not is_instance_valid(node) or not node.is_inside_tree():push_error("active feed/water facility removed: "+str(row.zone));quit(10);return
 if not game.world.pickup_uses_street:push_error("compact pickup fell back from actual parking");quit(14);return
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
 print("J16_SMOKE real bridge body support ",hits,"/23")
 print("J15_SMOKE actual compact freight and garage installed")
 print("J15_SMOKE success")
 quit(0)
