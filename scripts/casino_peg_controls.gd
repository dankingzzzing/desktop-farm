extends Node3D
## Original front-mounted stepping gate and sprung plunger for 1F bagatelle.
## The Visit supplies draft/round state. This never selects a result, drives
## PegMarble, touches money or starts a round.
const Side := preload("res://scripts/casino_side.gd")
const ContactFoley := preload("res://scripts/casino_peg_contact.gd")
var _key_foley: ContactFoley
const PICK_LAYER := 1 << 6
const PICK_META := &"casino_peg_action"
const MOUNT_AT := Vector3(0,-.208,.910) # In the existing CasinoLiveSecondary frame.
const LANES := ["left","middle","right"]
const CAPTIONS := ["左","中","右"]
const DETENTS := [-.535,-.287,-.039]
const BRASS := Color("c1a574")
const ENAMEL := Color("f1e4c5")
const MUTED := Color("b8b498")
const INK := Color("3a382c")

var _panel: Node3D
var _gate: Node3D
var _plunger: Node3D
var _spring: MeshInstance3D
var _fork: Node3D
const PARK_X := -.515
const LANE_PITCH := .243
const SPRING_LENGTH := .061
const STROKE := .029
const INLET_STROKE := .011
const BOARD_ORIGIN := Vector3(0,0,-.05)
const BOARD_PITCH := .46
const POCKET_COUNT := 7
const TAB_FLAT := -1.38
const TAB_RAISED := -.77
var _stroke := 0.0:
	set(value):
		_stroke = clampf(value,0.0,1.0)
		_plunger.position.z = -STROKE*_stroke
		_spring.scale.z = (SPRING_LENGTH-STROKE*_stroke)/SPRING_LENGTH

var _stake_key: Node3D
var _stake_label: Label3D
var _launch_label: Label3D
var _launch_face: StandardMaterial3D
var _stake_face: StandardMaterial3D
var _landing_header: Label3D
var _drill_register := preload("res://scripts/casino_peg_practice_readout.gd").new()
var _pocket_text: Label3D
var _landing_tick: MeshInstance3D
var _pocket_tabs: Array[Node3D] = []
var _landing_slot := -1
var _landing_multiplier := -1
var _detents: Dictionary[String, StandardMaterial3D] = {}
var _inlets: Dictionary[String, MeshInstance3D] = {}
var _keycaps: Dictionary[String, Node3D] = {}
var _targets: Dictionary[String, StaticBody3D] = {}
var _motion: Dictionary[String, Tween] = {}
var _choice := ""
var _stake := 0
var _can_launch := false
var _moving := false
var _available := true
var _focus := ""
# This key is a mode selector, not a release, and is usable without chips.
var _practice_key: Node3D
var _practice_face: StandardMaterial3D
var _practice_stamp: Label3D
var _practice_active := false
var _practice_lane := ""
var _practice_phase := ""
var _practice_matched := false

