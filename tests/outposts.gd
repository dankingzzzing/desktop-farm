extends SceneTree

var farm: Node
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(18.).timeout.connect(func():quit(2))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:return
 failures+=1
 push_error(label)

func run() -> void:
 farm=root.get_node_or_null("Farm")
 if not farm or not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Pass --test and an empty --save-dir.")
  quit(2)
  return
 preload("res://tests/established_farm.gd").prepare(farm)
 var sites=farm.outposts
 var fields=farm.fields
 var path: String=farm.save_dir
 var old: Dictionary=farm.save_snapshot()
 old.progress_data.erase(sites.SAVE_KEY)
 check(farm._write_save(old,"farm.json") and farm.load_game(false) and sites.developed_count()==0 and farm.resident_capacity()==32,"old saves open with three pending sites and their original population limit")
 farm.coins=6800
 farm.lots.add("wheat",9);farm.lots.add("carrot",4)
 farm.lots.add("wool",3);farm.lots.add("wind_bell",3)
 check(not sites.can_develop("warehouse_pasture") and not sites.can_develop("south_pasture") and not sites.can_develop("east_pasture"),"the different progress gates all apply at the beginning")
 check(farm.campaign.finish(0,0) and fields.unlock(fields.EXTENSION),"open the first field through the existing campaign")
 var goats: Array[int]=[]
 for i in 3:
  if farm.buy("milk_goat"):goats.append(int(farm.animals.back().id))
 check(goats.size()==3,"adopt domestic goats at the original shop")
 if goats.size()!=3:
  quit(1)
  return
 var coins: int=farm.coins
 var inventory: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 farm.save_dir=path.path_join("missing/outposts")
 check(not sites.develop("warehouse_pasture") and farm.coins==coins and farm.inventory==inventory and farm.inventory_lots==lots and not sites.is_developed("warehouse_pasture"),"a failed development rolls back the area, currency and lots")
 farm.save_dir=path
 farm.paused=true
 check(not sites.develop("warehouse_pasture"),"the locked site development respects game pause")
 farm.paused=false
 check(sites.develop("warehouse_pasture") and farm.coins==coins-280 and farm.inventory.get("wheat",0)==0 and farm.resident_capacity()==34,"the first site pays its cost once and adds two resident places")
 check(not sites.develop("warehouse_pasture"),"the development cannot be charged twice")
 var cow: Dictionary=farm.animals.filter(func(animal):return animal.type=="cow")[0]
 check(not sites.move(int(cow.id),"warehouse_pasture"),"each pasture admits only its designated species")
 var resident: Dictionary=farm.get_animal(goats[0])
 resident.name="豆花";resident.bond=41;resident.ready=1
 var home_count: int=farm.habitat_count("milk_goat")
 farm.save_dir=path.path_join("missing/outposts")
 check(not sites.move(goats[0],"warehouse_pasture") and sites.habitat(resident)=="milk_goat","a failed move retains the previous home")
 farm.save_dir=path
 check(sites.move(goats[0],"warehouse_pasture") and sites.move(goats[1],"warehouse_pasture"),"relocate two existing goats into the new shelter")
 check(sites.residents("warehouse_pasture").size()==2 and farm.habitat_count("milk_goat")==home_count-2,"relocation frees the original shelter's places")
 check(resident.name=="豆花" and resident.bond==41 and resident.ready==1,"relocation preserves identity, bond and queued production")
 check(not sites.move(goats[2],"warehouse_pasture"),"a third animal cannot move into a full outpost")
 check(is_equal_approx(farm.zone_supply("warehouse_pasture","feed"),farm.zone_supply("sheep","feed")),"the site uses the shared supply for its species")
 check(sites.move(goats[0],"") and sites.habitat(resident)=="milk_goat","a resident can return to its original shelter")
 check(sites.move(goats[0],"warehouse_pasture"),"a freed pasture slot can be used again")
 for _slot in range(farm.habitat_capacity("sheep")-farm.habitat_count("sheep")):farm.buy("sheep")
 check(not sites.move(goats[0],""),"no resident is displaced when the main shelter is full")

 farm.lots.add("egg_custard",1);farm.lots.add("honey",1)
 check(farm.campaign.finish(1,0) and sites.develop("south_pasture") and sites.move(cow.id,"south_pasture"),"the southern ranch has its own story gate and accepts cattle")
 check(not sites.can_develop("east_pasture"),"the eastern ranch requires the dew field")
 for i in 6:fields.record_harvest("carrot" if i%2==0 else "wheat",3)
 check(fields.unlock(fields.BREEDING) and fields.unlock(fields.DEW) and sites.develop("east_pasture"),"the eastern ranch accepts the newly cleared dew field and wind bells")
 var sheep: Dictionary=farm.animals.filter(func(animal):return animal.type=="sheep")[0]
 check(sites.move(sheep.id,"east_pasture") and sites.developed_count()==3 and farm.resident_capacity()==38,"all three pastures add independent positions up to 38 residents total")
 check(farm.save_game() and farm.load_game(false) and sites.developed_count()==3 and sites.habitat(farm.get_animal(goats[0]))=="warehouse_pasture","development and relocation survive a real reload")
 check(farm.get_animal(goats[0]).name=="豆花" and int(farm.get_animal(goats[0]).bond)==41 and farm.collect(goats[0])>0 and farm.inventory.goat_milk>0,"a moved resident keeps working through the normal harvest entry")
 print("OUTPOST LOGIC checks=",checks," failures=",failures)
 print("OUTPOST_TEST_UID=",ResourceUID.id_to_text(ResourceUID.create_id()))
 quit(0 if failures==0 else 1)
