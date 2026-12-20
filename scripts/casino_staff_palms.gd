extends RefCounted
## An original split-tip palm for each of the three native staff species. The
## closed, soft lobes share one indexed draw surface, material and wrist pivot.
## The prop tracks the work socket, never a decorative fingertip.

const SIDES := 12
static var _cache: Dictionary = {}
static var _tissue: StandardMaterial3D

static func build(species: int, side: float, working: bool, dark: Color, mid: Color, light: Color, role: String) -> MeshInstance3D:
	var palm := MeshInstance3D.new()
	palm.name = &"TaskPalm"
	var key := role + (":work" if working else ":rest")
	if not _cache.has(key):
		var geom := SoftSkin.new(side)
		var shadow := dark.lerp(mid, .62)
		var base := mid.lerp(light, .51)
		var nail := light.lerp(Color("ffedce"), .30)
		# The heel shares volume with the last segment of the forearm. A work
		# hand cups from BELOW the grip, keeping the cards/tray/cup readable.
		var hold := 1.0 if working else 0.0
		var shift := Vector3(0, -.021*hold, -.031*hold)
		if working:
			# Seat fingers on the actual underside or handle rather than the
			# abstract socket, which is below and behind the authored props.
			match role:
				"cashier": shift += Vector3(0,.035,.047)
				"usher","steward": shift += Vector3(0,.025,.047)
				"mechanic","curator": shift += Vector3(0,.032,.013)
		var pitch := Basis(Vector3.RIGHT, -.62 if not working else .08)
		geom.frame = Transform3D(pitch, shift)
		match species:
			1:
				# A mushroom's short, broad palm finishes in two blunt root pads.
				# A smaller thumb grows inwards across the stem of its tool.
				geom.stroke([Vector3(0,-.013,-.079),Vector3(0,-.014,-.052),Vector3(0,-.012,-.015),Vector3(.005,-.006,.022),Vector3(.007,-.007,.046)],
					[Vector2(.022,.020),Vector2(.048,.036),Vector2(.071,.044),Vector2(.073,.042),Vector2(.049,.030)],shadow,base)
				for j in 2:
					var n := float(j*2-1)
					var root := Vector3(n*.034,-.008,.019)
					geom.stroke([root, root+Vector3(n*.010,0,.031),root+Vector3(n*(.014-.006*hold),.005+hold*.013,.061),
						root+Vector3(n*(.016-.010*hold),.007+.035*hold,.077-.013*hold)],
						[Vector2(.035,.029),Vector2(.034,.030),Vector2(.029,.025),Vector2(.013,.012)],base,base.lerp(nail,.75))
				geom.stroke([Vector3(-.048,-.013,-.018),Vector3(-.077,-.006,.001),Vector3(-.086,.007,.024),
					Vector3(-.078+hold*.026,.015+.024*hold,.049-.009*hold)],
					[Vector2(.033,.029),Vector2(.032,.028),Vector2(.023,.022),Vector2(.010,.010)],base,nail)
			2:
				# Keep the moth-bud's two long flattened petals visibly separate
				# at the ends: a soft notch, not a mitten recoloured pink.
				geom.stroke([Vector3(0,-.012,-.078),Vector3(0,-.011,-.045),Vector3(.003,-.013,-.006),Vector3(.006,-.007,.037)],
					[Vector2(.022,.019),Vector2(.041,.031),Vector2(.063,.035),Vector2(.044,.020)],shadow,base)
				for j in 2:
					var n := float(j*2-1)
					var start := Vector3(n*.031,-.005,-.002)
					var length := .110 if j==1 else .09
					geom.stroke([start,start+Vector3(n*.010,-.002,.038),start+Vector3(n*.023,.004+.009*hold,length*.69),
						start+Vector3(n*(.027-.013*hold),.009+.028*hold,length)],
						[Vector2(.021,.016),Vector2(.029,.019),Vector2(.022,.015),Vector2(.004,.004)],base,nail)
				geom.stroke([Vector3(-.042,-.007,-.018),Vector3(-.065,.004,-.001),Vector3(-.077,.016,.014),
					Vector3(-.063+.020*hold,.019+.023*hold,.043)],
					[Vector2(.025,.020),Vector2(.030,.020),Vector2(.023,.014),Vector2(.004,.004)],base,base.lerp(nail,.8))
			3:
				# A nautical collar tapers into the pillow of a muscular foot.
				# Unequal, curled paddles form a broad crescent around the tool.
				geom.stroke([Vector3(0,-.011,-.081),Vector3(.001,-.008,-.049),Vector3(.005,-.008,-.014),Vector3(.014,-.005,.03)],
					[Vector2(.021,.019),Vector2(.048,.035),Vector2(.070,.042),Vector2(.055,.036)],shadow,base)
				geom.stroke([Vector3(.030,-.005,0),Vector3(.054,-.005,.030),Vector3(.071,.002,.057),Vector3(.069,.010+.012*hold,.082),
					Vector3(.051-.010*hold,.014+.029*hold,.106-.014*hold)],
					[Vector2(.034,.033),Vector2(.036,.031),Vector2(.030,.025),Vector2(.021,.018),Vector2(.006,.006)],base,nail)
				geom.stroke([Vector3(-.036,-.011,-.006),Vector3(-.058,-.005,.014),Vector3(-.067,.001,.041),Vector3(-.052,.012+.016*hold,.061),
					Vector3(-.039+.014*hold,.015+.031*hold,.073-.006*hold)],
					[Vector2(.030,.029),Vector2(.030,.026),Vector2(.024,.021),Vector2(.016,.015),Vector2(.005,.005)],base,base.lerp(nail,.85))
		_cache[key] = geom.bake()
	palm.mesh = _cache[key]
	if _tissue == null:
		_tissue = StandardMaterial3D.new()
		_tissue.vertex_color_use_as_albedo = true
		_tissue.vertex_color_is_srgb = true
		_tissue.roughness = .86
	palm.material_override = _tissue
	return palm

