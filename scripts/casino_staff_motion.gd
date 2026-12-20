extends Node
## Procedural station work for the faceless cast. This owns presentation
## only: it never moves the actor or its anchors, changes collision, or reads
## the outcome of a round. The organic model keeps its authored proportions.

## One real, local work beat, not a win/loss or a visitor prompt.
signal work_contact

const FaceArt := preload("res://scripts/casino_staff_face.gd")
var _face: MeshInstance3D
var _face_seed:=0

const CONTACT_PHASE := {"cashier":.32,"tea_server":.68,"steward":.68}
const PERIOD := {
	"dice_dealer":5.4, "cashier":6.15, "mechanic":6.2,
	"card_dealer":5.2, "tea_server":6.8, "usher":7.6,
	"croupier":6.4, "steward":6.9, "curator":8.1
}
const CUE_TIME := 1.48
const COUNTER_HANDOVER_TIME := 1.90
const REST_MARKERS := [&"MotionBody",&"MotionCrown",&"MotionLeft",&"MotionRight"]

var _actor: Node3D
var _markers := {}
var _rest := {}
var _farm: Node
var _role := ""
var _clock := 0.
var _period := 6.
var _cue_age := -1.
var _debt := 0.
var _enabled := true
var _game: Node3D
var _surface_is_near := false
var _work_yaw := 0.0
var _attention := 0.0
var _service_age := -1.0
var _service_kind := ""
# For the first-floor dealer only: a turned cup carried by the working wrist.
# The grip owns the position; we own the angle, never the table pieces.
var _dice_cup: Node3D
var _cup_rest_basis := Basis.IDENTITY
var _dice_phase := 1.0
# A single fan of patterned card backs is fixed to the right-hand socket.
# Articulating it here does not animate the playable cards or reveal their rank.
var _card_fan: Node3D
var _fan_rest_basis := Basis.IDENTITY
# The upper gallery demonstrator points at the real instrument, not at a
# game, HUD selection or imaginary roulette result.
var _guide: MeshInstance3D
var _guide_grip: Node3D
var _guide_rest := Basis.IDENTITY
var _exhibit: MeshInstance3D
const GUIDE_HANDLE := Vector3(0, 0, -.05)
const GUIDE_TIP := Vector3(-.071, .091, .28)

func setup(actor: Node3D, role: String, seed_value: int=0) -> void:
	_actor=actor
	_role=role
	_markers.clear()
	_rest.clear()
	if is_instance_valid(_actor):
		# Local rests are also available while the floor is outside the tree.
		for marker: StringName in REST_MARKERS:
			var pivot:=_actor.find_child(String(marker),true,false) as Node3D
			if pivot!=null:
				_markers[marker]=pivot
				_rest[marker]=pivot.transform
	_guide=null
	_guide_grip=null
	_exhibit=null
	if _role=="curator" and is_instance_valid(_actor):
		_guide=_actor.get_node_or_null("WorkProp_curator") as MeshInstance3D
		_guide_grip=_actor.get_node_or_null("MotionRight/WorkGripSocket") as Node3D
		if _guide!=null:
			_guide_rest=_guide.basis
			process_priority=_actor.get_parent().process_priority-1
	_dice_cup=null
	_dice_phase=1.0
	_card_fan=null
	if _role=="card_dealer" and is_instance_valid(_actor):
		var cast:=_actor.get_parent()
		if cast!=null:process_priority=cast.process_priority-1
		_card_fan=_actor.get_node_or_null("WorkProp_card_dealer") as Node3D
		if _card_fan!=null:_fan_rest_basis=_card_fan.basis
	if _role=="dice_dealer" and is_instance_valid(_actor):
		var cast:=_actor.get_parent()
		# Smaller priorities run first: animate the grip after the visit
		# syncs its replay, but before the cast binds the cup position.
		if cast!=null:process_priority=cast.process_priority-1
		_dice_cup=_actor.get_node_or_null("WorkProp_dice_dealer") as Node3D
		if _dice_cup!=null:_cup_rest_basis=_dice_cup.basis
	_face=_actor.find_child("CrownSignature_"+role,true,false) as MeshInstance3D if _actor!=null else null
	_face_seed=seed_value
	_period=float(PERIOD.get(role,6.7))+.043*posmod(seed_value,5)
	_clock=_period*fposmod(float(posmod(seed_value,137))*.618033989,1.)
	_cue_age=-1.
	_service_age=-1.
	_service_kind=""
	_debt=0.
	_attention=0.
	_game=null
	_surface_is_near=false
	if is_inside_tree():_bind_work_surface()
	_apply(not _enabled)
	set_process(_enabled and not _markers.is_empty())

