extends "res://tests/farm_native_route.gd"
const P:=Vector2(2.50,12.15)
func _initialize()->void:
 print("J88_COURT_PID ",OS.get_process_id())
 create_timer(165.).timeout.connect(func():quit(90))
 call_deferred("run")
func finish()->void:
 print("RESULT J88_COURT ",checks-failures,"/",checks," captures=",stages)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame;quit(int(failures>0))
func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 pictures=flags.has("--shots");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or DisplayServer.get_name()=="headless"):quit(3);return
 prefix="J88-";root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 var net:Node3D=game.world.service_roads;var court:Node3D=net.yard
 if not checked(is_instance_valid(court) and court.garden.is_visible_in_tree() and court.desk.is_visible_in_tree(),"real court built on unoccupied meadow"):await finish();return
 check(court.garden.find_children("*","MeshInstance3D",true,false).size()>=7,"one real planted trough by the dispatch stand, no oval island")
 for r:Rect2 in [court.FURNITURE,court.BED]:
  for corner:Vector2 in [r.position,r.end,Vector2(r.position.x,r.end.y),Vector2(r.end.x,r.position.y),r.get_center()]:
   check(net.edge(corner)>.05,"desk/garden boundary keeps road unobstructed: "+str(corner))
 var closest:=999.;var highest:=0.;var measured:=0
 for cluster:MeshInstance3D in court.garden.find_children("*","MeshInstance3D",true,false):
  for surface_id in cluster.mesh.get_surface_count():
   var v:PackedVector3Array=cluster.mesh.surface_get_arrays(surface_id)[Mesh.ARRAY_VERTEX]
   for local:Vector3 in v:
    var p1:=cluster.global_transform*local;closest=minf(closest,net.edge(Vector2(p1.x,p1.z)))
    highest=maxf(highest,p1.y-game.world.height_at(p1.x,p1.z));measured+=1
 print("J88_GARDEN_GEO vertices=",measured," closest_to_pavement_m=",closest," tallest_m=",highest)
 check(measured>100 and closest>.05 and highest<1.30,"all actual planted/stone mesh vertices clear pavement and preserve views")
 var crop0:int=farm.inventory.get("tomato",0)
 if crop0==0:farm.lots.add("tomato",3,{});farm.changed.emit()
 check(court.packages.visible,"actual shippable stock is on writing pallet")
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 var initial:=Vector2(1.15,11.0)
 field.position=Vector3(initial.x,field.floor_height(initial),initial.y);field.velocity=Vector2.ZERO;field.airborne=false
 field.avatar.reset_feet();field.step(Vector2.ZERO,1./60.);field.first_person.sync_camera()
 if not await path_walk([Vector2(1.6,11.8)]):await finish();return
 var target:Vector3=court.note.global_position
 await aim_world(target)
 if not checked(field._interactable.get("kind")=="freight_counter" and field.first_person.active,"mouse look actually selects the writing slip from road shoulder"):await finish();return
 await record("manifest-from-road")
 var wallet:int=farm.coins;var quote:Dictionary=farm.pickup.preview_bulk();var previous:Dictionary=farm.inventory.duplicate(true)
 key(KEY_E);await settle(6)
 if not checked(hud.shop.visible and hud._shop_tab==2,"E opens real existing dispatch panel without sending anything"):await finish();return
 check(wallet==farm.coins and previous==farm.inventory and farm.delivery.is_empty(),"inspection never charges the estate")
 var btn:Button=hud.shop.find_child("WarehouseDispatch",true,false)
 if not checked(is_instance_valid(btn) and not btn.disabled,"live stock and fuel allow a real dispatch"):await finish();return
 btn.pressed.emit();await settle(4)
 var order:Dictionary=farm.delivery.duplicate(true)
 if not checked(not order.is_empty() and order.cargo==quote.cargo and not court.packages.visible,"existing ledger removes goods, creates one manifest and empties visual parcel"):await finish();return
 check(farm.save_game() and farm.load_game(false,false) and not farm.delivery.is_empty(),"in-transit receipt survives isolated save and reload")
 var after_goods:Dictionary=farm.inventory.duplicate(true)
 check(not farm.dispatch_delivery() and farm.inventory==after_goods and farm.coins==wallet,"a second dispatch cannot spend the same cargo")
 farm._advance_delivery(float(farm.delivery.duration)+1.);await settle(3)
 check(farm.coins==wallet+int(order.value) and farm.delivery.is_empty(),"return credits exactly the original signed net amount once")
 key(KEY_ESCAPE);await settle(3)
 var fx:Node3D=game.weather_fx;var eye:=Vector3(.85,2.4,14.55);var look:=Vector3(2.50,.47,12.64)
 await camera_photo("yard-dry",eye,look,65.)
 farm.paused=false;farm.weather="rain";farm.weather_mode="rain"
 for i in 18:fx.tick(1.)
 check(fx.wetness>.92,"shared farm weather storm actually wets estate")
 await camera_photo("yard-rain",eye,look,65.)
 farm.weather="sun";farm.weather_mode="sun";fx.tick(1.)
 check(fx.wetness>0. and fx.wetness<1.,"stopping rain does not instantly dry garden")
 for i in 65:fx.tick(1.)
 check(fx.wetness<.001,"fully dries from same weather signal")
 await camera_photo("freight-overview",Vector3(29,13.8,36),Vector3(17,.1,20),64.)
 var forge:Node3D=game.world.forge_workshop;var spot:Vector3=forge.interaction_point();var approach:Vector3=forge.to_global(Vector3(0,.2,.65))
 var eye0:=spot+Vector3.UP*8.;var ray:=eye0.direction_to(spot)
 check(forge.selection_distance(eye0,ray,99.)<99. and forge.can_use_from(approach),"actual forge selectable in full scene")
 key(KEY_F8);await settle(6)
 check(game.desktop_mode and forge.is_visible_in_tree() and not court.is_visible_in_tree() and court.offering().is_empty() and court.physics_body.collision_layer==0,"compact home keeps its relocated forge; no floating freight pallet, decoration or invisible collider")
 check(forge.selection_distance(eye0,ray,99.)<99. and forge.can_use_from(approach) and game.forge_station.enter(true),"visible homestead forge can actually be selected and entered from compact panorama")
 if game.forge_station.active:game.forge_station.leave();await settle(3)
 await record("compact")
 key(KEY_F8);await settle(6)
 check(not game.desktop_mode and forge.is_visible_in_tree() and court.is_visible_in_tree() and court.physics_body.collision_layer==1 and not court.offering().is_empty(),"full estate restores actual workshop, counter and physics")
 check(forge.can_use_from(approach) and forge.selection_distance(eye0,ray,99.)<99.,"operating and picking restored")
 var prior:Array=farm.progress_data.get("decor",[]).duplicate(true);farm.progress_data.decor=prior.duplicate(true)
 for at:Vector2 in [P,court.BED.get_center()]:farm.progress_data.decor.append({"id":597+farm.progress_data.decor.size(),"key":"crate","x":at.x,"z":at.y,"yaw":.42})
 farm.changed.emit()
 check(not court.desk.visible and not court.garden.visible and court.offering().is_empty() and court.physics_body.collision_layer==0 and net.installed,"furnishings hide only overlapping additions; actual direct lane stays")
 check(farm.save_game() and farm.load_game(false,false) and farm.progress_data.decor.size()==prior.size()+2 and not court.desk.visible and not court.garden.visible,"protected player pieces persist unchanged after reload")
 await finish()
