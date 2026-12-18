extends RefCounted
## Second-floor dressing only; the plinths, counters, lobby and lift keep their original positions.
## In metres. Reuse the room batches for fittings; the tailored cloth is a single opaque surface.

static func build(a: Node3D) -> void:
	_tailored_portiere(a)
	_recital_setting(a)
	_seat_work(a)
	_cup_cabinet(a)
	_sample_deal(a)

static func _cloth_point(panel: int, u: float, v: float) -> Vector3:
	# v=0 at the hem. Different lengths and transverse folds make the cloth hang,
	# rather than scaling/rotating solid cylinders to look like drapery.
	if panel == 0:
		var arc := sin(u * TAU) ** 2
		var x := lerpf(-5.42, 5.42, u)
		var hem_y := 3.49 - 0.23 * arc + 0.15 * exp(-((u-0.50) ** 2) / 0.015)
		var fold := cos(TAU * (v * 1.65 + 0.43 * arc))
		return Vector3(x, lerpf(hem_y, 3.98, v), 4.71 + arc * 0.06 + fold * (0.024 + 0.024 * arc))
	var s := -1.0 if panel == 1 else 1.0
	var tie := exp(-((v-0.47) ** 2) / 0.019)
	var width := lerpf(1.12, 1.51, v) * (1.0-0.79*tie)
	var center_x := 5.62 + 0.30*tie - 0.12*v
	var phase := TAU * (u*4.0 + 0.09*v + 0.07*sin(PI*v))
	var hem := 0.16 + 0.105*(0.5+0.5*cos(TAU*u*4.0))
	var x := s*(center_x + (u-0.5)*width)
	var y := lerpf(hem, 3.92, v)
	return Vector3(x,y,4.55 + 0.14*(1.0-tie)*sin(PI*v) + (0.055+0.06*(1.0-tie))*cos(phase))

static func _tailored_portiere(a: Node3D) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for panel in 3:
		var columns := 44 if panel == 0 else 28
		var rows := 12 if panel == 0 else 18
		var first := points.size()
		for j in rows+1:
			var v := float(j)/rows
			for k in columns+1:
				var u := float(k)/columns
				var pos := _cloth_point(panel,u,v)
				var du := _cloth_point(panel,minf(1.0,u+0.002),v)-_cloth_point(panel,maxf(0.0,u-0.002),v)
				var dv := _cloth_point(panel,u,minf(1.0,v+0.002))-_cloth_point(panel,u,maxf(0.0,v-0.002))
				var normal := du.cross(dv).normalized()
				if normal.z<0.0: normal = -normal
				points.append(pos)
				normals.append(normal)
				# Small value changes across the folds, never glossy red plastic.
				var glint := clampf(0.60+0.24*normal.x + 0.12*normal.y + 0.06*cos(u*PI),0.25,0.92)
				colors.append(Color("512739").lerp(Color("913f51"),glint))
				if j < rows and k < columns:
					var i := first+j*(columns+1)+k
					var next := i+columns+1
					if panel==1: indices.append_array(PackedInt32Array([i,i+1,next, i+1,next+1,next]))
					else: indices.append_array(PackedInt32Array([i,next,i+1, i+1,next,next+1]))
		# The piping on the valance traces the actual cut edge, not an unrelated arc.
		if panel==0:
			for k in 36:
				var p := _cloth_point(0,float(k)/36.0,0.025) + Vector3.BACK*0.020
				var q := _cloth_point(0,float(k+1)/36.0,0.025) + Vector3.BACK*0.020
				a._beam(p,q,0.024,"copper")
		else:
			# A loop around the gathered folds and a weighted tassel on its outer edge.
			var s := -1.0 if panel==1 else 1.0
			var tie := _cloth_point(panel,0.50,0.47)
			a._round(tie+Vector3(0,0,0.008),Vector3(0.35,0.064,0.29),"gold","oct")
			var knot := tie+Vector3(s*0.12,-0.20,0.09)
			a._beam(tie+Vector3(s*0.10,0,0.06),knot,0.031,"gold")
			a._round(knot,Vector3(0.10,0.09,0.09),"gilt","orb")
			a._round(knot-Vector3.UP*0.10,Vector3(0.09,0.16,0.09),"copper","teacup")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var velvet := StandardMaterial3D.new()
	velvet.vertex_color_use_as_albedo = true
	velvet.vertex_color_is_srgb = true
	velvet.roughness = 0.93
	velvet.metallic_specular = 0.16
	velvet.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,velvet)
	var node := MeshInstance3D.new()
	node.name = "TailoredVelvetPortiere"
	node.mesh = mesh
	a._stage.add_child(node)