func build() -> Node3D:
	if is_instance_valid(_panel):return self
	name = "PegControls"
	position = MOUNT_AT
	_panel = Node3D.new()
	_panel.name = "CabinetApron"
	_panel.rotation.x = -.24 # Face normal leans up toward a standing player.
	add_child(_panel)
	# Two short metal brackets disappear into the existing wood front. The
	# panel remains below the seven payout pockets with a free air gap.
	var bracket := _mat("746047",.20)
	for x: float in [-.635,.632]:
		_box(self,"CaseBracket",Vector3(x,-.045,-.112),Vector3(.085,.116,.237),bracket)
	_box(_panel,"AshCase",Vector3.ZERO,Vector3(1.49,.259,.087),_mat("765436"))
	_box(_panel,"FoldedEdge",Vector3(0,0,.045),Vector3(1.444,.232,.017),_mat("a38a61",.33))
	_box(_panel,"GreenEnamel",Vector3(0,0,.056),Vector3(1.409,.204,.009),_mat("293d39"))
	_box(_panel,"SelectorTrack",Vector3(-.287,.055,.064),Vector3(.687,.039,.010),_mat("222d2a"))
	var screw := _mat("a28d67",.47)
	for x: float in [-.662,.661]:
		for y: float in [-.082,.082]:
			_round(_panel,"CaptiveRivet",Vector3(x,y,.063),.012,.007,screw)
	for i in LANES.size():_mount_detent(i)
	_build_feed_bridge()
	_gate = Node3D.new()
	_gate.name = "SteppingGate"
	_gate.position = Vector3(DETENTS[0],.053,.074)
	_panel.add_child(_gate)
	_box(_gate,"StrikerStem",Vector3(0,0,.006),Vector3(.068,.034,.016),_mat("b29864",.34))
	_round(_gate,"IndicatorKnob",Vector3(0,0,.022),.025,.025,_mat("ead2a0",.25))
	# Visually distinguish the small rectangular stake ratchet from the
	# round, spring-loaded release that commits the shown stake.
	var stake_body := _pick("stake",Vector3(.218,-.003,.075),Vector3(.195,.151,.088))
	_box(stake_body,"StakeCollar",Vector3.ZERO,Vector3(.205,.126,.031),_mat("866f50",.22))
	_stake_key = Node3D.new()
	_stake_key.name = "StakeRatchet"
	stake_body.add_child(_stake_key)
	_stake_face = _mat("685840")
	_box(_stake_key,"OchreCap",Vector3(0,0,.025),Vector3(.178,.100,.030),_stake_face)
	_stake_label = _caption(_stake_key,"ShownStake","筹码 —",Vector3(0,0,.043),.035)
	var release := _pick("launch",Vector3(.491,-.001,.091),Vector3(.222,.192,.118))
	_round(release,"FixedBrassCollar",Vector3(0,0,-.014),.091,.038,_mat("a4875f",.38),16)
	_plunger = Node3D.new()
	_plunger.name = "ReleasePlunger"
	release.add_child(_plunger)
	_round(_plunger,"GuideRod",Vector3(0,0,.029),.022,.085,_mat("514b42",.45),12)
	_spring = _mesh(release,"ExposedHelicalSpring",Vector3(0,0,.006),_spring_mesh(),_mat("d7b879",.6))
	_round(_plunger,"BearingWasher",Vector3(0,0,.067),.050,.008,_mat("946e43",.35),16)
	_launch_face = _mat("956448",.13)
	_round(_plunger,"RoundedCap",Vector3(0,0,.083),.073,.027,_launch_face,16)
	_launch_label = _caption(_plunger,"ReleaseStamp","投珠",Vector3(0,0,.099),.040)
	_build_practice_switch()
	_build_operation_engraving()
	_build_pocket_register()
	_build_landing_readout()
	_sync(true)
	_sync_landing()
	return self

# A separately bolted side ear wraps around the original apron. The upper
# press pad is one rocker; neither the stake ratchet nor the inlet keys open it.
func _build_practice_switch() -> void:
	var at := Vector3(.812,.029,.034)
	var switch := _pick("practice",at,Vector3(.326,.195,.098))
	var brass := _mat("9e8051",.36)
	_box(_panel,"PracticeMount",Vector3(.712,.020,.002),Vector3(.292,.168,.053),_mat("775436"))
	_box(switch,"Escutcheon",Vector3.ZERO,Vector3(.340,.201,.045),brass)
	_box(switch,"Seat",Vector3(0,0,.025),Vector3(.317,.182,.012),_mat("193e3b"))
	_practice_key = Node3D.new()
	_practice_key.name = "ModeRocker"
	_practice_key.position = Vector3(0,.027,.039)
	switch.add_child(_practice_key)
	_practice_face = _mat("275653",.12)
	_box(_practice_key,"PivotFace",Vector3.ZERO,Vector3(.276,.101,.025),_practice_face)
	_box(_practice_key,"ThumbRidge",Vector3(-.111,0,.016),Vector3(.010,.071,.012),brass)
	_practice_stamp = _caption(_practice_key,"ModeStamp","练习",Vector3(.011,0,.018),.052)
	_caption(switch,"FreeStamp","不扣筹码",Vector3(0,-.055,.035),.037)

