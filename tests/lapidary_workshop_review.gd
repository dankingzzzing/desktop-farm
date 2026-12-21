extends SceneTree
# Native QA uses a private desktop; headless runs never manufacture photographs.

var n:=0
var fails:=0
var farm:Node
var game:Node3D
var workshop:Node3D
var lens:Camera3D
var output:String
var photos:=false

func _initialize()->void:
 print("K33_BUILD_PID ",OS.get_process_id())
 create_timer(105.).timeout.connect(func():quit(81))
 call_deferred("run")
func ck(ok:bool,label:String)->bool:
 n+=1
 if not ok:fails+=1;push_error("FAIL "+label)
 return ok
func frames(amount:int=4)->void:
 for i in amount:await process_frame
func photo(label:String)->void:
 if not photos:return
 await frames(5)
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 ck(not image.is_empty() and image.save_webp(output.path_join(label+".webp"),true)==OK,"photo "+label)
func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 photos=DisplayServer.get_name()!="headless";output=OS.get_environment("FARM_QA_IMAGE_DIR")
 if photos and (output.is_empty() or not DirAccess.dir_exists_absolute(output)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.weather="sun";farm.weather_mode="sun";farm.minute=730.;farm.coins=500
 root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 workshop=game.world.lapidary_workshop
 if not ck(workshop!=null and workshop.placed,"placed after restore"):quit(4);return
 if not game.field_control.active:game.toggle_field_mode()
 print("K33_SELECTED ",workshop.position," route ",workshop.approach_point())
 ck(workshop.is_near(workshop.approach_point()),"approach accepts")
 ck(not workshop.is_near(workshop.to_global(Vector3(0,0,-1.8))),"back rejected")
 var p:Vector3=workshop.position
 ck(game.world.buildings.yard_space(Vector2(p.x,p.z),.22,false)!="","future construction rejects occupied site")
 ck(workshop.solid_rects().size()==1,"footprint exists")
 ck(workshop.get_node_or_null("Wheel")!=null and workshop.get_node_or_null("MintLens")!=null,"distinct machines")
 var walk:Node3D=game.field_control
 game.hud.hide()
 lens=Camera3D.new();lens.fov=46.;lens.cull_mask=game.world.camera.cull_mask
 game.add_child(lens)
 lens.look_at_from_position(workshop.to_global(Vector3(-3.72,2.65,5.18)),workshop.to_global(Vector3(0,1.15,0)))
 lens.make_current()
 await photo("02-workshop-facade")
 var eye:Vector3=walk.position
 var stand:Vector3=workshop.approach_point()
 walk.position=stand;walk.avatar.reset_feet()
 walk.step(Vector2.ZERO,1./60.)
 var item:Dictionary=walk._nearest_interaction()
 ck(item.get("kind")=="lapidary","walk up gets new interaction")
 walk.interact()
 ck(walk.lapidary_desk.is_open(),"E uses workshop")
 ck(farm.lapidary.buy("dew"),"buy actual stone")
 walk.lapidary_desk._refresh()
 await photo("03-workshop-rough")
 ck(farm.lapidary.cut("across"),"commit actual cut");walk.lapidary_desk._refresh()
 await photo("04-workshop-cut")
 ck(farm.lapidary.appraise(),"appraise actual cut");walk.lapidary_desk._refresh()
 await photo("05-workshop-appraised")
 walk.lapidary_desk.close()
 ck(not walk.lapidary_desk.is_open() and root.get_camera_3d()==lens,"close restores same camera")
 ck(workshop.cabinet_piece.get_child_count()>0 and workshop.live_piece.get_child_count()==0,"persisted specimen on ledge")
 # Each photograph is from an actual receipt; no geometry-only actors or
 # fabricated encyclopedia thumbnails. Dew/across is already in the album.
 var saved:Dictionary=farm.lapidary.snapshot()
 for lot:String in ["dew","apricot","violet"]:
  for face:String in ["along","across"]:
   if saved.album.get(lot,{}).has(face):continue
   ck(farm.lapidary.buy(lot) and farm.lapidary.cut(face),"cut actual "+lot+"/"+face)
   var c:Vector3=workshop.to_global(Vector3(.98,1.08,.26))
   lens.look_at_from_position(workshop.to_global(Vector3(.90,1.33,.96)),c)
   lens.fov=31.;lens.make_current()
   await photo("specimen-"+lot+"-"+face)
   ck(farm.lapidary.appraise(),"record actual "+lot+"/"+face)
 # Previously appraised dew/across cannot and should not be repurchased.
 ck(farm.lapidary.snapshot().album.size()==3,"all lots durably recorded")
 print("K33_WORKSHOP_RESULT ",n-fails,"/",n)
 quit(1 if fails else 0)
