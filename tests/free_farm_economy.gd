extends SceneTree

# Launcher harness: --script res://tests/free_farm_economy.gd -- --test --save-dir=<new empty directory>.
# Never inspect or mutate any installed player's slot.
var farm: Node
var game: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 print("FREE_FARM_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:print("FREE_FARM_CHECK ",label)
 else:
  failures+=1
  push_error(label)

func has_property(object: Object, id: String) -> bool:
 return object.get_property_list().any(func(row):return row.name==id)

func inspect_ui() -> void:
 var hud: CanvasLayer=game.hud
 var business:=hud.find_child("OpenFarmBusiness",true,false) as Button
 check(business!=null,"HUD has a free-business entrance")
 if business:
  business.pressed.emit()
  check(hud.journal_ui.panel.visible and hud.journal_ui.tab==0,"business entrance opens optional neighbor orders")
  hud.close_modals()
 var mailbox:=hud.find_child("OpenTownNewspaper",true,false) as Button
 check(mailbox!=null,"mailbox still opens ordinary commission mail")
 if mailbox:
  mailbox.pressed.emit()
  check(hud.town_ui.panel.visible and hud.town_ui.tab=="dish","mailbox defaults to ordinary料理委托")
  hud.close_modals()
 check(hud.find_child("OpenMoonLetter",true,false)==null,"HUD has no Moon entrance")
 var rogue:=PackedStringArray()
 for type in ["Label","Button","RichTextLabel"]:
  for ctrl in hud.find_children("*",type,true,false):
   var caption:=str(ctrl.text)
   for text in ["月亮来信","月亮饿了","月亮订单","旧桥拦车","月心的封印","备战元素","封印剑"]:
    if caption.contains(text):rogue.append(caption)
 check(rogue.is_empty(),"HUD contains no old plot or combat instructions: "+str(rogue))
 check(hud.find_child("StoryJournalTab",true,false)!=null,"optional valley work stays discoverable")
 check(is_instance_valid(game.forge_station),"ordinary craft workshop remains available")

func verify_economy() -> void:
 check(farm.coins==100 and farm.day==1 and farm.construction.field_count()==3,"new save starts with three beds and operating money")
 check(farm.construction.level("house")==0 and farm.campaign.chapter()==0,"new save doesn't start with forced plot or expansion")
 var initial_coins: int=farm.coins
 check(farm.harvest_plot(0) and int(farm.inventory.get("carrot",0))>0,"harvest without accepting a storyline")
 var quote: int=farm.inventory_value()
 var paid: int=farm.sell()
 check(quote>0 and paid==quote and farm.coins==initial_coins+paid,"normal harvest earns exact market proceeds")
 check(int(farm.inventory.get("carrot",0))==0 and farm.delivery.is_empty(),"immediate sales remove cargo without creating a shipment")
 farm.lots.add("carrot",1,{"stars":3})
 var before_ship: int=farm.coins
 check(farm.market.sell_goods("carrot",1) and int(farm.delivery.cargo.get("carrot",0))==1,"market can sell through ordinary transport")
 var shipment: Dictionary=farm.delivery.duplicate(true)
 check(not shipment.has("moon_order_id") and farm.coins==before_ship,"no story tag or advance payment on a normal shipment")
 farm._advance_delivery(float(shipment.get("seconds",0.))+1.)
 check(farm.coins==before_ship+int(shipment.get("value",0)) and farm.delivery.is_empty(),"sale settles once on return")
 var earned: int=farm.coins
 farm._advance_delivery(400.)
 check(farm.coins==earned,"completed sale cannot pay twice")
 farm.lots.add("carrot",1,{"stars":1})
 check(farm.construction.operations.claim_starter(),"neighbor basket is available as an optional income/material path")
 check(farm.construction.start("house"),"earned funds can be reinvested into construction")
 if farm.construction.awaiting_materials():check(farm.construction.deliver_materials(),"farmhouse uses the existing delivery tray")
 farm.construction.tick(200.)
 check(farm.construction.built("house") and farm.campaign.chapter()==0,"house builds without moon or valley progression")
 for cargo in [{"carrot":4,"wheat":3},{"tomato_eggs":1,"honey":1}]:
  for key in cargo:farm.lots.add(key,int(cargo[key]),{"stars":2})
 var bonus: int=farm.coins
 check(farm.campaign.finish(0,0) and farm.campaign.finish(1,1),"optional valley produce and cuisine orders both settle")
 check(farm.campaign.chapter()==2 and farm.coins==bonus+290,"ordinary valley orders preserve payment and blueprint milestones")
 check(farm.construction.missing_blueprint("fields",2).is_empty() and farm.construction.missing_blueprint("mill",1).is_empty(),
  "irrigation and windmill unlock without combat or removed main plot")

func verify_legacy() -> void:
 var pet: Dictionary=farm.make_animal("cow")
 pet.name="Legacy proof"
 pet.bond=42.
 var snapshot: Dictionary=farm.save_snapshot()
 snapshot.coins=1234
 snapshot.animals.append(pet)
 snapshot.inventory.carrot=2
 snapshot.inventory_lots.carrot=[{"qty":2,"stars":3,"variant":"plain","giant":false}]
 snapshot.progress_data["moon_story"]={"stage":5,"supplies_claimed":true}
 snapshot.progress_data["expedition_element"]="fire"
 snapshot.progress_data["expedition_meals"]={"run_id":"old-run","lots":{"pumpkin_soup":[{"qty":1,"stars":4,"variant":"plain","giant":false}]}}
 snapshot.delivery=farm.pickup.manifest(85,{"tomato_eggs":1},{"moon_order_id":"moon_first_dinner"})
 var shipment: Dictionary=snapshot.delivery.duplicate(true)
 var path: String=farm.save_dir.path_join("farm.json")
 var raw:=FileAccess.open(path,FileAccess.WRITE)
 if not raw:
  check(false,"unable to write the isolated legacy fixture")
  return
 var before:=JSON.stringify(snapshot)
 raw.store_string(before)
 raw.close()
 check(farm.load_game(false) and not farm.save_blocked(),"normal loader opens old save without resetting the slot")
 check(FileAccess.get_file_as_string(path)==before,"reading the old slot does not rewrite it")
 check(farm.coins==1234 and int(farm.inventory.get("carrot",0))==2 and int(farm.inventory_lots.carrot[0].stars)==3,
  "legacy money, goods count and quality survive")
 var cow: Dictionary=farm.get_animal(int(pet.id))
 check(cow.get("name")=="Legacy proof" and is_equal_approx(float(cow.get("bond",-1)),42.) and farm.construction.built("house"),
  "legacy resident identity, bond and infrastructure survive")
 check(farm.campaign.chapter()==2,"legacy optional business unlocks survive")
 var recovered: Array=farm.inventory_lots.get("pumpkin_soup",[])
 check(int(farm.inventory.get("pumpkin_soup",0))==1 and recovered.size()==1 and int(recovered[0].stars)==4,
  "prepaid expedition meal returns with its original quality")
 for key in ["moon_story","expedition_element","expedition_meals"]:
  check(not farm.progress_data.has(key),"legacy save retires "+key)
 var cargo: Dictionary=farm.delivery.get("cargo",{})
 check(not farm.delivery.has("moon_order_id") and cargo.size()==1 and int(cargo.get("tomato_eggs",0))==1
  and farm.delivery.get("value")==shipment.get("value") and farm.delivery.get("seconds")==shipment.get("seconds"),
  "unfinished shipment becomes normal freight without losing cargo, price or remainder")
 farm._advance_delivery(float(shipment.get("seconds",0.))+1.)
 var expected:=1234+int(shipment.get("value",0))
 check(farm.coins==expected and farm.delivery.is_empty(),"legacy freight earns its locked payment once")
 check(farm.load_game(false) and farm.coins==expected and farm.delivery.is_empty(),"reloading cannot replay the completed legacy shipment")
 check(int(farm.inventory.get("pumpkin_soup",0))==1,"reloading does not repeatedly refund a prepaid meal")
 check(not farm.save_snapshot().progress_data.has("moon_story"),"new snapshot does not reintroduce the removed plot")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(arg):return arg.begins_with("--save-dir=")) or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and a new isolated empty --save-dir")
  quit(2)
  return
 check(not has_property(farm,"moon_story") and not farm.progress_data.has("moon_story"),"there is no active storyline in Farm")
 for file in ["res://scripts/moon_story.gd","res://scripts/moon_expedition.gd","res://scripts/moon_letter.gd","res://combat/first_person.gd","res://combat/maps/expedition.gd"]:
  check(not FileAccess.file_exists(file),"removed runtime source: "+file)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 check(not has_property(game,"moon_expedition"),"the main scene never creates a combat dispatcher")
 inspect_ui()
 verify_economy()
 verify_legacy()
 print("FREE_FARM_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)