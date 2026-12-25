extends "res://tests/farm_native_route.gd"
## Physical crossing, same sampled mesh surface vs actual engine ray, actionable seats,
## and full/desktop/occupied owner transitions, all in a private temporary save.
func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 pictures=flags.has("--shots");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR");prefix="J9-"
 root.size=Vector2i(1280,800);preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(6)
 var b:Node3D=game.world.creek_crossing;var o:Node3D=game.world.service_roads.orchard
 if not checked(is_instance_valid(b) and b.owner_clear and is_instance_valid(o) and o.open,"both courts on verified empty ground"):await finish();return
 for n:String in ["ValleyFoothills","ValleyFirStands","BoundaryGroves"]:check(game.world.ground_root.has_node(n),"actual panoramic scenery: "+n)
 var base:MeshInstance3D=game.world.ground_root.get_node("WildsGround");var apron:MeshInstance3D=game.world.ground_root.get_node("ValleyFoothills")
 var horizon:PackedVector3Array=apron.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var low:PackedVector3Array=base.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var rim_count:int=preload("res://scripts/wilds_terrain.gd").rim().size()
 var matched:Dictionary={}
 for v:Vector3 in horizon:matched[Vector3i((v*10000.).round())]=true
 var join_count:=0
 for i in range(low.size()-rim_count,low.size()):
  if matched.has(Vector3i((low[i]*10000.).round())):join_count+=1
 print("J9_SEAM retained=" ,join_count,"/",rim_count)
 check(join_count==rim_count and base.material_override==apron.material_override,"all production perimeter vertices coincide to 0.1mm and share the identical live shader")
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 await physics_frame;await physics_frame
 var left:Vector2=b.centre-b.axis*(b.REACH+.35);var right:Vector2=b.centre+b.axis*(b.REACH+.35)
 var err:=0.;var hits:=0
 for i in range(1,24):
  var p:Vector2=b.centre+b.axis*lerpf(-b.REACH,b.REACH,i/24.)
  var h:float=b.deck_height(p)
  var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,h+.19,p.y),Vector3(p.x,h-.19,p.y),1)
  var result:Dictionary=game.world.get_world_3d().direct_space_state.intersect_ray(q)
  if result.get("collider")==b.body:hits+=1;err=maxf(err,absf(h-result.position.y))
 print("J9_ARCH land=",b.centre," axis=",b.axis," deck=",b.crest," ray_hits=",hits," max_delta=",err)
 check(hits==23 and err<.006,"render/physical walk surface are coincident at 23 actual ray hits")
 stand_at(left)
 if not await path_walk([b.centre,right]):await finish();return
 check(not field.shore.wet(),"crossed actual stream without swimming or clipping")
 await aim_world(b._p(0.,0.,b.crest));await record("bridge-at-eye")
 await path_walk([b.centre,left])
 for pair:Array in [[b.seat,field.rest.CREEK_SEAT_ID],[o.seat,field.rest.COURT_SEAT_ID]]:
  var chair:Node3D=pair[0];var p:Vector3=chair.to_global(Vector3(0.,0.,1.11))
  stand_at(Vector2(p.x,p.z))
  await aim_world(chair.to_global(Vector3(0.,.60,.12)))
  check(field._interactable.get("kind","")=="yard_rest" and field._interactable.get("id")==pair[1],"real first-person aim finds authored bench "+str(pair[1]))
  key(KEY_E);await settle(4)
  for i in 36:field.step(Vector2.ZERO,1./60.)
  check(field.rest.active(),"actual E sits at bench "+str(pair[1]));await record("rest-"+str(pair[1]))
  field.rest.stop();field.first_person.sync_camera()
 var wallet:int=farm.coins;var existing:Dictionary=farm.yard.cells.duplicate(true)
 for spec:Array in [[b,b.centre],[o,o.TREE]]:
  var p:Vector2=spec[1];var tile:=Yard.cell(p);farm.yard.cells[tile]="stone";farm.changed.emit();await settle(2)
  if spec[0]==b:check(not b.owner_clear and b.body.collision_layer==0 and b.deck_height(p)==-INF,"private paving wins over bridge incl. physical collider")
  else:check(not o.open and not o.west.is_visible_in_tree() and o.flower_court.is_visible_in_tree(),"owned tile suppresses only west orchard; east garden still belongs to the independent unoccupied area")
  farm.yard.cells.erase(tile);farm.changed.emit();await settle(2)
 check(b.owner_clear and o.open and farm.coins==wallet and farm.yard.cells==existing,"fixture removal restores landscape with no economy or layout mutations")
 if field.first_person.active:key(KEY_C)
 if field.active:key(KEY_F7)
 key(KEY_F8);await settle(5)
 check(game.desktop_mode and b.is_visible_in_tree() and b.body.collision_layer==1 and o.west.is_visible_in_tree() and o.flower_court.is_visible_in_tree() and not game.world.ground_root.get_node("ValleyFoothills").is_visible_in_tree(),"F8 hides far wilderness, keeps actual compact crossing, collision and both home garden sections")
 key(KEY_F8);await settle(5)
 check(not game.desktop_mode and b.body.collision_layer==1 and o.is_visible_in_tree(),"F8 restores playable landscape")
 check(farm.save_game() and farm.load_game(false,false) and farm.coins==wallet and farm.yard.cells==existing,"unmodified receipts survive isolated round-trip")
 print("RESULT J9_LANDSCAPE_WALK ",checks-failures,"/",checks)
 await finish()
func stand_at(p:Vector2)->void:
 field.position=Vector3(p.x,field.floor_height(p),p.y);field.velocity=Vector2.ZERO;field.airborne=false
 field.avatar.reset_feet();field.step(Vector2.ZERO,1./60.);field.first_person.sync_camera()