func _bind_work_surface() -> void:
	# The floor constructs the two real surfaces and the cast before entering
	# the tree. Only a worker assigned to this particular table observes it.
	if not is_instance_valid(_actor) or not _actor.is_inside_tree():return
	var station:=String(_actor.get_meta(&"station",""))
	if station not in ["table","secondary"]:return
	_game=_actor.get_node_or_null("../../CasinoLiveTable" if station=="table" else "../../CasinoLiveSecondary") as Node3D
	if _game!=null:
		var local_target:=_actor.to_local(_game.global_position)
		var bearing:=rad_to_deg(atan2(local_target.x,local_target.z))
		# A shared station key must never make a worker across the room
		# (or turned away from the apparatus) mime the game remotely.
		_surface_is_near=Vector2(local_target.x,local_target.z).length()<=3.2 and absf(bearing)<=48.
		_work_yaw=clampf(bearing,-12.,12.)

func _ready() -> void:
	_bind_work_surface()
	if _role=="curator" and is_instance_valid(_guide):
		var suite:=_actor.get_parent().get_parent()
		if suite!=null:_exhibit=suite.find_child("CollectionSextant",true,false) as MeshInstance3D
	_farm=get_node_or_null("/root/Farm")
	set_process(_enabled and not _markers.is_empty())

func set_motion_enabled(on: bool) -> void:
	_enabled=on
	if not on:
		_attention=0.
		_dice_phase=1.0
		_cue_age=-1.
		_service_age=-1.
		_service_kind=""
		_debt=0.
		_apply(true)
	set_process(on and not _markers.is_empty())

## Short acknowledgment. It does not read wagers, balances, or results.
func cue() -> void:
	if is_instance_valid(_game) and not _surface_is_near:return
	if _enabled and _cue_age<0.:
		_cue_age=0.

## Input comes only from a caller that already committed the requested
## front-desk operation. This is a bounded presentation clock, no result logic.
func service_completed(kind: String) -> void:
	if not _enabled or _role!="cashier" or kind not in ["membership","buy","redeem"]:return
	_service_kind=kind
	_service_age=0.
	_cue_age=-1.
	_apply()

func advance_pose(delta: float) -> void:
	if not _enabled or not is_instance_valid(_actor) or _markers.is_empty():return
	var step:=maxf(0.,delta)
	var prev:=_clock/_period
	var was_greeting:=_cue_age>=0. or _service_age>=0.
	_clock=fposmod(_clock+step,_period)
	# Listen only to a committed visual replay; never consult its values,
	# wager or wallet. A preview/free observation/instant result stays neutral.
	var attending:=false
	if _surface_is_near and is_instance_valid(_game) and _game.get_meta(&"recorded_play",false):
		var progress:=float(_game.get_meta(&"replay_progress",1.0))
		attending=is_finite(progress) and progress>=0.0 and progress<1.0
		if _role=="dice_dealer" and attending:_dice_phase=progress
	if _role=="dice_dealer" and not attending:_dice_phase=1.0
	_attention=move_toward(_attention,1. if attending else 0.,step*(8.5 if attending else 3.6))
	if _cue_age>=0.:
		_cue_age+=step
		if _cue_age>=CUE_TIME:_cue_age=-1.
	if _service_age>=0.:
		_service_age+=step
		if _service_age>=COUNTER_HANDOVER_TIME:
			_service_age=-1.
			_service_kind=""
	_apply()
	# A callback on the crossed pose, regardless of normal render cadence.
	# A long pause/seek or a greeting shouldn't cause a burst of foley.
	if not attending and _attention==0. and not was_greeting and step>0. and step<.35 and _actor.is_visible_in_tree() and CONTACT_PHASE.has(_role):
		var now:=_clock/_period
		var mark:=float(CONTACT_PHASE[_role])
		if (prev<mark and now>=mark) or (now<prev and (mark>prev or mark<=now)):
			work_contact.emit()