# The labels are diegetic, with a single connected brass cap over the
# three inlet keys and a separate stamp over the only release actuator.
# The stake ratchet sits in the gap: setting it is optional, not step 2.
func _build_operation_engraving() -> void:
	var selector := Node3D.new()
	selector.name = "InletGuide"
	selector.position = Vector3(DETENTS[1],.099,.066)
	_panel.add_child(selector)
	var brass := _mat("bf9b61",.35)
	var enamel := _mat("354641",.17)
	_box(selector,"SelectorGroupingBar",Vector3.ZERO,Vector3(.701,.011,.012),brass)
	for side:float in [-1.,1.]:
		_box(selector,"BentGuideEnd",Vector3(side*.343,-.014,0),Vector3(.016,.034,.012),brass)
	_box(selector,"ChoosePlate",Vector3(0,.006,.009),Vector3(.229,.040,.011),enamel)
	_caption(selector,"ChooseStamp","1  选投口",Vector3(0,.005,.017),.029)
	var release := Node3D.new()
	release.name = "ReleaseGuide"
	release.position = Vector3(.491,.110,.069)
	_panel.add_child(release)
	_box(release,"ReleasePlate",Vector3.ZERO,Vector3(.224,.044,.014),brass)
	_box(release,"ReleaseInset",Vector3(0,0,.009),Vector3(.207,.034,.007),_mat("533c33",.2))
	_caption(release,"PressStamp","2  按压杆",Vector3(0,0,.014),.031)

# The cross-feed is part of this specific three-inlet bagatelle. A clear span
# below the guide and between its two tines keeps the actual marble in view.
func _build_feed_bridge() -> void:
	var bridge := Node3D.new()
	bridge.name = "FeedBridge"
	bridge.rotation.x = .46
	bridge.position = Vector3(0,0,-.05)+bridge.basis*Vector3(0,.324,-.606)-MOUNT_AT
	add_child(bridge)
	var iron := _mat("534941",.32)
	var metal := _mat("c9a263",.40)
	for x:float in [-.641,.375]:
		_box(bridge,"EndMount",Vector3(x,-.035,-.034),Vector3(.048,.088,.126),iron)
	_box(bridge,"GuideRail",Vector3(-.133,0,0),Vector3(1.055,.026,.034),metal)
	_fork = Node3D.new()
	_fork.name = "SlidingFeedFork"
	_fork.position.x = PARK_X
	bridge.add_child(_fork)
	_box(_fork,"TravelShoe",Vector3(0,0,.018),Vector3(.183,.047,.063),_mat("946640",.22))
	for side:float in [-1.,1.]:
		var tine := _box(_fork,"FeedTine",Vector3(side*.086,-.036,.044),Vector3(.018,.081,.042),metal)
		tine.rotation.z = side*.12

# One indexed, low-poly helix, not separate ring impostors. Built once; the
# accepted key stroke only shortens its axial span between two fixed seats.
func _spring_mesh() -> ArrayMesh:
	const STEPS := 42
	const SIDES := 6
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(STEPS+1):
		var t := float(i)/float(STEPS)
		var angle := t*TAU*3.5
		var radial := Vector3(cos(angle),sin(angle),0.)
		var center := radial*.039+Vector3.BACK*(t*SPRING_LENGTH)
		var tangent := Vector3(-sin(angle),cos(angle),SPRING_LENGTH/(TAU*3.5*.039)).normalized()
		var across := radial.cross(tangent).normalized()
		for j in SIDES:
			var normal := radial*cos(TAU*j/SIDES)+across*sin(TAU*j/SIDES)
			surface.set_normal(normal)
			surface.add_vertex(center+normal*.0042)
	for i in STEPS:
		for j in SIDES:
			var a := i*SIDES+j
			var b := i*SIDES+(j+1)%SIDES
			for idx:int in [a,b,a+SIDES,b,b+SIDES,a+SIDES]:
				surface.add_index(idx)
	return surface.commit()

func _mount_detent(i: int) -> void:
	var lane: String = LANES[i]
	var target := _pick(lane,Vector3(DETENTS[i],.012,.078),Vector3(.206,.174,.085))
	_detents[lane] = _mat("51665a",.13)
	_round(target,"BrassDetent",Vector3(0,.044,-.006),.033,.014,_mat("927c55",.34))
	# The brass socket and pick shape stay fixed. Only the cap, its stamped
	# letter and its narrow raked edge move together, perpendicular to the apron.
	_box(target,"FixedKeySocket",Vector3(0,-.037,-.008),Vector3(.183,.088,.011),_mat("716854",.20))
	var cap := Node3D.new()
	cap.name = "InletKeycap"
	target.add_child(cap)
	_keycaps[lane] = cap
	_box(cap,"DetentKey",Vector3(0,-.037,.009),Vector3(.170,.075,.032),_detents[lane])
	var bevel := _box(cap,"PolishedShoulder",Vector3(0,-.003,.024),Vector3(.155,.007,.006),_mat("bab798",.28))
	bevel.rotation.x = -.45
	_caption(cap,"LaneStamp",CAPTIONS[i],Vector3(0,-.037,.027),.050)
	# A fixed, low-profile signal at the corresponding actual feed port.
	# Not a projectile or a future payout preview. First frame remains idle.
	var port := Node3D.new()
	port.name = "Inlet_%s" % lane
	port.rotation.x = .46 # Existing bagatelle pitch, not the front control.
	var board_mount := Vector3(0,0,-.05) + Basis(Vector3.RIGHT,.46)*Vector3((i-1)*.243,.198,-.727)
	port.position = board_mount - MOUNT_AT
	add_child(port)
	_inlets[lane] = _box(port,"InletTick",Vector3.ZERO,Vector3(.102,.009,.030),_mat("e7cf92",.18))

