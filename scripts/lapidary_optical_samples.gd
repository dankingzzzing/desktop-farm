extends RefCounted
## Six original optical teaching specimens. Station-local +Z is the show face;
## each model's lowest vertex sits at y=0. All shader vertices remain in
## specimen-local meters. These samples do not replace purchasable workpieces.

const Optics := preload("res://scripts/lapidary_optics_v2.gd")
const JadeV2 := preload("res://scripts/lapidary_jade_field_v2.gd")
enum Kind {JADE, AMETHYST, AGATE, QUARTZ, AMBER, TURQUOISE}
const THICKNESS := [.138,.130,.096,.152,.101,.132]
const DIAMETERS := [
	Vector2(.31,.171), Vector2(.300,.175), Vector2(.277,.207),
	Vector2(.231,.194), Vector2(.247,.167), Vector2(.282,.170)
]
const SILHOUETTES := [
	[Vector2(.98,-.10),Vector2(.74,.60),Vector2(.18,.90),Vector2(-.37,1.00),
	 Vector2(-.92,.62),Vector2(-.97,-.11),Vector2(-.74,-.74),Vector2(-.24,-.91),Vector2(.59,-.79)],
	[Vector2(1.0,-.07),Vector2(.84,.60),Vector2(.38,.95),Vector2(-.35,.90),
	 Vector2(-.85,.55),Vector2(-1.0,-.10),Vector2(-.81,-.71),Vector2(-.30,-.96),Vector2(.59,-.87)],
	[Vector2(.99,.12),Vector2(.72,.68),Vector2(.38,.94),Vector2(-.21,1.0),
	 Vector2(-.61,.79),Vector2(-.93,.13),Vector2(-.88,-.53),Vector2(-.43,-.89),Vector2(.22,-.97),Vector2(.81,-.57)],
	[Vector2(.96,.32),Vector2(.31,1.0),Vector2(-.71,.73),Vector2(-.98,-.27),Vector2(-.37,-.92),Vector2(.70,-.81)],
	[Vector2(.99,.10),Vector2(.82,.58),Vector2(.37,.91),Vector2(-.08,.85),Vector2(-.61,1.0),
	 Vector2(-.94,.48),Vector2(-1.0,-.10),Vector2(-.56,-.71),Vector2(-.09,-.94),Vector2(.56,-.83),Vector2(.88,-.44)],
	[Vector2(1.00,.10),Vector2(.75,.62),Vector2(.21,.78),Vector2(-.30,.98),
	 Vector2(-.84,.74),Vector2(-.99,.28),Vector2(-.86,-.30),Vector2(-.52,-.88),Vector2(.17,-.98),Vector2(.74,-.68)]
]
# Crystal offsets, axial vectors, radius and length in the geode's cavity.
const CLUSTER := [
	[Vector3(-.084,-.025,.015),Vector3(-.27,.45,.85),.024,.091],
	[Vector3(-.054,.018,.013),Vector3(-.16,.45,.88),.021,.076],
	[Vector3(-.033,-.033,.020),Vector3(.04,.18,.98),.027,.106],
	[Vector3(.007,.021,.011),Vector3(-.03,.49,.87),.029,.113],
	[Vector3(.049,.010,.010),Vector3(.27,.31,.91),.023,.088],
	[Vector3(.077,-.029,.020),Vector3(.40,.22,.90),.018,.077],
	[Vector3(.015,-.049,.024),Vector3(.14,-.26,.96),.016,.067]
]

static func node(kind: int, seed: int, backlit: bool=false) -> Node3D:
	var result := Node3D.new()
	result.name = "OpticalSpecimen"
	if kind < Kind.JADE or kind > Kind.TURQUOISE:
		return result
	result.set_meta("optical_study_kind",kind)
	result.set_meta("optical_study_seed",seed)
	var polished := _surface()
	var rind := _surface()
	var details := _surface()
	var facets := _surface()
	match kind:
		Kind.JADE:
			_jade_reference(rind,polished,seed)
		Kind.AMETHYST:
			_geode(rind,polished,facets,seed)
		Kind.QUARTZ:
			_quartz(polished,details,seed)
		_:
			_sliver(kind,rind,polished,seed)
	if kind != Kind.QUARTZ:
		_attach(result,rind,"WeatheredHost",true)
	_attach(result,polished,"OpticalSurface",false)
	if kind == Kind.AMETHYST:
		_attach(result,facets,"CrystalCluster",false)
	if kind == Kind.QUARTZ:
		_attach(result,details,"IndependentRutile",false,true)
	var box := bounds(result)
	for part: MeshInstance3D in result.get_children():
		part.position -= Vector3(0,box.position.y,0)
	result.set_meta("physical_thickness_m",box.size.z)
	apply_lighting(result,backlit)
	return result