func _process(delta: float) -> void:
	if not is_instance_valid(_actor) or not _actor.is_visible_in_tree():return
	var cadence:=1./60.
	var camera:=_actor.get_viewport().get_camera_3d()
	if camera!=null:
		var distance:=camera.global_position.distance_squared_to(_actor.global_position)
		if distance>625.:cadence=1./8.
		elif distance>144.:cadence=1./15.
	if is_instance_valid(_farm) and _farm.get("quality")==0:
		cadence=maxf(cadence,1./20.)
	_debt+=minf(delta,.12)
	if _debt>=cadence:
		advance_pose(_debt)
		_debt=0.

static func _beat(t: float, a: float,b: float,c: float,d: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func _rotate(marker: StringName, angles: Vector3) -> void:
	var pivot:=_markers.get(marker) as Node3D
	if not is_instance_valid(pivot):return
	var rest: Transform3D=_rest[marker]
	# Apply in the pivot's parent frame so asymmetric authored orientations
	# remain intact. In particular, the tips move, not the roots.
	pivot.transform=Transform3D(Basis.from_euler(angles*(PI/180.))*rest.basis,rest.origin)

func _apply(still: bool=false) -> void:
	if still:
		FaceArt.sample(_face,0.,_period,_face_seed,0.,true)
		if is_instance_valid(_dice_cup):_dice_cup.basis=_cup_rest_basis
		if is_instance_valid(_card_fan):_card_fan.basis=_fan_rest_basis
		if is_instance_valid(_guide):_guide.basis=_guide_rest
		for marker: StringName in _markers:
			var pivot:=_markers[marker] as Node3D
			if is_instance_valid(pivot):pivot.transform=_rest[marker]
		return
	var t:=_clock/_period
	var reach:=_beat(t,.08,.30,.45,.80)
	var pass_work:=_beat(t,.29,.43,.53,.76)
	var recover:=_beat(t,.55,.68,.74,.88)
	var breathe:=sin(TAU*t)
	var tap:=_beat(t,.19,.265,.305,.395)+_beat(t,.43,.505,.545,.635)
	var ack:=sin(PI*_cue_age/CUE_TIME) if _cue_age>=0. else 0.
	ack*=ack
	FaceArt.sample(_face,t,_period,_face_seed,ack)
	var left:=Vector3(.65*breathe,0.,.40*breathe)
	var right:=Vector3(-.65*breathe,0.,-.40*breathe)
	var crown:=Vector3(.34*breathe,.42*breathe,0.)
	var body:=Vector3(.22*breathe,0.,.32*breathe)
	var cup_angles:=Vector3.ZERO
	var fan_angles:=Vector3.ZERO
	# Local +Z extends towards the workstation: pitch lowers the tip, yaw
	# sweeps sideways. Use deliberate holds between distinct short gestures.
	match _role:
		"dice_dealer":
			# At rest the dealer slowly turns the empty cup to check its lip,
			# then holds it still. No incessant shaking or imaginary throw.
			var inspect:=_beat(t,.12,.29,.42,.67)
			cup_angles=Vector3(10.+14.*inspect,4.*inspect,-9.-8.*inspect)
			left+=Vector3(1.5*inspect,-4.*inspect,2.*inspect)
			right+=Vector3(-6.*inspect,7.*inspect,4.*inspect)
			crown+=Vector3(2.7,2.,-1.)*inspect
			body.y+=.65*inspect
		"cashier":
			# Distinct idle reading and marking beats; hands stay above the
			# counter. A greeting looks up, but does not mime giving change.
			var inspect:=_beat(t,.11,.24,.47,.66)
			var tally:=_beat(t,.26,.32,.35,.41)+_beat(t,.46,.50,.53,.59)
			left+=Vector3(-9.0*inspect,-9.0*inspect,-4.0*inspect)
			right+=Vector3(13.0*tally,17.5*inspect,7.0*tally)
			crown.x+=2.4*inspect-2.7*ack
			crown.y+=.9*inspect
			right+=Vector3(-7.*ack,8.*ack,-3.5*ack)
			if _service_age>=0.:
				var phase:=_service_age/COUNTER_HANDOVER_TIME
				var weight:=_beat(phase,.0,.21,.67,1.)
				var place:=_beat(phase,.18,.33,.59,.88)
				# Rotate the two wrists towards the clear handover bay while
				# the crown looks up. Membership pauses longer
				# at the presentation angle; other exchanges settle sooner.
				var show:=weight if _service_kind=="membership" else place
				left=left.lerp(Vector3(14.0,14.0,4.0),weight)
				right=right.lerp(Vector3(-16.0,24.0,4.0),show)
				crown.x=lerpf(crown.x,-2.7,weight)
				crown.y=lerpf(crown.y,1.3,weight)
				body.z+=1.25*weight
		"mechanic":
			left+=Vector3(4.*reach,-3.*reach,0.)
			right+=Vector3(15.*tap-4.*recover,3.*tap,-9.*reach)
			body.z+=.85*reach
			crown.x+=2.4*tap
		"card_dealer":
			# Turn the sleeve to show the patterned backs, hold, then tuck
			# the fan in. The supporting wrist and gaze lead the motion;
			# a greeting presents once without drawing or dealing anything.
			var turn:=_beat(t,.12,.32,.51,.75)
			var present:=lerpf(turn,1.,ack)
			var lift:=_beat(t,.08,.28,.54,.78)
			var hand:=lerpf(lift,1.,ack)
			fan_angles=Vector3(12.+42.*present+4.*ack,-4.+10.*present,4.-8.*present)
			right+=Vector3(-11.,8.,-2.)*hand
			left+=Vector3(-6.,-7.,4.)*present
			crown+=Vector3(2.4,3.0,-.7)*hand
			body.y+=1.3*hand
		"tea_server":
			# Keep the tray's attached tendril horizontal; present with the free tip.
			left=Vector3(0.,1.40*reach,0.)
			right+=Vector3(-9.*pass_work,-12.*pass_work,5.*reach)
			crown.x+=1.6*recover
			crown.y-=1.8*pass_work
		"usher":
			left+=Vector3(-7.*reach,-5.*reach,2.*recover)
			right+=Vector3(-10.*pass_work,16.*pass_work,5.*recover)
			crown.y+=2.4*pass_work
			body.y+=1.4*pass_work
		"croupier":
			# Sweep the rake across the worktop without a large height change.
			left+=Vector3(3.*reach,-4.*recover,0.)
			right+=Vector3(4.*reach-3.*recover,-14.*reach+8.*recover,4.*pass_work)
			crown.y-=2.3*reach
			body.y-=1.*reach
		"steward":
			left+=Vector3(-8.*pass_work,6.*reach,-4.*reach)
			right+=Vector3(-5.*reach,12.*recover,4.*recover)
			crown.x+=1.75*reach-.95*recover
			crown.y+=1.4*recover
		"curator":
			if is_instance_valid(_exhibit) and _exhibit.is_inside_tree():
				# Prepare with the palm, present the brass pointer, let the visitor
				# look, and return. Never contacts the instrument or moves it.
				var offer:=_beat(t,.09,.25,.58,.82)
				var indicate:=_beat(t,.16,.36,.60,.80)
				left+=Vector3(-13.,8.,-7.)*offer
				right+=Vector3(-15.,23.,-3.)*indicate
				crown+=Vector3(3.,8.,-1.4)*offer
				body.y+=2.1*offer
			else:
				left+=Vector3(4.*reach,-5.*recover,0.)
				right+=Vector3(7.*reach-6.*recover,9.*recover,-4.*reach)
				crown.x+=1.8*reach-2.0*recover
				crown.y+=2.*recover
	# An individual greeting reads even without a face. On-duty hands hold
	# their tools; the other tendril can invite, fan or shade the ledge.
	match _role:
		"dice_dealer":
			# Offer the free palm to the visitor. Do not tip the cup as if a
			# roll occurred on entering the station or talking to the dealer.
			left+=Vector3(-17.,17.,-6.)*ack
			crown+=Vector3(-2.7,1.4,-1.8)*ack
		"card_dealer", "croupier":
			left+=Vector3(-7.,-9.,4.)*ack
			crown+=Vector3(-2.5,1.,.9)*ack
		"cashier":
			right+=Vector3(-6.,-4.,2.)*ack
			crown+=Vector3(-2.2,-2.8,0.)*ack
		"tea_server":
			right+=Vector3(-5.,-6.,2.)*ack
			crown+=Vector3(2.,1.5,.6)*ack
		"usher", "steward":
			right+=Vector3(-4.,6.,3.)*ack
			body.y+=1.3*ack
		_:
			crown+=Vector3(-2.1,.7,.6)*ack

	# During the recorded tabletop motion let the busier idle movement settle
	# into a task-specific watch pose; planted roots and hitboxes don't move.
	# The free hand pulls clear of the player's view rather than miming a win.
	if _attention>0.:
		var ease:=smoothstep(0.,1.,_attention)
		var watch_left:=Vector3(-3.,-4.,2.)
		var watch_right:=Vector3(-4.,4.,-2.)
		match _role:
			"dice_dealer":
				# A brief, single roll of the wrist followed by a deliberate
				# withdrawal to the side. The very same phrase for every result.
				var release:=1.-smoothstep(.28,.72,_dice_phase)
				var clear:=smoothstep(.16,.68,_dice_phase)
				watch_right=Vector3(-15.-5.*release,-11.-14.*clear,5.+5.*clear)
				watch_left=Vector3(-8.,14.+6.*clear,-6.)
				var show:=Vector3(18.+36.*release,-5.-11.*clear,-16.-12.*release)
				cup_angles=cup_angles.lerp(show,ease)
			"card_dealer":
				watch_right=Vector3(-5.,9.,-1.)
				# While the actual table is moving, keep decorative faces
				# parked; a patron should be watching the playable cards.
				fan_angles=fan_angles.lerp(Vector3(12.,-4.,4.),ease)
			"croupier":watch_right=Vector3(-3.,-7.,1.) # park rake to one side
			"tea_server":
				watch_left=Vector3(0.,1.1,0.) # leave porcelain level
				watch_right=Vector3(-8.,-8.,3.)
			"steward":watch_left=Vector3(-5.,5.,-2.)
			"mechanic":watch_right=Vector3(-4.,4.,-6.)
		left=left.lerp(watch_left,ease)
		right=right.lerp(watch_right,ease)
		crown=crown.lerp(Vector3(6.0+.34*breathe,_work_yaw,1.0*breathe),ease)
		body=body.lerp(Vector3(.85,_work_yaw*.18,.35*breathe),ease)
	if is_instance_valid(_dice_cup):
		_dice_cup.basis=Basis.from_euler(cup_angles*(PI/180.))*_cup_rest_basis
	if is_instance_valid(_card_fan):
		_card_fan.basis=Basis.from_euler(fan_angles*(PI/180.))*_fan_rest_basis
	_rotate(&"MotionBody",body)
	_rotate(&"MotionCrown",crown)
	_rotate(&"MotionLeft",left)
	_rotate(&"MotionRight",right)
	if is_instance_valid(_guide) and is_instance_valid(_guide_grip) and is_instance_valid(_exhibit) and _exhibit.is_inside_tree():
		# Target the displayed geometry's centre. Only the small pointer basis
		# changes; CasinoStaff still owns the prop's original grip attachment.
		var look:=_beat(t,.15,.36,.60,.80)
		var exhibit_center:=_actor.to_local(_exhibit.to_global(_exhibit.get_aabb().get_center()))
		var origin:=_actor.to_local(_guide_grip.global_position)+Vector3(0,.027,.027)
		var line:=exhibit_center-origin
		var native_axis:=(_guide_rest*(GUIDE_TIP-GUIDE_HANDLE)).normalized()
		if line.length_squared()>.05 and line.length_squared()<6.25:
			_guide.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(native_axis,line.normalized()),look))*_guide_rest
		else:_guide.basis=_guide_rest
