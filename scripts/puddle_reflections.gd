extends Node3D

const LAYER := 128
var render_layer:=LAYER
var capture_bounds:=Rect2()
var pond_actors_only:=false
var world: Node3D
var residents: Node3D
var viewport: SubViewport
var camera: Camera3D
var sky: Environment
var groups: Array[Dictionary] = []
var actors: Array[Dictionary] = []
var _materials: Dictionary = {}
var _frame := 0
# A capture only has a visual effect when at least one of its receiving surfaces
# is in the main camera's frustum. These are conservative WORLD-space bounds,
# not the actors/objects mirrored into the texture. Never cull on an empty list.
var _receivers: Array[AABB] = []
var _moving_groups: Array[Dictionary] = []
var _last_view := Transform3D.IDENTITY
var _last_projection := Projection()
var _view_cached := false
var _receiver_in_view := true
var _was_receiving := false
var captures := 0
var skipped_offscreen := 0

func add_receiver(bounds: AABB) -> void:
	_receivers.append(bounds.grow(.12)) # conservative wave / frustum-edge allowance
	_view_cached=false

# Godot camera frustum normals face out. An entire box must be on the outside
# of ONE plane to reject it; testing only its centre or eight visible corners
# loses near-plane crossings and huge surfaces which enclose the frustum.
static func box_in_view(bounds: AABB,planes: Array[Plane]) -> bool:
	var midpoint:=bounds.get_center()
	var half_size:=bounds.size*.5
	for plane in planes:
		if plane.distance_to(midpoint)>plane.normal.abs().dot(half_size)+.001:return false
	return true

func _visible_receiver() -> bool:
	if _receivers.is_empty():return true
	var main:Camera3D=world.camera
	var pose:=main.get_camera_transform()
	var lens:=main.get_camera_projection()
	if _view_cached and _last_view==pose and _last_projection==lens:return _receiver_in_view
	_last_view=pose;_last_projection=lens;_view_cached=true
	var planes:=main.get_frustum()
	_receiver_in_view=false
	for bounds in _receivers:
		if box_in_view(bounds,planes):
			_receiver_in_view=true
			break
	return _receiver_in_view

var _visibility_stamp=""
var _actor_ids: Dictionary={}
var _daylight=-1.
var static_uploads=0
var mirror := Transform3D(Basis.from_scale(Vector3(1,-1,1)),Vector3(0,.32,0))

func setup(land: Node3D,animals: Node3D) -> void:
	world=land;residents=animals;name="PuddleReflections"
	world.camera.cull_mask=1
	viewport=SubViewport.new();viewport.name="ReflectedSceneTexture"
	viewport.size=Vector2i(640,360)
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.transparent_bg=false
	add_child(viewport)
	camera=Camera3D.new();camera.cull_mask=render_layer;viewport.add_child(camera)
	sky=Environment.new();sky.background_mode=Environment.BG_COLOR;sky.background_color=Color("8ba4b0")
	camera.environment=sky
	var gathered := {}
	_collect(world,gathered)
	for key in gathered:
		var members: Array=gathered[key]
		var first: GeometryInstance3D=members[0]
		var mesh: Mesh=first.mesh if first is MeshInstance3D else first.multimesh.mesh
		var mirrored_mesh: Mesh=mesh.duplicate()
		for surface in mesh.get_surface_count():
			var original: Material=_surface(first,surface)
			mirrored_mesh.surface_set_material(surface,_paint(original))
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mirrored_mesh
		var entries: Array[Dictionary]=[]
		var moving_indices: Array[int]=[]
		for node in members:
			var moving := _dynamic(node)
			var count=node.multimesh.instance_count if node is MultiMeshInstance3D else 1
			for index in count:
				var local_transform=node.multimesh.get_instance_transform(index) if node is MultiMeshInstance3D else Transform3D.IDENTITY
				var mesh_transform: Transform3D=node.global_transform*local_transform
				if capture_bounds.size!=Vector2.ZERO:
					var box: AABB=mesh_transform*mesh.get_aabb()
					if not capture_bounds.intersects(Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))):continue
				var record:Dictionary={"source":node,"local":local_transform,"index":index}
				if moving:
					moving_indices.append(entries.size())
					record["prior"]=null
				entries.append(record)
		if entries.is_empty():continue
		mm.instance_count=entries.size()
		var instance:=MultiMeshInstance3D.new();instance.multimesh=mm;instance.layers=render_layer
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
		var group:Dictionary={"entries":entries,"moving_indices":moving_indices,"mm":mm}
		groups.append(group)
		if not moving_indices.is_empty():_moving_groups.append(group)
	_sync_static()
	_sync_actors()

