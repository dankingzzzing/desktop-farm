extends RefCounted
## China settling on its saucer is ordinary diegetic feedback. No cue or light
## is allowed to know a chosen slot, swap path, payout, or correct answer.
const PROPS := preload("res://scripts/casino_salon_hardware.gd")
const SPEC := {
	"light_at":Vector3(0.,1.12,.32), "color":Color("ffdfc0"),
	"idle":.065, "active":.20, "reach":2.45,
	# One light porcelain-on-brass scrape as the cup starts to lift; never tied
	# to the flower, nor followed by a result-specific reaction.
	"cues":[{"at":.192,"hz":1640.,"dur":.082,"level":.089,"noise":.23}],
	"observe_cues":[
		# .80s initial cover and .90s swap cycle / 3.55s observation.
		# Only the first two returns are inside the neutral cue band; the
		# last return is deliberately left silent, close to the hand-off.
		{"at":.225,"hz":1710.,"dur":.091,"level":.104,"noise":.21},
		{"at":.474,"hz":1550.,"dur":.077,"level":.08,"noise":.24},
		{"at":.727,"hz":1610.,"dur":.068,"level":.078,"noise":.22},
	],
}

static func dress(actor: Node3D) -> void:
	if not is_instance_valid(actor):return
	var flower := actor.get_node_or_null("ObservationFlower") as Node3D
	if flower == null or flower.has_node("VisibleBloomDetail"):return
	# The bloom already has permission to be visible during the initial
	# demonstration / recorded reveal only. No extra code chooses its visibility
	# or position: the added petals inherit both from that exact physical actor.
	var bloom := PROPS.new()
	bloom.name = "VisibleBloomDetail"
	flower.add_child(bloom)
	var clay := bloom.finish("963a52")
	var glaze := bloom.finish("c56a76",.08)
	var kernel := bloom.finish("e2ad70",.16)
	var petal := SphereMesh.new()
	petal.radius = .5
	petal.height = 1.
	petal.radial_segments = 12
	petal.rings = 6
	for i in 5:
		var angle := TAU*i/5.
		var leaf := bloom.part(bloom,"RaspberryPetal",petal,Vector3(cos(angle)*.066,.055,sin(angle)*.066),clay if i%2==0 else glaze)
		leaf.rotation.y = -angle
		leaf.scale = Vector3(.064,.033,.046)
	bloom.disc(bloom,"AmberStamen",Vector3(0,.070,0),.026,.024,kernel,12)
