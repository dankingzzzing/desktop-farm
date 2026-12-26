extends "res://tests/farm_native_route.gd"
## J17: normal world, no real save. Travel both through-paths, operate the
## retained authored seat, yield to existing player paving and recover.
const Layout=preload("res://scripts/ranch_layout.gd")
const Roads=preload("res://scripts/road_clearance.gd")
const Garden=preload("res://scripts/j17_center_garden.gd")
const Court=preload("res://scripts/j9_orchard_court.gd")

func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 pictures=flags.has("--shots");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR");prefix="J17Garden-"
 root.size=Vector2i(1280,800);preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(6)
 var court:Node3D=game.world.service_roads.orchard
 if not checked(is_instance_valid(court) and court.open and court.seat.is_visible_in_tree(),"real retained bench in marked pond court"):await finish();return
 var garden:Node3D=court.flower_court
 check(is_instance_valid(garden) and garden.live_rects.size()==6 and garden.open_posts.size()==4,"six actual planting beds and four living-trellis supports")
 for r:Rect2 in Garden.BEDS:
  check(not Roads.intersects(r,.015,true),"flower island off every public/private transport path: %s"%r)
  for p:Vector2 in [r.position,r.position+r.size*Vector2(0.,1.),r.position+r.size*Vector2(1.,0.),r.end,r.get_center()]:
   check(Layout.pond_distance(p)>.70,"planted area has dry terrain")
 for p:Vector2 in Court.stone_wall_centres():
  check(Layout.pond_distance(p)>1.0 and Roads.edge_distance(p)>Court.WALL_RADIUS,"stony crescent stays outside water and widened road")
 for p:Vector2 in Garden.POSTS:
  check(Roads.edge_distance(p)>Garden.POST_RADIUS,"pergola supports outside clear road")
  check(garden.blocks(p,p+Vector2(0.,.80),.245),"pergola support is real movement blocker")
 check(game.world.grass_material.get_shader_parameter("center_garden_grass_count")==6,"actual ground-contact plant mask covers only built beds")
 check(Layout.ROAD_WIDTH==2.25 and Layout.CROSS_ROAD_WIDTH==2.25 and Layout.COURT_PATH_WIDTH==1.50,"wider public main road and east-west connectors")
 hud.field_toggle.item_selected.emit(game.PlayView.FIRST);await settle(3)
 await physics_frame;await physics_frame
 stand_at(Vector2(-.5,.9))
 if not await path_walk([Vector2(-.50,6.36),Vector2(1.20,5.38),Vector2(4.12,5.38),Vector2(4.12,2.12),Vector2(4.35,.90)]):await finish();return
 await aim_world(game.world.ground_position(Vector2(4.12,3.35))+Vector3.UP*1.08)
 await record("pergola-first-person")

 # First person E targets the real planter, not the old flowerhouse.
 var flower:RefCounted=farm.yard.courtyard
 var before_seed:int=farm.seeds
 var nursery_before:Dictionary=farm.yard.nursery.state().duplicate(true)
 if not await path_walk([Vector2(3.78,2.19)]):await finish();return
 if not await garden_open(garden,0):await finish();return
 await record("actual-seed-panel")
 var panel:Control=hud.root.get_node_or_null("CourtyardFlowers")
 if not await click_named(panel,"Sow_daisy"):await finish();return
 check(flower.phase(0)==1 and farm.seeds==before_seed-1,"actual UI click sows and debits once")
 key(KEY_ESCAPE);await settle(3)
 check(field.first_person.active and not hud.modal_open(),"Esc closes flower panel, not selected view")
 field.first_person.resume_pointer()
 await aim_world(garden.offerings()[0].point)
 await record("real-seedling")
 farm.active_seconds+=90.;flower.tick();await settle(4)
 await record("real-mature-flower")
 if not await garden_open(garden,0):await finish();return
 if not await click_named(panel,"PickFlowers"):await finish();return
 key(KEY_ESCAPE);await settle(3);field.first_person.resume_pointer()
 check(flower.phase(0)==0 and flower.state().stems.daisy==1,"actual harvested bouquet")
 # Stand off the outer side of the bed, fully away from the trellis.
 stand_at(Vector2(1.32,3.87))
 if not await garden_open(garden,6):await finish();return
 if not await click_named(panel,"Arrange_daisy"):await finish();return
 key(KEY_ESCAPE);await settle(3);field.first_person.resume_pointer()
 check(flower.state().displays[0]=="daisy" and flower.state().stems.daisy==0 and field.first_person.active,"actual chosen vase consumes one picked bouquet, preserves view")
 await aim_world(garden.offerings().filter(func(item):return item.id==6)[0].point)
 await record("chosen-flower-arrangement")
 stand_at(Vector2(1.31,2.78))
 if not await garden_open(garden,8):await finish();return
 if not await click_named(panel,"UpgradeCourtyard"):await finish();return
 if not await click_named(panel,"Frame_stone"):await finish();return
 key(KEY_ESCAPE);await settle(3);field.first_person.resume_pointer()
 check(flower.state().level==2 and flower.unlocked(3) and flower.state().frame=="stone","actual expanded pot model and selectable stone frame")
 await aim_world(garden.offerings().filter(func(item):return item.id==8)[0].point)
 await record("upgraded-flower-pot-court")
 check(farm.yard.nursery.state()==nursery_before,"original flowerhouse unchanged")
 stand_at(Vector2(4.12,2.12))

 # Use the unblocked road to the open front, not a teleport into the seat.
 var walk:Array[Vector2]=[Vector2(4.12,2.12),Vector2(4.12,5.38),Vector2(1.20,5.38),Vector2(-.50,6.36),Vector2(-2.15,6.95)]
 walk.append_array(Court.APPROACH)
 if not await path_walk(walk):await finish();return
 var chair:Node3D=court.seat;var front:Vector3=chair.to_global(Vector3(0.,0.,1.30))
 if not await path_walk([Vector2(front.x,front.z)]):await finish();return
 await aim_world(chair.to_global(Vector3(0.,.60,.12)))
 check(field._interactable.get("kind","")=="yard_rest" and field._interactable.get("id")==field.rest.COURT_SEAT_ID,"actual first-person aim resolves transferred bench")
 key(KEY_E);await settle(5)
 for i in 36:field.step(Vector2.ZERO,1./60.)
 check(field.rest.active(),"actual E sits into the new pond-side garden")
 await record("pond-seat")
 field.rest.stop();field.first_person.sync_camera()
 var roll:int=farm.coins;var prior:Dictionary=farm.yard.cells.duplicate(true)
 var t:=Yard.cell(Garden.BEDS[0].get_center())
 farm.yard.cells[t]="cobble";farm.changed.emit();await settle(3)
 check(not garden.bed_nodes[0].visible and garden.live_rects.size()==5,"player paving safely withholds one planted bed, not other beds")
 check(game.world.grass_material.get_shader_parameter("center_garden_grass_count")==5,"withheld bed also clears its grass mask")
 farm.yard.cells.erase(t);farm.changed.emit();await settle(3)
 check(garden.live_rects.size()==6 and garden.bed_nodes[0].visible,"paving removal restores original garden without economy action")
 # Own the west apple site only; other side remains as a separate garden.
 t=Yard.cell(court.TREE);farm.yard.cells[t]="cobble";farm.changed.emit();await settle(3)
 check(not court.open and not court.west.visible and garden.visible and garden.live_rects.size()==6,"west conflict leaves east beds and ground paths active")
 farm.yard.cells.erase(t);farm.changed.emit();await settle(3)
 check(court.open and court.seat.is_visible_in_tree() and farm.coins==roll and farm.yard.cells==prior,"player ownership restoration changes no balance or original road")
 hud.field_toggle.item_selected.emit(game.PlayView.OVERVIEW);await settle(3)
 key(KEY_F8);await settle(4)
 check(game.desktop_mode and court.is_visible_in_tree() and garden.is_visible_in_tree(),"core garden remains in compact desktop view")
 key(KEY_F8);await settle(4)
 check(not game.desktop_mode and court.is_visible_in_tree() and garden.live_rects.size()==6,"full view returns intact garden")
 check(farm.save_game() and farm.load_game(false,false) and farm.coins==roll and farm.yard.cells==prior,"isolated save roundtrip preserves gameplay data")
 print("RESULT J17_CENTER_GARDEN ",checks-failures,"/",checks)
 await finish()

func stand_at(p:Vector2)->void:
 field.position=Vector3(p.x,field.floor_height(p),p.y);field.velocity=Vector2.ZERO;field.airborne=false
 field.avatar.reset_feet();field.step(Vector2.ZERO,1./60.);field.first_person.sync_camera()


func garden_open(garden:Node3D,id:int)->bool:
 var offers:Array=garden.offerings().filter(func(item):return item.id==id)
 if not checked(offers.size()==1,"visible real flower target %d"%id):return false
 field.first_person.resume_pointer()
 await aim_world(offers[0].point)
 if not checked(field._interactable.get("kind")=="court_flower" and field._interactable.get("id")==id,"actual aimed flower target %d; got %s"%[id,field._interactable]):return false
 key(KEY_E);await settle(4)
 var panel:Control=hud.root.get_node_or_null("CourtyardFlowers")
 return checked(is_instance_valid(panel) and panel.visible and hud.modal_open() and field.first_person.active,"normal flower interaction modal preserves first person")
