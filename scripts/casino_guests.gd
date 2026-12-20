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
		_blocker(actor, .27 if i == 0 else .28, .76 if i == 0 else .94, room == 2 and i == 1)
		if i == 0:
			_work_attire(actor, room)
	return self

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