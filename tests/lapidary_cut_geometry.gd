extends SceneTree
# Native images come from live world stock data & desk lens, never the seed art alone.
const Cleave=preload("res://scripts/lapidary_cleave.gd")
const Rules=preload("res://scripts/lapidary_domain.gd")
var total:=0
var failures:=0
var photos:=false
var output:=""
var farm:Node
var bench:Node3D
var desk:CanvasLayer
func ck(ok:bool,label:String)->bool:
 total+=1
 if not ok:failures+=1;push_error("K35_CLEAVE_FAIL "+label)
 return ok
func _initialize()->void:
 print("K35_CLEAVE_PID ",OS.get_process_id())
 create_timer(115.).timeout.connect(func():quit(81))
 call_deferred("run")
func frames(n:int)->void:
 for i in n:await process_frame
func snap(label:String)->void:
 if not photos:return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 ck(img.get_size()==Vector2i(1280,800) and img.save_webp(output.path_join(label+".webp"),true)==OK,"photograph "+label)
# This is a compatibility run against prior receipts, not a test of J1 stock.
# Use the slot loader so the old fixture cannot skip production validation.
func load_legacy_rough(lot:String)->bool:
 var draft:Dictionary=farm.save_snapshot()
 draft.lapidary.phase="rough"
 draft.lapidary.lot=lot
 draft.lapidary.face=""
 draft.coins=int(draft.coins)-int(Rules.LOTS[lot].cost)
 if draft.lapidary.has("specimen") or draft.lapidary.has("specimens"):return false
 if not farm._write_save(draft,farm.SaveSlot.MAIN,true) or not farm.load_game(false,false):return false
 bench.update_piece(farm.lapidary.snapshot())
 return true

