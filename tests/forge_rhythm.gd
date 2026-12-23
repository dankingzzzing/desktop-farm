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

func check_actions(bench:CanvasLayer,label:String)->void:
 var panel:Rect2=bench.bench_panel.get_global_rect()
 var screen:Rect2=bench.get_viewport().get_visible_rect()
 for child in bench.bench_actions.get_children():
  if child is BaseButton and child.visible:
   var rect:Rect2=child.get_global_rect()
   check(panel.grow(1.).encloses(rect) and screen.grow(1.).encloses(rect),"action fully inside panel and viewport "+label+" "+child.name+" button="+str(rect)+" panel="+str(panel)+" viewport="+str(screen))

func ck_fusion_finish(forge:RefCounted,farm:Node,bench:CanvasLayer)->void:
 var before:int=forge.owned_weapons(farm).size()
 bench.finish_button.pressed.emit()
 await create_timer(3.2).timeout
 check(forge.draft(farm).is_empty() and forge.owned_weapons(farm).size()==before+1,"independent finishes and auto-stores")
 check(not bench.guild_ledger.visible and not forge.store_finished(farm),"no selector or duplicate storage")
 bench._refresh()

func exercise() -> void:
 var farm=root.get_node("Farm")
 var opts:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not opts.any(func(s):return s.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use --test with a new empty --save-dir.")
  quit(2)
  return
 create_timer(120.).timeout.connect(func():quit(90))
 var requested:=Vector2i.ZERO
 for opt in opts:
  if opt.begins_with("--qa-resolution="):
   var xy:PackedStringArray=opt.trim_prefix("--qa-resolution=").split("x")
   if xy.size()==2:requested=Vector2i(int(xy[0]),int(xy[1]))
 if requested!=Vector2i.ZERO:
  root.mode=Window.MODE_WINDOWED
  root.borderless=true
  root.size=requested
 farm.new_farm()
 farm.muted=true
 farm.coins=500
 farm.construction.data().materials.wood=3
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 if requested!=Vector2i.ZERO:
  check(root.size==requested,"exact requested resolution actual="+str(root.size)+" requested="+str(requested))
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
 check(forge.draft(farm).phase=="cold" and bench.heat_button.visible and not bench.hammer_button.visible,"cold blank only permits heating")
 check_actions(bench,"cold")
 var wood:int=farm.construction.data().materials.wood
 bench.heat_button.pressed.emit()
 await create_timer(4.4).timeout
 check(forge.draft(farm).phase=="heated","first heat completed by automatic animation")
 check(bench.cool_button.visible and not bench.hammer_button.visible,"normalizing action exposed")
 check_actions(bench,"heated")
 bench.cool_button.pressed.emit()
 await create_timer(4.4).timeout
 check(forge.draft(farm).phase=="forge","automatic normalize opens forging")
 check(bench.hammer_button.visible and bench.finish_button.visible and not bench.heat_button.visible and not bench.cool_button.visible,"forging action row is contextual")
 check(farm.construction.data().materials.wood==wood,"initial heat costs no wood")
 var initial:Dictionary=forge.draft(farm).duplicate(true)
 for seed in range(1,2000):
  forge.rng.seed=seed
  var before_rng:int=forge.rng.state
  var roll:int=forge.rng.randi_range(1,1000)
  forge.rng.state=before_rng
  if forge.choose_outcome(forge.odds(initial),roll)=="steady":break
 bench.hammer_button.button_down.emit()
 bench.hammer_button.button_up.emit()
 bench.hammer_button.pressed.emit()
 await create_timer(1.3).timeout
 var piece:Dictionary=forge.draft(farm)
 check(piece.hits==1 and piece.strikes==1,"one committed manual strike")
 for key in forge.odds(piece):
  check(bench.workshop._odds_values[key].text=="%.1f%%"%(float(forge.odds(piece)[key])/10.),"plaque odds match: "+key)
 check_actions(bench,"forge")
 check(not forge.complete_treatment(farm,"heat") and not forge.complete_treatment(farm,"quench"),"extra ordinary heat/quench blocked")
 check(not forge.store_finished(farm),"unfinalized work cannot be banked")
 check(bench.finish_button.text=="最终加热" and not bench.finish_button.disabled,"single final heat action")
 bench.finish_button.pressed.emit()
 check(forge.draft(farm).phase=="finishing" and bench._treatment=="heat" and not bench.hammer_button.visible,"one press commits and starts final heat")
 bench.finish_button.pressed.emit()
 check(bench._treatment=="heat" and not forge.can_strike(forge.draft(farm)),"repeat press cannot reopen forging")
 check_actions(bench,"finishing")
 await create_timer(4.4).timeout
 check(forge.draft(farm).phase=="final_heated","second automatic heating")
 check_actions(bench,"final_heated")
 bench.cool_button.pressed.emit()
 await create_timer(4.4).timeout
 await create_timer(2.8).timeout
 check(forge.draft(farm).is_empty() and forge.owned_weapons(farm).size()==1,"final quench autobanks and frees bench without a click")
 check(not bench.guild_ledger.visible,"no automatic settlement window")
 check_actions(bench,"idle after display")
 check(farm.construction.data().materials.wood==wood,"both heating steps cost no wood")
 var ready:Dictionary=forge.owned_weapons(farm)[0]
 var guild=forge.guild
 var xp_saved:int=guild.data(farm).experience
 check(xp_saved==guild.experience_for(ready) and not forge.store_finished(farm),"one craft XP, no repeat store")
 check(farm.load_game(false) and forge.owned_weapons(farm)[0].uid==ready.uid and guild.data(farm).experience==xp_saved,"UID/XP/codex durable")
 var ledger=bench.guild_ledger
 ledger.open("guild")
 await frames()
 var cards=ledger.body.find_child("ForgeOfferCards",true,false)
 check(ledger.visible and cards!=null and cards.get_child_count()==3,"three real cards")
 if cards!=null:
  for card in cards.get_children():
   check(card.find_child("OfferRequirement",true,false)!=null,"each card shows exact condition")
   check(card.find_child("OfferReward",true,false)!=null,"each card shows reward")
   check(card.find_child("OfferWeaponIcon",true,false)!=null,"existing official icon visible")
 check(ledger.SECTIONS==["guild","catalog","inventory"],"three requested tabs")
 check(not ledger.has_method("_sale") and not ledger.has_method("_auctions"),"no former settlement or auction handlers")
 for old_name in ["ForgeAuctionReserve","ForgeListAuction","ForgeAuctionPreview"]:
  check(ledger.find_child(old_name,true,false)==null,"absent obsolete action "+old_name)
 ledger.open("inventory")
 await frames()
 check(ledger.body.find_child("ForgeOwnedCount",true,false)!=null,"autobanked UID accessible from armory")
 ledger.hide()
 bench._refresh()
 # Fusion must not debit at selection, during animation, or after cancellation.
 farm.seeds=15
 farm.lots.add("fish",4,{"stars":2})
 for family in ["world_tree_blade","streamfish_blade"]:
  var count_coins:int=farm.coins
  var count_seeds:int=farm.seeds
  var count_fish:int=farm.inventory.get("fish",0)
  bench.pick[family].pressed.emit()
  await frames()
  check(bench._fusion_id==family and forge.draft(farm).is_empty(),"fusion selected but not committed: "+family)
  check(farm.coins==count_coins and farm.seeds==count_seeds and farm.inventory.get("fish",0)==count_fish,"no debit before fusion: "+family)
  bench.fusion_cancel.pressed.emit()
  await create_timer(2.8).timeout
  check(bench._fusion_id=="" and forge.draft(farm).is_empty(),"cancel clears preview without draft: "+family)
  check(farm.coins==count_coins and farm.seeds==count_seeds and farm.inventory.get("fish",0)==count_fish,"cancel preserves all costs: "+family)
  bench.pick[family].pressed.emit()
  await create_timer(4.4).timeout
  check(bench._fusion_id=="" and forge.draft(farm).get("id")==family and forge.draft(farm).get("phase")=="forge","fusion creates forge-ready draft: "+family)
  check(farm.coins==count_coins-25 and farm.seeds==count_seeds-(1 if family=="world_tree_blade" else 0) and int(farm.inventory.get("fish",0))==count_fish-(1 if family=="streamfish_blade" else 0),"fusion original cost debited once: "+family)
  bench._finish_fusion(family)
  check(farm.coins==count_coins-25 and farm.seeds==count_seeds-(1 if family=="world_tree_blade" else 0) and int(farm.inventory.get("fish",0))==count_fish-(1 if family=="streamfish_blade" else 0),"duplicate animation completion can't debit again: "+family)
  check(bench.finish_button.text=="完成锻造" and not bench.heat_button.visible,"no final heat for "+family)
  await ck_fusion_finish(forge,farm,bench)
 bench.leave()
 check(not bench.active,"return to farm")
 var old:Dictionary=forge._new_job("iron")
 old.erase("phase")
 old.erase("strikes")
 old.hits=5
 old.strain=60
 old.brittle=12
 old.heat=68
 old.sharp=30
 old.body=40
 old.tone=50
 old.grade=2
 old.quenches=1
 forge.state(farm).draft=old
 check(farm.save_game() and farm.load_game(false),"read legacy draft")
 var migrated:Dictionary=forge.draft(farm)
 check(migrated.hits==5 and migrated.strikes==5,"preserve legacy level and strike count")
 check(migrated.phase=="forge","legacy work remains forgeable")
 for obsolete in ["strain","heat","brittle","sharp","body","tone","grade","quenches"]:
  check(not migrated.has(obsolete),"removed obsolete field "+obsolete)
 check(farm.save_game() and farm.load_game(false) and forge.draft(farm)==migrated,"legacy migration stable on reload")
 print("FORGE RHYTHM checks=",checks," failures=",errors)
 quit(0 if errors==0 else 1)
