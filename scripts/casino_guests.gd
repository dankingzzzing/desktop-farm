extends Node3D
## Side-of-room cast. These actors have physical footprints, but no wagering,
## dialogue, countdown, or authority over the six world games.

const BIRB := "res://assets/casino_staff/birb.tscn"
const BUNNY := "res://assets/casino_staff/velvet_bunny.tscn"
const FOX := "res://assets/casino_staff/window_fox.tscn"
const SCENES := [BIRB, BUNNY]
const MARKS := [
	[Vector3(3.50, 0, 7.62), Vector3(5.54, 0, 7.61)],
	[Vector3(11.55, 0, 2.78), Vector3(9.55, 0, 2.83)],
	[Vector3(-8.84, 0, -11.40), Vector3(-6.94, 0, -11.17)],
]
const BEARINGS := [[33.0, -28.0], [162.0, -161.0], [75.0, -154.0]]
# Visual stance only. Leave the original actor transforms, interaction origins
# and footprints intact. The long fox keeps even its original visual bearing.
const HOME_BEARINGS := [[112.0, -82.0], [-122.0, 154.0], [129.0, -154.0]]
# Existing fibre case on the luggage rack; east tearoom pendant; real tender
# beyond the observatory glass. None is a prompt, result, or new station.
const LANDMARKS := [
	Vector3(3.979, 2.115, 6.758), Vector3(7.62, 2.80, -2.10), Vector3(-7.35, 1.94, -24.85),
]
const CADENCES := [16.75, 19.40, 22.75]

# The three CC0 rigs all contain a skinned Head bone. Rotate on top of Idle,
# in the character's +Z frame (the skeletons are imported with different axes).
# Do not swivel a mesh at its feet or send the fox's long tail through its hull.
class GuestLook extends SkeletonModifier3D:
	var character: Node3D
	var bone := -1
	var angles := Vector3.ZERO
	var to_partner := Vector3.ZERO
	var to_landmark := Vector3.ZERO

	func _process_modification_with_delta(_delta: float) -> void:
		if bone < 0 or angles.is_zero_approx() or not is_visible_in_tree():return
		var skel := get_skeleton()
		var axes := (skel.global_basis.inverse()*character.global_basis).orthonormalized()
		var pose := skel.get_bone_global_pose(bone)
		pose.basis = axes*Basis.from_euler(angles)*axes.transposed()*pose.basis
		skel.set_bone_global_pose(bone,pose)

# The original Bunny has separate weighted ear roots, middles and tips. A short
# listening lean is added AFTER the authored Idle and the neck glance. Leave
# the opposite ear entirely to Idle; even the working ear keeps its folded tip.
class ListeningEar extends SkeletonModifier3D:
	var character: Node3D
	var hinge := -1
	var middle := -1
	var axis := Vector3.ZERO
	var lean := 0.0
	var drag := 0.0

	func _process_modification_with_delta(_dt: float) -> void:
		if hinge < 0 or middle < 0 or (lean <= 0. and drag <= 0.):return
		var skel := get_skeleton()
		var hinge_axis := (skel.global_basis.inverse()*character.global_basis*axis).normalized()
		for part in 2:
			var index := hinge if part == 0 else middle
			var angle := lean if part == 0 else drag
			if angle <= 0.:continue
			var pose := skel.get_bone_global_pose(index)
			pose.basis = Basis(hinge_axis,angle)*pose.basis
			skel.set_bone_global_pose(index,pose)

var _ear: ListeningEar
var _room := 0
var _seconds := 0.0
var _looks: Array[GuestLook] = []

const ROLES := [
	["arcade_helper", "bench_visitor"],
	["coatroom_attendant", "salon_visitor"],
	["lounge_attendant", "window_visitor"],
]
const TEXTILES := [Color("4f724d"), Color("954f63"), Color("3f557d")]
const SEAMS := [Color("ecbf75"), Color("eab3a7"), Color("d6bb8f")]

func build(floor_number: int) -> Node3D:
	name = &"CasinoGuests"
	var room := clampi(floor_number, 1, 3) - 1
	_room = room
	for i in SCENES.size():
		# Kept as authored PackedScenes with embedded materials; can run without
		# importing assets in the editor or fetching anything over the network.
		var path: String = FOX if room == 2 and i == 1 else SCENES[i]
		var source := load(path) as PackedScene
		if source == null:
			push_error("Missing casino character scene: %s" % path)
			continue
		var actor := Node3D.new()
		actor.name = &"JuniorAttendant" if i == 0 else &"HouseGuest"
		actor.set_meta(&"guest_role", ROLES[room][i])
		actor.set_meta(&"role", ROLES[room][i])
		actor.position = MARKS[room][i]
		actor.rotation_degrees.y = BEARINGS[room][i]
		add_child(actor)
		var character := source.instantiate() as Node3D
		character.name = &"CharacterModel"
		actor.add_child(character)
		var home := deg_to_rad(float(HOME_BEARINGS[room][i]))
		var correction := angle_difference(actor.rotation.y,home)
		character.rotate_y(correction)
		_blocker(actor, .27 if i == 0 else .28, .76 if i == 0 else .94, room == 2 and i == 1)
		if i == 0:
			_work_attire(actor, room)
			var trim := actor.get_node("VenueApron") as Node3D
			trim.transform = Transform3D(Basis(Vector3.UP,correction),Vector3.ZERO)*trim.transform
		var bones := character.find_children("*","Skeleton3D",true,false)
		if bones.is_empty():continue
		var skel := bones[0] as Skeleton3D
		var look := GuestLook.new()
		look.name = &"DestinationGlance"
		look.character = character
		look.bone = skel.find_bone("Head")
		skel.add_child(look)
		var height := .66 if i == 0 else (.47 if room == 2 else .87)
		var eye := actor.position+Vector3.UP*height
		var peer: Vector3 = MARKS[room][1-i]+Vector3.UP*(.66 if i == 1 else (.47 if room == 2 else .87))
		look.to_partner = _angles_to(eye,peer,home)
		look.to_landmark = _angles_to(eye,LANDMARKS[room],home)
		_looks.append(look)
		if path == BUNNY:
			# Choose the nearer authored pinna in the model frame; do not use
			# a world-space side or infer a head turn from a table/game result.
			var direction := Basis(Vector3.UP,-home)*(peer-eye)
			direction.y = 0.
			var side := ".L" if direction.x > 0. else ".R"
			var base := skel.find_bone("Ear1"+side)
			var mid := skel.find_bone("Ear2"+side)
			if base >= 0 and mid >= 0 and not direction.is_zero_approx():
				_ear = ListeningEar.new()
				_ear.name = &"GuestListeningEar"
				_ear.character = character
				_ear.hinge = base
				_ear.middle = mid
				_ear.axis = Vector3.UP.cross(direction.normalized()).normalized()
				skel.add_child(_ear)
	set_process(_looks.size() == 2)
	return self

