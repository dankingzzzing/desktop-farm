extends RefCounted
## A quiet pin-by-pin roll through the existing board, then the marble in a
## dry wood pocket. The timing is identical for every inlet, lane and return.
const Hardware := preload("res://scripts/casino_salon_hardware.gd")
const SPEC := {
	"light_at": Vector3(.84, .70, -.43),
	"color": Color("#eee0b5"),
	"idle": .10,
	"active": .23,
	"reach": 1.55,
	# Cross the four rows (p = .136/.335/.545/.720) as the recorded
	# marble reaches them, then the pocket at .880. The receipt is at 1.0.
	"cues": [
		{"at": .136, "hz": 541.0, "dur": .047, "level": .071, "noise": .53},
		{"at": .335, "hz": 513.0, "dur": .047, "level": .068, "noise": .55},
		{"at": .545, "hz": 487.0, "dur": .049, "level": .078, "noise": .56},
		{"at": .720, "hz": 458.0, "dur": .049, "level": .074, "noise": .60},
		{"at": .880, "hz": 302.0, "dur": .076, "level": .092, "noise": .68},
	],
}

static func dress(actor: Node3D) -> void:
	if not is_instance_valid(actor) or actor.has_node("PegServiceHood"):
		return
	# One old inspection lamp in the cabinet's right stile. It is not a
	# jackpot bulb or a marker for one of the three gates/seven pockets.
	var hood := Hardware.new()
	hood.name = "PegServiceHood"
	hood.position = Vector3(.84, .70, -.48)
	actor.add_child(hood)
	var frame := hood.finish("545345", .22)
	var rim := hood.finish("a28252", .37)
	var lens := hood.finish("d8c998")
	hood.slab(hood, "ScrewPlate", Vector3(0, .03, -.008), Vector3(.19, .14, .032), frame)
	hood.slab(hood, "DowncastHood", Vector3(0, .042, .041), Vector3(.193, .045, .106), frame)
	hood.slab(hood, "BrassBrow", Vector3(0, .033, .097), Vector3(.191, .018, .012), rim)
	hood.slab(hood, "OpalInset", Vector3(0, .013, .042), Vector3(.165, .012, .068), lens)
	for x in [-.073, .073]:
		hood.disc(hood, "PlateRivet", Vector3(x, .014, .011), .008, .004, rim, 8).rotation.x = PI * .5
