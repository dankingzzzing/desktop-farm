extends SceneTree

var farm: Node
var failures:=0
var checks:=0

func _initialize() -> void:
 create_timer(85.).timeout.connect(func():quit(2))
 call_deferred("run")

func check(value: bool,message: String) -> void:
 checks+=1
 if not value:
  failures+=1
  push_error(message)

func press(id: String) -> bool:
 var button:=current_scene.hud.root.find_child(id,true,false) as Button
 if not button or not button.is_visible_in_tree() or button.disabled:return false
 button.pressed.emit()
 return true

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Requires --test and an empty --save-dir.")
  quit(2)
  return
 var route=load("res://scripts/homestead_route.gd")
 var rules=farm.construction
 # Verify every route against actual debits, not just a second copy of the pricing formula.
 for site in rules.ORDER:
  for target in range(1,rules.max_level(site)+1):
   farm.new_farm(false)
   farm.coins=5000
   rules.data().materials={"wood":500,"stone":500}
   farm.campaign.state().chapter=3
   var before: Dictionary=rules.data().duplicate(true)
   var preview: Dictionary=route.plan(rules,site,target)
   check(rules.data()==before and farm.coins==5000,"planning is read-only")
   var valid:=true
   for step in preview.steps:
    var matching: bool=step.blueprint.is_empty() and rules.next_stage(step.site)==step.quote
    if not matching or not rules.start(step.site):
     valid=false
     break
    if rules.awaiting_materials():rules.deliver_materials()
    rules.tick(100.)
   check(valid and rules.level(site)==target,"reachable order: %s/%d"%[site,target])
   check(preview.total=={"coins":5000-farm.coins,"wood":500-rules.stock("wood"),"stone":500-rules.stock("stone")},"route total: %s/%d"%[site,target])
   check(route.plan(rules,site,target).steps.is_empty(),"no repeat bill for built stages")

 farm.new_farm(false)
 check(rules.next_stage("house").coins==35,"fresh farm uses original price")
 var mill: Dictionary=route.plan(rules,"mill",3)
 check(mill.steps.size()==8 and mill.steps[1].blueprint=="风车图纸" and mill.steps[2].blueprint=="水渠图纸","both blueprint gates are visible")
 rules.data().established=true
 check(route.plan(rules,"mill",1).steps[1].blueprint.is_empty(),"established farm does not show campaign gates")
 rules.data().established=false
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"load the real farm")
 await scene_changed
 while not current_scene._world_ready:await process_frame
 if "--route-images" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(900,600)
  await process_frame
 var hud=current_scene.hud
 var journal=hud.buildings
 var page=journal.route
 hud.set_management(true)
 check(press("OpenHomesteadJournal") and press("ToggleUpgradeRoute"),"enter the route through the real journal")
 check(page.visible and not press("StartConstruction"),"preview does not expose construction")
 var sight:=hud.root.find_child("UpgradeScenery",true,false) as Label
 check(sight and sight.visible and sight.text.begins_with("建成后"),"route displays the actual visual changes")
 var all_scenery:=true
 for site in rules.ORDER:
  var copy: Array=route.SCENERY[site]
  all_scenery=all_scenery and copy.size()==rules.max_level(site) and copy.all(func(detail):return not String(detail).strip_edges().is_empty())
 check(all_scenery,"every real stage has a distinctive scenery caption")
 check(press("BuildSite_mill") and page._rows.get_child_count()==8 and page._campaign.visible,"all eight steps and the blueprint action are available")
 await create_timer(.5).timeout
 check(page._rows.get_child(-1).get_global_rect().end.y<=page._total[0].get_global_rect().position.y and journal.panel.get_global_rect().end.y<=hud.root.get_global_rect().end.y,"all eight rows fit without clipping")
 if "--route-images" in OS.get_cmdline_user_args():await capture("route-mill")
 check(press("RouteBlueprint") and hud.journal_ui.panel.visible and not journal.panel.visible,"blueprints open the existing Valley journal without submitting")
 journal.open("house")
 check(not page.visible and press("ToggleUpgradeRoute") and press("RouteGoal_3"),"reopening the journal returns to construction")
 var full: Dictionary=page._budget.duplicate()
 check(page._rows.get_child_count()==5 and page._balance.text.contains("还差"),"house roof includes two warehouse prerequisites and inventory gaps")
 if "--route-images" in OS.get_cmdline_user_args():await capture("route-house")
 var third_tier_text:=sight.text
 check(press("RouteGoal_1") and page._budget.coins==35 and not page._balance.text.contains("还差"),"first tier is affordable")
 check(sight.text!=third_tier_text and sight.text.contains("杉木小屋"),"the same site changes description with its chosen tier")
 check(press("RouteFirstStep") and not page.visible and rules.active_job().is_empty() and farm.coins==100,"navigation never starts a job")
 check(press("StartConstruction") and rules.awaiting_materials() and farm.coins==65,"only the original button debits")
 check(press("ToggleUpgradeRoute") and not page._balance.visible and page._budget.coins==0,"prepaid target excludes paid items")
 check(press("RouteGoal_3") and page._budget.coins==full.coins-35,"prepaid house reduces the forecast")
 check(press("BuildSite_warehouse") and press("RouteGoal_1") and page._budget.coins==53 and page._rows.get_child_count()==1,"another active project counts as future capacity")
 check(press("RouteFirstStep") and journal.selected=="house" and journal.start_button.text=="去交建材","active project has priority")
 check(rules.deliver_materials() and press("ToggleUpgradeRoute"),"ongoing job visible")
 rules.tick(100.)
 farm.changed.emit()
 check(press("RouteGoal_1") and not page._action.visible and not page._balance.visible and page._budget.coins==0,"completed goal is not billed")
 check(press("BuildSite_barns") and press("RouteFirstStep") and journal.selected=="fields","jump to the missing prerequisite, not the final goal")
 hud.close_modals()
 print("UPGRADE ROUTE checks=",checks," failures=",failures)
 await create_timer(.2).timeout
 quit(0 if failures==0 else 1)

func capture(id: String) -> void:
 await create_timer(.3).timeout
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_png(farm.save_dir.path_join(id+".png"))==OK,"save the native journal view")
