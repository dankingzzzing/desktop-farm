extends SceneTree

# Run with --headless --audio-driver Dummy --script res://tests/forge_rhythm.gd -- --test --save-dir=<empty>
var checks:=0
var errors:=0

func _initialize() -> void:
 print("GAME_PID ",OS.get_process_id())
 call_deferred("exercise")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:return
 errors+=1
 push_error(label)

func frames() -> void:
 for i in 4:await process_frame

func exercise() -> void:
 var farm=root.get_node("Farm")
 var opts:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not opts.any(func(s):return s.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use --test with a new empty --save-dir.")
  quit(2)
  return
 create_timer(65.).timeout.connect(func():quit(90))
 farm.new_farm()
 farm.muted=true
 farm.coins=500
 farm.construction.data().materials.wood=3
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 var bench=game.forge_station
 var forge=farm.smithy
 if game.field_control.active:game.toggle_field_mode()
 if not bench.enter(true):
  check(false,"enter from panorama")
  quit(1)
  return
 bench.pick.iron.pressed.emit()
 await create_timer(.9).timeout
 check(forge.draft(farm).get("id")=="iron","selected stock is on the bench")
 bench.hammer_button.button_down.emit()
 bench.hammer_button.button_up.emit()
 bench.hammer_button.pressed.emit()
 await create_timer(1.3).timeout
 var piece: Dictionary=forge.draft(farm)
 check(piece.hits==1,"one manual strike")
 check(bench.finish_button.disabled and bench.finish_button.text.contains("2"),"first strike does not unlock settlement")
 for key in forge.odds(piece):
  check(bench.odds_bars[key].value==forge.odds(piece)[key],"odds match: "+key)
 check(bench.bench_actions.size.x<=bench.bench_panel.size.x-29.,"action row fits")
 # Drive exact frame samples, not wall time or input focus, from this point.
 bench.set_process(false)
 bench.heat_button.pressed.emit()
 await create_timer(.9).timeout
 var initial: Dictionary=piece.duplicate(true)
 bench._tick_treatment(.02)
 bench._pump_button=true
 bench._tick_treatment(.05)
 check(bench.rhythm.firing and bench.rhythm.pressure>0. and bench.rhythm.exposed==0,"pressure and front side")
 bench._pump_button=false
 bench.turn_face.pressed.emit()
 await create_timer(.8).timeout
 bench._tick_treatment(.02)
 check(bench.rhythm.exposed==1 and not bench.pull.disabled,"flip and resume")
 for i in 9:bench._tick_treatment(.05)
 check(bench.rhythm.hold==1. and bench.rhythm.phase=="均热","continuous hold ring")
 check(forge.draft(farm)==initial,"fire preview is read-only")
 bench.pull.pressed.emit()
 check(bench.result.text.contains("应力"),"return receipt")
 await create_timer(.8).timeout
 bench.cool_button.pressed.emit()
 await create_timer(.85).timeout
 var before: Dictionary=forge.draft(farm).duplicate(true)
 var rng_state: int=forge.rng.state
 bench._tick_treatment(.18)
 check(bench.rhythm.phase=="early","early state")
 for stamp in [.42,.55,.69,.83,1.02,1.15,1.29,1.34]:
  bench._tick_treatment(float(stamp)-float(bench._treatment_time))
  check(bench.rhythm.phase==forge.quench(before,float(stamp)).timing,"window %s"%stamp)
 check(forge.draft(farm)==before and forge.rng.state==rng_state,"water preview cannot reroll or change progress")
 bench._tick_treatment(1.)
 check(not bench.treatment_panel.visible and bench.result.text.contains("错过"),"automatic take-out")
 var ready: Dictionary=forge.preview(forge.preview(forge.draft(farm)))
 forge.state(farm).draft=ready
 bench._refresh()
 await create_timer(.85).timeout
 check(not bench.finish_button.disabled,"settlement unlocked")
 var guild=forge.guild
 var contract: Dictionary=guild.EXAMS[0].duplicate()
 contract.merge({"kind":"sword","hits":3,"grade":0,"exam":0,"due":farm.day,"opened_ms":0,"deadline_ms":int(Time.get_unix_time_from_system()*1000.)+30000},true)
 guild.data(farm).contract=contract
 bench.finish_button.pressed.emit()
 await create_timer(1.9).timeout
 var ledger=bench.guild_ledger
 var deliver=ledger.body.find_child("ForgeDeliverContract",true,false)
 check(ledger.visible and deliver!=null and not deliver.disabled,"valid exam has a delivery action")
 check(ledger.body.find_child("ForgeContractSeals",true,false)!=null,"contract progress stamps")
 contract.deadline_ms=1
 bench._process(.02)
 check(ledger.body.find_child("ForgeDeliverContract",true,false)==null,"expired exam removes stale offer in-place")
 var quote: int=guild.buyer_quote(farm,forge.appraisal(ready))
 var fee: int=guild.listing_fee(quote)
 var menu=ledger.body.find_child("ForgeAuctionReserve",true,false)
 check(menu is OptionButton,"auction selector")
 if menu is OptionButton:
  for pct in [90,105,120]:
   menu.item_selected.emit(menu.get_item_index(pct))
   var line=ledger.body.get_node("ForgeAuctionPreview")
   var minimum:=ceili(quote*pct*.01)
   var net:=roundi(minimum*.94)-fee
   check(line.text.contains("底价 %d"%minimum) and line.text.contains("净得 %d"%net),"net after both fees: %s"%pct)
   await frames()
   check(line.get_line_count()==1,"auction preview fits")
 var listing=ledger.body.find_child("ForgeListAuction",true,false)
 if listing and not listing.disabled:listing.pressed.emit()
 check(guild.data(farm).lots.size()==1 and guild.data(farm).lots[0].reserve==ceili(quote*120*.01),"listed at chosen reserve")
 bench.leave()
 check(not bench.active,"return to farm")
 print("FORGE RHYTHM checks=",checks," failures=",errors)
 quit(0 if errors==0 else 1)
