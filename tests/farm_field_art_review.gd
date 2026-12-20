extends "res://tests/farm_grow_cycle_review.gd"
## Capture production scene meshes (not inventory icons) in an isolated save.
## --field-art-photos: native private desktop only. Each sheet: early/set/ripe.
const Layout=preload("res://scripts/ranch_layout.gd")
const CATALOG=preload("res://scripts/crop_catalog.gd")
const STUDY_PLOT:=4
const LENS:=Vector2i(1360,900)
const TILE:=484
const BED_CROPS:=["corn","corn","corn","tomato","tomato","tomato","wheat","wheat","wheat","strawberry","strawberry","strawberry"]
var photos:=false
var lens:Camera3D
var main_view:Camera3D
var garden:Node3D
var tag:="field-art-"

func _initialize()->void:
 print("FIELD_ART_PID ",OS.get_process_id())
 create_timer(195.).timeout.connect(func():quit(90))
 call_deferred("run")

func shoot_frame()->Image:
 await settle(2)
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image()

func eye(at:Vector3,from:Vector3,fov:=39.)->void:
 lens.fov=fov
 lens.look_at_from_position(from,at,Vector3.UP)
 lens.make_current()

func valid_frame(view:Image)->bool:
 if view==null or view.is_empty() or view.get_width()<900 or view.get_height()<600:return false
 var small:=view.duplicate() as Image
 small.resize(18,13,Image.INTERPOLATE_BILINEAR)
 var colors:={}
 for y in small.get_height():
  for x in small.get_width():colors[small.get_pixel(x,y).to_rgba32()]=true
 return colors.size()>45

func write_picture(view:Image,id:String)->void:
 check(valid_frame(view) and view.save_jpg(farm.save_dir.path_join(tag+id+".jpg"),.94)==OK,"actual production geometry: "+id)

func snap(id:String)->void:
 if photos:write_picture(await shoot_frame(),id)

func crop_at(i:int,key:String,stage:float)->void:
 var p:Dictionary=farm.plots[i]
 p.merge({"crop":key,"progress":stage,"weeds":false,"pests":false,"weed_mask":0,"pest_mask":0,"variant":"plain","giant":false,"moisture":52.,"watered":true},true)

func point(i:int)->Vector3:
 return game.world.to_global(game.world.plot_position(i))

func test_composition(picture_stages:Array[float]=[.38,.63,1.0])->void:
 for i in mini(BED_CROPS.size(),farm.plots.size()):crop_at(i,BED_CROPS[i],1.)
 garden.refresh()
 main_view.size=7.;garden.tick(Vector4.ZERO)
 await settle(4)
 var anchor:Vector3=(point(0)+point(11))*.5
 eye(anchor+Vector3.UP*.26,anchor+Vector3(-4.2,13.1,8.8),45.)
 await snap("01-rows-overview")
 var near:Vector3=(point(3)+point(4))*.5
 eye(near+Vector3(.18,.33,-.35),near+Vector3(-1.4,1.58,2.8),55.)
 await snap("02-rows-edge")
 for i in mini(BED_CROPS.size(),farm.plots.size()):
  check(farm.construction.plot_open(i) and garden.beds[i].is_visible_in_tree() and not garden.beds[i].find_children("*","MultiMeshInstance3D",true,false).is_empty(),"physical planted plot "+str(i))
 # Each species photographed on the same planted bed; growth samples are display
 # fixtures, not three random rolls, elapsed-time estimates, or player inventory.
 for i in mini(BED_CROPS.size(),farm.plots.size()):crop_at(i,"",0.)
 var bed:=point(STUDY_PLOT)
 var count:=0
 for crop:String in CATALOG.DATA:
  var frames:Array[Image]=[]
  var tall:bool=crop in ["corn","bread_tree","milk_tea_tree","wheat"]
  var view_height:=.54 if tall else .29
  eye(bed+Vector3.UP*view_height,bed+Vector3(-1.05,2.30 if tall else 1.99,2.40 if tall else 2.24),42.)
  for stage:float in picture_stages:
   crop_at(STUDY_PLOT,crop,stage)
   garden.refresh()
   var visible_parts:=0
   for mesh:MultiMeshInstance3D in garden.beds[STUDY_PLOT].find_children("*","MultiMeshInstance3D",true,false):
    if mesh.is_visible_in_tree() and mesh.multimesh!=null and mesh.multimesh.instance_count>0:visible_parts+=1
   check(visible_parts>0,"crop "+crop+" stage "+str(stage)+" physically present on the actual bed")
   if photos:
    var full:=await shoot_frame()
    if not valid_frame(full):continue
    var side:=mini(full.get_width(),full.get_height())
    var tile:=full.get_region(Rect2i((full.get_size()-Vector2i(side,side))/2,Vector2i(side,side)))
    tile.convert(Image.FORMAT_RGB8)
    tile.resize(TILE,TILE,Image.INTERPOLATE_LANCZOS)
    frames.append(tile)
  if photos:
   var ok:=frames.size()==picture_stages.size()
   var strip:=Image.create_empty(TILE*picture_stages.size()+(picture_stages.size()-1)*6,TILE,false,Image.FORMAT_RGB8)
   strip.fill(Color("e4e0d2"))
   if ok:
    for ix in frames.size():strip.blit_rect(frames[ix],Rect2i(0,0,TILE,TILE),Vector2i(ix*(TILE+6),0))
   check(ok and strip.save_jpg(farm.save_dir.path_join(tag+"crop-"+crop+".jpg"),.94)==OK,"same-lens %d-stage sheet: %s"%[picture_stages.size(),crop])
  count+=1
 check(count==14,"all fourteen catalogued species visited")

