extends RefCounted
## First-floor dice atmosphere. Replay-only foley conveys material contact,
## not the rolled values, wager, balance or success. No new input targets.
const Hardware := preload("res://scripts/casino_salon_hardware.gd")
const SPEC := {
	"light_at": Vector3(-.80, .28, -.39),
	"color": Color("#ffd39b"),
	"idle": .13,
	"active": .28,
	"reach": 1.65,
	"cues": [
		{"at": .28, "hz": 267.0, "dur": .049, "level": .105, "noise": .72},
		{"at": .58, "hz": 203.0, "dur": .055, "level": .087, "noise": .58},
	],
}

static func dress(actor: Node3D) -> void:
	if not is_instance_valid(actor) or actor.has_node("DiceTaskLamp"):
		return
	# Park the table lamp behind the left corner of the tray. The dice,
	# the four near-edge keys and the raised result strip stay unobstructed.
	var lamp := Hardware.new()
	lamp.name = "DiceTaskLamp"
	lamp.position = Vector3(-1.02, .0, -.36)
	actor.add_child(lamp)
	var iron := lamp.finish("465049", .26)
	var brass := lamp.finish("b88f55", .32)
	var ceramic := lamp.finish("d6c096")
	lamp.disc(lamp, "WeightedFoot", Vector3(0, .019, 0), .094, .038, iron, 12)
	lamp.disc(lamp, "StemFerrule", Vector3(0, .050, 0), .028, .065, brass, 10)
	lamp.disc(lamp, "Upright", Vector3(0, .168, 0), .016, .25, iron, 10)
	lamp.slab(lamp, "UndershadeArm", Vector3(.11, .285, 0), Vector3(.24, .027, .027), iron)
	var bonnet := CylinderMesh.new()
	bonnet.top_radius = .038
	bonnet.bottom_radius = .081
	bonnet.height = .059
	bonnet.radial_segments = 12
	bonnet.rings = 0
	lamp.part(lamp, "PressedEnamel", bonnet, Vector3(.22, .275, -.03), iron)
	lamp.disc(lamp, "OpalInset", Vector3(.22, .246, -.03), .073, .006, ceramic, 12)