func _surface(node: GeometryInstance3D,index: int) -> Material:
	if node.material_override:return node.material_override
	if node is MeshInstance3D:return node.get_active_material(index)
	return node.multimesh.mesh.surface_get_material(index)

func _collect(node: Node,gathered: Dictionary) -> void:
	if node.get_meta("reflection_ignore",false):return
	if String(node.name).begins_with("Flipper") and node is Node3D and not node.visible:return
	if node is MeshInstance3D and node.skin!=null:return
	if node==self or node==world.ground_root or node==world.background_land:return
	if node.get_meta("source_asset","")=="river_shrimp":return
	if node is MultiMeshInstance3D and node in world.grass_chunks:return
	if node is GeometryInstance3D and node.layers==render_layer:return
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		if capture_bounds.size!=Vector2.ZERO:
			var box: AABB=node.global_transform*node.get_aabb()
			if not capture_bounds.intersects(Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))):return
		var mesh: Mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh
		if mesh==null:return
		var material: Material=_surface(node,0)
		if material is ShaderMaterial:
			var file: String=material.shader.resource_path
			if "water" in file or "grass" in file or "fish" in file or "rain" in file or "puddle" in file or "firefly" in file:return
		var key:=str(mesh.get_instance_id())
		for surface in mesh.get_surface_count():
			var mat: Material=_surface(node,surface)
			key+="_"+str(mat.get_instance_id() if mat else 0)
		if not gathered.has(key):gathered[key]=[]
		gathered[key].append(node)
	for child in node.get_children():_collect(child,gathered)

func _paint(source: Material) -> ShaderMaterial:
	var key:=source.get_instance_id() if source else 0
	if _materials.has(key):return _materials[key]
	var mat:=ShaderMaterial.new();mat.shader=load("res://shaders/puddle_reflection.gdshader")
	mat.set_shader_parameter("reflection_plane",mirror.origin.y*.5)
	var colour:=Color("809076")
	var texture: Texture2D
	if source is StandardMaterial3D:colour=source.albedo_color;texture=source.albedo_texture
	elif source is ShaderMaterial:
		if "animal_coat" in source.shader.resource_path:
			colour=source.get_shader_parameter("coat_color");texture=source.get_shader_parameter("coat_texture")
		else:
			var value=source.get_shader_parameter("base_color")
			if value is Color:colour=value
			elif "window" in source.shader.resource_path:colour=Color("789395")
	mat.set_shader_parameter("base_colour",colour)
	mat.set_shader_parameter("textured",texture!=null)
	if texture:mat.set_shader_parameter("paint_texture",texture)
	_materials[key]=mat
	return mat

func _dynamic(node: Node) -> bool:
	var current=node
	while current and current!=world:
		if current==world.rotor or String(current.name).begins_with("FieldPlayProp") or current.name in ["RanchGates","DeliveryPickup"] or current.get_meta("source_asset","") in ["stream_waterwheel","windmill","river_turtle"]:return true
		current=current.get_parent()
	return false

