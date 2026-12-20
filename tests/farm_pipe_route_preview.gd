extends SceneTree
## Isolated topology diagnostics, independent of Farm/save to prove popups
## cannot accidentally water, spend, or expand the player's selected grid.
const Graph:=preload("res://scripts/farm_pipe_network.gd")
const Preview:=preload("res://scripts/farm_pipe_route_preview.gd")
var checked:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checked+=1
	if not ok:
		failures+=1
		push_error("PIPE_ROUTE "+label)

func state(pipes:Array[String],heads:Array[String],open:=false)->Dictionary:
	var topology:=Graph.topology(0,pipes,heads)
	topology.merge({"active":true,"open":open,"editable":true,"pipes":pipes.duplicate(),"nozzles":heads.duplicate()})
	return topology

func _initialize()->void:
	var shared:=state(["6:1","6:0","5:0","4:0","3:0"],["5:0","3:0"])
	var old_copy:=shared.duplicate(true)
	var cut:=Graph.diagnose_edit(shared,Vector2i(4,0),"remove",0,{"ok":true})
	var loss:=Preview.edge_roles(cut,shared,"4:0")
	check(Preview.end_roles(cut,0)=={"3:0":"lost","6:2":"source"},"only the exact lost outlet and source get end marks")
	check(cut.before==[1,2] and cut.after==[2] and cut.lost==[1] and not cut.valve_open_after,"same topology coverage while closed")
	check(loss.size()==2 and loss.get("4:0>5:0")=="loss" and loss.get("3:0>4:0")=="loss","only orphaned branch edges marked")
	check(not loss.has("6:0>6:1") and not loss.has("5:0>6:0"),"usable commonly shared path never represented as severed")
	check(shared==old_copy,"forecast does not mutate authoritative input")
	cut.paths_before[1].clear()
	cut.paths_after[2].clear()
	check(shared==old_copy,"forecast copies both arrays, even before topology")
	var disconnected:=state(["6:0","5:0"],["5:0"])
	var forecast:=Graph.diagnose_edit(disconnected,Vector2i(6,1),"pipe",0,{"ok":true})
	var add:=Preview.edge_roles(forecast,disconnected,"6:1")
	check(Preview.end_roles(forecast,0)=={"5:0":"gained","6:2":"source"},"only the exact gained outlet and source get end marks")
	check(forecast.after==[2] and forecast.gained==[2] and not forecast.valve_open_after and add.size()==3 and add.values().count("gain")==3,"connecting a dry branch previews its three actual edges but never opens valve")
	var refused:=Graph.diagnose_edit(disconnected,Vector2i(6,1),"pipe",0,{"ok":false})
	var no:=Preview.edge_roles(refused,disconnected,"6:1")
	check(no.is_empty() and not refused.preview and refused.paths_before==refused.paths_after,"rejected quote cannot forecast a planned join")
	var dry:=Preview.edge_roles(refused,disconnected,"5:0")
	check(dry.size()==1 and dry.get("5:0>6:0")=="dry" and not dry.has("6:0>6:1"),"dry branch only gets existing nearby connection")
	var working:=Graph.diagnose_edit(shared,Vector2i(5,0),"pipe",0,{"ok":false})
	var inspection:=Preview.edge_roles(working,shared,"5:0")
	check(not working.preview and inspection.size()==5 and inspection.values().count("connected")==5,"inspect existing feed independent of hypothetical edit and valve")
	var ring:=state(["6:1","6:0","5:0","5:2","4:2","4:1","4:0"],["5:0"],true)
	var change:=Graph.diagnose_edit(ring,Vector2i(6,1),"remove",0,{"ok":true})
	var detour:=Preview.edge_roles(change,ring,"6:1")
	check(Preview.end_roles(change,0)=={"5:0":"rerouted","6:2":"source"},"same mouth gains a reroute mark and never a fictitious outage symbol")
	check(change.rerouted==[2] and change.gained.is_empty() and change.lost.is_empty() and change.after==change.before,"loop reroutes without a phantom coverage change")
	check(detour.get("6:1>6:2")=="detour_old" and detour.get("4:1>4:2")=="detour_new" and detour.values().count("detour_new")==5,"both the relinquished and genuine alternate route shown")
	var injected:Dictionary={"preview":true,"gained":[0],"paths_after":{0:["6:2","5:1","3:3","invalid"]}}
	check(Preview.edge_roles(injected,{},"6:2").is_empty(),"non-neighbor and malformed entries cannot suggest imaginary connections")
	print("PIPE_ROUTE_PREVIEW_RESULT ",checked-failures,"/",checked," PID ",OS.get_process_id())
	quit(int(failures>0))
