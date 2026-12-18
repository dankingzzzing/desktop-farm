extends SceneTree

const Creator=preload("res://scripts/creator_mode.gd")
var farm
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(12.).timeout.connect(func():quit(2))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func finish() -> void:
 print("CREATOR CHECKS=",checks," FAILURES=",failures)
 quit(0 if failures==0 else 1)

func run() -> void:
 farm=root.get_node("Farm")
 var save_path: String=farm.save_dir.path_join("farm.json")
 if not farm.test_mode or FileAccess.file_exists(save_path):
  push_error("Pass --test and an empty --save-dir.")
  quit(2)
  return
 preload("res://tests/established_farm.gd").prepare(farm)
 var draft: Dictionary=farm.save_snapshot()
 draft.coins=4000
 draft.plots[0].progress=.45
 check(farm.coins==260 and float(farm.plots[0].progress)==1.,"the draft is independent of the farm")
 if "--creator" not in OS.get_cmdline_user_args():
  check(not Creator.enabled(),"ordinary launches keep the mode disabled")
  check(not Creator.apply(farm,draft).is_empty() and farm.coins==260 and not FileAccess.file_exists(save_path),"the development write entry also rejects ordinary launches")
  finish()
  return
 check(Creator.enabled(),"the opted-in development build enables the creator")
 var terrain:=draft.duplicate(true)
 Creator.set_plot_count(terrain,36)
 check(terrain.plots.size()==36 and terrain.gates.field_dew and terrain.gates.field_sun,"creator can draft the two additional areas")
 Creator.set_plot_count(terrain,24)
 check(terrain.plots.size()==24 and terrain.gates.field_breeding and not terrain.gates.has("field_dew") and not terrain.gates.has("field_sun"),"reducing land clears only the extra gates")

 var bad:=draft.duplicate(true)
 bad.coins="broken"
 check(Creator.apply(farm,bad).begins_with("/coins"),"invalid currency reports its field")
 bad=draft.duplicate(true)
 bad.animals[1].id=bad.animals[0].id
 check(Creator.apply(farm,bad).contains("/id"),"duplicate animal IDs are rejected")
 bad=draft.duplicate(true)
 bad.tasks.erase("feed")
 check(Creator.apply(farm,bad).begins_with("/tasks/feed"),"daily task data keeps fields the HUD needs")
 bad=draft.duplicate(true)
 bad.market_data.issues.append({})
 check(Creator.apply(farm,bad).begins_with("/market_data/issues/"),"incomplete newspaper records are rejected")
 check(not FileAccess.file_exists(save_path) and not Creator.backup_exists(farm),"rejected edits create no save or backup")

 draft.day=100000
 draft.minute=750.
 draft.food=53.
 draft.inventory_lots["carrot"]=[{"qty":7,"stars":4,"variant":"gold","giant":false}]
 draft.animals[0].name="创建者测试"
 draft.progress_data.valley_story.chapter=1
 draft.progress_data.xp=240
 draft.progress_data.orders[0].erase("minimum_stars")
 draft.progress_data.orders[0].erase("feature")
 draft.tasks.feed=true
 Creator.set_plot_count(draft,24)
 draft.progress_data.fields.upgrades["2"]={"level":3,"specialty":"giant"}
 draft.delivery=farm.pickup.manifest(80,{"tomato_eggs":1})
 draft.delivery.quote_day=draft.day
 var payout:=int(draft.delivery.value)
 check(payout>0,"a standard cargo manifest can be included in the draft")
 var error:=Creator.apply(farm,draft)
 check(error.is_empty(),"apply a complete draft "+error)
 check(farm.coins==4000 and farm.day==100000 and farm.minute==750.,"currency and time survive the save reload")
 check(farm.market_data.days.size()<=62 and int(farm.market_data.days.back().day)==farm.day,"large date edits keep bounded market history")
 check(is_equal_approx(farm.food,53.),"changing the feed total updates the individual troughs")
 check(farm.inventory.get("carrot",0)==7 and farm.lots.eligible("carrot",4)==7,"editing lots updates the inventory count and keeps quality")
 check(farm.animals[0].name=="创建者测试" and is_equal_approx(farm.plots[0].progress,.45),"animal and crop data are reloaded")
 check(farm.plots.size()==24 and farm.fields.specialty(2)=="giant" and farm.gates.field_breeding,"terrain and specialization reload")
 check(farm.campaign.chapter()==1 and farm.journey.level()==4 and farm.tasks.feed,"valley and daily tasks can be changed")
 check(int(farm.delivery.get("cargo",{}).get("tomato_eggs",0))==1 and int(farm.delivery.get("value",0))==payout,"ordinary cargo stays in transit after a creator edit")
 var initial:=Creator.read_backup(farm)
 check(int(initial.get("coins",0))==260 and initial.get("plots",[]).size()==12,"the backup contains the pre-edit farm")

 var followup: Dictionary=farm.save_snapshot()
 followup.inventory.carrot=9
 followup.pen_supplies["rabbits/water"]=21.
 var previous_dir: String=farm.save_dir
 farm.save_dir=previous_dir.path_join("missing/path")
 check(not Creator.apply(farm,followup).is_empty() and farm.inventory.carrot==7,"a failed write leaves the running farm untouched")
 farm.save_dir=previous_dir
 check(Creator.apply(farm,followup).is_empty() and farm.inventory.carrot==9 and farm.lots.eligible("carrot")==9,"editing counts reconciles batches")
 check(is_equal_approx(farm.zone_supply("rabbits","water"),21.),"individual trough edits survive reload")
 var stored: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(save_path))
 var total:=0
 for row in stored.inventory_lots.carrot:total+=int(row.qty)
 check(total==9,"batch totals also match in the stored JSON")

 farm.advance(float(farm.delivery.get("seconds",0.))+.05)
 check(farm.delivery.is_empty() and farm.coins==4000+payout,"the created cargo delivery completes and pays through normal gameplay")
 var rewind: Dictionary=farm.save_snapshot()
 rewind.day=2
 check(Creator.apply(farm,rewind).is_empty() and int(farm.market_data.days.back().day)==2,"moving the date backward restores a current market quote")
 check(Creator.apply(farm,initial).is_empty(),"restore the previous snapshot through the same editor")
 check(farm.coins==260 and farm.day==1 and farm.plots.size()==12 and farm.campaign.chapter()==0 and farm.delivery.is_empty(),"restored farm matches the prior state")
 check(farm._write_save(initial,"farm.backup.json") and farm._write_save({"schema":farm.SAVE_SCHEMA},"farm.json"),"prepare a broken main file and valid regular backup")
 check(not farm.load_game(false,false) and farm.load_game(false),"a creator reload checks the edited file while normal play can still recover from backup")
 finish()