# A hinged brass index register is attached to the operator edge just beyond
# the mouth of the seven actual pockets. Flat tags are static location marks;
# only a recorded terminal result raises the matching tag above that row.
func _build_pocket_register() -> void:
	var lip := Node3D.new()
	lip.name = "PocketRegister"
	lip.rotation.x = BOARD_PITCH
	lip.position = BOARD_ORIGIN + lip.basis * Vector3(0,.148,.765)-MOUNT_AT
	add_child(lip)
	var brass := _mat("ac8758",.36)
	var iron := _mat("4c4035",.46)
	var stamp := _mat("3a4c45",.14)
	_box(lip,"HingeRail",Vector3.ZERO,Vector3(1.78,.038,.057),brass)
	for side:float in [-1.,1.]:
		_box(lip,"RailFoot",Vector3(side*.848,-.035,-.023),Vector3(.074,.079,.088),iron)
	for i in POCKET_COUNT:
		var tab := Node3D.new()
		tab.name = "PocketTab%d" % (i+1)
		tab.position = Vector3(float(i-3)*LANE_PITCH,.021,-.005)
		lip.add_child(tab)
		tab.rotation.x = TAB_FLAT
		_pocket_tabs.append(tab)
		_box(tab,"PressedBrass",Vector3(0,.039,0),Vector3(.147,.079,.013),brass)
		_box(tab,"EnamelInset",Vector3(0,.040,.008),Vector3(.124,.058,.006),stamp)
		_caption(tab,"PocketNumber",str(i+1),Vector3(0,.040,.013),.056)
		var axle := _round(lip,"HingePin",tab.position,.012,.154,iron)
		axle.rotation = Vector3(0,0,PI*.5)

func _build_landing_readout() -> void:
	# The left bay in the existing wooden backbox holds the result strip.
	# It is physically attached and visible even with the text panel closed.
	var at := Vector3(-.485,.725,-.468)-MOUNT_AT
	_box(self,"PocketReadoutCase",at,Vector3(.635,.161,.040),_mat("af905e",.34))
	_box(self,"PocketReadoutEnamel",at+Vector3.BACK*.022,Vector3(.607,.136,.013),_mat("243733"))
	_landing_header = _caption(self,"GrossReturnStamp","落点记录  /  返还含本金",at+Vector3(0,.043,.031),.027)
	_pocket_text = _caption(self,"RecordedPocket","落点  —",at+Vector3(0,-.023,.031),.063)
	_landing_tick = _box(self,"PocketWitness",Vector3.ZERO,Vector3(.108,.011,.028),_mat("e9cf9a"))
	_landing_tick.rotation.x = .46

## Optional world receipt uses only the machine's accepted replay data.
## This records no state itself; it can be cleared as soon as a new roll starts.
func set_landing(slot: int, multiplier: int) -> void:
	if _drill_register.active:return
	if slot == _landing_slot and multiplier == _landing_multiplier:return
	_landing_slot = slot
	_landing_multiplier = multiplier
	if is_instance_valid(_pocket_text):_sync_landing()

# The receipt engravings are shared, not duplicated. The wager label and
# signed multiplier may only return when the cabinet has explicitly left
# the zero-stakes exercise. Changing charts clears the old witness.
func set_practice_readout(on:bool,target_pocket:int,route:String,phase:String,landed_pocket:int,matched:bool,selected:String="") -> void:
	if not _drill_register.update(on,target_pocket,route,selected,phase,landed_pocket,matched):return
	_landing_slot=-1
	_landing_multiplier=-1
	if is_instance_valid(_pocket_text):_sync_landing()

func practice_readout_active() -> bool:
	return _drill_register.active