class SoftSkin:
	var frame := Transform3D.IDENTITY
	var hand: float
	var pos := PackedVector3Array()
	var normal := PackedVector3Array()
	var tint := PackedColorArray()
	var index := PackedInt32Array()

	func _init(side: float) -> void:
		hand = signf(side)

	func place(p: Vector3) -> Vector3:
		return frame * Vector3(p.x*hand, p.y, p.z)

	func face(a: int, b: int, c: int) -> void:
		index.append(a)
		index.append(b)
		index.append(c)

	# Closed loft with elliptical sections and smoothly tapered ends. Build in
	# reflected world coordinates, so both palms keep the correct winding.
	func stroke(points: Array, radii: Array, dark: Color, bright: Color) -> void:
		var offset := pos.size()
		for i in points.size():
			var p := place(points[i])
			var axis := (place(points[mini(i+1,points.size()-1)]) - place(points[maxi(0,i-1)])).normalized()
			var x := Vector3.RIGHT.slide(axis)
			if x.length_squared() < .06:
				x = Vector3.UP.slide(axis)
			x = x.normalized()
			var y := axis.cross(x).normalized()
			var d: Vector2 = radii[i]
			var t := float(i)/float(points.size()-1)
			for j in SIDES:
				var a := TAU*j/SIDES
				var radial := (x*cos(a)/d.x + y*sin(a)/d.y).normalized()
				var bevel := -.27 if i == 0 else (.47 if i == points.size()-1 else 0.0)
				var n := (radial + axis*bevel).normalized()
				pos.append(p+x*cos(a)*d.x+y*sin(a)*d.y)
				normal.append(n)
				tint.append(dark.lerp(bright,clampf(.21+.40*t+.25*n.y+.09*n.z,0.,1.)))
		for i in range(points.size()-1):
			for j in SIDES:
				var a := offset+i*SIDES+j
				var b := offset+i*SIDES+(j+1)%SIDES
				face(a,a+SIDES,b+SIDES)
				face(a,b+SIDES,b)
		for last: bool in [false,true]:
			var row := points.size()-1 if last else 0
			var adj := row-1 if last else 1
			var dir := (place(points[row])-place(points[adj])).normalized()
			var tip := pos.size()
			var d: Vector2 = radii[row]
			pos.append(place(points[row])+dir*minf(d.x,d.y)*.36)
			normal.append(dir)
			tint.append(dark.lerp(bright,.81 if last else .24))
			for j in SIDES:
				var a := offset+row*SIDES+j
				var b := offset+row*SIDES+(j+1)%SIDES
				if last:face(tip,b,a)
				else:face(tip,a,b)

	func bake() -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = pos
		data[Mesh.ARRAY_NORMAL] = normal
		data[Mesh.ARRAY_COLOR] = tint
		data[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return mesh