func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 photos=DisplayServer.get_name()!="headless"
 output=OS.get_environment("FARM_QA_IMAGE_DIR")
 if photos and (output.is_empty() or not DirAccess.dir_exists_absolute(output)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.weather="sun";farm.weather_mode="sun";farm.minute=730.;farm.coins=500
 root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 if not game.field_control.active:game.toggle_field_mode()
 bench=game.world.lapidary_workshop
 var walker:Node3D=game.field_control
 walker.position=bench.approach_point();walker.avatar.reset_feet();walker.step(Vector2.ZERO,1./60.)
 walker.interact();desk=walker.lapidary_desk
 ck(desk.is_open(),"real desk")
 if not ck(load_legacy_rough("dew"),"old purchased rough loads without J1 metadata"):quit(1);return
 desk._refresh()
 var pre:Dictionary=farm.lapidary.snapshot()
 bench.set_cut_stroke("along",0.)
 var along:Node3D=bench.cut_tool
 var head:=along.get_node("Carriage") as Node3D;var pa:=head.global_position
 bench.set_cut_stroke("along",.5)
 ck(absf(bench.stroke_progress-.5)<.001 and head.global_position.distance_to(pa)>.22,"along carriage travel")
 ck(head.global_position.direction_to(pa).abs().dot(Vector3.RIGHT)>.995,"along direction")
 ck(bench.live_piece.find_child("LithicCore",true,false)==null,"no interior while scrubbing")
 ck(farm.lapidary.snapshot()==pre and farm.coins==492,"preview midway no writes")
 bench.set_cut_stroke("along",0.);ck(head.global_position.distance_to(pa)<.0001,"release parks")
 desk._choose_face("across");bench.set_cut_stroke("across",0.);var newhead:=bench.cut_tool.get_node("Carriage") as Node3D
 pa=newhead.global_position
 bench.set_cut_stroke("across",.5)
 ck(absf(newhead.global_position.z-pa.z)>.195 and absf(newhead.global_position.x-pa.x)<.001,"across changes orthogonal rail")
 bench.set_cut_stroke("across",1.);ck(farm.lapidary.snapshot()==pre,"driver cannot commit by itself")
 bench.set_cut_stroke("across",0.)
 desk._cut.grab_focus();await frames(2)
 var key:=InputEventKey.new();key.keycode=KEY_RIGHT;key.pressed=true;root.push_input(key,true)
 var until:=Time.get_ticks_msec()+10000
 while bench.stroke_progress<.44 and Time.get_ticks_msec()<until:await process_frame
 ck(bench.stroke_progress>.25 and farm.lapidary.snapshot()==pre,"genuine held key drives blade")
 await snap("01-live-manual-carriage")
 while farm.lapidary.snapshot().phase=="rough" and Time.get_ticks_msec()<until:await process_frame
 var up:=InputEventKey.new();up.keycode=KEY_RIGHT;up.pressed=false;root.push_input(up,true)
 ck(farm.lapidary.snapshot().phase=="cut","held control committed real cut")
 var accepted:Dictionary=farm.lapidary.snapshot()
 var moving:bool=bench.has_active_cut_preview()
 ck((DisplayServer.accessibility_should_reduce_animation()==1)!=moving,"respect system animation preference")
 var slice:=bench.live_piece.get_node("Slice") as Node3D
 var cap:=bench.live_piece.get_node("RindCap") as Node3D
 ck(slice.has_node("LithicCore") and cap.has_node("LithicCore"),"stone has actual latched sections")
 ck(not farm.lapidary.cut("across") and farm.lapidary.snapshot()==accepted,"double cut does not restart or award")
 if moving:
  var stop:=Time.get_ticks_msec()+10000
  while slice.position.distance_to(Cleave.ROUGH)<.16 and bench.has_active_cut_preview() and Time.get_ticks_msec()<stop:await process_frame
  ck(cap.position.distance_to(slice.position)>.11,"confirmed stone opens on cutting bed")
  await snap("02-live-split-at-wheel")
  while bench.has_active_cut_preview() and Time.get_ticks_msec()<stop:await process_frame
 ck(slice.position.distance_to(Cleave.PAD)<.001 and not bench.has_active_cut_preview(),"real sample arrived")
 ck(cap.position.distance_to(Cleave.ROUGH)<.24 and cap.position.distance_to(slice.position)>1.6,"offcut stays on rest")
 for nm in ["NaturalLip","MineralBand","LithicCore","TidalBand0"]:
  ck(slice.has_node(nm),"material "+nm)
 ck(slice.get_child_count()>=6,"surface and specimen-specific engraving exist")
 await snap("03-live-specimen-and-offcut")
 desk.close()
 ck(not is_instance_valid(bench.desk_lens) and not bench.has_active_cut_preview(),"close no residual camera/animation")
 ck(farm.lapidary.snapshot()==accepted and farm.coins==492,"close no mutation")
 bench.last_phase="";bench._last_visual={};bench.update_piece(accepted)
 ck(not bench.has_active_cut_preview() and bench.live_piece.get_node("Slice").position.distance_to(Cleave.PAD)<.001,"restored cut directly final")
 walker.interact();ck(desk.is_open(),"desk reopen")
 ck(farm.lapidary.appraise(),"real archive");desk._refresh()
 ck(bench.live_piece.get_child_count()==0 and bench.cabinet_piece.has_node("Slice/LithicCore"),"only archived specimen remains")
 for lot:String in ["dew","apricot","violet"]:
  for face:String in ["along","across"]:
   if lot=="dew" and face=="across":continue
   if not ck(load_legacy_rough(lot),"old purchased rough loads "+lot):quit(1);return
   desk._refresh()
   ck(farm.lapidary.cut(face),"cut "+face)
   var identity:Dictionary={"dew/along":"MossVein","apricot/along":"SandBed0","apricot/across":"AmberInclusion","violet/along":"VioletSpine","violet/across":"TwinZone0"}
   ck(bench.live_piece.get_node("Slice").has_node(str(identity.get(lot+"/"+face,""))),"unique surface "+lot+"/"+face)
   var receipt:Dictionary=farm.lapidary.snapshot()
   if face=="along":
    desk.close();ck(not bench.has_active_cut_preview() and bench.live_piece.get_node("Slice").position.distance_to(Cleave.PAD)<.001,"rapid close settles")
    walker.interact();ck(not bench.has_active_cut_preview() and farm.lapidary.snapshot()==receipt,"reopen no replay")
   ck(farm.lapidary.appraise(),"immediate appraisal")
   ck(bench.live_piece.get_child_count()==0 and bench.cabinet_piece.get_child_count()==1,"one archived specimen")
   desk._refresh()
 ck(farm.coins==416 and farm.lapidary.snapshot().album.size()==3,"six distinct paid lots/zero appraisal costs")
 print("K35_CLEAVE_RESULT ",total-failures,"/",total," mode=",DisplayServer.get_name())
 quit(1 if failures else 0)
