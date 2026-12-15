extends SceneTree

# Exercise the opening economy without advancing the farm or granting resources.
var attempts:=0
var failures:=0

func _initialize() -> void:
 create_timer(80.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 attempts+=1
 if not ok:
  failures+=1
  printerr("WELCOME_FAIL ",label)

func run() -> void:
 var farm: Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 farm.new_farm(false)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game: Node3D=current_scene
 while not game._world_ready:await process_frame
 check(farm.coins==100 and farm.construction.level("house")==0 and farm.journey.level()==1,"new camp")
 var editor: CanvasLayer=game.building_editor
 var studio: PanelContainer=editor.yard
 var sites: Node3D=game.world.homestead
 var initial: Array=sites.obstacles.duplicate(true)
 editor.open_yard(2,"house")
 var home: Node3D=game.world.get_node("Farmhouse")
 check(home.visible and sites.visual_level("house")==2,"locked preview projects house")
 studio.compare_finish(true)
 check(not home.visible and sites.visual_level("house")==0,"compare restores real camp")
 studio.compare_finish(false)
 for key in farm.yard.FINISHES:
  studio.pick_site(key)
  studio.catalog._select_finish(2)
  check(sites.visual_level(key)==3 and studio.find_child("ConfirmYardFinish",true,false).disabled,"trial only "+key)
  studio.buy_finish()
  check(farm.construction.level(key)==0 and farm.yard.finish(key).tier==0 and farm.coins==100,"no early purchase "+key)
  if key=="fields":
   check(game.world.garden._soil_beds[11].visible and not farm.construction.plot_open(11),"empty preview bed stays locked")
 editor.close()
 check(not home.visible and not game.world.garden._soil_beds[11].visible and sites.obstacles==initial,"preview restores models and collision")
 editor.open_yard()
 studio.catalog._starter()
 await studio.stamp.suggest(studio)
 check(studio.stamp.pinned and studio.stamp.problem=="" and farm.coins==100,"free preview")
 var first: Vector2i=studio.stamp.anchor
 await studio.stamp.suggest(studio)
 check(studio.stamp.pinned and studio.stamp.anchor!=first and farm.coins==100,"alternate clearing")
 studio.find_child("BuildGardenPlan",true,false).pressed.emit()
 check(farm.coins==60 and game.decorating.nodes.size()==2 and farm.yard.review().rank==1,"40 coin walk and two items")
 check(farm.yard.visitor().open and not farm.yard.visitor().ready,"visitor opens before harvest")
 editor.close()
 check(farm.harvest_plot(0) and farm.inventory.carrot>=2,"first harvest can serve both neighbours")
 var quote: Dictionary=farm.yard.visitor()
 var carrots: int=farm.inventory.carrot
 game.hud.set_management(true)
 check(game.hud.yard_shortcut.text.contains("迎客"),"journal advertises a ready visitor")
 game.hud.yard_shortcut.pressed.emit()
 check(studio.tab==3,"journal shortcut opens visitor")
 var button: Button=studio.find_child("HostYardGuest",true,false)
 check(is_instance_valid(button) and not button.disabled and quote.key=="carrot" and quote.amount==1,"day one guest")
 if is_instance_valid(button):button.pressed.emit()
 check(farm.coins==60+quote.coins and farm.inventory.carrot==carrots-1 and farm.yard.visitor().done,"direct delivery")
 editor.close()
 game.hud.set_management(true)
 check(not game.hud.yard_shortcut.text.contains("迎客"),"journal clears after delivery")
 game.hud.set_management(false)
 check(farm.construction.operations.claim_starter(),"original starter basket remains available")
 check(farm.construction.start("house") and farm.construction.deliver_materials(),"can afford first house")
 farm.construction.tick(15.)
 check(farm.construction.level("house")==1 and not farm.yard.state().roads.is_empty(),"both projects coexist")
 check(farm.save_game() and farm.load_game(false) and farm.construction.level("house")==1 and farm.yard.visitor().done and farm.yard.review().rank==1,"day one persists")
 print("YARD_WELCOME ",attempts-failures,"/",attempts)
 quit(int(failures>0))
