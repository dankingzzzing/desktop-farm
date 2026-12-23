extends "res://tests/lapidary_street_native.gd"
## Intersection of the team's collection annex and the original farm's road &
## outdoor pickup bay. Actual walk & interaction; no teleport from the entrance
## to the shelf, no removing body/collider or bypassing height / range tests.
const Layout=preload("res://scripts/ranch_layout.gd")
var smith:Node3D
func _initialize()->void:
 print("J10_ANNEX_PID ",OS.get_process_id());create_timer(95.).timeout.connect(func():quit(90));call_deferred("run")
func on_floor(x:float,z:float)->Vector2:
 var w:=smith.to_global(Vector3(x,.09,z));return Vector2(w.x,w.z)
func finish()->void:
 print("RESULT J10_ANNEX ",checks-failures,"/",checks)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame;quit(int(failures>0))
func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.weather_mode="sun";farm.weather="sun";farm.minute=760.;farm.coins=1024
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;smith=game.world.forge_workshop
 var gallery:Node3D=smith.collection_wall
 var area:Rect2=Layout.FORGE_GALLERY_BOUNDS
 var truck_bay:=Rect2(Layout.PICKUP-Layout.PICKUP_HALF,Layout.PICKUP_HALF*2.)
 var field_rect:Rect2=game.world.buildings.footprint("farm")
 print("J10_ANNEX_BOUNDS ",area," pickup=",truck_bay," field=",field_rect)
 check(not area.grow(.25).intersects(truck_bay) and not area.grow(.22).intersects(field_rect),"north gallery leaves native truck bay and crop fence clear")
 if not field.active:key(KEY_F7);await settle(5)
 if not field.first_person.active:key(KEY_C);await settle(5)
 if not await path_walk([Vector2(-.5,10.7),Vector2(-.5,13.7),Vector2(-.5,18.64),Vector2(7.57,18.64),Vector2(7.57,14.45),on_floor(0.,4.20),on_floor(0.,.91),on_floor(-2.6,.91),on_floor(-3.9,.91)]):await finish();return
 check(gallery.mounts.size()==6 and field.first_person.active,"north doorway physically reached in player view; six real mounts")
 for i in gallery.mounts.size():
  # Full-sized articles sit on full-sized mounts even though the room's plan changed.
  var m:Node3D=gallery.mounts[i]
  check(m.global_basis.get_scale().is_equal_approx(Vector3.ONE),"undistorted mount "+str(i+1))
  var target:Vector3=m.position+gallery._inward(i)*1.10
  if not await path_walk([on_floor(target.x,target.z)]):await finish();return
  await aim_world(m.global_position)
  var item:Dictionary=field._interactable
  if not checked(item.get("kind","")=="collection" and int(item.get("id",-1))==i,"player aim selects exact slot "+str(i+1)+" "+str(item.get("id","none"))):await finish();return
  key(KEY_E);await settle(5)
  if not checked(field.collection_open() and field.collection_ui.slot==i,"E opens actual collection browser for slot "+str(i+1)):await finish();return
  key(KEY_ESCAPE);await settle(4);check(not field.collection_open() and field.first_person.active,"Esc restores player camera")
 if not await path_walk([on_floor(-4.25,.90),on_floor(-2.60,.90),on_floor(0.,.90),on_floor(0.,4.2),Vector2(7.55,15.1),Vector2(7.55,21.58),Vector2(8.60,21.58)]):await finish();return
 check(farm.coins==1024 and farm.save_game() and farm.load_game(false,false) and farm.coins==1024,"walking and inspecting all racks changes no wallet; stable save")
 await audit_roof()
 await finish()
func audit_roof()->void:
 farm.weather="rain";farm.weather_mode="rain";farm.paused=false
 for i in 125:game.weather_fx.tick(.1)
 var roof:MeshInstance3D=smith.find_child("ForgeRoof_Art",true,false) as MeshInstance3D
 if not checked(is_instance_valid(roof),"actual imported mixed 15-surface roof"):return
 var under:=PackedVector3Array();var wettable:=0;var untouched:=0
 for j in roof.mesh.get_surface_count():
  var raw:=roof.mesh.surface_get_material(j) as StandardMaterial3D
  var active:=roof.get_active_material(j) as StandardMaterial3D
  var name_:String=raw.resource_name
  if name_ in ["tile0","tile1","tile2","tile3","tile4","tile5","ridge"]:
   check(active!=raw and active.has_meta("wx_dry") and active.roughness<raw.roughness-.05,"dedicated roof coating "+name_);wettable+=1
  else:
   check(active==raw and not active.has_meta("wx_dry"),"uncoated structural material "+name_);untouched+=1
  if name_=="under":
   var arrays:=roof.mesh.surface_get_arrays(j);var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   for ix in arrays[Mesh.ARRAY_INDEX]:under.append(roof.to_global(verts[ix]))
 check(wettable==7 and untouched==8 and not under.is_empty(),"only seven exterior clay/ridge surfaces wettable, eight intact")
 var largest:=0.;var count:=0
 for e:Dictionary in game.weather_fx.roof_drips.edges:
  if e.role!="j8_forge":continue
  var a:Vector3=e.anchor.to_global(e.local_a);var z:Vector3=e.anchor.to_global(e.local_b);count+=1
  for part in 9:
   var at:=a.lerp(z,part/8.);var gap:=INF
   for i in range(0,under.size(),3):
    for edge in 3:
     var p:=under[i+edge];var q:=under[i+(edge+1)%3]
     gap=minf(gap,at.distance_to(Geometry3D.get_closest_point_to_segment(at,p,q)))
   largest=maxf(largest,gap)
 print("J10_FORGE_EAVES measured lines=",count," worst distance m=",largest)
 check(count>=2 and largest<.14,"measured eaves follow structural roof triangle edges")
 farm.weather="sun";farm.weather_mode="sun"
 for i in 80:game.weather_fx.tick(1.)
 for j in roof.mesh.get_surface_count():
  var raw:=roof.mesh.surface_get_material(j) as StandardMaterial3D;var active:=roof.get_active_material(j) as StandardMaterial3D
  if active!=raw:check(is_equal_approx(active.roughness,raw.roughness),"surface dries to authored roughness "+raw.resource_name)