static func _angles_to(eye: Vector3, target: Vector3, home: float) -> Vector3:
	var gap := target-eye
	return Vector3(clampf(-atan2(gap.y,Vector2(gap.x,gap.z).length()),-.32,.25),
			clampf(angle_difference(home,atan2(gap.x,gap.z)),-.86,.86),0.0)

static func _hold(t: float, start: float, arrive: float, leave: float, end: float) -> float:
	return smoothstep(start,arrive,t)*(1.0-smoothstep(leave,end,t))

# One soft, floor-local conversation with long breaks. No RNG, sound, timers,
# game clocks, gestures at patrons, input hooks or access to the wallet.
func advance_attention(delta: float) -> void:
	if _looks.size() != 2 or delta <= 0.0:return
	_seconds = fposmod(_seconds+delta,float(CADENCES[_room]))
	var t := _seconds
	var bird := _looks[0]
	var guest := _looks[1]
	if _ear != null:
		# Respond to the guide, then release; two different venue timings and
		# a delayed fold, not a permanently looping/symmetrical ear twitch.
		var cue := t-(.21 if _room == 1 else 0.)
		_ear.lean = deg_to_rad(16.)*_hold(cue,.78,1.43,2.28,3.46)
		_ear.drag = deg_to_rad(6.)*_hold(cue,.93,1.59,2.39,3.65)
	var ask := _hold(t,.50,1.36,2.22,3.53)
	var guide := _hold(t,3.63,4.60,6.47,8.02)
	var listen := _hold(t,1.63,2.40,3.10,4.10)
	var follow := _hold(t,5.20,6.25,8.20,9.86)
	bird.angles = bird.to_partner*ask + bird.to_landmark*guide
	bird.angles.z = -.10*_hold(t,1.05,1.52,1.90,2.53)
	if _room == 2:
		# The fox already faces the glass. A tilt towards the voice, then
		# follow the moored boat; never wrench the neck backwards to the bird.
		guest.angles = guest.to_landmark*follow
		guest.angles.z = .13*listen
	else:
		guest.angles = guest.to_partner*listen + guest.to_landmark*follow
		guest.angles.z = (.08 if _room == 0 else -.065)*listen

func _process(delta: float) -> void:
	if is_visible_in_tree():
		advance_attention(minf(delta,.125))

func _blocker(actor: Node3D, radius: float, height: float, quadruped: bool) -> void:
	var body := StaticBody3D.new()
	body.name = &"OffAisleFootprint"
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	if quadruped:
		# The fox is low and long; use a horizontal footprint, not a tall
		# human-style blocker, so the tail is solid without hiding the view.
		capsule.radius = .17
		capsule.height = 1.34
		shape.rotation.x = PI * .5
	shape.shape = capsule
	shape.position.y = .17 if quadruped else height * .5
	body.add_child(shape)
	actor.add_child(body)

func _work_attire(actor: Node3D, room: int) -> void:
	# Small role-specific pins on matching cloth, not text over the model.
	var trim := Node3D.new()
	trim.name = &"VenueApron"
	trim.position = Vector3(0, .33, .16)
	actor.add_child(trim)
	var cloth := BoxMesh.new()
	cloth.size = Vector3(.193, .177, .023)
	_part(trim, &"WorkCloth", cloth, Vector3.ZERO, TEXTILES[room])
	var hem := BoxMesh.new()
	hem.size = Vector3(.179, .018, .027)
	_part(trim, &"Hem", hem, Vector3(0, -.070, 0), SEAMS[room])
	var pin := CylinderMesh.new()
	pin.top_radius = [.032, .033, .029][room]
	pin.bottom_radius = pin.top_radius
	pin.height = .016
	pin.radial_segments = [8, 4, 6][room]
	var badge := _part(trim, &"JobPin", pin, Vector3(.052, .036, .02), SEAMS[room])
	badge.rotation_degrees.x = 90.0

func _part(root: Node3D, label: StringName, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh
	item.position = at
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = color
	fabric.roughness = .85
	item.material_override = fabric
	root.add_child(item)
	return item