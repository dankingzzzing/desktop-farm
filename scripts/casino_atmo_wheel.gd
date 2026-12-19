extends RefCounted
## Observatory bowl: a low opal reflector and restrained, local ceramic-on-brass
## foley. At 0.84 the existing record puts the ball in its true pocket.
const SPEC := {
	"light_at":Vector3(-1.16,.278,.55), "sound_at":Vector3(-.26,.25,0.),
	"color":Color("ccedf0"), "idle":.15, "active":.33, "reach":1.92,
	"cues":[
		{"at":.19,"hz":439.,"dur":.19,"level":.088,"noise":.66},
		{"at":.45,"hz":387.,"dur":.17,"level":.074,"noise":.61},
		{"at":.84,"hz":545.,"dur":.065,"level":.093,"noise":.23},
	],
}

static func dress(actor: Node3D) -> void:
	if actor.has_node("BowlOpalReflector"):return
	# In front-left of the turning ring, outside the geometry and picking
	# envelopes. A saddle plate and fork aim light into the brass track.
	var frame:=Node3D.new()
	frame.name="BowlOpalReflector"
	frame.position=Vector3(-1.30,0.,.545)
	actor.add_child(frame)
	var ink:=_finish(Color("3b4248"),.30,.44)
	var bronze:=_finish(Color("a08359"),.44,.49)
	var pearl:=_finish(Color("cfdbd5"),.05,.34)
	pearl.emission_enabled=true
	pearl.emission=Color("b9cdd1")
	pearl.emission_energy_multiplier=.16
	_round(frame,"CastFoot",Vector3(0,.019,0),.114,.125,.036,bronze)
	_round(frame,"FeltGasket",Vector3(0,.006,0),.107,.121,.012,ink)
	_round(frame,"FootPlinth",Vector3(0,.046,0),.069,.101,.034,ink)
	for z:float in [-.064,.064]:
		var fork:=_round(frame,"Fork",Vector3(-.026,.117,z),.016,.019,.166,bronze)
		fork.rotation.z=-.19
		_round(frame,"ClampingNut",Vector3(-.035,.175,z),.027,.027,.027,ink)
	var chamber:=Node3D.new()
	chamber.name="OpalChamber"
	chamber.position=Vector3(.00,.206,0.)
	chamber.rotation.z=-PI*.43
	frame.add_child(chamber)
	_round(chamber,"Shroud",Vector3.ZERO,.086,.067,.113,ink)
	_round(chamber,"RolledLip",Vector3(0,.060,0),.091,.089,.019,bronze)
	_round(chamber,"Opal",Vector3(0,.072,0),.079,.087,.014,pearl)

static func _finish(tint:Color, metal:float, rough:float) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.metallic=metal
	mat.roughness=rough
	return mat

static func _round(host:Node3D, id:String, at:Vector3, top:float, base:float, height:float, mat:StandardMaterial3D) -> MeshInstance3D:
	var profile:=CylinderMesh.new()
	profile.top_radius=top
	profile.bottom_radius=base
	profile.height=height
	profile.radial_segments=16
	profile.rings=0
	var mesh:=MeshInstance3D.new()
	mesh.name=id
	mesh.mesh=profile
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position=at
	host.add_child(mesh)
	return mesh
