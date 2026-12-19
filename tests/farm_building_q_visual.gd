extends "res://tests/farm_field_art_review.gd"
## Private native replay of real Build → construction → finished visuals.
## --building-tier-photos saves fixed-camera game frames in an empty test slot.
## --building-camera-probe reserves only camera framing as a development aid.
const WORKSHOP_ANCHOR:=Layout.HOUSE+Vector2(-1.21,-2.42)
const SETS:={"warehouse":"01-warehouse","coop":"03-coop","cattle":"04-cattle","sheep":"05-sheep","pigs":"06-pigs","rabbits":"07-rabbits","meadow":"08-meadow"}
var _sites:Node3D
var _probe:=false
var _view:Dictionary={}

func _initialize()->void:
 print("BUILDING_Q_VISUAL_PID ",OS.get_process_id())
 create_timer(230.).timeout.connect(func():quit(90))
 call_deferred("run")

func ground(at:Vector2)->Vector3:
 return game.world.to_global(game.world.ground_position(at))

func _rig(anchor:Vector2,eye_offset:Vector3,focus_offset:Vector3,view_size:float,key:String)->void:
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.size=view_size
 lens.look_at_from_position(ground(anchor)+eye_offset,ground(anchor)+focus_offset,Vector3.UP)
 lens.make_current()
 var pose:Transform3D=lens.global_transform
 var probe=Vector4(pose.origin.x,pose.origin.y,pose.origin.z,lens.size)
 if _view.has(key):
  check(_view[key][0].is_equal_approx(pose) and _view[key][1].is_equal_approx(probe),"camera transform and lens exactly repeated "+key)
 else:_view[key]=[pose,probe]

func housing(zone:String,key:String)->void:
 var spec:Dictionary=Layout.SHELTERS[zone]
 var centre:Vector2=spec.position
 var width:=float(spec.width)
 var depth:=float(spec.depth)
 var view_size:=maxf(width*.86,depth+1.18)+.35
 var offset:=Vector3(width*.56,depth*.87+1.45,depth+5.0)
 # Move inside each foreground yard, but not inside any architectural shell.
 # The old, distant sheep/pig/meadow views stacked an unrelated nearer roof.
 match zone:
  "sheep":offset=Vector3(-1.58,3.27,4.57)
  "pigs":offset=Vector3(1.42,3.49,4.65)
  "rabbits":offset=Vector3(-1.65,3.52,4.90)
  "meadow":
   offset=Vector3(-1.78,3.29,4.11)
   view_size=5.05
 var look_y:=1.24 if zone=="poultry" else (1.82 if zone=="meadow" else 1.36)
 _rig(centre,offset,Vector3(0,look_y,depth*.55),view_size,key)

func aim_group(id:String,tag_name:String)->void:
 if id=="warehouse":
  _rig(Layout.WAREHOUSE,Vector3(2.35,4.85,6.35),Vector3(.61,2.04,1.85),6.72,tag_name)
 elif id=="warehouse_annex":
  _rig(Layout.WAREHOUSE+Vector2(2.81,1.56),Vector3(1.25,2.31,-1.14),Vector3(.04,1.48,-.01),3.5,tag_name)
 elif id=="house":
  _rig(Layout.HOUSE,Vector3(-4.8,4.12,6.62),Vector3(0,2.30,.35),7.36,tag_name)
 elif id=="workshop_window":
  _rig(WORKSHOP_ANCHOR,Vector3(-1.45,1.14,-.10),Vector3(-.41,1.07,-.07),1.66,tag_name)
 elif id=="workshop":
  # This annex is behind the main front door. The western diagonal shows
  # two exterior faces and the eave, instead of masking it behind the house.
  _rig(WORKSHOP_ANCHOR,Vector3(-4.35,3.15,-5.7),Vector3(.12,.92,.05),3.68,tag_name)
 else:housing("poultry" if id=="coop" else id,tag_name)

func capture_tier(id:String,tier:int)->void:
 var fallbacks:Dictionary={"house":"02b-house-front","workshop":"02-workshop","workshop_window":"02c-workshop-window","warehouse_annex":"01b-warehouse-annex"}
 var title:String=SETS.get(id,fallbacks.get(id,"unknown"))
 hud.hide()
 aim_group(id,title)
 print("BUILDING_Q_SHOT ",title," tier=",tier," at=",lens.global_position," size=",lens.size)
 await settle(10)
 await snap("%s-tier%d"%[title,tier])
 hud.show()

