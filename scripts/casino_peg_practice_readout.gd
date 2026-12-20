extends RefCounted
## Only the cabinet readout. This has no access to a wallet, RNG, save, action
## dispatcher or progression. The drill describes a chart; the physical path
## independently witnesses what reached a specific pocket.

const INLETS := ["left","middle","right"]
const CAPTIONS := ["左","中","右"]
var active := false
var target := -1
var route := ""
var selected := ""
var phase := ""
var reported := -1
var matched := false
var expected_turns := -1
var observed_turns := -1
var observed_inlet := -1
var observed_pocket := -1

func update(on:bool,goal:int,chart:String,lane:String,step:String,landed:int,hit:bool) -> bool:
	if not on and not active:return false
	if on==active and goal==target and chart==route and lane==selected and step==phase and landed==reported and hit==matched:return false
	if not on or not active or goal!=target or chart!=route or lane!=selected or step not in ["result","complete"]:
		observed_turns=-1
		observed_inlet=-1
		observed_pocket=-1
	if chart!=route:expected_turns=_chart_mask(chart)
	active=on
	target=goal
	route=chart
	selected=lane
	phase=step
	reported=landed
	matched=hit
	return true

# Keep the four printed turns distinct. Alternate legal routes can start
# in the same inlet and reach the same pocket, without following this chart.
func _chart_mask(chart:String) -> int:
	var turns:=chart.split(" ",false)
	if turns.size()!=4:return -1
	var value:=0
	for turn in turns:
		if turn!="左" and turn!="右":return -1
		value=(value<<1)|int(turn=="右")
	return value

func witness(inlet:int,pocket:int,turns:int) -> bool:
	if not active or (inlet==observed_inlet and pocket==observed_pocket and turns==observed_turns):return false
	observed_turns=turns
	observed_inlet=inlet
	observed_pocket=pocket
	return true

func terminal_slot() -> int:
	if not active or phase not in ["result","complete"]:return -1
	if observed_inlet<0 or observed_inlet>=INLETS.size() or INLETS[observed_inlet]!=selected:return -1
	if expected_turns<0 or expected_turns!=observed_turns:return -1
	if reported!=observed_pocket or reported<1 or reported>7 or target<1 or target>7:return -1
	return reported-1

func header() -> String:
	if terminal_slot()>=0:
		if matched and reported==target:
			return "三谱完成 · 免费练习" if phase=="complete" else "读谱吻合 · 目标第%d格"%target
		return "练习记录 · 目标第%d格"%target
	return "免费练习 · 目标第%d格"%target if target>=1 and target<=7 else "免费练习 · 不计筹码"

func body() -> String:
	var i:=INLETS.find(selected)
	if terminal_slot()>=0:
		return "%s口 → 第%d格"%[CAPTIONS[i],reported]
	if phase=="rolling" or phase=="result" or phase=="complete":
		return "%s口 · 行进中"%CAPTIONS[i] if i>=0 and phase=="rolling" else "落点  —"
	return "钉谱  "+route.replace(" ","") if not route.is_empty() else "钉谱  —"
