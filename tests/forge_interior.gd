extends SceneTree

# 启动桌面农场.cmd --script res://tests/forge_interior.gd -- --test --save-dir=<empty> --room-stills
# Geometry and camera checks. The menu itself is covered by forge_ui.
var checks:=0
var errors:=0
var farm: Node
var shop: Node3D
var station: CanvasLayer

func _initialize() -> void:
 print("INTERIOR_PID ",OS.get_process_id())
 create_timer(95.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  errors+=1
  push_error(label)

func _settle() -> void:
 await create_timer(.52).timeout
 for i in 5:await process_frame

func _composition(view: int,points: Array) -> void:
 shop.frame_interior(view)
 await _settle()
 var cam: Camera3D=shop.camera
 var size:=root.get_visible_rect().size
 check(cam.is_current() and not shop._roof.visible and shop.get_node("WorkshopJoinery").is_visible_in_tree(),"use live room and hide roof")
 for p in points:
  var at: Vector3=shop.to_global(p)
  var uv:=cam.unproject_position(at)/size
  print("ROOM_LENS ",view," ",p," ",uv)
  check(not cam.is_position_behind(at) and Rect2(.04,.025,.92,.817).has_point(uv),"not under tour controls "+str(p))
 if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--room-stills"):return
 for i in 16:await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 var file: String=farm.save_dir.path_join("room_%d_%d.png"%[root.size.x,view])
 check(frame.get_size()==root.size and frame.save_png(file)==OK,"real viewport screenshot")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 var folder: String=farm.save_dir
 if not farm.test_mode or not args.has("--save-dir="+folder) or not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder) or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():
  push_error("Use --test with an empty absolute --save-dir.")
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900)
 seed(4233)
 farm.new_farm()
 farm.muted=true
 farm.minute=672.
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 if game.field_control.active:game.toggle_field_mode()
 station=game.forge_station
 shop=game.world.forge_workshop
 var dressing:=shop.get_node("WorkshopJoinery") as MeshInstance3D
 var arrays:=dressing.mesh.surface_get_arrays(0)
 var verts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var collapsed:=0
 for i in range(0,indices.size(),3):
  var a:=verts[indices[i]]
  var b:=verts[indices[i+1]]
  var c:=verts[indices[i+2]]
  if (b-a).cross(c-a).length_squared()<1.e-16:collapsed+=1
 print("ROOM_GEOMETRY ",indices.size()/3," triangles, ",collapsed," collapsed")
 check(collapsed==0 and dressing.mesh.get_surface_count()==1 and indices.size()<18000,"one bounded non-degenerate batch")
 var box:=dressing.get_aabb()
 check(box.position.y>=shop.FLOOR_Y-.001 and box.end.y<2.40 and box.position.z>=shop.BACK_WALL,"within shop floor and eaves")
 var at_rest: Vector3=shop.camera.position
 shop.frame_interior(1)
 await process_frame
 check(not shop.camera.is_current() and shop.camera.position==at_rest,"tour inactive outside station")
 var solids: Array=shop.solid_rects(.2)
 check(station.enter(true),"enter from observation")
 var snapshot: Dictionary=farm.smithy.draft(farm).duplicate(true)
 var cash: int=farm.coins
 station.screen.hide()
 for size in [Vector2i(1440,900),Vector2i(900,600)]:
  root.size=size
  await _settle()
  await _composition(0,[Vector3(-2.76,1.78,-1.61),Vector3(2.86,2.,-1.65),Vector3(-2.68,.50,2.06),Vector3(2.72,.92,1.92),Vector3(0,.10,1.49)])
  await _composition(1,[Vector3(-2.74,.83,-.10),Vector3(-2.73,1.,.98),Vector3(-2.38,.28,.03)])
  await _composition(2,[Vector3(2.57,.85,-.42),Vector3(2.67,.80,.64),Vector3(2.73,1.,.13)])
 shop.frame_interior(1)
 await process_frame
 shop.frame_interior(0)
 shop.frame_workbench()
 await _settle()
 check(shop.camera.position.is_equal_approx(shop.CLOSE_VIEW) and shop._camera_aim.is_equal_approx(shop.SIGHT),"latest request owns lens")
 check(farm.coins==cash and farm.smithy.draft(farm)==snapshot and shop.solid_rects(.2)==solids,"no charge, draft change or added barriers")
 station.screen.show()
 shop.frame_interior(2)
 await process_frame
 station.leave()
 await _settle()
 check(not station.active and game.world.camera.is_current() and shop._roof.visible,"return camera and roof on interrupted tour")
 print("FORGE_INTERIOR ",checks-errors,"/",checks)
 quit(int(errors>0))