func set_practice_witness(inlet:int,pocket:int,turns:=-1) -> void:
	if _drill_register.witness(inlet,pocket,turns) and is_instance_valid(_pocket_text):_sync_landing()

func _sync_landing() -> void:
	var slot:int=_landing_slot
	if _drill_register.active:
		slot=_drill_register.terminal_slot()
		_landing_header.text=_drill_register.header()
		_pocket_text.text=_drill_register.body()
		_pocket_text.pixel_size=.049/52.
	else:
		_landing_header.text="落点记录  /  返还含本金"
		if slot<0 or slot>=POCKET_COUNT or _landing_multiplier!=Side.MULTIPLIERS[slot]:slot=-1
		_pocket_text.text="第 %d 格  ·  ×%d"%[slot+1,_landing_multiplier] if slot>=0 else "落点  —"
		_pocket_text.pixel_size=.063/52.
	for i in _pocket_tabs.size():
		_pocket_tabs[i].rotation.x=TAB_RAISED if i==slot else TAB_FLAT
	_landing_tick.visible=slot>=0
	if slot>=0:
		_landing_tick.position=BOARD_ORIGIN+Basis(Vector3.RIGHT,BOARD_PITCH)*Vector3((slot-3)*LANE_PITCH,.189,.685)-MOUNT_AT

func _pick(action: String, at: Vector3, size: Vector3) -> StaticBody3D:
	var target := StaticBody3D.new()
	target.name = "PegPick_%s" % action
	target.position = at
	target.collision_layer = PICK_LAYER
	target.collision_mask = 0
	target.set_meta(PICK_META,action)
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	target.add_child(hit)
	_panel.add_child(target)
	_targets[action] = target
	return target

## Mirrors the dice panel convention, but with a three-detent physical selector.
func set_state(choice: String, stake: int, can_launch: bool, moving := false, available := true) -> void:
	if choice == _choice and stake == _stake and can_launch == _can_launch and moving == _moving and available == _available:return
	var selection_moved := choice != _choice or (choice.is_empty() and _moving and not moving)
	_choice = choice if choice in LANES else ""
	_stake = maxi(0,stake)
	_can_launch = can_launch
	_moving = moving
	_available = available
	if is_instance_valid(_panel):_sync(selection_moved)

## Practice is an opt-in, zero-cost drill; this display cannot mutate a round.
func set_practice_state(active: bool, target_pocket: int, route: String, selected: String, phase: String, landed_pocket: int, matched: bool) -> void:
	var next_lane := selected if selected in LANES else ""
	var moved := _practice_active != active or _practice_lane != next_lane
	var redraw := moved or _practice_phase != phase or _practice_matched != matched
	_practice_active = active
	_practice_lane = next_lane
	_practice_phase = phase
	_practice_matched = matched
	if is_instance_valid(_panel):
		if redraw:_sync(moved)
		set_practice_readout(active,target_pocket,route,phase,landed_pocket,matched,selected)

func set_focus(action: String) -> void:
	if action == _focus:return
	_focus = action if _targets.has(action) else ""
	if is_instance_valid(_panel):_sync(false)

func _sync(selection_moved: bool) -> void:
	var lane_display := _practice_lane if _practice_active else _choice
	var moving := (_practice_phase == "rolling") if _practice_active else _moving
	var input_open := (_practice_phase == "choose" or (_practice_phase == "result" and not _practice_matched)) if _practice_active else _available
	var next_card := _practice_active and _practice_phase == "result" and _practice_matched
	var launchable := _can_launch # Supplied by the active mode; a missed drill requires a new lane press.
	var i := LANES.find(lane_display)
	_gate.visible = i >= 0
	if selection_moved and (i >= 0 or not moving):
		var to := float(i-1)*LANE_PITCH if i>=0 else PARK_X
		_tween_axis("feed",_fork,"position:x",to,0.,.13)
	if i >= 0 and selection_moved:
		_tween_axis("gate",_gate,"position:x",float(DETENTS[i]),0.,.13)
	for lane: String in LANES:
		var picked := lane == lane_display
		var mat: StandardMaterial3D = _detents[lane]
		mat.albedo_color = Color("657863") if picked else Color("52625a") if input_open and not moving else Color("494b42")
		_highlight(mat,_focus==lane and input_open and not moving)
		_inlets[lane].visible = picked
	_stake_label.text = "免费" if _practice_active else ("筹码 %d" % _stake if _stake > 0 else "筹码 —")
	_stake_label.modulate = MUTED if _practice_active else (ENAMEL if input_open and not moving else MUTED)
	_highlight(_stake_face,not _practice_active and _focus=="stake" and input_open and not moving)
	_launch_label.text = "滚动" if moving else "投珠"
	if _practice_active and not moving:
		if _practice_phase=="complete":_launch_label.text = "已完成"
		elif next_card:_launch_label.text = "下一题"
		elif _practice_phase=="result":_launch_label.text = "选入口"
		else:_launch_label.text = "试投"
	_launch_label.modulate = INK if launchable and not moving else MUTED
	_launch_face.albedo_color = Color("dabb7d") if launchable and not moving else Color("665746")
	_highlight(_launch_face,launchable and not moving and _focus=="launch")
	_practice_stamp.text = "退出练习" if _practice_active else "练习"
	_practice_stamp.pixel_size = (.040 if _practice_active else .052)/float(_practice_stamp.font_size)
	_practice_key.rotation.x = -.16 if _practice_active else .16
	_practice_face.albedo_color = Color("45746c") if _practice_active else Color("275653")
	_highlight(_practice_face,_focus=="practice" and (_practice_active or not moving))

