extends SceneTree
## The real cabinet mesh is driven here with authored test records. End-to-end
## screenshots are captured separately by the production-input walkthrough.
const MACHINE:=preload("res://scripts/casino_world_side.gd")
const ROUTE:="右 左 右 左"
const LANE:=["left","middle","right"]
const CAPTION:=["左","中","右"]
var total:=0
var failed:=0
var cab:Node3D
var controls:Node3D
var result_label:Label3D
var title_label:Label3D
var tick:MeshInstance3D
var marble:MeshInstance3D
var tabs:Node3D
var flat:float
var paid_result_size:float

func _initialize() -> void:
	print("K31_REGISTER_PID ",OS.get_process_id())
	call_deferred("_run")

func check(ok:bool,why:String) -> void:
	total+=1
	if not ok:
		failed+=1
		push_error("FAIL "+why)

func expect_slot(index:int,why:String) -> void:
	var actual:Array=[]
	for i in 7:
		var tab:=tabs.get_node("PocketTab%d"%(i+1)) as Node3D
		if not is_equal_approx(tab.rotation.x,flat):actual.append(i+1)
	check(actual==([index] if index>0 else []) and tick.visible==(index>0),why)

func state(active:bool,goal:int,chart:String,lane:String,phase:String,landed:int,matched:bool) -> void:
	controls.call("set_practice_state",active,goal,chart,lane,phase,landed,matched)

func replay(path:Variant,progress:float,practice:=true,kind:="peg",ok:=true) -> void:
	cab.call("present",{"practice":practice,"ok":ok,"id":kind,"values":path},progress)

func _run() -> void:
	cab=MACHINE.build("peg")
	root.add_child(cab)
	controls=cab.get_node("PegControls")
	result_label=controls.get_node("RecordedPocket") as Label3D
	title_label=controls.get_node("GrossReturnStamp") as Label3D
	tick=controls.get_node("PocketWitness") as MeshInstance3D
	marble=cab.get_node("PegMarble") as MeshInstance3D
	tabs=controls.get_node("PocketRegister")
	flat=(tabs.get_node("PocketTab1") as Node3D).rotation.x
	paid_result_size=result_label.pixel_size
	var path:=[0,1,1,2,2]
	replay(path,1.,false)
	check(title_label.text.contains("返还含本金") and result_label.text.contains("×1"),"original recorded paid readout")
	expect_slot(3,"normal paid slot 3")
	state(true,3,ROUTE,"","choose",-1,false)
	replay([],0.)
	check(title_label.text=="免费练习 · 目标第3格" and result_label.text=="钉谱  右左右左","free title and four actual turns on cabinet")
	check(not marble.visible,"no pre-release marble")
	expect_slot(-1,"practice entry clears prior receipt")
	state(true,3,ROUTE,"left","rolling",-1,false)
	replay(path,.99)
	check(marble.visible and result_label.text=="左口 · 行进中","live marble and chosen inlet; no early receipt")
	expect_slot(-1,"late rolling but not settled")
	state(true,3,ROUTE,"left","result",3,true)
	expect_slot(-1,"authority alone cannot move peg register")
	for bad in [[],[0,1,2,3],[0,3,3,3,3],[0,1,1,2,"2"],[3,4,5,6,7]]:
		replay(bad,1.)
		check(not marble.visible,"invalid replay is not displayed: "+str(bad))
		expect_slot(-1,"invalid path cannot lift a tab")
	replay(path,.99999)
	expect_slot(-1,"never settle a fraction early")
	replay(path,1.,false)
	expect_slot(-1,"a wager receipt arriving during practice is ignored")
	check(not marble.visible,"no paid marble leaks into practice")
	replay(path,1.,true,"cup")
	expect_slot(-1,"reject tagged wrong game")
	replay(path,1.,true,"peg",false)
	expect_slot(-1,"reject unsuccessful receipt")
	replay([0,0,1,2,2],1.)
	expect_slot(-1,"alternative route with the same start and finish cannot confirm the printed chart")
	replay([1,2,2,3,3],1.)
	expect_slot(-1,"a path from a different chosen inlet is not evidence")
	replay(path,1.)
	expect_slot(3,"exact selected inlet, four turns, actual pocket and integer target")
	check(title_label.text=="读谱吻合 · 目标第3格" and result_label.text=="左口 → 第3格","truthful correct readout")
	state(true,3,ROUTE,"left","result",4,true)
	expect_slot(-1,"receipt disagreement with observed world slot clears without another frame")
	for lane in 3:
		for turns in 16:
			var value:=lane
			var series:=[value]
			var chart:=PackedStringArray()
			for move in 4:
				var step:=(turns>>(3-move))&1
				value+=step
				series.append(value)
				chart.append("右" if step else "左")
			var goal:=value+1
			var symbols:=" ".join(chart)
			state(true,goal,symbols,LANE[lane],"choose",-1,false)
			state(true,goal,symbols,LANE[lane],"result",goal,true)
			replay(series,1.)
			expect_slot(goal,"legal route: "+str([lane,symbols,goal]))
			check(result_label.text=="%s口 → 第%d格"%[CAPTION[lane],goal] and not result_label.text.contains("×"),"observed lane and pocket only")
	state(true,3,ROUTE,"right","result",5,false)
	replay([2,3,3,4,4],1.)
	expect_slot(5,"a genuine non-target landing still shows its actual pocket")
	check(title_label.text=="练习记录 · 目标第3格" and result_label.text=="右口 → 第5格","no fabricated near miss or consolation")
	state(true,3,"左 左 右 左","middle","complete",3,true)
	replay([1,1,1,2,2],1.)
	expect_slot(3,"actual final authored chart")
	check(title_label.text=="三谱完成 · 免费练习" and result_label.text=="中口 → 第3格","completion remains zero cost; no multiplier")
	state(false,-1,"","","off",-1,false)
	replay(path,1.)
	check(not marble.visible and title_label.text.contains("返还含本金") and not result_label.text.contains("×") and is_equal_approx(result_label.pixel_size,paid_result_size),"free callback after exit cannot publish into normal mode")
	expect_slot(-1,"no ghost payout on exit")
	replay([2,3,4,5,6],1.,false)
	expect_slot(7,"ordinary paid end pocket unchanged after exercise")
	check(result_label.text=="第 7 格  ·  ×3","ordinary recorded gross return restored")
	root.remove_child(cab)
	cab.free()
	print("K31_PEG_REGISTER_RESULT ",total-failed,"/",total," PID ",OS.get_process_id())
	quit(0 if failed==0 else 1)
