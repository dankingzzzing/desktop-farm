extends RefCounted
## Crimson lounge: dry card stock against heavy felt, with no result-dependent feedback.
const PROPS := preload("res://scripts/casino_salon_hardware.gd")
const SPEC := {
	"light_at":Vector3(-.36,.98,-.21), "color":Color("ffdabb"),
	"idle":.055, "active":.18, "reach":1.85,
	"cues":[
		# The contact points match _place_cards' two real front-face reveals.
		{"at":.25,"hz":530.,"dur":.061,"level":.112,"noise":.79},
		{"at":.43,"hz":385.,"dur":.077,"level":.118,"noise":.72},
	],
}

static func dress(actor: Node3D) -> void:
	if not is_instance_valid(actor) or actor.has_node("QuietDealerRest"):return
	# Dealer's spent-card rest, across the rear left of the working area. This
	# sits opposite the dealing shoe and below both rank/suit views. It is not
	# another UI, betting zone, or usable prop.
	var rest := PROPS.new()
	rest.name = "QuietDealerRest"
	rest.position = Vector3(-.76,.004,-.47)
	rest.rotation.y = -.28
	actor.add_child(rest)
	var timber := rest.finish("51383d")
	var bistre := rest.finish("2b252e")
	var binding := rest.finish("9d775e",.36)
	rest.slab(rest,"WalnutFoot",Vector3(0,.009,0),Vector3(.238,.024,.30),timber)
	rest.slab(rest,"FeltBed",Vector3(0,.021,0),Vector3(.211,.007,.273),bistre)
	for sign_: float in [-1.,1.]:
		rest.slab(rest,"SlimBinding",Vector3(sign_*.110,.025,0),Vector3(.007,.012,.255),binding)
	for i in 4:
		var leaf := rest.slab(rest,"PressedStockEdge",Vector3(i*.002,.026+i*.003,-i*.007),Vector3(.176,.003,.215),rest.finish("bca27e" if i%2==0 else "8d7261"))
		leaf.rotation.y = (i-1.5)*.033
	rest.slab(rest,"ClosedBack",Vector3(.006,.038,-.022),Vector3(.168,.003,.205),rest.finish("633c46"))
