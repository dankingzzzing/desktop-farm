extends SceneTree

var farm: Node
var game: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(62.).timeout.connect(func():
  push_error("Story journal scenario timed out")
  quit(2))
 call_deferred("run")

func check(value: bool,label: String) -> void:
 checks+=1
 if not value:
  failures+=1
  push_error(label)

func control(id: String) -> Control:
 return game.hud.root.find_child(id,true,false) as Control

func press(id: String) -> bool:
 var button:=control(id) as Button
 if button==null or button.disabled or not button.is_visible_in_tree():return false
 button.pressed.emit()
 return true

func text(id: String) -> String:
 var label:=control(id) as Label
 return label.text if label and label.is_visible_in_tree() else ""

func details_contain(phrase: String) -> bool:
 for node in game.hud.journal_ui.story_journal._detail.find_children("*","Label",true,false):
  if node.text.contains(phrase):return true
 return false

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Pass --test and an empty --save-dir.")
  quit(2)
  return
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"load the production farm scene")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame

 game.hud.set_management(true)
 check(press("OpenStoryJournal") and text("StoryRecordStatus")=="进行中","the hand ledger opens the active Moon chapter")
 check(press("StoryChapter_4") and text("StoryRecordStatus")=="未解锁","locked Moon chapters are selectable")
 check(details_contain("一份安全的晚饭") and details_contain("B 级") and text("StoryRecordReward").contains("320 金币"),"future Moon records show prerequisites, objectives and rewards")
 check(control("StoryOpenMoonMailbox")==null,"a locked record offers no quest action")
 check(press("StoryChapter_0") and press("StoryOpenMoonMailbox"),"the active record opens the real mailbox")
 check(press("OpenMoonJournal"),"the moon letter links back to the quest log")

 var moon=farm.moon_story
 check(moon.accept(farm),"accept the first order through normal gameplay")
 farm.lots.add(moon.RECIPE,1)
 check(moon.dispatch(farm) and text("StoryRecordStatus")=="进行中" and details_contain("正在运送"),"the log updates when the first meal is shipped")
 farm.advance(farm.pickup.seconds())
 check(moon.read_reply(farm) and press("StoryChapter_0"),"the first chapter remains selectable after completion")
 check(text("StoryRecordStatus")=="已完成" and details_contain("●  阅读月亮的回信") and text("StoryRecordReward").contains("80 金币"),"the archive shows the original conditions and reward")

 check(moon.finish_route(farm,"bridge") and moon.finish_route(farm,"ruins"),"advance to the Moon sample")
 check(press("StoryChapter_2"),"open the sample task record")
 moon.sample_operation(farm,"grind")
 check(details_contain("样本检测 1 / 3 步"),"the sample task shows the saved step count")
 moon.sample_operation(farm,"filter")
 moon.sample_operation(farm,"route")
 farm.lots.add(moon.SAFE_MEAL,1)
 check(moon.finish_route(farm,"escort") and moon.finish_route(farm,"forge") and moon.finish_route(farm,"core"),"complete the finite Moon chapters")
 check(press("StoryChapter_5") and details_contain("今日晚饭") and text("StoryRecordReward").contains("100 金币"),"the unlocked epilogue shows the daily menu and payout")
 farm.lots.add(moon.current_recipe(farm),1)
 check(moon.dispatch(farm),"send the daily Moon dinner")
 farm.advance(farm.pickup.seconds())
 check(text("StoryRecordStatus")=="今日已完成","the epilogue completes for the current day")

 game.hud.field_ui.open_fields(farm.fields.EXTENSION)
 check(press("OpenFieldStory") and text("StoryRecordTitle").contains("一封迟来的信"),"the expansion field links to Valley chapter one")
 check(press("StoryChapter_2") and text("StoryRecordStatus")=="未解锁","locked Valley chapters are selectable")
 check(details_contain("3 星及以上") and details_contain("任选一项") and text("StoryRecordReward").contains("45 经验"),"locked records show all cargo choices and quality requirements")
 check(control("CampaignDeliver_0")==null,"future Valley deliveries cannot be submitted")
 check(press("StoryChapter_0"),"the current chapter is reachable from the archive")
 var coins: int=farm.coins
 farm.lots.add("carrot",4);farm.lots.add("wheat",3);farm.changed.emit()
 check(press("CampaignDeliver_0") and farm.campaign.chapter()==1 and farm.coins==coins+120,"deliver Valley chapter one from the existing action")
 check(text("StoryRecordStatus")=="已完成" and text("StoryRecordReward").contains("水渠"),"completed chapter one retains its permanent unlock information")
 check(text("StoryRecordNotice").contains("水渠图纸") and not game.hud.toast.visible,"completion feedback leaves the journal details visible")

 farm.lots.add("egg_custard",1);farm.lots.add("honey",1)
 check(press("StoryChapter_1") and press("CampaignDeliver_0"),"Valley chapter two can still be completed")
 farm.lots.add("pumpkin",2,{"stars":3});farm.lots.add("honey",2)
 check(press("StoryChapter_2") and press("CampaignDeliver_0"),"Valley chapter three checks quality and can be completed")
 farm.lots.add("tomato_eggs",1,{"stars":5,"variant":"gold"})
 check(press("StoryChapter_3") and text("StoryRecordReward").contains("190 / 110 / 65 / 22"),"festival rules and payouts are visible")
 coins=farm.coins
 var fair_offer: Dictionary=farm.campaign.preview("tomato_eggs")
 check(text("FestivalTheme").contains("今日主题") and text("FestivalLeadScore").contains(str(farm.campaign.rival_scores().max()+1)),"festival shows the actual theme and winning threshold")
 check(fair_offer.first_crown==230 and fair_offer.coins==420 and int(fair_offer.score)==int(fair_offer.star_points)+int(fair_offer.theme_points)+int(fair_offer.special_points),"the visible prize derives from exact stars, theme and variant")
 var fair_inventory: Dictionary=farm.inventory.duplicate(true)
 var fair_lots: Dictionary=farm.inventory_lots.duplicate(true)
 var fair_progress: Dictionary=farm.progress_data.duplicate(true)
 var fair_seeds: int=farm.seeds
 var original_dir: String=farm.save_dir
 var no_dir:=original_dir.path_join("festival-blocked-dir.fixture")
 var sentinel:=FileAccess.open(no_dir,FileAccess.WRITE)
 if not sentinel:
  push_error("Unable to construct the isolated failed-save case")
  quit(2)
  return
 sentinel.store_string("This file cannot be a save directory.")
 sentinel.close()
 farm.save_dir=no_dir
 var accepted: bool=farm.campaign.enter("tomato_eggs")
 farm.save_dir=original_dir
 check(not accepted and farm.coins==coins and farm.seeds==fair_seeds and farm.inventory==fair_inventory and farm.inventory_lots==fair_lots and farm.progress_data==fair_progress and farm.campaign.can_enter(),"failed festival save rolls back food, reward, experience and entry")
 check(press("FestivalSubmit_tomato_eggs") and farm.coins==coins+420 and text("StoryRecordStatus")=="今日已完成","festival submission uses the real prize and daily state")
 check(text("FestivalReceipt").contains("420 金币") and not farm.campaign.enter("tomato_eggs"),"receipt is visible and cannot be repeated in the same day")
 check(farm.load_game(false),"reload both story records from the saved farm")
 farm.changed.emit()
 check(press("StoryChapter_0") and text("StoryRecordStatus")=="已完成","completed Valley chapters remain readable after loading")
 check(press("StoryLine_0") and text("StoryRecordStatus")=="今日已完成","completed Moon dinner remains recorded after loading")
 farm.day+=1;farm.changed.emit()
 check(text("StoryRecordStatus")=="进行中","the daily Moon record reopens on the next day")
 check(press("StoryLine_1") and text("StoryRecordStatus")=="进行中","the festival reopens on the next day")
 game.hud.close_modals()
 game.hud.set_management(true)
 check(press("OpenValleyStory") and text("StoryRecordTitle").contains("溪谷丰收祭"),"the Valley shortcut still opens the current activity")
 print("STORY JOURNAL checks=",checks," failures=",failures)
 await create_timer(.35).timeout
 quit(0 if failures==0 else 1)