func control_target(action: String) -> Vector3:
	var target := _targets.get(action) as StaticBody3D
	return target.global_position if is_instance_valid(target) else Vector3.ZERO

## Optional tactile travel, driven only after Visit accepts the button.
func press(action: String) -> void:
	if action == "launch" or action in LANES:
		if not is_instance_valid(_key_foley):
			_key_foley = ContactFoley.new()
			add_child(_key_foley)
		_key_foley.strike(_targets.get(action) as Node3D, action == "launch")
	if action == "launch":
		var lane := LANES.find(_practice_lane if _practice_active else _choice)
		if lane>=0:
			var feed_motion := _motion.get("feed") as Tween
			if feed_motion and feed_motion.is_valid():feed_motion.kill()
			_fork.position.x = float(lane-1)*LANE_PITCH
		_stroke = 1.
		_tween_axis("launch",self,"_stroke",0.,.045,.14)
	elif action == "stake":
		_stake_key.position.z = -.015
		_tween_axis("stake",_stake_key,"position:z",0.,.032,.09)
	elif _keycaps.has(action):
		var cap := _keycaps[action]
		cap.position.z = -INLET_STROKE
		_tween_axis("inlet_"+action,cap,"position:z",0.,.048,.10)

func _tween_axis(id: String, node: Node3D, property: String, goal: float, hold: float, seconds: float) -> void:
	var old := _motion.get(id) as Tween
	if old and old.is_valid():old.kill()
	if not is_inside_tree():
		node.set_indexed(property,goal)
		return
	var tween := create_tween().bind_node(node)
	if hold > 0.:tween.tween_interval(hold)
	tween.tween_property(node,property,goal,seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion[id] = tween

func _highlight(mat: StandardMaterial3D, on: bool) -> void:
	mat.emission_enabled = on
	mat.emission = BRASS
	mat.emission_energy_multiplier = .25

func _mat(hex: String, metal := .0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = .64
	mat.metallic = metal
	return mat

func _box(parent: Node3D, id: String, at: Vector3, span: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = span
	return _mesh(parent,id,at,mesh,mat)

func _round(parent: Node3D, id: String, at: Vector3, radius: float, depth: float, mat: StandardMaterial3D, sides := 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius*.92
	mesh.bottom_radius = radius
	mesh.height = depth
	mesh.rings = 0
	mesh.radial_segments = sides
	var output := _mesh(parent,id,at,mesh,mat)
	output.rotation.x = PI*.5
	return output

func _mesh(parent: Node3D, id: String, at: Vector3, mesh: Mesh, mat: StandardMaterial3D) -> MeshInstance3D:
	var render := MeshInstance3D.new()
	render.name = id
	render.mesh = mesh
	render.material_override = mat
	render.position = at
	render.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(render)
	return render

func _caption(parent: Node3D, id: String, text: String, at: Vector3, height: float) -> Label3D:
	var label := Label3D.new()
	label.name = id
	label.text = text
	label.position = at
	label.font_size = 52
	label.pixel_size = height/float(label.font_size)
	label.outline_size = 0
	label.modulate = ENAMEL
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.no_depth_test = false
	parent.add_child(label)
	return label
