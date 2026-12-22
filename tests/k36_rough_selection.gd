extends "res://tests/k35_lapidary_visit.gd"
## Real input, one physical rough only. Native private framebuffer + disposable save.
const Rocks:=preload("res://scripts/lapidary_domain.gd")
func _initialize()->void:
 print("K36_SELECT_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func done()->void:
 print("RESULT K36_ROUGH_SELECTION ",checks-failures,"/",checks," pid=",OS.get_process_id())
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func examine(station:Node3D, desk:Node, lot:String)->void:
 var camera:=root.get_camera_3d()
 var card:=node(desk,"LapidaryFieldNotes")
 var world_area:=Rect2(Vector2.ZERO,Vector2(bounds(card).position.x,root.get_visible_rect().size.y)).grow(-12.)
 check(not station.has_inspect_focus() and not station.sample.get_children().is_empty() and station.live_piece.get_child_count()==0,"one tray sample, not a purchased or cut stone")
 var marks:=PackedVector2Array()
 var vertices:=0
 var clipped:=0
 var low:=Vector2(INF,INF);var high:=Vector2(-INF,-INF)
 for mesh:MeshInstance3D in station.sample.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null or not mesh.is_visible_in_tree():continue
  for s in mesh.mesh.get_surface_count():
   var points:PackedVector3Array=mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
   for point:Vector3 in points:
    var xyz:=mesh.to_global(point)
    var xy:=camera.unproject_position(xyz)
    marks.append(xy)
    vertices+=1
    if camera.is_position_behind(xyz) or not world_area.has_point(xy):clipped+=1
    low=low.min(xy);high=high.max(xy)
 check(vertices>10 and clipped==0,"all "+lot+" actual skin vertices are clear of folio and screen edges")
 var source_size:=root.get_visible_rect().size
 var pixels:=(high-low)*Vector2(root.size)/source_size
 print("K36_ROUGH_BOUNDS ",lot," ",root.size," ",pixels," center ",(high+low)*.5/source_size)
 check(pixels.x>=float(root.size.y)*.46 and pixels.x<=float(root.size.y)*.76,"actual rough width is 46..76 percent of window height for fair comparison")
 # Projected bounds alone cannot catch intervening trim. Count real visible
 # fragments by temporarily hiding this sample in the exact same native frame.
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  var front:=root.get_texture().get_image()
  station.sample.hide();await settle(5);await RenderingServer.frame_post_draw
  var empty:=root.get_texture().get_image()
  station.sample.show();await settle(5);await RenderingServer.frame_post_draw
  var pt:=Vector2i((low*Vector2(root.size)/source_size).floor())
  var rect:=Rect2i(pt,Vector2i(pixels.ceil())).intersection(Rect2i(Vector2i.ZERO,front.get_size()))
  var frame_scale:=Vector2(root.size)/source_size
  var outline:=Geometry2D.convex_hull(marks)
  var touched:=0;var all:=0
  var inside:=0;var visible_skin:=0
  for y in range(rect.position.y,rect.end.y,3):
   for x in range(rect.position.x,rect.end.x,3):
    var first:=front.get_pixel(x,y);var other:=empty.get_pixel(x,y)
    var changed:=absf(first.r-other.r)+absf(first.g-other.g)+absf(first.b-other.b)>.09
    if changed:touched+=1
    if Geometry2D.is_point_in_polygon(Vector2(x,y)/frame_scale,outline):
     inside+=1
     if changed:visible_skin+=1
    all+=1
  var fraction:=float(touched)/maxi(all,1)
  var visible_fraction:=float(visible_skin)/maxi(inside,1)
  print("K36_VISIBLE_SKIN ",lot," ",root.size," fraction=",fraction," of convex outline=",visible_fraction," area_sample=",all)
  check(visible_fraction>.90,"more than 90% of projected rough outline actually visible in full-frame comparison "+lot)
  check(fraction>.43,"native stone fragments cover at least 43% of enclosing box with no obstructing signage")
 for k:String in Rocks.LOT_ORDER:
  var b:=node(desk,"Lot"+k.capitalize()) as Button
  check(b.is_visible_in_tree() and b.text.contains(Rocks.LOTS[k].name) and b.text.contains(str(Rocks.LOTS[k].cost)+" 金币") and bounds(card).encloses(bounds(b)),"full labelled price without selecting "+k)
 check(desk._story.text.contains(Rocks.LOTS[lot].seam),"outer skin description tracks physical lot "+lot)
 for f:String in Rocks.FACES:
  var gem:Array=Rocks.LOTS[lot][f]
  check(not visible_text(desk).contains(gem[0]) and not visible_text(desk).contains(gem[3]),"no exact result or grade to buy "+lot+f)

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 pictures=flags.has("--k36-selection-photos");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=120;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;await settle(4)
 var station:=game.world.find_child("LapidaryWorkshop",true,false) as Node3D
 if not checked(is_instance_valid(station) and station.placed,"workshop exists"):await done();return
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 if not await enter_station(station):await done();return
 var desk:Node=field.lapidary_desk
 var before:Dictionary=farm.lapidary.snapshot()
 var wallet:int=farm.coins
 var disk:=save_bytes()
 for size:Vector2i in [Vector2i(1280,800),Vector2i(900,600)]:
  root.size=size;await settle(5)
  if not await click_named(desk,"LotDew"):await done();return
  var pose:=root.get_camera_3d().global_transform
  for k:String in Rocks.LOT_ORDER:
   if k!="dew":key(KEY_RIGHT);await settle(4)
   check(desk._lot==k,"focused next selection changes actual model")
   check(root.get_camera_3d().global_transform.is_equal_approx(pose),"same lens for all lots")
   await examine(station,desk,k)
   await shot("select-"+str(size.x)+"-"+k)
  key(KEY_RIGHT);await settle(3)
  check(desk._lot=="dew","wrap right to first")
  key(KEY_LEFT);await settle(3)
  check(desk._lot=="violet","wrap left to last")
 check(farm.lapidary.snapshot()==before and farm.coins==wallet and save_bytes()==disk,"browsing, arrows, size changes never write or charge")
 if not await click_named(desk,"BuyStone"):await done();return
 check(farm.coins==wallet-20 and farm.lapidary.snapshot().lot=="violet","explicit printed violet price charged once")
 if not await click_named(desk,"FaceAlong"):await done();return
 var cut:=node(desk,"CutStone") as Button
 cut.grab_focus();await settle(2)
 var ev:=InputEventKey.new();ev.keycode=KEY_RIGHT;ev.pressed=true;root.push_input(ev,true)
 await create_timer(1.3).timeout
 ev=ev.duplicate() as InputEventKey;ev.pressed=false;root.push_input(ev,true);await settle(3)
 check(farm.lapidary.snapshot().phase=="cut","selector arrows do not steal manual stroke")
 if not await click_named(desk,"AppraiseStone"):await done();return
 check(desk._phase.text.begins_with("04") and not node(desk,"BuyStone").is_visible_in_tree() and desk._choices.is_visible_in_tree(),"certificate stable, real tickets present, no live buy")
 var after:Dictionary=farm.lapidary.snapshot()
 disk=save_bytes()
 desk._buy.pressed.emit()
 await settle(4)
 check(desk._phase.text.begins_with("04") and disk==save_bytes() and after==farm.lapidary.snapshot(),"stale buy cannot repurchase from certificate")
 await shot("select-900-certificate")
 if not await click_named(desk,"LotApricot"):await done();return
 check(desk._phase.text.begins_with("01") and desk._lot=="apricot" and not desk._notice.visible and desk._buy.visible,"direct next choice opens exactly selected rough without turn-page click")
 check(farm.coins==wallet-20 and after==farm.lapidary.snapshot() and disk==save_bytes(),"choosing after appraisal never purchases")
 await done()