func test_bin()->void:
 if not is_instance_valid(bin):
  check(false,"compost installed");return
 var pos:=bin.global_position
 var at:=bin.to_global(Vector3(0,.69,0))
 eye(at,bin.to_global(Vector3(1.53,1.65,2.10)),48.)
 check(bin.visual_stage=="idle" and farm.compost_status().stage=="idle","idle at real farm entrance")
 await snap("03-bin-empty")
 farm.advance(30.05,false);farm.advance(30.05,false)
 check(farm.collect_manure("poultry") and farm.start_compost(),"load fresh manure from actual adult poultry")
 await settle(5)
 check(bin.visual_stage=="processing" and farm.compost_status().stage=="processing","processing after actual batch starts")
 await snap("04-bin-working")
 farm.advance(float(farm.compost_status().remaining)+.1,false)
 await settle(5)
 check(bin.visual_stage=="ready" and farm.compost_status().stage=="ready","ready after actual batch completes")
 await snap("05-bin-ready")
 eye(pos+Vector3.UP*.65,pos+Vector3(-2.05,2.55,.42),44.)
 await snap("06-bin-top")
 check(farm.collect_compost() and farm.compost_status().fertilizer==2,"collect and return to empty without touching player saves")


func care_hud()->void:
 # Reuse the same field-panel buttons and dispatch clock as normal play.
 for i in 6:
  crop_at(i,"pumpkin",.32)
 farm.plots[0].merge({"weeds":true,"weed_mask":1,"pests":true,"pest_mask":2},true)
 farm.plots[1].merge({"pests":true,"pest_mask":2},true)
 farm.changed.emit()
 main_view.make_current();hud.show()
 await settle()
 if hud.modal_open():key(KEY_ESCAPE);await settle(5)
 ui.open_fields(0);await settle(7)
 var body:=node(ui.field_panel,"AutomationOptions")
 var toggle:=node(ui.field_panel,"AutomationDisclosure")
 if not verify(is_instance_valid(body) and (body.is_visible_in_tree() or await go(toggle,ui.field_scroll)),"actual field disclosure opens"):return
 var upgrade:=node(ui.field_panel,"AutomationWorkbenchUpgrade")
 if not verify(await go(upgrade,ui.field_scroll) and farm.automation_upgrade_status(0).level==2,"actual level-II workbench unlock"):return
 var care:=node(ui.field_panel,"AutomationCare")
 if not verify(await go(care,ui.field_scroll),"opt in to actual field care"):return
 var hint:=node(ui.field_panel,"AutomationCareHint") as Label
 if not verify(is_instance_valid(hint) and "草、虫" in hint.text and "第 2 畦" in hint.text,"care queue identifies both eligible beds and their different hazards"):return
 if not await reveal(hint,ui.field_scroll):check(false,"next care text in viewport");return
 await create_timer(.30).timeout
 await snap("07-care-queue")
 farm.advance(farm.automation.INTERVAL,false);await settle(7)
 check(farm.automation_receipt(0,"care").get("plots",[])==[0],"actual receipt names treated bed and no phantom targets")
 var history:=node(ui.field_panel,"AutomationHistoryDisclosure")
 if not verify(await go(history,ui.field_scroll),"open recent dispatches"):return
 var receipts:=node(ui.field_panel,"AutomationReceipts") as Label
 if not verify(is_instance_valid(receipts) and await reveal(receipts,ui.field_scroll),"actual receipt in viewport"):return
 print("CARE_DETAIL ",hint.text," / ",receipts.text)
 await create_timer(.30).timeout
 await snap("08-care-receipt")

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=flags.has("--field-art-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=360;farm.seeds=36;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED;root.size=LENS if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);hud=game.hud;ui=hud.field_ui;hud.hide()
 garden=game.world.garden;bin=game.world.homestead.compost_yard
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;game.add_child(lens)
 check((lens.cull_mask & 128)==0,"proof uses the player camera render layers, not pond-only mirrors")
 await settle(6)
 await test_bin()
 if not flags.has("--field-bin-only"):
  await test_composition()
  await care_hud()
 main_view.make_current()
 print("FIELD_ART_MODEL_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
