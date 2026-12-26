extends SceneTree
## Literal game HUD and camera only. --camera-stills is for a private native desktop.
## For old-commit comparisons use the same placements and --camera-baseline; source
## of truth for intersections is the actual mesh picker, never the orbit guard.
const Layout=preload("res://scripts/ranch_layout.gd")
const Pick=preload("res://scripts/prop_picker.gd")
var game:Node3D
var farm:Node
var field:Node3D
var lens:Camera3D
var faults:=0
var checks:=0
var baseline:=false
var stills:=false

func _initialize()->void:
 create_timer(210.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:faults+=1;push_error("J20_CAMERA_FAIL "+label)
 else:print("J20_CAMERA_OK ",label)

func snap(label:String)->void:
 if not stills:return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,"saved "+label)

func stand(xz:Vector2,yaw:float)->void:
 field.position=Vector3(xz.x,field.floor_height(xz),xz.y)
 field.velocity=Vector2.ZERO;field.avatar.reset_feet()
 field._follow_y=field.position.y
 field.step(Vector2.ZERO,.001)
 game._pan=Vector3.ZERO
 game._camera_yaw=yaw;game._camera_pitch=29.;game._camera_size=field.FOLLOW_SIZE
 game._update_camera()
 field._update_prompt()

func clearance(building:Node3D,start:Vector3,goal:Vector3)->float:
 var d:=goal-start
 if d.length()<.001:return INF
 return Pick.distance(building,start,d.normalized())-d.length()

func check_shell(building:Node3D,label:String)->void:
 var pivot:Vector3=game._camera_target
 var up:=deg_to_rad(game._camera_pitch)
 var yaw:=deg_to_rad(game._camera_yaw)
 var back:=Vector3(sin(yaw)*cos(up),sin(up),cos(yaw)*cos(up))
 var wanted:float=game._camera_size*.5/tan(deg_to_rad(Layout.VIEW_FOV*.5))
 var first_hit:=Pick.distance(building,pivot,back)
 var actual:=pivot.distance_to(lens.global_position)
 print("J20_ORBIT_METRES ",label," requested=",wanted," first_triangle=",first_hit," actual=",actual)
 check(first_hit<wanted-.10,label+" back wall or roof actually crosses authored orbit")
 if not baseline:
  check(clearance(building,pivot,lens.global_position)>.12,label+" camera ends in front of real triangles")
  check(actual>1.05 and actual<wanted-.15,label+" shortens boom but leaves farmer visible")
  var pixel:=lens.unproject_position(field.global_position+Vector3.UP*.65)
  check(Rect2(Vector2.ZERO,root.get_visible_rect().size).has_point(pixel),label+" farmer remains on screen")
 await snap(label)

func menu(index:int)->void:
 game.hud.field_toggle.item_selected.emit(index)