static func apply_lighting(sample: Node3D, backlit: bool) -> void:
	if not sample.has_meta("optical_study_kind"):
		return
	var kind: int = sample.get_meta("optical_study_kind")
	var seed: int = sample.get_meta("optical_study_seed")
	if sample.has_meta("backlit") and sample.get_meta("backlit") == backlit:
		return
	sample.set_meta("backlit",backlit)
	for part: MeshInstance3D in sample.get_children():
		if bool(part.get_meta("fixed_inclusion",false)):
			continue
		var skin: bool = part.get_meta("weathered")
		if kind == Kind.JADE:
			part.material_override=JadeV2.material(seed,"dew",Vector3(.157,.095,.088),0 if skin else 1,not skin,backlit)
			continue
		part.material_override = (Optics.quartz_window(seed,THICKNESS[kind],backlit,
			bool(sample.get_meta("quartz_opaque",false))) if kind == Kind.QUARTZ
			else Optics.material(seed,kind,THICKNESS[kind],backlit,skin))

static func set_backlit(sample: Node3D, backlit: bool) -> void:
	apply_lighting(sample,backlit)

static func set_quartz_opaque(sample: Node3D, opaque: bool) -> void:
	if int(sample.get_meta("optical_study_kind",-1)) != Kind.QUARTZ:
		return
	if bool(sample.get_meta("quartz_opaque",false)) == opaque:
		return
	var was_backlit: bool = sample.get_meta("backlit",false)
	sample.set_meta("quartz_opaque",opaque)
	sample.remove_meta("backlit")
	apply_lighting(sample,was_backlit)