func _sync_static() -> void:
	var stamp=str(world.background_land.visible)+str(Farm.decorations)+str(world.garden.detailed)
	var refresh=stamp!=_visibility_stamp;_visibility_stamp=stamp
	# Stable visibility needs only groups containing movable geometry. A ratio of
	# zero-scale to visible changes still forces every affected instance to upload.
	var relevant:Array[Dictionary]=groups if refresh else _moving_groups
	for group in relevant:
		var mm: MultiMesh=group["mm"]
		var indices: Array = range(group["entries"].size()) if refresh else group["moving_indices"]
		for i in indices:
			var entry: Dictionary=group["entries"][i]
			var node: Variant=entry["source"]
			var hidden_transform=Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO)
			# A rebuilt site can be detached before queue_free() invalidates it.
			if is_instance_valid(node) and node.is_inside_tree() and node.is_visible_in_tree():
				if node is MultiMeshInstance3D:
					if node.multimesh!=null and int(entry["index"])<node.multimesh.instance_count:
						hidden_transform=mirror*node.global_transform*node.multimesh.get_instance_transform(entry["index"])
				else:
					hidden_transform=mirror*node.global_transform*entry["local"]
			if entry.has("prior"):
				if entry["prior"]!=null and entry["prior"]==hidden_transform:continue
				entry["prior"]=hidden_transform
			mm.set_instance_transform(i,hidden_transform);static_uploads+=1

func _sync_actors() -> void:
	for i in range(actors.size()-1,-1,-1):
		if not is_instance_valid(actors[i]["source"]) or not actors[i]["source"].is_inside_tree():
			_actor_ids.erase(actors[i]["id"]);actors[i]["visual"].queue_free();actors.remove_at(i)
	for actor in residents.get_children():
		if pond_actors_only and actor.data["type"]!="duck":continue
		if _actor_ids.has(actor.get_instance_id()):continue
		var clone: Node3D=actor.visual.duplicate()
		for modifier in clone.find_children("*","SkeletonModifier3D",true,false):modifier.get_parent().remove_child(modifier);modifier.free()
		add_child(clone);_paint_actor(clone)
		var player: AnimationPlayer=clone.find_child("AnimationPlayer",true,false)
		if player:player.active=false
		var meshes=clone.find_children("*","MeshInstance3D",true,false)
		actors.append({"source":actor,"id":actor.get_instance_id(),"visual":clone,"source_skeleton":actor.visual.find_child("*Skeleton*",true,false),"skeleton":clone.find_child("*Skeleton*",true,false),"meshes":meshes})
		_actor_ids[actor.get_instance_id()]=true
	for item in actors:
		var source: Node3D=item["source"]
		item["visual"].global_transform=mirror*source.visual.global_transform
		var skeleton: Skeleton3D=item["skeleton"];var original: Skeleton3D=item["source_skeleton"]
		if skeleton and original:
			for bone in original.get_bone_count():skeleton.set_bone_pose(bone,original.get_bone_pose(bone))
		for mesh in item["meshes"]:
			if mesh.skin:mesh.set_instance_shader_parameter("eye_closure",source.rest_visual.closure)

func _paint_actor(node: Node) -> void:
	if node is MeshInstance3D:
		node.layers=render_layer
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in node.mesh.get_surface_count():node.set_surface_override_material(i,_paint(node.get_active_material(i)))
	for child in node.get_children():_paint_actor(child)

func tick(wetness: float,daylight: float) -> void:
	_frame+=1
	if wetness<.06:
		_was_receiving=false
		if viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED:viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	if _was_receiving and _frame%4!=0:return
	if not _visible_receiver():
		_was_receiving=false
		if _frame%4==0:skipped_offscreen+=1
		if viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED:viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	# Returning to a receiver needs a fresh image immediately, not a stale
	# one for up to four frames. Normal visible cadence remains one in four.
	_was_receiving=true
	captures+=1
	var main_size: Vector2=world.camera.get_viewport().get_visible_rect().size
	var capture_size:=Vector2i(viewport.size.x,clampi(roundi(viewport.size.x*main_size.y/maxf(1.,main_size.x)),128,768))
	if viewport.size!=capture_size:viewport.size=capture_size
	camera.global_transform=world.camera.global_transform
	camera.projection=world.camera.projection;camera.fov=world.camera.fov;camera.size=world.camera.size
	camera.keep_aspect=world.camera.keep_aspect
	camera.near=world.camera.near;camera.far=world.camera.far
	sky.background_color=Color("253950").lerp(Color("90aebd"),daylight)
	if not is_equal_approx(_daylight,daylight):
		_daylight=daylight
		for material in _materials.values():material.set_shader_parameter("daylight",daylight)
	_sync_static();_sync_actors()
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
