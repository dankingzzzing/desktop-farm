extends "res://tests/farm_pipe_network.gd"
## The optional J8 pump must use exactly the same atomic payment rules as old pipes.
func snapshot_supply(section:int)->Dictionary:
 return { "net":net(section).duplicate(true), "cash":farm.coins, "bytes":previous_bytes(), "signals":valve_events.size() }
func rejected(section:int,action:String,label:String)->void:
 var before:=snapshot_supply(section)
 var changed:bool=farm.irrigation.configure(section,action)
 var now:=snapshot_supply(section)
 check(not changed and before==now,label)
func run()->void:
 farm=root.get_node("Farm");slot=farm.save_dir
 if not safe_slot():quit(2);return
 farm.irrigation_changed.connect(observe_valve)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 if not check(await frame_until(func():return game._world_ready,50.),"runtime boot"):quit(4);return
 game.set_process(false)
 if not two_fields():quit(4);return
 if not add_segment("6:1"):quit(4);return
 var neighbor:=net(1).duplicate(true)
 farm.coins=44
 if not check(farm.save_game(),"fresh near-threshold wallet"):quit(4);return
 rejected(0,"install","one coin short rejects installation with no debit/record/signal")
 farm.coins=210
 if not check(farm.save_game(),"adequate balance fixture"):quit(4);return
 rejected(1,"install","other field without a custom network cannot install")
 rejected(0,"bogus","unsupported modality changes nothing")
 var obstruct:=pending_backup()
 if not check(DirAccess.make_dir_absolute(obstruct)==OK,"create only empty temporary blocker in isolated save"):quit(4);return
 rejected(0,"install","failed durable write cannot charge or install a pump")
 if not check(DirAccess.remove_absolute(obstruct)==OK,"restore isolated write operation"):quit(4);return
 check(farm.irrigation.configure(0,"install") and farm.coins==165 and net().supply.pump==1,"exact one-time install 45")
 rejected(0,"install","repeated purchase rejected atomically")
 rejected(0,"service","undamaged filter cannot charge for repairs")
 for tier in [2,3]:
  var coins:int=farm.coins
  check(farm.irrigation.configure(0,"upgrade") and farm.coins==coins-55 and net().supply.pump==tier,"exact price and one tier: "+str(tier))
 rejected(0,"upgrade","tier III cap does not consume money")
 check(farm.irrigation.configure(0,"mode") and farm.coins==55 and net().supply.drip,"mode switch without money")
 var settled:Dictionary=net().supply.duplicate(true)
 check(farm.load_game(false,false) and net().supply==settled and net(1)==neighbor and farm.coins==55,"reload persists exact wallet, tank, pump and does not mutate neighbor")
 game.queue_free();await process_frame;await process_frame
 print("J84_ATOMIC_RESULT ",checks-fails,"/",checks)
 quit(int(fails>0))