static func bounds(sample: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for part: MeshInstance3D in sample.get_children():
		var local := part.transform * part.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

static func _surface() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

static func _attach(parent: Node3D, s: SurfaceTool, tag: String, skin: bool, inclusion: bool=false) -> void:
	var m := s.commit()
	if m == null or m.get_surface_count() == 0:
		return
	var part := MeshInstance3D.new()
	part.name = tag
	part.mesh = m
	part.set_meta("weathered",skin)
	if inclusion:
		part.set_meta("fixed_inclusion",true)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("99764f")
		mat.roughness = .66
		mat.metallic = .14
		part.material_override = mat
	parent.add_child(part)

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	var cross := (c-a).cross(b-a)
	if cross.length_squared() < 1.e-17:
		return
	var flip := cross.dot(a-inside) < 0.0
	var normal := cross.normalized() * (-1.0 if flip else 1.0)
	for p: Vector3 in [a, c if flip else b, b if flip else c]:
		s.set_normal(normal)
		s.add_vertex(p)

static func _ring(kind: int, z: float, factor: float, shift: Vector2=Vector2.ZERO, chipping: float=0.0) -> Array[Vector3]:
	var outline: Array = SILHOUETTES[kind]
	var dim: Vector2 = DIAMETERS[kind]
	var points: Array[Vector3] = []
	for i in outline.size():
		var p: Vector2 = outline[i]
		var bias := factor*(1.0+chipping*.32*sin(float(i)*2.9 + float(kind)*.55))
		points.append(Vector3(.5*dim.x*p.x*bias+shift.x,.5*dim.y*p.y*bias+shift.y,
			z + chipping*(.004*cos(float(i)*2.1)+.006*sin(float(i)*1.17))))
	return points

static func _ordered(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Ordered ring fans still orient correctly where the cavity is concave.
	var n := (b-a).cross(c-a).normalized()
	for p: Vector3 in [a,c,b]:
		s.set_normal(n)
		s.add_vertex(p)

static func _side(s: SurfaceTool, back: Array[Vector3], front: Array[Vector3], inside: Vector3, concave: bool=false) -> void:
	for i in back.size():
		var j := (i+1)%back.size()
		# Alternate the split so the silhouette is not outlined by diagonal stripes.
		if concave:
			_ordered(s,back[i],back[j],front[i])
			_ordered(s,back[j],front[j],front[i])
		elif i%2 == 0:
			_tri(s,back[i],back[j],front[i],inside)
			_tri(s,back[j],front[j],front[i],inside)
		else:
			_tri(s,back[i],back[j],front[j],inside)
			_tri(s,back[i],front[j],front[i],inside)

static func _cap(s: SurfaceTool, ring: Array[Vector3], center: Vector3, inside: Vector3) -> void:
	for i in ring.size():
		_tri(s,ring[i],ring[(i+1)%ring.size()],center,inside)

static func _jade_point(i:int,z:float,scale:float,phase:float)->Vector3:
	var t:=TAU*float(i)/22.
	var a:=cos(t);var b:=sin(t)
	var size:=1.+.077*sin(3.*t+phase)+.034*sin(7.*t+phase*.33)-.083*exp(-pow((cos(t+.50)-.93)/.14,2.))
	return Vector3((.149*a*size+.009*b*b)*scale, (.093*b*size+.009*a*b)*scale,z)

static func _jade_surface(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,depths:Vector3,rind:bool)->void:
	# Ring tessellation is clockwise to Godot. Smooth the weathered rind only;
	# the new plane is flat. UV2.x stores metres to the original uncut skin.
	var normal:=(c-a).cross(b-a).normalized()
	var mid:=(a+b+c)/3.
	var flip:=normal.dot(mid)<0.
	var pts:=[a,c,b] if flip else [a,b,c]
	var dep:=Vector3(depths.x,depths.z,depths.y) if flip else depths
	for k in 3:
		var p:Vector3=pts[k]
		var shape_n:=Vector3(p.x/.023,p.y/.009,p.z/.009).normalized()
		s.set_normal(shape_n if rind else (normal*(-1. if flip else 1.)))
		s.set_uv2(Vector2(dep[k],0.))
		s.add_vertex(p)

static func _jade_reference(rind:SurfaceTool,cut:SurfaceTool,seed:int)->void:
	var phase:=float(posmod(seed,997))*.00630
	var rings:Array=[]
	for band in 7:
		var ring:=PackedVector3Array()
		for i in 22:
			var a:=TAU*float(i)/22.
			var factor:float=[.36,.79,1.,.86,.79,.59,.31][band]
			var pt:=_jade_point(i,0.,factor,phase)
			var plane:=.048+.12*pt.x-.08*pt.y
			if band<3:
				pt.z=float([-.084,-.060,-.006][band])+.006*cos(2.*a+phase)*(.25+factor)
				pt.x-=.009*float(3-band)
			else:
				pt.z=plane
			ring.append(pt)
		rings.append(ring)
	var d:=[0.,0.,0.,0.,.0055,.019,.041]
	for i in 22:
		var j:=(i+1)%22
		_jade_surface(rind,rings[0][i],rings[0][j],Vector3(-.023,0.,-.088),Vector3.ZERO,true)
		for r in 6:
			var output:=rind if r<3 else cut
			_jade_surface(output,rings[r][i],rings[r+1][i],rings[r][j],Vector3(d[r],d[r+1],d[r]),r<3)
			_jade_surface(output,rings[r][j],rings[r+1][i],rings[r+1][j],Vector3(d[r],d[r+1],d[r+1]),r<3)
		_jade_surface(cut,rings[6][i],rings[6][j],Vector3(0.,0.,.048),Vector3(.041,.041,.055),false)

static func _sliver(kind: int, rind: SurfaceTool, polished: SurfaceTool, seed: int) -> void:
	var h: float = THICKNESS[kind] * .5
	var pinches := [.58,0.,.82,0.,.60,.71]
	var lean := [Vector2(-.016,.008),Vector2.ZERO,Vector2(-.007,.005),Vector2.ZERO,
		Vector2(-.017,-.011),Vector2(-.013,.009)]
	var rear := _ring(kind,-h,pinches[kind],lean[kind])
	var shoulder := _ring(kind,-h*.40,1.0,lean[kind]*.38,.68)
	var exposed := _ring(kind,h*.79,.91,Vector2.ZERO,.36)
	var edge := _ring(kind,h,.84,Vector2.ZERO)
	_cap(rind,rear,Vector3(lean[kind].x,lean[kind].y,-h),Vector3.ZERO)
	_side(rind,rear,shoulder,Vector3.ZERO)
	_side(rind,shoulder,exposed,Vector3.ZERO)
	_side(polished,exposed,edge,Vector3.ZERO)
	# Original, seed-keyed study geometry. These unowned specimens never replace a saved stone.
	var phase:=float(posmod(seed,997))/997.*TAU
	var shift:=Vector2(cos(phase),sin(phase))*.006
	var mid:Array[Vector3]=[]
	var inner:Array[Vector3]=[]
	match kind:
		Kind.AGATE:
			# An eccentric chalcedony eye, an actual shallow vug with a broken lip
			# and recessed floor, rather than a flat dark circle painted on a slab.
			var center:=Vector3(.030+shift.x,.007+shift.y,h)
			for i in edge.size():
				var ray:Vector3=edge[i]-Vector3(0,0,h)
				var width:=.23+.036*sin(phase+2.2*i)
				mid.append(center+ray*width+Vector3(0,0,.0028*sin(1.7*i+phase)))
				inner.append(center+ray*width*.64+Vector3(.002,-.001,-.016))
			_side(polished,edge,mid,Vector3.ZERO,true)
			_side(polished,mid,inner,Vector3.ZERO,true)
			_cap(polished,inner,center+Vector3(.002,-.001,-.019),Vector3.ZERO)
		Kind.AMBER:
			# Offset liquid-flow lobes petrified at two heights. Close-range
			# glancing highlights break at a genuine ridge between their faces.
			var center:=Vector3(-.016+shift.x,.009+shift.y,h+.004)
			for i in edge.size():
				var ray:Vector3=edge[i]-Vector3(0,0,h)
				mid.append(center+ray*(.64+.045*sin(phase+2.7*i))+Vector3(0,0,.004*sin(phase+1.5*i)))
				inner.append(center*.35+Vector3(.018,.002,h)*.65+ray*.27+Vector3(0,0,.009))
			_side(polished,edge,mid,Vector3.ZERO,true)
			_side(polished,mid,inner,Vector3.ZERO,true)
			_cap(polished,inner,center+Vector3(.016,-.003,.008),Vector3.ZERO)
		Kind.TURQUOISE:
			# Broad lopsided knuckle with a shallow saddle; retain the real clay rind.
			var center:=Vector3(.019+shift.x,-.006+shift.y,h+.002)
			for i in edge.size():
				var ray:Vector3=edge[i]-Vector3(0,0,h)
				var at:=center+ray*.53
				at.z+=.012*absf(ray.x)/.141-.007*exp(-absf(ray.x)/.03)
				mid.append(at)
			_side(polished,edge,mid,Vector3.ZERO,true)
			_cap(polished,mid,center+Vector3(-.009,.003,-.003),Vector3.ZERO)
		_:
			_cap(polished,edge,Vector3(0,0,h),Vector3.ZERO)

static func _geode(rind: SurfaceTool, shelf: SurfaceTool, crystals: SurfaceTool, seed:int) -> void:
	var back := _ring(Kind.AMETHYST,-.071,.55,Vector2(-.012,-.010))
	var shoulder := _ring(Kind.AMETHYST,-.023,1.0,Vector2.ZERO,.49)
	var forecast := _ring(Kind.AMETHYST,.065,.93,Vector2.ZERO,.57)
	var mouth := _ring(Kind.AMETHYST,.062,.75,Vector2(.006,.001),.14)
	var bed := _ring(Kind.AMETHYST,.016,.67,Vector2(.008,-.003))
	var inside := Vector3(0,0,-.035)
	_cap(rind,back,Vector3(-.012,-.010,-.071),inside)
	_side(rind,back,shoulder,inside)
	_side(rind,shoulder,forecast,inside)
	_side(rind,forecast,mouth,inside,true)
	_side(shelf,mouth,bed,inside,true)
	_cap(shelf,bed,Vector3(.008,-.003,.016),inside)
	for i in CLUSTER.size():
		var form: Array = CLUSTER[i]
		var base: Vector3 = form[0]
		var axis: Vector3 = form[1]
		var jitter:=sin(float(posmod(seed,997))*.013+float(i)*2.37)
		axis=(axis+Vector3(jitter*.054,.035*cos(float(i)*1.81+seed*.001),0.)).normalized()
		_crystal(crystals,base,axis,form[2],float(form[3])*(1.+.083*jitter),float(i)*.47+.21*jitter,6)

static func _crystal(s: SurfaceTool, base: Vector3, axis_in: Vector3, radius: float,
		length: float, phase: float, segments: int=6) -> void:
	var axis := axis_in.normalized()
	var u := axis.cross(Vector3.UP).normalized()
	if u.length_squared()<.1:
		u = axis.cross(Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	var stem: Array[Vector3] = []
	var crown: Array[Vector3] = []
	for i in segments:
		var theta := phase + TAU*float(i)/float(segments)
		var offset := (u*cos(theta)+v*sin(theta))*radius
		stem.append(base + offset*.86)
		crown.append(base + axis*length*lerpf(.62,.75,.5+.5*sin(float(i)*2.1+phase)) + offset)
	var pin := base + axis*length + u*radius*.15
	var inside := base + axis*length*.38
	_cap(s,stem,base,inside)
	_side(s,stem,crown,inside)
	_cap(s,crown,pin,inside)

static func _quartz(crystal: SurfaceTool, rutile: SurfaceTool, seed:int) -> void:
	# One single closed six-sided transparent option, no overlapping glass shells.
	# Three inclusion caps replace true holes in the end facet rather than lying
	# on top. Further inclusions are fully enclosed by the crystal body.
	var back := _ring(Kind.QUARTZ,-.083,.39,Vector2(-.015,-.004))
	var stem := _ring(Kind.QUARTZ,-.041,1.0,Vector2(-.009,-.005))
	var hoop := _ring(Kind.QUARTZ,.047,.98,Vector2(.006,.007))
	var table := _ring(Kind.QUARTZ,.075,.65,Vector2(.012,.013))
	var center := Vector3(.012,.013,.075)
	_cap(crystal,back,Vector3(-.015,-.004,-.083),Vector3.ZERO)
	_side(crystal,back,stem,Vector3.ZERO)
	_side(crystal,stem,hoop,Vector3.ZERO)
	_side(crystal,hoop,table,Vector3.ZERO)
	for i in table.size():
		var a := table[i]
		var b := table[(i+1)%table.size()]
		if i in [0,2,4]:
			_exposed_needles(crystal,rutile,a,b,center)
		else:
			_tri(crystal,a,b,center,Vector3.ZERO)
	var swing:=sin(float(posmod(seed,8191))*.0021)
	_crystal(rutile,Vector3(-.053,-.032,-.035),Vector3(.63,.57+.09*swing,.45),.0021,.093,.12,4)
	_crystal(rutile,Vector3(-.031,-.035,-.025),Vector3(.57,.75,.35),.0016,.083,.71,4)
	_crystal(rutile,Vector3(.026,-.040,-.022),Vector3(.23,.58,.76),.0014,.078,1.09,4)
	_crystal(rutile,Vector3(-.030,.028,-.035),Vector3(.75,.13,.64),.0018,.069,.51,4)

static func _exposed_needles(crystal: SurfaceTool, rutile: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var h: Array[Vector3] = [a*.51+b*.19+c*.30,a*.22+b*.55+c*.23,a*.25+b*.47+c*.28]
	var open: Array[Vector3] = [a,b,c]
	var middle := (h[0]+h[1]+h[2])/3.0
	for i in 3:
		var j := (i+1)%3
		_tri(crystal,open[i],open[j],h[j],Vector3.ZERO)
		_tri(crystal,open[i],h[j],h[i],Vector3.ZERO)
	var root := middle+Vector3(-.009,.004,-.054)
	var inside := middle.lerp(root,.22)
	_cap(rutile,h,middle,inside)
	for i in 3:
		_tri(rutile,h[i],h[(i+1)%3],root,inside)
