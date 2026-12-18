extends Node
## Procedural station work for the faceless cast. This owns presentation
## only: it never moves the actor or its anchors, changes collision, or reads
## the outcome of a round. The organic model keeps its authored proportions.

const PERIOD := {
	"dice_dealer":5.4, "cashier":4.8, "mechanic":6.2,
	"card_dealer":5.2, "tea_server":6.8, "usher":7.6,
	"croupier":6.4, "steward":6.9, "curator":8.1
}
const CUE_TIME := 1.48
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
	_period=float(PERIOD.get(role,6.7))+.043*posmod(seed_value,5)
	_clock=_period*fposmod(float(posmod(seed_value,137))*.618033989,1.)
	_cue_age=-1.
	_debt=0.
	_apply(not _enabled)
	set_process(_enabled and not _markers.is_empty())

func _ready() -> void:
	_farm=get_node_or_null("/root/Farm")
	set_process(_enabled and not _markers.is_empty())

func set_motion_enabled(on: bool) -> void:
	_enabled=on
	if not on:
		_cue_age=-1.
		_debt=0.
		_apply(true)
	set_process(on and not _markers.is_empty())

## Short acknowledgment. It does not read wagers, balances, or results.
func cue() -> void:
	if _enabled and _cue_age<0.:
		_cue_age=0.

func advance_pose(delta: float) -> void:
	if not _enabled or not is_instance_valid(_actor) or _markers.is_empty():return
	var step:=maxf(0.,delta)
	_clock=fposmod(_clock+step,_period)
	if _cue_age>=0.:
		_cue_age+=step
		if _cue_age>=CUE_TIME:_cue_age=-1.
	_apply()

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
	var left:=Vector3(.65*breathe,0.,.40*breathe)
	var right:=Vector3(-.65*breathe,0.,-.40*breathe)
	var crown:=Vector3(.34*breathe,.42*breathe,0.)
	var body:=Vector3(.22*breathe,0.,.32*breathe)
	# Local +Z extends towards the workstation: pitch lowers the tip, yaw
	# sweeps sideways. Use deliberate holds between distinct short gestures.
	match _role:
		"dice_dealer":
			left+=Vector3(3.*reach,-6.*reach,1.*reach)
			right+=Vector3(6.*reach-5.*recover,11.*pass_work,-4.*recover)
			crown.x+=1.9*reach
			body.y+=.85*pass_work
		"cashier":
			# The active tendril angles the tally stack; the other counts twice.
			left+=Vector3(-5.*recover,-6.*recover,-3.*pass_work)
			right+=Vector3(12.*tap,5.*reach,3.*tap)
			crown.x+=2.3*tap
			crown.y-=1.0*recover
		"mechanic":
			left+=Vector3(4.*reach,-3.*reach,0.)
			right+=Vector3(15.*tap-4.*recover,3.*tap,-9.*reach)
			body.z+=.85*reach
			crown.x+=2.4*tap
		"card_dealer":
			left+=Vector3(-4.*reach,-3.*recover,0.)
			right+=Vector3(6.*reach-5.*pass_work,14.*pass_work-5.*recover,-4.*pass_work)
			body.y+=1.25*pass_work
			crown.y+=2.25*pass_work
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
			left+=Vector3(4.*reach,-5.*recover,0.)
			right+=Vector3(7.*reach-6.*recover,9.*recover,-4.*reach)
			crown.x+=1.8*reach-2.0*recover
			crown.y+=2.*recover
	crown.x=clampf(crown.x-2.6*ack,-3.0,3.0)
	crown.y=clampf(crown.y+.8*ack,-3.0,3.0)
	body.z+=.4*ack
	_rotate(&"MotionBody",body)
	_rotate(&"MotionCrown",crown)
	_rotate(&"MotionLeft",left)
	_rotate(&"MotionRight",right)
