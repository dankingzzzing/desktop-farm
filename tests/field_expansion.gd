extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")

var farm
var failures:=0
var checks:=0

func _initialize() -> void:
 call_deferred("run")

func check(condition: bool,label: String) -> void:
 checks+=1
 if not condition:
  failures+=1
  push_error(label)

func grow(indices: Array) -> void:
 for tick in 500:
  if indices.all(func(index):return float(farm.plots[index].progress)>=1.):return
  for index in indices:
   var plot: Dictionary=farm.plots[index]
   if float(plot.moisture)<24.:farm.tend_plot(index,"water")
   if plot.get("weeds",false):farm.tend_plot(index,"weed")
   if plot.get("pests",false):farm.tend_plot(index,"pest")
  farm.advance(.5)
 check(false,"the tended crops should ripen within 250 seconds")

func run() -> void:
 farm=root.get_node("Farm")
 var save_path: String=farm.save_dir.path_join("farm.json")
 if not farm.test_mode or FileAccess.file_exists(save_path):
  push_error("Pass --test and an empty --save-dir for the field regression.")
  quit(2)
  return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.weather_mode="sun"
 farm.weather="sun"
 var extension: int=farm.fields.EXTENSION
 var breeding: int=farm.fields.BREEDING
 check(farm.plots.size()==12 and farm.fields.level(0)==1,"a legacy farm keeps its original twelve plots")
 check(not farm.fields.unlock(extension) and not farm.fields.unlock(breeding),"both expansions are gated on a fresh save")

 farm.plots[0].progress=.42
 farm.plots[0].moisture=67.
 farm.plots[0].style=1
 farm.plots[0].erase("last_crop")
 farm.plots[0].erase("last_style")
 check(farm.save_game(),"write a migration fixture")
 var old_save: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(save_path))
 old_save.schema=13
 old_save.progress_data.erase("fields")
 var legacy:=FileAccess.open(save_path,FileAccess.WRITE)
 legacy.store_string(JSON.stringify(old_save))
 legacy.close()
 check(farm.load_game() and farm.plots.size()==12,"a version-13 farm migrates with its original plot count")
 check(is_equal_approx(farm.plots[0].progress,.42) and is_equal_approx(farm.plots[0].moisture,67.) and farm.plots[0].last_crop=="carrot" and int(farm.plots[0].last_style)==1,
  "migration preserves a growing crop and seeds the replant history")

 farm.lots.add("carrot",4)
 farm.lots.add("wheat",3)
 check(farm.campaign.finish(0,0),"the normal canal objective enables expansion")
 var before: int=farm.coins
 var isolated_dir: String=farm.save_dir
 farm.save_dir=isolated_dir.path_join("missing/child")
 check(not farm.fields.unlock(extension) and farm.plots.size()==12 and farm.coins==before and not farm.gates.has("field_link"),
  "a failed expansion save refunds the clearing fee and leaves the gates locked")
 farm.save_dir=isolated_dir
 farm.coins=farm.fields.CLEARING_COST-1
 check(not farm.fields.unlock(extension),"the clearing fee is required")
 farm.coins=before
 check(farm.fields.unlock(extension) and farm.plots.size()==18 and farm.coins==before-farm.fields.CLEARING_COST,
  "first expansion appends six plots and charges the fee")
 check(farm.gates.field_link and farm.gates.field_extension and not farm.fields.unlock(extension),"the new gates unlock and the fee cannot be charged again")
 check(farm.load_game() and farm.plots.size()==18 and is_equal_approx(farm.plots[0].progress,.42),"the new land and old plot survive a save round-trip")

 farm.seeds=100
 farm.coins=1000
 check(not farm.fields.upgrade(extension,"quality"),"specialization requires a reservoir")
 check(farm.fields.upgrade(extension) and farm.fields.level(extension)==2 and farm.coins==820,"build the reservoir at its listed price")
 farm.planting_mode=1
 var indices:=Layout.field_plots(extension)
 for index in indices:check(farm.plant_plot(index,"carrot"),"plant six premium carrot plots")
 check(farm.water_field(extension)==6 and int(farm.fields.status(extension).reserve)==6,"water arms each plot reservoir")
 farm.advance(35.)
 check(int(farm.plots[12].reserve)==farm.cultivation.RESERVE_USED and int(farm.plots[12].waters)==2,"the reservoir waters once when moisture falls")
 farm.advance(12.)
 farm.water_field(extension)
 check(int(farm.plots[12].reserve)==farm.cultivation.RESERVE_USED,"manual watering cannot recharge a spent reserve")
 grow(indices)
 check(farm.harvest_field(extension)>0 and int(farm.fields.state().quality_harvests)==6,"quality progress counts actual harvested plots")
 check(farm.fields.state().quality_crops.size()==1 and not farm.fields.unlock(breeding),"six plots of one crop are insufficient")

 farm.planting_mode=0
 check(farm.plant_plot(12,"wheat"),"plant a second variety")
 grow([12])
 farm.harvest_field(extension)
 check(farm.fields.unlock(breeding) and farm.plots.size()==24 and farm.gates.field_breeding,"two varieties enable the second expansion")
 check(farm.fields.upgrade(extension,"quality") and farm.fields.specialty(extension)=="quality" and not farm.fields.upgrade(extension,"giant"),"choose one specialization")
 var plan: Dictionary=farm.fields.replant_plan(extension)
 check(plan.rows.size()==6 and int(plan.cost)==11,"the replant plan preserves different crops and modes")
 farm.seeds=10
 check(farm.replant_field(extension)==0 and farm.seeds==10 and int(farm.fields.status(extension).empty)==6,"unaffordable replant is all-or-nothing")
 farm.seeds=30
 check(farm.replant_field(extension)==6 and farm.seeds==19 and farm.planting_mode==0,"one batch charges the displayed seeds without changing the current mode")
 check(farm.plots[12].crop=="wheat" and int(farm.plots[12].style)==0 and farm.plots[13].crop=="carrot" and int(farm.plots[13].style)==1,
  "mixed crop layout and style survived harvest and replant")
 check(farm.plots[12].field_specialty=="quality" and int(farm.plots[12].reserve)==farm.cultivation.RESERVE_EMPTY,"specialization begins at sowing and the new crop gets its own reserve")
 check(farm.plots[18].crop=="" and farm.plots[0].crop=="carrot","batch actions target one field")

 check(farm.fields.upgrade(breeding) and farm.fields.upgrade(breeding,"giant"),"the second area can take the other specialty")
 farm.planting_mode=2
 check(farm.plant_plot(18,"pumpkin") and farm.plots[18].field_specialty=="giant","new pumpkins record the breeding bonus")
 var normal: Dictionary=farm.plots[18].duplicate(true)
 var improved: Dictionary=normal.duplicate(true)
 normal.field_specialty=""
 var rng:=RandomNumberGenerator.new()
 for candidate in 500:
  rng.seed=candidate
  var roll:=rng.randf()
  if roll<.21 or roll>=.24:continue
  for plot in [normal,improved]:
   plot.seed_roll=candidate;plot.hydrated=10.;plot.growing_time=10.
  break
 check(not farm.cultivation.result(normal).giant and farm.cultivation.result(improved).giant,"breeding can add a giant only inside the extra probability range")
 farm.water_field(extension)
 check(farm.save_game() and farm.load_game(),"the expanded farm reloads")
 check(farm.plots.size()==24 and int(farm.plots[12].reserve)==farm.cultivation.RESERVE_READY and farm.fields.specialty(breeding)=="giant",
  "field unlocks, reserve and specialization persist")
 var rows: Array=[{"index":19,"crop":"pumpkin","mode":2},{"index":20,"crop":"wheat","mode":1}]
 var quote: Dictionary=farm.fields.seed_quote(rows)
 check(quote.cost==5 and farm.fields.seed_quote([rows[0],rows[0]]).has("error"),"duplicate plot cannot pay twice")
 check(farm.plant_batch([rows[0],{"index":12,"crop":"tomato","mode":1}])==0 and farm.plots[19].crop=="","occupied plot cancels whole order")
 check(farm.plant_batch([{"index":20,"crop":"wheat","mode":2}])==0,"unsupported giant mode")
 farm.seeds=4
 check(farm.plant_batch(rows)==0 and farm.seeds==4,"not enough seeds for all")
 farm.seeds=5
 farm.progress_data.xp=44
 var before_batch: Dictionary=farm.save_snapshot()
 var saved_dir: String=farm.save_dir
 farm.save_dir=saved_dir.path_join("missing")
 check(farm.plant_batch(rows)==0,"disk error")
 farm.save_dir=saved_dir
 var after_batch: Dictionary=farm.save_snapshot()
 for key in ["plots","seeds","plant_serial","discovered_crops","progress_data"]:
  check(after_batch[key]==before_batch[key],"restore "+key+" after failed write")
 var calls:= [0,0]
 farm.changed.connect(func():calls[0]+=1)
 farm.farm_action.connect(func(action,index):
  if action=="seed" and index in [19,20]:calls[1]+=1)
 check(farm.plant_batch(rows)==2 and farm.seeds==2 and farm.progress_data.xp==48,"single level-up bonus in batch")
 check(calls==[1,2],"one refresh plus two individual seed effects")
 check(farm.load_game(false) and farm.plots[19].crop=="pumpkin" and farm.plots[20].style==1,"mixed crop order saved")
 farm.seeds=3
 farm.selected_crop="tomato"
 farm.planting_mode=1
 farm.plant_empty(breeding)
 check(farm.seeds==1 and farm.plots[21].crop=="tomato" and farm.plots[22].crop=="","fill only affordable plots")
 var sample: Dictionary=farm.plots[20].duplicate(true)
 sample.weeds=true
 sample.pests=true
 sample.moisture=52.
 sample.soil_growth=1.2
 farm.construction.data().levels.mill=3
 for weather in ["rain","sun","cloud"]:
  for reserve in [farm.cultivation.RESERVE_EMPTY,farm.cultivation.RESERVE_READY]:
   sample.reserve=reserve
   var plot: Dictionary=sample.duplicate(true)
   var eta: float=farm.cultivation.remaining_seconds(plot,weather)
   check(plot==sample and eta>0.,"estimate is read only")
   farm.cultivation.tick(plot,eta-.1,weather)
   check(plot.progress<1. and absf(farm.cultivation.remaining_seconds(plot,weather)-.1)<.001,"prediction before maturity "+weather)
   farm.cultivation.tick(plot,.11,weather)
   check(plot.progress==1. and farm.cultivation.remaining_seconds(plot,weather)==0.,"prediction after maturity "+weather)
 var special: Dictionary=farm.progress_data.orders[2]
 special.cargo={"pumpkin":3}
 special.feature="special"
 special.status="open"
 farm.lots.add("pumpkin",10)
 farm.lots.add("pumpkin",1,{"giant":true})
 var request: Dictionary=farm.journey.crop_request(2)
 check(request.get("amount")==2 and request.mode==2,"only qualified lots count for planning")
 farm.lots.add("pumpkin",2,{"variant":"ivory"})
 check(farm.journey.crop_request(2).is_empty(),"filled order no longer needs sowing")
 special.status="shipping"
 special.cargo={"pumpkin":10}
 check(farm.journey.crop_request(2).is_empty(),"ignore reserved orders")
 print("FIELD EXPANSION checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