func progress_view(phase:int)->void:
 hud.hide()
 aim_group("workshop","02-workshop")
 var variants:Node3D=_sites.sites.house.variants
 var annex:=variants.find_child("WorkshopAnnex",true,false) as Node3D
 if not _probe:
  check(is_instance_valid(annex) and annex.is_visible_in_tree(),"annex is built by the live construction phase, not a mock ("+str(phase)+")")
 await snap("02-workshop-phase%d"%phase)
 hud.show()

func build(id:String,tier:int)->bool:
 var rules:RefCounted=farm.construction
 key(KEY_B)
 await settle(3)
 if not verify(hud.buildings.panel.is_visible_in_tree(),"normal B construction drawer opens "+id):return false
 var entry:=node(hud.buildings.panel,"BuildSite_"+id) as Button
 var start:=node(hud.buildings.panel,"StartConstruction") as Button
 # Real world route uses the authored Build panel, no _compose/_try_on or
 # synthetic mesh nodes. Emit the same button signal if layout has it below
 # the current scrolled boundary (handled separately in UI regression).
 if not verify(entry!=null and entry.is_visible_in_tree(),"site action is available "+id):return false
 entry.pressed.emit()
 await settle(2)
 if not verify(start!=null and start.is_visible_in_tree() and not start.disabled,"eligible %s %d: %s"%[id,tier,rules.get_block_reason(id)]):return false
 start.pressed.emit()
 if not verify(rules.active_job().get("id")==id and int(rules.active_job().get("target",-1))==tier,"actual job recorded "+id+" T"+str(tier)):return false
 hud.close_modals()
 if rules.awaiting_materials() and not verify(rules.deliver_materials(),"deliver materials through the production construction action"):return false
 var duration:float=rules.active_job().duration
 if photos and id=="house" and tier==3:
  for phase in range(1,4):
   # At 0%, 36%, 72%, capture foundation → frame → roof while the saved
   # level and perks still remain II. Time advances only in the test job.
   if phase>1:rules.tick(duration*.36)
   _sites.refresh()
   check(rules.level(id)==2 and not rules.active_job().is_empty(),"phase "+str(phase)+" is construction, not logged complete")
   await progress_view(phase)
 rules.tick(duration+1.)
 _sites.refresh()
 await settle(3)
 return verify(rules.level(id)==tier and rules.active_job().is_empty(),"verified completion "+id+" T"+str(tier))

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=flags.has("--building-tier-photos")
 _probe=flags.has("--building-camera-probe")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 farm.new_farm(false);farm.coins=5000;farm.minute=670.;farm.weather="sun";farm.weather_mode="sun"
 farm.campaign.state().chapter=2
 farm.construction.operations.grant_materials(500,500)
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED
 root.size=LENS if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 var deadline:=Time.get_ticks_msec()+45000
 while not game._world_ready and Time.get_ticks_msec()<deadline:await process_frame
 if not game._world_ready:push_error("production game did not become ready");quit(5);return
 hud=game.hud;garden=game.world.garden
 if game.field_control.active:game.toggle_field_mode()
 game.set_process(false)
 _sites=game.world.homestead
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;lens.near=.05;game.add_child(lens)
 tag="building-q-"
 await settle(5)
 check((lens.cull_mask&128)==0,"same physical production render layers")
 for tier in range(1,4):
  for id:String in ["fields","house","warehouse","barns","coop"]:
   if id=="fields" and tier>2:continue # Same neighbouring water tower in all three views.
   if not await build(id,tier):
    quit(1);return
  if _probe and tier!=3:continue
  if photos:
   for id:String in SETS:await capture_tier(id,tier)
   await capture_tier("workshop",tier)
   await capture_tier("house",tier)
   if tier==3:
    await capture_tier("warehouse_annex",tier)
    await capture_tier("workshop_window",tier)
 check(farm.load_game(false,false),"reload verified progression from dedicated fixture")
 for id:String in ["house","warehouse","barns","coop"]:
  check(farm.construction.level(id)==3,"persistently finished T3 "+id)
 main_view.make_current()
 print("BUILDING_Q_VISUAL_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
