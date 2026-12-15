extends Node3D

const LIGHT := Color("#f9edc5")
const HEAVY := Color("#edb769")
const EDGE := Color("#fff5d7")
const SWEEP_SHADER := preload("res://combat/topdown_prototype/attack_sweep.gdshader")
const STEPS := 20
var fleck := QuadMesh.new()
var active_slash: MeshInstance3D
var charge_ring := MeshInstance3D.new()
var charge_tint := StandardMaterial3D.new()

func _ready() -> void:
	fleck.size = Vector2(.075,.29)
	var circle := TorusMesh.new()
	circle.inner_radius = .56
	circle.outer_radius = .61
	circle.rings = 32
	circle.ring_segments = 6
	charge_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	charge_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	circle.material = charge_tint
	charge_ring.mesh = circle
	charge_ring.position.y = .08
	charge_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(charge_ring)
	charge_ring.hide()

func show_charge(progress: float, boosted: bool, stage := 0) -> void:
	charge_ring.visible = progress >= 0.0
	if not charge_ring.visible:
		return
	var tone := Color("#f8cf86") if boosted else Color("#f9e6b6")
	tone = tone.lerp(Color("#ff9759"), stage * .44)
	tone.a = lerpf(.36,.89,progress)
	charge_tint.albedo_color = tone
	charge_ring.scale = Vector3.ONE * lerpf(1.35, .86, progress)

func charge_milestone(stage: int) -> void:
	var ink := charge_tint.duplicate() as StandardMaterial3D
	ink.albedo_color = EDGE if stage == 1 else HEAVY
	ink.emission_enabled = true
	ink.emission = ink.albedo_color
	ink.emission_energy_multiplier = .35
	for index in stage:
		var ring := MeshInstance3D.new()
		ring.name = "ChargeStage%dRing%d" % [stage, index]
		ring.mesh = charge_ring.mesh
		ring.material_override = ink
		mount(ring, global_position + Vector3.UP * (.09 + .02 * index))
		ring.scale = Vector3.ONE * (.8 + .35 * index)
		var tween := ring.create_tween().set_parallel()
		var duration := .32 if stage == 1 else .42
		tween.tween_property(ring, "scale", Vector3.ONE * (1.85 + .45 * index), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(ring, "transparency", 1.0, duration)
		tween.chain().tween_callback(ring.queue_free)

func evade_pulse(precise: bool) -> void:
	var ring := MeshInstance3D.new()
	var ink := charge_tint.duplicate() as StandardMaterial3D
	ink.albedo_color = Color("#f9e3a6") if precise else Color("#c1ebdb")
	ring.mesh = charge_ring.mesh
	ring.material_override = ink
	mount(ring, global_position + Vector3.UP * .13)
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3.ONE * (2.05 if precise else 1.55), .25)
	tween.tween_property(ring, "transparency", 1.0, .25)
	tween.chain().tween_callback(ring.queue_free)

func hurt_pulse(point: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var ink := charge_tint.duplicate() as StandardMaterial3D
	ink.albedo_color = Color("#e68167")
	ring.mesh = charge_ring.mesh
	ring.material_override = ink
	mount(ring, point)
	ring.scale = Vector3.ONE * .53
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3.ONE * 1.25, .19)
	tween.tween_property(ring, "transparency", 1.0, .21)
	tween.chain().tween_callback(ring.queue_free)

func slash(reach: float, arc_degrees: float, heavy: bool, combo: int) -> void:
	end_slash()
	var half_angle := deg_to_rad(arc_degrees*.5)
	var material := ShaderMaterial.new()
	material.shader = SWEEP_SHADER
	var finisher := not heavy and combo == 3
	material.set_shader_parameter("tint", HEAVY if heavy else LIGHT)
	material.set_shader_parameter("accent", Color("#df742c") if heavy or finisher else Color("#d9a665"))
	material.set_shader_parameter("tail_length", .52 if heavy else (.46 if finisher else .34))
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bands: Array[Vector2] = [Vector2(.67,.995) if heavy else Vector2(.70 if finisher else .78,.99)]
	if heavy:
		bands.append(Vector2(.45,.57))
	elif finisher:
		bands.append(Vector2(.58,.66))
	var steps := 56 if heavy else STEPS
	for band in bands:
		for segment in steps:
			var from := float(segment)/steps
			var to := float(segment+1)/steps
			for vertex: Vector2 in [Vector2(from,0),Vector2(from,1),Vector2(to,1),Vector2(from,0),Vector2(to,1),Vector2(to,0)]:
				var angle := lerpf(-half_angle,half_angle,vertex.x)
				var taper := 1.0 if heavy else pow(maxf(0,sin(PI*vertex.x)),.55)
				var radius := (band.y-(band.y-band.x)*vertex.y*taper)*reach
				geometry.set_uv(Vector2(1.0-vertex.x,vertex.y) if combo==2 and not heavy else vertex)
				geometry.set_color(Color(1,1,1,1.0 if band==bands[0] else .52))
				geometry.add_vertex(Vector3(sin(angle)*radius,.04*taper,cos(angle)*radius))
	var sweep := MeshInstance3D.new()
	sweep.mesh = geometry.commit()
	sweep.material_override = material
	mount(sweep, global_position)
	sweep.hide()
	active_slash = sweep

func update_slash(origin: Vector3, yaw: float, sweep: float, opacity: float) -> void:
	if not is_instance_valid(active_slash):
		return
	active_slash.visible = sweep > 0.0
	active_slash.global_position = origin + Vector3.UP * .76
	active_slash.rotation.y = yaw
	var material := active_slash.material_override as ShaderMaterial
	material.set_shader_parameter("phase", sweep)
	material.set_shader_parameter("opacity", opacity)

func end_slash() -> void:
	if is_instance_valid(active_slash):
		active_slash.hide()
		active_slash.queue_free()
	active_slash = null

func impact(point: Vector3,heavy: bool) -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = HEAVY if heavy else EDGE
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var count := 8 if heavy else 6
	for index in count:
		var angle := TAU*float(index)/count + .23
		var radial := Vector3(sin(angle),0,cos(angle))
		var chip := MeshInstance3D.new()
		chip.mesh = fleck
		chip.material_override = ink
		mount(chip,point+radial*.12)
		chip.rotation = Vector3(-PI*.5,angle,0)
		chip.scale *= 1.0 if index % 2 == 0 else .60
		var tween := chip.create_tween().set_parallel()
		var duration := .24 if heavy else .17
		tween.tween_property(chip,"global_position",point + radial * ((.74 if heavy else .49) * (1.0 if index % 2 == 0 else .68)) + Vector3.UP * (.27 if heavy else .15),duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(chip,"transparency",1.0,duration)
		tween.tween_property(chip,"scale",Vector3.ONE*.35,duration)
		tween.chain().tween_callback(chip.queue_free)

func mount(effect: MeshInstance3D,point: Vector3) -> void:
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(effect)
	effect.top_level = true
	effect.global_position = point

func clear() -> void:
	end_slash()
	for effect in get_children():
		effect.hide()
		if effect != charge_ring:
			effect.queue_free()




