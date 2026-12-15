extends SceneTree

var farm: Node
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(15.).timeout.connect(func():quit(2))
 call_deferred("run")

func check(value: bool,message: String) -> void:
 checks+=1
 if value:return
 failures+=1
 push_error(message)

func grow(index: int,crop: String) -> int:
 if not farm.plant_plot(index,crop):return 0
 var before: int=farm.inventory.get(crop,0)
 farm.cultivation.tick(farm.plots[index],farm.CROP_DATA[crop].grow_seconds,"rain")
 if not farm.harvest_plot(index):return 0
 return int(farm.inventory.get(crop,0))-before

func run() -> void:
 farm=root.get_node_or_null("Farm")
 if not farm or not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Pass --test and an empty --save-dir.")
  quit(2)
  return
 preload("res://tests/established_farm.gd").prepare(farm)
 var fields=farm.fields
 var moon=farm.moon_story
 var path: String=farm.save_dir
 farm.coins=6200;farm.seeds=150
 check(farm.Layout.MAX_PLOTS==36 and farm.Layout.FIELD_SECTIONS.size()==6 and farm.plots.size()==12,"six areas retain the original starting farm")
 check(farm.harvest_plot(0) and not farm.plant_plot(0,"ember_pepper") and not farm.buy("milk_goat"),"expansion gates new crops and adoption")
 check(not fields.can_unlock(fields.DEW) and not fields.can_unlock(fields.SUN),"the far fields cannot be skipped")
 farm.lots.add("carrot",4);farm.lots.add("wheat",3)
 check(farm.campaign.finish(0,0) and fields.unlock(fields.EXTENSION),"normal Valley delivery opens the original extension")
 check(farm.buy("milk_goat") and farm.animals.back().type=="milk_goat","the domestic goat can be adopted")
 var goat_id: int=farm.animals.back().id
 farm.advance(farm.CATALOG.milk_goat.period)
 check(farm.get_animal(goat_id).ready==1 and farm.collect(goat_id)>0 and farm.inventory.goat_milk>=2,"the goat produces and yields its own milk")
 check(not farm.buy("goata"),"wild goats remain separate from domestic adoption")

 for index in range(12,17):check(grow(index,"ember_pepper")>0,"sow, grow and harvest fire peppers")
 check(grow(17,"carrot")>0 and fields.unlock(fields.BREEDING),"real three-star harvests still qualify for the breeding field")
 check(not fields.can_unlock(fields.DEW),"the dew field requires Valley chapter two")
 farm.lots.add("egg_custard",1);farm.lots.add("honey",1)
 check(farm.campaign.finish(1,0),"the next Valley chapter delivers normally")
 var coins: int=farm.coins
 farm.save_dir=path.path_join("missing/farm")
 check(not fields.unlock(fields.DEW) and farm.plots.size()==24 and farm.coins==coins and not farm.gates.has("field_dew"),"failed land purchase rolls back coins, area and gates")
 farm.save_dir=path
 check(fields.unlock(fields.DEW) and farm.plots.size()==30 and farm.coins==coins-fields.DEW_COST,"the dew field opens six plots at the stated price")
 check(not fields.can_unlock(fields.SUN),"one harvested elemental species cannot open the sun field")
 check(grow(24,"dew_mint")>0 and fields.unlock(fields.SUN) and farm.plots.size()==36 and farm.gates.field_sun,"harvesting a second elemental species unlocks the final six plots")
 check(grow(30,"wind_bell")>0,"wind bells are also a functioning seed and harvest")

 check(fields.upgrade(fields.DEW) and fields.upgrade(fields.DEW,"quality"),"reservoir and original specialty are still available")
 check(not fields.can_upgrade(fields.DEW,"soil"),"fertile soil requires its listed materials")
 farm.lots.add("wheat",6)
 var stock: Dictionary=farm.inventory.duplicate(true)
 var batches: Dictionary=farm.inventory_lots.duplicate(true)
 coins=farm.coins
 farm.save_dir=path.path_join("missing/farm")
 check(not fields.upgrade(fields.DEW,"soil") and fields.level(fields.DEW)==3 and farm.coins==coins and farm.inventory==stock and farm.inventory_lots==batches,"a failed material upgrade rolls back currency, lots and level")
 farm.save_dir=path
 check(fields.upgrade(fields.DEW,"soil") and farm.inventory.get("wheat",0)==0,"fertile soil consumes the stated wheat")
 check(fields.upgrade(fields.DEW,"conduit") and fields.level(fields.DEW)==5 and fields.specialty(fields.DEW)=="quality","the crystal border stacks with the chosen specialty")
 check(farm.plant_plot(24,"dew_mint") and int(farm.plots[24].element_yield)==2,"the matching land and crystal border both improve elemental yield")
 var improved: Dictionary=farm.plots[24]
 var baseline:=improved.duplicate(true)
 baseline.soil_growth=1.;baseline.element_yield=0
 farm.cultivation.tick(improved,10.,"rain")
 farm.cultivation.tick(baseline,10.,"rain")
 check(is_equal_approx(float(improved.progress)-.02,(float(baseline.progress)-.02)*fields.SOIL_GROWTH),"fertile soil improves the real growth rate by 20 percent")
 farm.cultivation.tick(improved,100.,"rain");farm.cultivation.tick(baseline,100.,"rain")
 check(int(farm.cultivation.result(improved).amount)==int(farm.cultivation.result(baseline).amount)+2,"grown harvests include both terrain bonuses")
 check(farm.elements.choose("fire") and farm.elements.charges("fire")==3,"the loadout uses actual inventory and caps the number of casts")
 check(farm.load_game(false) and farm.plots.size()==36 and fields.level(fields.DEW)==5 and farm.elements.selected()=="fire" and farm.get_animal(goat_id).type=="milk_goat","land, specialization, equipped element and goat survive a real save reload")

 farm.progress_data.moon_story.stage=moon.Stage.BRIDGE
 stock=farm.inventory.duplicate(true);batches=farm.inventory_lots.duplicate(true);coins=farm.coins
 check(not moon.finish_route(farm,"bridge","","fire",4),"route settlement rejects more than three casts")
 farm.save_dir=path.path_join("missing/farm")
 check(not moon.finish_route(farm,"bridge","","fire",2) and farm.coins==coins and farm.inventory==stock and farm.inventory_lots==batches and moon.stage(farm)==moon.Stage.BRIDGE,"the element and story reward roll back together if saving fails")
 farm.save_dir=path
 check(moon.finish_route(farm,"bridge","","fire",2) and farm.inventory.ember_pepper==stock.ember_pepper-2 and farm.coins==coins+100,"winning settles only the used crops and grants the original route reward")
 check(not moon.finish_route(farm,"bridge","","fire",2),"settlement cannot pay or consume twice")
 print("ELEMENTAL FARM checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
