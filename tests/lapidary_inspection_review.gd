extends SceneTree
# Genuine world mesh; full-size/compact folio and all six persisted cut faces.
# No sample camera, synthetic crop, or player save participates in this check.
var count:=0
var fail:=0
var photos:=false
var output:String
var farm:Node
var station:Node3D
var desk:CanvasLayer
var walk:Node3D

func _initialize()->void:
 print("K35_INSPECTION_PID ",OS.get_process_id())
 create_timer(115.).timeout.connect(func():quit(90))
 call_deferred("run")

func expect(ok:bool,msg:String)->bool:
 count+=1
 if not ok:fail+=1;push_error("INSPECT_FAIL "+msg)
 return ok

func frames(n:int)->void:
 for i in n:await process_frame

func save_frame(label:String)->void:
 if not photos:return
 await frames(5)
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(not image.is_empty() and image.save_webp(output.path_join(label+".webp"),false,.92)==OK,"capture "+label)

func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 photos=DisplayServer.get_name()!="headless";output=OS.get_environment("FARM_QA_IMAGE_DIR")
 if photos and (output.is_empty() or not DirAccess.dir_exists_absolute(output)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.weather="sun";farm.weather_mode="sun";farm.minute=730.;farm.coins=300
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 if not game.field_control.active:game.toggle_field_mode()
 station=game.world.lapidary_workshop;walk=game.field_control;desk=walk.lapidary_desk
 walk.position=station.approach_point();walk.avatar.reset_feet();walk.step(Vector2.ZERO,1./60.)
 walk.interact()
 if not expect(desk.is_open(),"real E at workshop"):quit(4);return
 station.set_inspect_focus(true)
 expect(not station.has_inspect_focus(),"unowned sample cannot be examined")
 var center:Vector3=station.to_global(Vector3(.98,1.075,.26)+Vector3(0,.61,.79).normalized()*.006)
 var right:Vector3=station.to_global(Vector3(1.13,1.075,.26)+Vector3(0,.61,.79).normalized()*.006)
 for lot:String in ["dew","apricot","violet"]:
  for face:String in ["along","across"]:
   var key:=lot+"-"+face
   expect(farm.lapidary.buy(lot),"buy "+key);desk._refresh()
   station.set_inspect_focus(true);expect(not station.has_inspect_focus(),"rough cannot be magnified")
   expect(farm.lapidary.cut(face),"commit "+key);desk._refresh()
   var cam:Camera3D=root.get_camera_3d()
   var pose:=cam.transform;var fov:=cam.fov
   var entry:Dictionary=farm.lapidary.snapshot()
   var funds:int=farm.coins
   var pre:=cam.unproject_position(center).distance_to(cam.unproject_position(right))
   if station.has_active_cut_preview():station.finish_cut_preview()
   if key=="dew-across":await save_frame("03a-inspection-overview")
   desk._inspect.pressed.emit()
   var post:=cam.unproject_position(center).distance_to(cam.unproject_position(right))
   expect(root.get_camera_3d()==cam and station.has_inspect_focus(),"same live camera "+key)
   expect(post>pre*2.,"actual engraved space magnified "+key)
   for size:Vector2i in [Vector2i(900,600),Vector2i(1280,800)]:
    root.size=size;await frames(3)
    var xy:=cam.unproject_position(center)
    var card:PanelContainer=desk.get_node("LapidaryInputShield/LapidaryFieldNotes")
    var edge:=cam.unproject_position(right)
    expect(xy.x>80 and edge.x<card.get_global_rect().position.x-10. and absf(xy.y/root.get_visible_rect().size.y-.50)<.08,"inside exposed frame "+str(size)+" "+key)
    print("K35_INSPECT_GEOMETRY ",key," ",size," center=",xy," +0.15m=",edge," card=",card.get_global_rect().position.x," factor=",post/pre)
    if size.x==1280:await save_frame("03b-inspection-"+key)
   station.set_inspect_focus(false)
   expect(not station.has_inspect_focus() and cam.transform.is_equal_approx(pose) and is_equal_approx(cam.fov,fov),"exact full view restore")
   station.set_inspect_focus(true)
   expect(entry==farm.lapidary.snapshot() and funds==farm.coins,"no observation finance or album writes")
   if key=="violet-along":
    var prior:Camera3D=station.return_lens
    desk.close();await frames(2)
    expect(root.get_camera_3d()==prior and not station.has_inspect_focus(),"closing during inspection restores walk and state")
    walk.interact()
    expect(desk.is_open() and not station.has_inspect_focus(),"resume cut as normal, not auto zoomed")
    station.set_inspect_focus(true)
   desk._identify.pressed.emit()
   expect(farm.lapidary.snapshot().album.get(lot,{}).has(face) and desk._choices.visible and not desk._buy.visible,"archive once "+key)
   var archived:Vector3=station.to_global(Vector3(1.32,1.62,-.60)+Vector3(0,.61,.79).normalized()*.006)
   var projected:=root.get_camera_3d().unproject_position(archived)/root.get_visible_rect().size
   expect(projected.x>.15 and projected.x<.49 and absf(projected.y-.5)<.08 and station.cabinet_piece.get_child_count()>0,"only real shelf specimen in frame")
   if key=="dew-across":await save_frame("04a-shelf-close-read")
   expect(not station.has_inspect_focus() and not farm.lapidary.appraise(),"no repeated receipt and view restored")
   (desk._choices.get_child(0) as Button).pressed.emit()
 desk.close()
 print("K35_INSPECTION_RESULT ",count-fail,"/",count)
 quit(1 if fail else 0)