static func _recital_setting(a: Node3D) -> void:
	# The bench sits wholly on the existing stepped riser, NOT beside its approach.
	var bench := Vector3(-6.77,0.37,-5.12)
	a._box(bench+Vector3.UP*0.37,Vector3(1.00,0.09,0.46),"wood")
	a._round(bench+Vector3.UP*0.45,Vector3(1.03,0.15,0.52),"wine","oct")
	for x:float in [-0.40,0.40]:
		for z:float in [-0.16,0.16]:
			a._box(bench+Vector3(x,0.18,z),Vector3(0.067,0.36,0.067),"wood")
			a._box(bench+Vector3(x,0.032,z),Vector3(0.081,0.064,0.081),"gold")
	a._collision(bench+Vector3.UP*0.23,Vector3(0.94,0.46,0.43),"RecitalBench")
	# Two facing pages and a walnut ledge lean back from the keyboard. No decal textures.
	var center := Vector3(-6.86,1.69,-5.88)
	var tilt := Basis(Vector3.RIGHT,-0.24)
	a._draw("box","wood",center,Vector3(0.80,0.42,0.06),tilt)
	a._box(center+Vector3(0,-0.18,0.08),Vector3(0.84,0.055,0.115),"wood")
	for s:float in [-1.0,1.0]:
		var page := center+tilt*Vector3(s*0.165,0.008,0.052)
		var leaf := tilt*Basis(Vector3.UP,-s*0.085)
		a._draw("box","ivory",page,Vector3(0.325,0.345,0.023),leaf)
		for j in 3:
			var inkline := page+leaf*Vector3(-s*0.008,0.08-j*0.066,0.014)
			a._draw("box","wood",inkline,Vector3(0.23 if j!=2 else 0.17,0.009,0.004),leaf)

static func _seat_work(a: Node3D) -> void:
	# Plump rolls distinguish the settees from the block-built gold arms and base.
	for s:float in [-1.0,1.0]:
		var seat := Vector3(s*8.62,0,-14.55)
		for j in 7:
			var x := (j-3)*0.48
			var h := 0.59+0.10*cos(x*0.9)
			a._round(seat+Vector3(x,1.10,-0.318),Vector3(0.70,h+0.035,0.14),"wine","orb")
			a._round(seat+Vector3(x,1.10,-0.249),Vector3(0.036,0.035,0.014),"copper","orb")
		for j in 3:
			a._round(seat+Vector3((j-1)*1.12,0.815,0.08),Vector3(1.16,0.13,0.98),"wine","orb")
		var booth := Vector3(s*10.8,0,4.26)
		for j in 3:
			a._round(booth+Vector3((j-1)*0.94,0.821,0.04),Vector3(0.99,0.135,0.88),"wine","orb")
		for q:float in [-1.0,1.0]:
			a._round(booth+Vector3(q*1.46,0.985,-0.02),Vector3(0.207,0.15,0.97),"deepwine","orb")

static func _cup_cabinet(a: Node3D) -> void:
	# Cabinetmaker's credenza: two inset walnut drawer faces with real pull loops.
	# Nothing is added above the rose-and-three-cup playing surface.
	var center := Vector3(6.5,0.82,-2.26)
	for s:float in [-1.0,1.0]:
		var f := center+Vector3(s*0.52,0,0)
		a._box(f,Vector3(0.89,0.24,0.034),"wood")
		a._box(f+Vector3.BACK*0.019,Vector3(0.79,0.16,0.02),"deepwine")
		for q:float in [-1.0,1.0]:
			var stud := f+Vector3(q*0.105,0.018,0.037)
			a._round(stud,Vector3(0.037,0.04,0.045),"gold","orb")
			a._beam(stud,stud+Vector3(0,-0.045,0.048),0.021,"gold")
		a._beam(f+Vector3(-0.105,-0.027,0.085),f+Vector3(0.105,-0.027,0.085),0.024,"gold")

	# Connect two existing cobalt leaves with a taper-following wheat stem; the three
	# inverted porcelain cups no longer read as faces. No extra piece masks the hidden flower.
	for j in 3:
		var cup := Vector3(6.5-0.67+j*0.67,1.24,-2.97)
		var foot := cup+Vector3(0,0.080,0.232)
		var mid := cup+Vector3(0,0.186,0.197)
		var tip := cup+Vector3(0,0.246,0.173)
		a._beam(foot,mid,0.012,"navy")
		a._beam(mid,tip,0.009,"navy")
		a._draw("orb","navy",tip,Vector3(0.025,0.044,0.011),Basis(Vector3.RIGHT,-0.33))
		for direction:float in [-1.0,1.0]:
			a._beam(mid-Vector3.UP*0.049,cup+Vector3(direction*0.063,0.174,0.181),0.010,"navy")
			a._draw("orb","blue",cup+Vector3(direction*0.037,0.118,0.210),Vector3(0.055,0.017,0.011),Basis(Vector3.BACK,direction*0.59))

