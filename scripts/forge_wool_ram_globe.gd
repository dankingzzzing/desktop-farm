extends RefCounted
## The lower-left miniature Earth and right-hand skeins of the wool ram.
## The continents are stylised original coastlines (lon,lat). +Z is the portrait front.
const EARTH_RADIUS := 0.265
const OCEAN := Color("#1681ad")
const WOOL := Color("#ebc9b3")

class SpinningEarth extends Node3D:
	func _process(delta: float) -> void:
		rotation.y = fmod(rotation.y + delta * 0.075, TAU)

class Facets:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	func face(a: Vector3, b: Vector3, c: Vector3, col: Color, outward: Vector3) -> void:
		var normal := (c-a).cross(b-a)
		if normal.length_squared() < 0.00000000000000001:
			return
		if normal.dot(outward) < 0.0:
			var swap := c
			c = b
			b = swap
			normal = -normal
		normal = normal.normalized()
		for v: Vector3 in [a,b,c]:
			vertices.append(v)
			normals.append(normal)
			colors.append(col)
	func mount(root: Node3D, label: String) -> void:
		if vertices.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.metallic_specular = 0.18
		mat.roughness = 0.91
		mesh.surface_set_material(0,mat)
		var model := MeshInstance3D.new()
		model.mesh = mesh
		model.name = label
		root.add_child(model)

static func _on_globe(geo: Vector2, radius: float) -> Vector3:
	var lon := deg_to_rad(geo.x + 10.0)
	var lat := deg_to_rad(geo.y)
	return Vector3(sin(lon)*cos(lat),sin(lat),cos(lon)*cos(lat))*radius

static func _water(f: Facets) -> void:
	const BELTS := 13
	const LON := 28
	for y in BELTS:
		for x in LON:
			var ring_a := 0.35 if y % 2 else 0.0
			var ring_b := 0.35 if (y+1) % 2 else 0.0
			var a := _on_globe(Vector2((x+ring_a)*360.0/LON,y*180.0/BELTS-90),EARTH_RADIUS)
			var b := _on_globe(Vector2((x+1+ring_a)*360.0/LON,y*180.0/BELTS-90),EARTH_RADIUS)
			var c := _on_globe(Vector2((x+1+ring_b)*360.0/LON,(y+1)*180.0/BELTS-90),EARTH_RADIUS)
			var d := _on_globe(Vector2((x+ring_b)*360.0/LON,(y+1)*180.0/BELTS-90),EARTH_RADIUS)
			var col := OCEAN.lightened(0.048*(1+sin(x*1.7+y*3.1))).darkened(0.04*(1+cos(x*1.3+y*0.9)))
			f.face(a,b,c,col,a+b+c)
			f.face(a,c,d,col.darkened(0.027),a+c+d)

static func _inland(f: Facets, p: Vector2, q: Vector2, r: Vector2, base: Color) -> void:
	# Split long geodesic edges: the coast follows the ocean instead of vanishing inside the ball.
	var pq := p.distance_squared_to(q)
	var qr := q.distance_squared_to(r)
	var rp := r.distance_squared_to(p)
	if maxf(pq,maxf(qr,rp)) > 60.0:
		if pq >= qr and pq >= rp:
			var s := (p+q)*0.5
			_inland(f,p,s,r,base)
			_inland(f,s,q,r,base)
		elif qr >= rp:
			var s := (q+r)*0.5
			_inland(f,p,q,s,base)
			_inland(f,p,s,r,base)
		else:
			var s := (r+p)*0.5
			_inland(f,p,q,s,base)
			_inland(f,s,q,r,base)
		return
	var a := _on_globe(p,EARTH_RADIUS*1.011)
	var b := _on_globe(q,EARTH_RADIUS*1.011)
	var c := _on_globe(r,EARTH_RADIUS*1.011)
	var geo := (p+q+r)/3.0
	# Broad meadow/ochre regions: do not speckle each triangle independently.
	var e := 0.5+0.5*sin(deg_to_rad(geo.x*4.7+geo.y*2.6))
	var col := base.lerp(Color("#cfbe58"),e*0.32)
	f.face(a,b,c,col,a+b+c)

