extends SceneTree
# Production E, right mouse and real committed states. No native window and no player's saves.
var farm:Node
var game:Node3D
var field:Node3D
var failures:=0
var checks:=0
var notices:Array[String]=[]
var camera:Camera3D

func _initialize()->void:
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->bool:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("BEDDING ",ok," ",label)
 return ok

func key(code:Key)->void:
 var ev:=InputEventKey.new()
 ev.keycode=code
 ev.pressed=true
 game._input(ev)

func right()->void:
 var ev:=InputEventMouseButton.new()
 ev.button_index=MOUSE_BUTTON_RIGHT
 ev.pressed=true
 game._input(ev)

func at_goal(point:Vector3,from:Vector2)->void:
 field.position=Vector3(from.x,field.floor_height(from),from.y)
 field.velocity=Vector2.ZERO
 field._follow_y=field.position.y
 game._update_camera()
 var ray:=camera.global_position.direction_to(point)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 field._update_prompt()

func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and a fresh absolute --save-dir.")
  quit(2)
  return
 print("K22_BEDDING_PID ",OS.get_process_id())
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.compost.setup(farm)
 for species:String in ["pig","rabbit"]:farm.animals.append(farm.make_animal(species))
 for a:Dictionary in farm.animals:
  a.hunger=95.;a.thirst=95.
 farm.compost.manure_deposited.connect(func(pen:String):notices.append(pen))
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 farm.set_process(false)
 field=game.field_control
 camera=game.world.camera
 var yard:Node3D=game.world.homestead.pen_litter
 var bin:Node3D=game.world.homestead.compost_yard
 var patch:Node3D=yard.piles.poultry
 check(yard.piles.size()==5 and not patch.visible,"five original pens with no synthetic prefilled piles")
 key(KEY_C)
 check(field.first_person.active,"actual C switches on the eye camera")
 # Controlled isolated elapsed time only; deposits cannot be claimed if save fails.
 farm._publishing_automation_job=true
 farm.compost.tick(30.)
 farm._publishing_automation_job=false
 check(notices.is_empty() and not patch.visible and farm.compost.ready_in_pen("poultry")==0,"failed saved birth of litter sends no event and has no pile")
 farm.compost.tick(30.)
 check(notices.count("poultry")==1 and patch.visible and not patch.get_node("Clump1").visible,"one successful pen receipt, one visible clump")
 farm.compost.tick(30.)
 check(notices.count("poultry")==2 and patch.get_node("Clump1").visible,"second unit appears")
 farm.compost.tick(30.)
 check(notices.count("poultry")==2,"cap sends no phantom receipt")
 # For each real pen, find an unobstructed standing spot INSIDE its paddock, not behind a fence or inside furniture.
 for zone:String in yard.piles:
  var obj:Node3D=yard.piles[zone]
  var point:=obj.global_position+Vector3.UP*.088
  var base:=Vector2(point.x,point.z)
  var fenced:Rect2=field.pens[zone]
  var verified:=false
  for turn in 16:
   var offset:=Vector2.from_angle(TAU*turn/16.0)*.86
   var step:=base+offset
   if not fenced.grow(-field.RADIUS).has_point(step):continue
   if not field._clear(step,step+offset.normalized()*.45,field.floor_height(step)):continue
   at_goal(point,step)
   if field._interactable.get("kind")=="pen_litter" and field._interactable.get("id")==zone:
    verified=true
    break
  check(verified,"usable physical approach inside "+zone)
 var pile_point:=patch.global_position+Vector3.UP*.088
 # Left side of the poultry fence, outside the gate opening.
 at_goal(pile_point,Vector2(.32,pile_point.z))
 check(field._interactable.get("kind")!="pen_litter","cannot scoop through the closed side fence")
 key(KEY_E)
 check(farm.compost.ready_in_pen("poultry")==2 and farm.compost_status().manure==0,"rail rejection preserves both stocks")
 var inside:=Vector2(pile_point.x,pile_point.z)+Vector2(.65,.45)
 at_goal(pile_point,inside)
 check(field._interactable.get("kind")=="pen_litter","real aim finds a visible ready pen pile: "+str(field._interactable))
 var coins:int=farm.coins
 var egg:=int(farm.inventory.get("egg",0))
 farm._publishing_automation_job=true
 key(KEY_E)
 farm._publishing_automation_job=false
 check(farm.compost.ready_in_pen("poultry")==2 and farm.compost_status().manure==0 and patch.visible,"failed collection leaves both stocks and world object intact")
 key(KEY_E)
 check(farm.compost_status().manure==2 and not patch.visible,"E collects two physical clumps and empties them")
 key(KEY_E)
 check(farm.compost_status().manure==2,"repeated collect pays nothing")
 var bin_point:=bin.to_global(Vector3(0.,.45,.28))
 at_goal(bin_point,Vector2(bin_point.x+.75,bin_point.z+.55))
 check(field._interactable.get("kind")=="compost_yard","aim reaches actual existing compost bin: "+str(field._interactable))
 farm._publishing_automation_job=true
 key(KEY_E)
 farm._publishing_automation_job=false
 check(farm.compost_status().stage=="idle" and farm.compost_status().manure==2,"failed bin deposit retains ingredients")
 key(KEY_E)
 check(farm.compost_status().stage=="processing" and farm.compost_status().manure==0,"E starts original fermentation transaction")
 key(KEY_E)
 check(farm.compost_status().fertilizer==0,"unfinished batch cannot be collected")
 farm.compost.tick(40.)
 field._update_prompt()
 key(KEY_E)
 check(farm.compost_status().stage=="idle" and farm.compost_status().fertilizer==2,"E collects only matured batch")
 var index:=0
 farm.plots[index].crop=""
 farm.selected_crop="carrot"
 farm.seeds=8
 check(farm.plant_plot(index),"plant authentic young fertilizable crop")
 var ground:Vector3=game.world.plot_position(index)
 at_goal(ground+Vector3.UP*.17,Vector2(ground.x,ground.z)+Vector2(.13,1.05))
 check(field._interactable.get("kind")=="plot" and field.prompt_text.text.contains("右键施肥"),"crop offers fertilizer without replacing watering")
 farm._publishing_automation_job=true
 right()
 farm._publishing_automation_job=false
 check(not farm.plots[index].get("gene_compost",false) and farm.compost_status().fertilizer==2,"failed fertilizer write restores product and crop")
 right()
 check(farm.plots[index].get("gene_compost",false) and farm.compost_status().fertilizer==1,"right click uses existing committed soil enrichment")
 right()
 check(farm.compost_status().fertilizer==1,"no repeated fertilizer for same crop")
 check(field.first_person.active and farm.coins==coins and int(farm.inventory.get("egg",0))==egg,"camera and original economic resources intact")
 var noticeCount:=notices.size()
 check(farm.load_game(false,false) and notices.size()==noticeCount and farm.compost_status().fertilizer==1 and farm.plots[index].get("gene_compost",false),"reload restores result without playing creation events")
 # Travel with an actually committed legal pen relocation; no orphan or reissued pickup.
 var layout=game.world.buildings
 var source:Vector2=layout.footprint("poultry").get_center()
 var wanted:=Vector2.INF
 for site:Vector2 in [Vector2(39,8),Vector2(29,20),Vector2(4,19),Vector2(1,-18)]:
  var t:Vector2=(site-source).snapped(Vector2(.5,.5))
  if layout.check("poultry",t,game.residents).has("shift"):
   wanted=t;break
 if not wanted.is_finite():
  for x in range(36,-28,-2):
   for z in range(21,-25,-2):
    var t:Vector2=(Vector2(x,z)-source).snapped(Vector2(.5,.5))
    if t.length()>4. and layout.check("poultry",t,game.residents).has("shift"):
     wanted=t;break
   if wanted.is_finite():break
 var initial:=patch.global_position
 var amount:int=farm.compost.ready_in_pen("poultry")
 var relocation:Dictionary=layout.commit("poultry",wanted,game) if wanted.is_finite() else {}
 check(not relocation.is_empty() and not relocation.has("error") and patch.global_position.is_equal_approx(initial+layout.displacement("poultry")) and initial.distance_to(patch.global_position)>3.,"real building relocation carries original bedding")
 var moved:=patch.global_position+Vector3.UP*.088
 at_goal(moved,Vector2(moved.x,moved.z)+Vector2(.65,.45))
 check(field._interactable.get("kind")=="pen_litter" and amount==farm.compost.ready_in_pen("poultry"),"moved pile is usable without issuing more units")
 ## Deliberately seed only the *edge* fixture; the main route above came from online active time.
 var saved:Dictionary=farm.compost.settings()
 saved.manure=7
 saved.pens.poultry.ready=2
 farm.compost.setup(farm,saved)
 farm.changed.emit()
 field._update_prompt()
 key(KEY_E)
 check(farm.compost_status().manure==8 and farm.compost.ready_in_pen("poultry")==1 and patch.visible and not patch.get_node("Clump1").visible,"near-full bucket claims one and leaves one clump")
 field._update_prompt()
 key(KEY_E)
 check(farm.compost_status().manure==8 and farm.compost.ready_in_pen("poultry")==1,"full bucket cannot consume remaining clump")
 print("K22_BEDDING_ROUTE ",checks-failures,"/",checks)
 quit(int(failures>0))