func field_corners()->void:
 var frame:=root.get_visible_rect().size
 var bounds:=Rect2()
 var first:=true
 for sec in Layout.FIELD_SECTIONS.size():
  var r:Rect2=game.world.buildings.translated_rect(Layout.field_building(sec),Layout.field_rect(sec))
  for x:float in [r.position.x,r.end.x]:
   for z:float in [r.position.y,r.end.y]:
    var base:float=game.world.walk_height_at(x,z)
    for h:float in [base,base+1.20]:
     var p:=lens.unproject_position(Vector3(x,h,z))/frame
     if first:bounds=Rect2(p,Vector2.ZERO);first=false
     else:bounds=bounds.expand(p)
 print("J20_FIELD_SCREEN_FRACTION ",frame," bounds=",bounds)
 if not baseline:
  check(Rect2(.085,.13,.83,.74).encloses(bounds),"all six fences & crop tops inside safe frame at "+str(frame))
  check(bounds.size.x>.43 or bounds.size.y>.65,"actual field fills canvas without wide empty borders")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 baseline=args.has("--camera-baseline");stills=args.has("--camera-stills") and DisplayServer.get_name()!="headless"
 preload("res://tests/established_farm.gd").prepare(farm)
 for key:String in ["house","warehouse","kitchen","fields"]:farm.construction.data().levels[key]=farm.construction.max_level(key)
 while farm.plots.size()<Layout.MAX_PLOTS:
  var plot:Dictionary={"crop":"","progress":0.,"watered":false}
  farm.cultivation.upgrade(plot,farm.plots.size());farm.plots.append(plot)
 farm.muted=true;farm.minute=590.;farm.weather="sun";farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control;lens=game.world.camera
 await process_frame
 game.set_process(false)
 check(game.selected_view==game.PlayView.THIRD and not field.first_person.active,"shipping third-person selector starts")
 var house:Node3D=game.world.get_node("Farmhouse")
 var box:AABB=game.world._geometry_bounds(house)
 stand(Vector2(box.get_center().x,box.end.z+1.45),180.)
 await check_shell(house,"01-doorstep-follow")
 # Orbit across the corner with easing: no skipped intermediate frame may
 # cross the visible house even if the start and end orientations are unobstructed.
 var unsafe:=0
 for deg in range(135,229,4):
  game._camera_yaw=float(deg)
  game._ease_camera(1./60.)
  if clearance(house,game._camera_target,lens.global_position)<-.01:unsafe+=1
 if not baseline:check(unsafe==0,"24 interpolated corner frames reach farmer before any opaque triangle")
 var store:Node3D=game.world.get_node("FarmWarehouse")
 box=game.world._geometry_bounds(store)
 stand(Vector2(box.get_center().x,box.end.z+1.45),180.)
 await check_shell(store,"02-warehouse-follow")
 var kit:Node3D=game.world.kitchen
 # East-facing storefront, open in front. Aim back at the actual rear/shell
 # geometry rather than using the kitchen's large rectangle as an obstacle.
 # The original longer, higher approach ray could exit through the
 # opening above the rear wall. Plant the farmer on the real working deck
 # and use the supported 20-degree orbit so it must meet the opaque board.
 var at:Vector3=kit.to_global(Vector3(.55,0.,1.30))
 stand(Vector2(at.x,at.z),-90.)
 game._camera_pitch=20.;game._update_camera()
 await check_shell(kit._shell,"03-kitchen-follow")
 # After walking into a clear plot the original requested zoom must return.
 stand(Vector2(21.,7.),0.)
 var free_dist:=lens.global_position.distance_to(game._camera_target)
 check(absf(free_dist-field.FOLLOW_SIZE*.5/tan(deg_to_rad(Layout.VIEW_FOV*.5)))<.005,"unobstructed field restores user zoom")
 if not baseline:
  game._camera_size=field.FOLLOW_SIZE+2.
  var expected:float=game._camera_size*.5/tan(deg_to_rad(Layout.VIEW_FOV*.5))
  game._ease_camera(1./60.)
  var recovery:float=(lens.global_position.distance_to(game._camera_target)-free_dist)/(expected-free_dist)
  check(recovery>.10 and recovery<.16,"wall exit/zoom extension advances smoothly, not in one jump")
 menu(game.PlayView.FIRST)
 var walk=field.first_person
 game._camera_yaw=-13.;walk.pitch=3.;game._update_camera()
 var pose:=lens.global_transform
 for i in 45:walk.sync_camera()
 check(game.selected_view==game.PlayView.FIRST and walk.active and is_equal_approx(lens.fov,63.) and absf(lens.global_position.y-field.global_position.y-1.12)<.002,"true eye preserved independent of third-person shortening")
 check(lens.global_transform.is_equal_approx(pose),"idle eye has zero drift")
 # Normal first-person travel is not silently reframed by third-person guard.
 at=kit.to_global(Vector3(.52,0.,2.28))
 stand(Vector2(at.x,at.z),90.)
 walk.pitch=5.;game._update_camera()
 await snap("04-first-person")
 game.set_view(2)
 check(game.selected_view==game.PlayView.FIRST and walk.active,"farm preset cannot steal first person")
 menu(game.PlayView.OVERVIEW)
 for px:Vector2i in [Vector2i(1440,900),Vector2i(960,720)]:
  root.size=px
  await process_frame;await process_frame
  game.set_view(2)
  check(game.selected_view==game.PlayView.OVERVIEW and not field.active,"field preset is an overview only")
  field_corners()
  await snap("05-six-fields-"+str(px.x))
 print("J20_CAMERA ",checks-faults,"/",checks," baseline=",baseline)
 quit(int(faults>0))
