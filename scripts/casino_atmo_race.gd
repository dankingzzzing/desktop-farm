extends RefCounted
## The existing Derby task lantern and rail cams. The neutral wood/iron
## mechanism has three quiet stages, not fabricated hoof events or a victory cue.
const SPEC := {
	"light_at":Vector3(.70,.75,.08), "sound_at":Vector3(.02,.048,0.),
	"color":Color("f8cc99"), "idle":.13, "active":.32, "reach":2.32,
	"cues":[
		{"at":.23,"hz":152.,"dur":.089,"level":.088,"noise":.31},
		{"at":.53,"hz":118.,"dur":.105,"level":.073,"noise":.42},
		{"at":.81,"hz":138.,"dur":.081,"level":.080,"noise":.35},
	],
}

static func dress(actor: Node3D) -> void:
	if actor.has_node("DerbyRailJoinery"):return
	# Scaled rail registration: inset ties are outside the three horse envelopes;
	# the original strip and the real winning flags remain the finish indicators.
	var wood:=_finish(Color("62463e"),.08,.66)
	var dark:=_finish(Color("433e42"),.16,.55)
	var gild:=_finish(Color("bca176"),.51,.40)
	var register:=Node3D.new()
	register.name="DerbyRailJoinery"
	actor.add_child(register)
	var ties:=BoxMesh.new()
	ties.size=Vector3(.078,.019,.078)
	var rivets:=CylinderMesh.new()
	rivets.top_radius=.011
	rivets.bottom_radius=.012
	rivets.height=.009
	rivets.radial_segments=8
	rivets.rings=0
	var mounts:Array[Vector3]=[]
	for z:float in [-.73,-.25,.23,.71]:
		for x:float in [-1.10,-.627,-.155,.318,.790]:
			mounts.append(Vector3(x,.026,z))
	_batch(register,"OakSleeperCaps",ties,wood,mounts,0.)
	_batch(register,"RailPinHeads",rivets,gild,mounts,.012)
	# Two thin faceplates bolt to the long apron, as on a small clockwork toy.
	# Nothing rises above the track or into the lever hit boxes.
	for x:float in [-1.17,1.13]:
		_box(register,"EscapementSeat",Vector3(x,-.122,.868),Vector3(.34,.107,.042),dark)
		_box(register,"BrassFace",Vector3(x,-.122,.892),Vector3(.322,.093,.014),gild)
		for i in 3:
			_box(register,"VentedNotch",Vector3(x+(i-1)*.060,-.122,.901),Vector3(.027,.047,.006),dark)

static func _batch(parent:Node3D,id:String,mesh:Mesh,mat:StandardMaterial3D,at:Array[Vector3],rise:float) -> void:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.instance_count=at.size()
	for i in at.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,at[i]+Vector3.UP*rise))
	var obj:=MultiMeshInstance3D.new()
	obj.name=id
	obj.multimesh=batch
	obj.material_override=mat
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)

static func _box(parent:Node3D,id:String,at:Vector3,size:Vector3,mat:StandardMaterial3D) -> void:
	var primitive:=BoxMesh.new()
	primitive.size=size
	var mesh:=MeshInstance3D.new()
	mesh.name=id
	mesh.mesh=primitive
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position=at
	parent.add_child(mesh)

static func _finish(tint:Color, metal:float, rough:float) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.metallic=metal
	mat.roughness=rough
	return mat