static func _land(f: Facets, pairs: Array, base: Color) -> void:
	var geo := PackedVector2Array()
	for i in range(0,pairs.size(),2):
		geo.append(Vector2(pairs[i],pairs[i+1]))
	var idx := Geometry2D.triangulate_polygon(geo)
	for i in range(0,idx.size(),3):
		_inland(f,geo[idx[i]],geo[idx[i+1]],geo[idx[i+2]],base)
	for i in geo.size():
		var p := geo[i]
		var q := geo[(i+1)%geo.size()]
		var steps := maxi(1,ceili(p.distance_to(q)/7.0))
		for j in steps:
			var g1 := p.lerp(q,float(j)/steps)
			var g2 := p.lerp(q,float(j+1)/steps)
			var a := _on_globe(g1,EARTH_RADIUS*1.011)
			var b := _on_globe(g2,EARTH_RADIUS*1.011)
			var c := _on_globe(g2,EARTH_RADIUS*0.986)
			var d := _on_globe(g1,EARTH_RADIUS*0.986)
			var h := (b-a).cross(a.normalized())
			if not Geometry2D.is_polygon_clockwise(geo):
				h = -h
			f.face(a,b,c,base.darkened(0.18),h)
			f.face(a,c,d,base.darkened(0.18),h)

static func _strand(f: Facets, points: Array, sizes: Array, tint: Color) -> void:
	var centers: Array[Vector3] = []
	var radii: Array[float] = []
	for i in range(points.size()-1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		for k in 4:
			var t := k/4.0
			centers.append(a.cubic_interpolate(b,points[maxi(0,i-1)],points[mini(i+2,points.size()-1)],t))
			radii.append(lerpf(sizes[i],sizes[i+1],t))
	centers.append(points[-1])
	radii.append(sizes[-1])
	var rings: Array[PackedVector3Array] = []
	for i in centers.size():
		var tang := (centers[mini(i+1,centers.size()-1)]-centers[maxi(i-1,0)]).normalized()
		var side := tang.cross(Vector3.BACK).normalized()
		var front := side.cross(tang).normalized()
		var row := PackedVector3Array()
		for j in 8:
			var angle := j*TAU/8+0.22
			row.append(centers[i]+radii[i]*(side*cos(angle)+front*(0.62*sin(angle))))
		rings.append(row)
	for i in range(centers.size()-1):
		for j in 8:
			var k := (j+1)%8
			var a := rings[i][j]
			var b := rings[i+1][j]
			var c := rings[i+1][k]
			var d := rings[i][k]
			var norm_hint := (a+b+c+d)*0.25-(centers[i]+centers[i+1])*0.5
			var color := tint.lerp(Color("#b99eaa"),0.21*(1.0+sin(j*0.85+i*0.12)))
			f.face(a,b,c,color,norm_hint)
			f.face(a,c,d,color,norm_hint)

static func build(root: Node3D) -> void:
	var planet := SpinningEarth.new()
	planet.name = "RamLowerLeftLivingEarth"
	planet.position = Vector3(-0.12,0.54,0.38)
	root.add_child(planet)
	var sea := Facets.new()
	_water(sea)
	sea.mount(planet,"SapphireOcean")
	var grass := Facets.new()
	var green := Color("#8fad38")
	var meadow := Color("#98b843")
	_land(grass,[-17,15,-16,24,-10,30,-6,35,3,37,10,37,14,32,21,33,26,31,31,31,34,26,36,21,40,14,45,11,51,12,49,6,44,1,41,-2,40,-14,35,-20,36,-24,32,-29,27,-34,20,-35,17,-30,15,-24,12,-18,13,-11,10,-6,9,3,4,6,-2,5,-9,5,-13,9],green)
	_land(grass,[-10,36,-8,43,-2,44,-5,48,-1,49,1,51,7,53,10,55,12,54,13,58,11,58,7,59,5,62,10,66,16,69,25,71,30,70,32,65,39,67,52,68,63,71,73,72,81,70,93,76,106,76,114,72,124,73,131,70,145,71,154,68,169,68,179,65,177,60,170,59,162,57,159,52,155,51,157,57,147,56,142,52,140,47,135,45,131,41,128,42,129,36,125,35,122,39,118,37,122,30,117,24,110,21,107,21,109,12,106,9,103,12,100,14,100,8,104,2,102,1,98,8,95,16,92,20,88,22,82,17,79,8,77,8,73,19,67,24,60,25,56,26,50,30,54,23,58,23,59,20,53,16,46,13,42,13,37,23,33,29,33,35,28,37,23,37,24,40,22,39,20,40,20,43,16,45,13,45,16,41,18,40,16,38,12,42,10,44,7,43,3,43,0,39,-1,37],meadow)
	_land(grass,[-81,12,-73,11,-70,13,-60,9,-51,5,-50,1,-44,-2,-35,-6,-37,-13,-40,-19,-41,-23,-48,-28,-50,-31,-56,-36,-60,-39,-62,-45,-68,-54,-73,-52,-74,-46,-73,-37,-71,-29,-70,-19,-75,-15,-79,-8,-81,-3,-78,2,-77,7],green)
	_land(grass,[-167,65,-163,69,-148,71,-132,69,-123,72,-108,70,-96,73,-81,72,-80,67,-89,62,-92,56,-85,52,-79,55,-78,61,-72,61,-58,55,-62,50,-65,47,-59,46,-66,44,-69,44,-74,40,-76,36,-81,31,-81,25,-83,27,-83,30,-90,30,-96,27,-98,22,-94,19,-90,18,-87,21,-86,17,-83,15,-82,10,-78,8,-79,7,-85,10,-89,15,-93,16,-99,16,-104,19,-106,23,-110,25,-114,31,-117,32,-122,37,-125,42,-124,48,-131,54,-136,57,-141,60,-151,59,-160,55,-164,55,-157,59,-165,61],meadow)
	_land(grass,[-73,78,-60,82,-42,83,-23,80,-19,74,-23,69,-35,65,-44,60,-49,61,-54,68,-58,73],Color("#a3b768"))
	_land(grass,[113,-22,119,-20,124,-15,130,-12,136,-13,138,-17,142,-11,146,-18,151,-24,153,-29,150,-35,146,-39,139,-36,135,-34,129,-32,122,-34,115,-34],green)
	_land(grass,[43,-13,49,-12,50,-17,47,-24,44,-25,43,-21],green)
	_land(grass,[-7,50,-5,53,-6,56,-4,59,-2,58,0,54,1,52],green)
	_land(grass,[131,32,136,34,140,37,141,42,144,44,145,42,142,39,140,35,135,33],green)
	grass.mount(planet,"RaisedContinentalCoasts")
	var fleece := Facets.new()
	# Low arc behind the lower edge, then the three broad fingers curling across the right rim.
	_strand(fleece,[Vector3(.00,.10,.14),Vector3(-.02,.20,.26),Vector3(-.12,.28,.38),Vector3(-.26,.32,.39),Vector3(-.31,.40,.41)],[.036,.062,.051,.036,.002],Color("#ccb3b3"))
	_strand(fleece,[Vector3(-.026,.10,.21),Vector3(-.026,.22,.42),Vector3(.035,.33,.50),Vector3(.132,.40,.53),Vector3(.170,.52,.52),Vector3(.12,.64,.55),Vector3(.066,.68,.565)],[.026,.067,.072,.066,.06,.038,.002],WOOL)
	_strand(fleece,[Vector3(-.015,.115,.225),Vector3(.045,.29,.48),Vector3(.14,.36,.54),Vector3(.171,.47,.55),Vector3(.104,.54,.603),Vector3(.05,.57,.608)],[.018,.047,.045,.042,.032,.001],Color("#f3d4b9"))
	_strand(fleece,[Vector3(.025,.21,.40),Vector3(.09,.31,.51),Vector3(.166,.41,.51),Vector3(.18,.57,.48),Vector3(.116,.68,.535),Vector3(.033,.72,.52),Vector3(.001,.746,.50)],[.02,.045,.049,.043,.033,.018,.001],Color("#e4c5b3"))
	# The cradle frays organically into two curling skeins inside the open mouth.
	# Their narrow upper silhouettes sit above the planet, not across its continents.
	_strand(fleece,[Vector3(.136,.49,.51),Vector3(.163,.632,.50),Vector3(.116,.737,.535),Vector3(.061,.807,.557),Vector3(.016,.865,.56),Vector3(.022,.934,.55),Vector3(.080,.959,.542),Vector3(.115,.937,.536),Vector3(.115,.903,.526)],[.018,.038,.034,.026,.020,.017,.015,.009,.001],Color("#eed0bb"))
	_strand(fleece,[Vector3(.124,.700,.52),Vector3(.116,.768,.538),Vector3(.159,.834,.547),Vector3(.202,.876,.54),Vector3(.201,.924,.536),Vector3(.168,.95,.530),Vector3(.148,.938,.528)],[.021,.022,.017,.013,.011,.007,.001],Color("#e3bfad"))
	fleece.mount(root,"SweepingWoolCradle")