static func _card_stroke(a:Node3D, origin:Vector3, axes:Basis, xy0:Vector2, xy1:Vector2, width:float, ink:String) -> void:
	# Flat print, not raised octagonal beams. Local XY follows the card's XZ plane.
	var v := xy1-xy0
	var mid := (xy1+xy0)*0.5
	a._draw("box",ink,origin+axes*Vector3(mid.x,0,mid.y),Vector3(width,0.0012,v.length()+width*0.30),axes*Basis(Vector3.UP,atan2(v.x,v.y)))

static func _pip(a:Node3D, p:Vector3, b:Basis, is_diamond:bool, r:float) -> void:
	if is_diamond:
		a._draw("box","wine",p,Vector3(r*1.22,0.0012,r*1.22),b*Basis(Vector3.UP,PI/4.0))
	else:
		for off in [Vector2(0,-0.45),Vector2(-0.44,0.10),Vector2(0.44,0.10)]:
			a._round(p+b*Vector3(off.x*r,0,off.y*r),Vector3(r*1.12,0.0012,r*1.12),"ink")
		a._draw("box","ink",p+b*Vector3(0,0,0.55*r),Vector3(r*0.46,0.0012,r*1.0),b)

static func _face(a:Node3D, p:Vector3, angle:float, ace:bool) -> void:
	var b := Basis(Vector3.UP,angle)
	a._draw("box","paper",p,Vector3(0.235,0.0042,0.350),b)
	var top := p+Vector3.UP*0.0027
	if ace: _pip(a,top,b,true,0.038)
	else:
		for x:float in [-0.045,0.045]:
			for z:float in [-0.090,0.0,0.090]:
				_pip(a,top+b*Vector3(x,0,z),b,false,0.021)
		_pip(a,top+b*Vector3(0,0,-0.045),b,false,0.020)
	var ink := "wine" if ace else "ink"
	for k in 2:
		var corner := b*Basis(Vector3.UP,k*PI)
		var q := top+corner*Vector3(-0.086,0,-0.131)
		if ace:
			_card_stroke(a,q,corner,Vector2(-0.009,0.013),Vector2(0,-0.014),0.0038,ink)
			_card_stroke(a,q,corner,Vector2(0,-0.014),Vector2(0.009,0.013),0.0038,ink)
			_card_stroke(a,q,corner,Vector2(-0.005,0.002),Vector2(0.005,0.002),0.0038,ink)
		else:
			_card_stroke(a,q,corner,Vector2(-0.009,-0.014),Vector2(0.009,-0.014),0.0045,ink)
			_card_stroke(a,q,corner,Vector2(0.009,-0.014),Vector2(-0.005,0.014),0.0045,ink)
		_pip(a,q+corner*Vector3(0,0,0.029),corner,ace,0.0085)

static func _sample_deal(a:Node3D) -> void:
	# A static sample of one player card and one house card, never a claimed run result.
	_face(a,Vector3(-0.42,1.161,0.35),-0.15,true)
	_face(a,Vector3(0.12,1.161,-0.09),0.16,false)
	var p := Vector3(0.92,1.176,0.10)
	var b := Basis(Vector3.UP,-0.105)
	a._draw("box","paper",p,Vector3(0.236,0.038,0.35),b)
	var top := p+Vector3.UP*0.020
	a._draw("box","deepwine",top,Vector3(0.213,0.002,0.329),b)
	for end:float in [-1.0,1.0]:
		var cy := Vector2(0,end*0.050)
		var shape := [Vector2(0,-0.051),Vector2(0.041,0),Vector2(0,0.051),Vector2(-0.041,0)]
		for k in 4:
			_card_stroke(a,top+Vector3.UP*0.0014,b,cy+shape[k],cy+shape[(k+1)%4],0.0045,"rose")
