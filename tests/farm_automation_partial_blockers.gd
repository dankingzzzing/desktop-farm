extends "res://tests/farm_automation_loop.gd"
## Thin integration: a ready job must not hide actual blocked beds in its row.

func run() -> void:
	farm=root.get_node("Farm")
	slot=farm.save_dir
	print("FARM_PARTIAL_BLOCKERS_PID ",OS.get_process_id())
	if not safe_slot():quit(2);return
	farm.new_farm(false)
	farm.weather="sun"
	farm.weather_mode="sun"
	farm.coins=360
	for cell:String in ["6:1","6:0","5:0"]:
		check(farm.edit_irrigation_network(0,"pipe",cell),"build real route: "+cell)
	check(farm.edit_irrigation_network(0,"nozzle","5:0"),"install one actual connected outlet")
	check(farm.set_irrigation_valve(0,true) and enable("water"),"activate authored network")
	for i:int in [0,1,2]:stage_plot(i,"carrot",.3,0.)
	var net:Dictionary=farm.irrigation_network_state(0)
	var connected:int=int(net.wet[0]) if net.wet.size()==1 else -1
	if not check(connected>=0 and connected<3,"fixture has only one physically supplied bed"):quit(1);return
	var s:=status()
	check(s.water_code=="ready" and s.water_count==1 and s.water_fixable=={"unconnected":2}
		and farm.automation.preview_batch(0,"water").indices==[connected],"supplied batch coexists with two dry unconnected beds")
	s.water_fixable.clear()
	check(status().water_fixable=={"unconnected":2},"settings caller cannot erase future computed diagnostic facts")
	farm.plots[(connected+1)%3].moisture=80.
	check(status().water_fixable=={"unconnected":1},"wet disconnected bed is not falsely a current task")
	check(farm.set_irrigation_valve(0,false) and status().water_code=="valve_closed" and status().water_fixable.is_empty(),
		"closed valve remains whole-job blocker, not a false count of disconnected beds")
	farm.seeds=1
	stage_plot(0,"",0.,0.,"carrot",0)
	stage_plot(1,"",0.,0.,"carrot",1)
	stage_plot(2,"",0.,0.,"wind_bell",0)
	check(enable("sow"),"enable repeat sow using actual stored histories")
	s=status()
	var preview:Dictionary=farm.automation.preview_batch(0,"sow")
	check(s.sow_code=="ready" and s.sow_count==1 and s.sow_fixable=={"seed_shortage":1,"crop_locked":1}
		and preview.indices==[0] and preview.seed_cost==1,"affordable batch doesn't hide premium seed shortage or locked crop")
	stage_plot(2,"",0.,0.)
	check(status().sow_fixable=={"seed_shortage":1} and status().sow_code=="ready","untouched no-history beds are not partial blockers")
	stage_plot(0,"",0.,0.)
	stage_plot(1,"",0.,0.)
	check(status().sow_code=="no_history" and status().sow_fixable.is_empty(),"no-history can still be the primary reason when it is true for the whole job")
	print("FARM_AUTOMATION_PARTIAL_BLOCKERS_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
