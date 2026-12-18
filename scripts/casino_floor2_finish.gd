extends RefCounted
## Second-floor dressing only; the plinths, counters, lobby and lift keep their original positions.
## In metres. Reuse the room batches for fittings; the tailored cloth is a single opaque surface.

const CLUB_CHAIR: PackedScene = preload("res://assets/casino_open/salon_chair.tscn")

static func build(a: Node3D) -> void:
	_tailored_portiere(a)
	_recital_setting(a)
	_seat_work(a)
	_cup_cabinet(a)
	_sample_deal(a)
	_tea_library(a)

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

# The room reads as an inhabited club between the working arcade and state rooms:
# a stepped chimney/built-in bookcase in the middle distance and a folding screen
# returning into a small tea bay, rather than more copies of the entrance portal.
static func _library_hearth(a:Node3D) -> void:
	var p := Vector3(-2.65, 0, -9.65)
	# A real firebox: the plaster breast is *above* the opening, with a dark back
	# and lined sides, so the grate and billets have depth from either approach.
	a._box(p + Vector3(0,0.10,0.31),Vector3(3.45,0.20,1.52),"slate")
	a._box(p + Vector3(0,0.83,-0.30),Vector3(2.95,1.46,0.39),"black")
	for s:float in [-1.,1.]:
		a._box(p+Vector3(s*1.17,0.89,0.13),Vector3(0.55,1.53,0.91),"stone")
		a._box(p+Vector3(s*1.34,0.92,0.52),Vector3(0.31,1.56,0.20),"wood")
		a._box(p+Vector3(s*1.34,0.28,0.55),Vector3(0.42,0.18,0.26),"wood")
		for j in 4:
			a._box(p+Vector3(s*0.921,0.39+0.265*j,0.13),Vector3(0.10,0.24,0.66),"copper" if j%2==1 else "wood")
	a._box(p+Vector3(0,1.55,0.14),Vector3(2.98,0.25,0.88),"stone")
	a._box(p+Vector3(0,1.79,0.13),Vector3(3.21,0.28,1.02),"wood")
	a._box(p+Vector3(0,1.957,0.20),Vector3(3.44,0.105,1.18),"wood")
	_plaster_breast(a,p)
	a._collision(p+Vector3(0,1.92,0.03),Vector3(2.94,3.84,0.98),"LibraryHearth")
	a._collision(p+Vector3(0,0.102,0.36),Vector3(3.44,0.204,1.42),"HearthSlab")
	# Warm coals are ceramic-like, not an extra hero chandelier or a glowing wall.
	a._round(p+Vector3(0,0.225,0.12),Vector3(1.31,0.10,0.55),"deepwine","oct")
	for j in 8:
		var x:float=-0.54+j*0.15
		a._round(p+Vector3(x,0.286+0.018*sin(j),0.19+0.09*cos(j*1.90)),Vector3(0.21,0.116,0.17),"copper" if j%3 else "lamp","oct")
	for j in 3:
		var xx:float=-0.43+0.39*j
		a._beam(p+Vector3(xx-0.18,0.31,-0.08),p+Vector3(xx+0.22,0.42-0.05*j,0.30),0.13,"wood")
	for s:float in [-1.,1.]:
		a._beam(p+Vector3(s*0.68,0.23,0.47),p+Vector3(s*0.68,0.54,0.47),0.05,"black")
	for j in 2:
		a._beam(p+Vector3(-0.70,0.32+0.108*j,0.47),p+Vector3(0.70,0.32+0.108*j,0.47),0.034,"black")
	a._wash(p+Vector3(0,0.64,0.84),Color("ffc092"),1.18,3.65)
	# A compact mantel clock uses real upright geometry, not a texture billboard.
	var clock := p+Vector3(-0.16,2.41,0.43)
	a._box(clock+Vector3(0,-0.32,0),Vector3(0.98,0.16,0.29),"wood")
	var upright := Basis(Vector3.RIGHT,PI/2)
	a._draw("disc","wood",clock,Vector3(0.72,0.21,0.72),upright)
	a._draw("disc","copper",clock+Vector3.BACK*0.12,Vector3(0.61,0.043,0.61),upright)
	a._draw("disc","ivory",clock+Vector3.BACK*0.15,Vector3(0.54,0.031,0.54),upright)
	var pivot:=clock+Vector3.BACK*0.18
	for j in 12:
		var t:=TAU*j/12.
		var v:=Vector3(sin(t),cos(t),0)
		a._beam(pivot+v*0.193,pivot+v*0.238,0.017 if j%3 else 0.028,"wood")
	a._beam(pivot,pivot+Vector3(-0.111,0.077,0),0.028,"wood")
	a._beam(pivot,pivot+Vector3(0.129,0.131,0),0.019,"wood")

static func _plaster_breast(a:Node3D, p:Vector3) -> void:
	# A sloping chimney shoulder, with a short vertical return at the top.
	# Five profiles create the recess in depth as well as the narrowing on both sides.
	var profiles := [
		Vector4(2.00,1.39,-0.49,0.39),Vector4(2.36,1.39,-0.49,0.39),
		Vector4(2.62,1.28,-0.49,0.35),Vector4(3.73,0.85,-0.48,0.19),
		Vector4(3.90,0.82,-0.47,0.18),Vector4(6.48,0.82,-0.47,0.18)
	]
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	faces.set_material(a._material("ivory"))
	for i in range(profiles.size()-1):
		var lo:Vector4=profiles[i]
		var hi:Vector4=profiles[i+1]
		var low := [Vector3(-lo.y,lo.x,lo.w),Vector3(lo.y,lo.x,lo.w),Vector3(lo.y,lo.x,lo.z),Vector3(-lo.y,lo.x,lo.z)]
		var high := [Vector3(-hi.y,hi.x,hi.w),Vector3(hi.y,hi.x,hi.w),Vector3(hi.y,hi.x,hi.z),Vector3(-hi.y,hi.x,hi.z)]
		for j in 4:
			var k: int=(j+1)%4
			var normal:Vector3=(low[k]-low[j]).cross(high[j]-low[j]).normalized()
			for pt in [low[j],high[j],low[k],low[k],high[j],high[k]]:
				faces.set_normal(normal)
				faces.add_vertex(pt)
	var node := MeshInstance3D.new()
	node.name="SlopedPlasterChimney"
	node.mesh=faces.commit()
	node.position=p
	a._stage.add_child(node)

static func _shelf_bay(a:Node3D, p:Vector3, bay:int) -> void:
	# Flat stacked books, upright volumes and a few gaps; no continuous noise band.
	var w:=2.14
	var h:float=[2.78,2.48,2.22][bay]
	a._box(p+Vector3(0,h*0.5,-0.19),Vector3(w,h,0.12),"deepwine")
	a._box(p+Vector3.UP*0.43,Vector3(w,0.86,0.59),"wood")
	a._box(p+Vector3(0,h+0.04,0),Vector3(w+0.13,0.11,0.72),"wood")
	for s:float in [-1.,1.]:
		a._box(p+Vector3(s*(w/2.-0.065),h*0.5,0),Vector3(0.13,h,0.64),"wood")
		a._box(p+Vector3(s*0.486,0.446,0.313),Vector3(0.84,0.56,0.055),"copper")
		a._box(p+Vector3(s*0.486,0.446,0.35),Vector3(0.71,0.424,0.041),"wood")
		a._round(p+Vector3(s*0.165,0.615,0.396),Vector3(0.059,0.059,0.066),"gold","orb")
	a._collision(p+Vector3(0,h*0.5,0),Vector3(w,h,0.64),"LibraryShelf"+str(bay))
	var colors:=["slate","wine","wood","deepjade","navy","copper"]
	for row in 3:
		var deck:=0.88+(h-0.88)*row/3.
		a._box(p+Vector3(0,deck,0.075),Vector3(w-0.20,0.076,0.52),"wood")
		var count: int=[5,3,6,4,6,2,3,5,4][bay*3+row]
		var cursor:float=-0.90+(0.21 if (bay+row)%3==0 else 0.)
		for j in count:
			var k:=bay*17+row*7+j
			var thick:=0.088+float((k*7)%8)*0.012
			var height:float=clampf((h-0.88)/3.-0.116-0.021*((k*3)%5),0.24,0.46)
			var b:=p+Vector3(cursor+thick/2.,deck+0.04+height/2.,0.056+0.014*(k%3))
			a._box(b,Vector3(thick,height,0.36),colors[k%6])
			if j%2==0: a._box(b+Vector3(0,height*0.27,0.187),Vector3(thick*0.8,0.027,0.012),"stone")
			cursor+=thick+0.013
		if (row+bay)%2==0:
			for j in 2:
				var b:=p+Vector3(0.56,deck+0.076+0.073*j,0.075)
				var yaw:float=-0.035+0.093*j
				a._box(b,Vector3(0.47,0.064,0.32),"stone",yaw)
				a._box(b+Vector3.UP*0.038,Vector3(0.49,0.017,0.34),colors[(bay+row+j+1)%6],yaw)

static func _screen_leaf(a:Node3D, p:Vector3, yaw:float, leaf:int) -> void:
	# Three free-standing hinged panels. Reeds let the player see through to the
	# room beyond; the collision is the width/angle of the leaf, not a whole bay.
	var axes:=Basis(Vector3.UP,yaw)
	var w:=1.08
	for s:float in [-1.,1.]:
		var center:=p+axes*Vector3(s*0.497,0.96,0)
		a._draw("box","wood",center,Vector3(0.087,1.89,0.105),axes)
		a._round(center+Vector3.UP*0.98,Vector3(0.112,0.10,0.11),"wood","orb")
	a._draw("box","wood",p+Vector3.UP*0.51,Vector3(w-0.11,0.70,0.078),axes)
	a._draw("box","deepwine",p+axes*Vector3(0,0.51,0.05),Vector3(w-0.23,0.56,0.04),axes)
	for y:float in [0.90,1.72]:
		a._draw("box","wood",p+Vector3.UP*y,Vector3(w,0.076,0.12),axes)
	for j in 5:
		var x:float=(j-2)*0.16
		a._beam(p+axes*Vector3(x,0.94,0),p+axes*Vector3(x*0.55,1.69,0),0.031,"wood")
	var last:=p+axes*Vector3(-0.49,1.72,0)
	for j in range(1,11):
		var t:float=PI*j/10.
		var q:=p+axes*Vector3(-0.49*cos(t),1.72+0.20*sin(t),0)
		a._beam(last,q,0.052,"wood")
		last=q
	a._collision(p+Vector3.UP*0.94,Vector3(w,1.88,0.17),"TeaRoomScreen" if leaf==0 else "TeaRoomScreen"+str(leaf))
	(a._body.get_child(-1) as CollisionShape3D).rotation.y=yaw

static func _tea_library(a:Node3D) -> void:
	_library_hearth(a)
	for i in 3: _shelf_bay(a,Vector3(-0.06+2.18*i,0,-9.61),i)
	var c:=Vector3(8.85,0,-7.25)
	_screen_leaf(a,c,0.0,0)
	for s:float in [-1.,1.]:
		var yaw:float=s*0.54
		_screen_leaf(a,c+Vector3(s*0.54,0,0)+Basis(Vector3.UP,yaw)*Vector3(s*0.54,0,0),yaw,1 if s<0 else 2)
	# A smaller, usable side room forms between bookcases, hearth and card table.
	# Leave the floor beside the side game completely clear for interaction.
	var t:=Vector3(0.49,0,-6.65)
	a._round(t+Vector3.UP*0.49,Vector3(1.02,0.11,0.83),"wood","oct")
	a._round(t+Vector3.UP*0.27,Vector3(0.15,0.49,0.15),"wood","oct")
	a._round(t+Vector3.UP*0.10,Vector3(0.55,0.12,0.51),"wood","oct")
	a._collision(t+Vector3.UP*0.28,Vector3(0.86,0.55,0.72),"ReadingTable")
	var saucer:=t+Vector3(0.21,0.56,-0.03)
	a._round(saucer,Vector3(0.23,0.028,0.23),"ivory")
	a._round(saucer+Vector3.UP*0.056,Vector3(0.133,0.105,0.133),"paper","oct")
	a._round(saucer+Vector3.UP*0.111,Vector3(0.098,0.009,0.098),"wood")
	a._beam(saucer+Vector3(0.055,0.085,0),saucer+Vector3(0.094,0.071,0),0.017,"paper")
	a._beam(saucer+Vector3(0.094,0.071,0),saucer+Vector3(0.063,0.039,0),0.017,"paper")
	for s:float in [-1.,1.]:
		var b:=Basis(Vector3.BACK,-0.12*s)*Basis(Vector3.UP,-0.12)
		a._draw("box","ivory",t+Vector3(-0.17+s*0.08,0.57,0.094),Vector3(0.155,0.025,0.24),b)
	_chair_setting(a)

static func _club_seat(a:Node3D, model:PackedScene, p:Vector3, yaw:float, label:String) -> void:
	var seat := model.instantiate() as Node3D
	seat.name=label
	a._stage.add_child(seat)
	seat.position=p
	seat.rotation.y=yaw
	# Actual imported bounds are 0.82 x 0.77 x 0.685 m, with feet at local y=0.
	a._collision(p+Vector3.UP*0.383,Vector3(0.82,0.766,0.685),label+"Body")
	(a._body.get_child(-1) as CollisionShape3D).rotation.y=yaw

static func _chair_setting(a:Node3D) -> void:
	# Native seat faces +Z. The paired chairs turn inward toward the little table;
	# the single lobby chair faces back into the room, not into a wall.
	_club_seat(a,CLUB_CHAIR,Vector3(-0.66,0.05,-6.78),1.29,"LibraryArmchair")
	_club_seat(a,CLUB_CHAIR,Vector3(1.65,0.05,-6.93),-1.25,"TeaArmchair")
	_club_seat(a,CLUB_CHAIR,Vector3(-3.68,0.05,6.18),2.13,"LobbyArmchair")
	var lamp:=Vector3(-4.38,0,6.10)
	a._round(lamp+Vector3.UP*0.102,Vector3(0.45,0.115,0.45),"wood","oct")
	a._round(lamp+Vector3.UP*0.177,Vector3(0.31,0.081,0.31),"copper","oct")
	a._beam(lamp+Vector3.UP*0.19,lamp+Vector3.UP*1.53,0.070,"wood")
	a._round(lamp+Vector3.UP*1.45,Vector3(0.134,0.15,0.134),"copper","orb")
	a._round(lamp+Vector3.UP*1.72,Vector3(0.62,0.42,0.62),"paper","teacup")
	a._round(lamp+Vector3.UP*1.50,Vector3(0.60,0.036,0.60),"lamp","oct")
	a._round(lamp+Vector3.UP*1.93,Vector3(0.39,0.031,0.39),"copper","oct")
	for j in 8:
		var d:=Vector3(sin(j*TAU/8),0,cos(j*TAU/8))
		a._beam(lamp+d*0.306+Vector3.UP*1.53,lamp+d*0.191+Vector3.UP*1.91,0.014,"stone")
	a._wash(lamp+Vector3.UP*1.44,Color("ffe4bc"),1.26,3.15)
	a._collision(lamp+Vector3.UP*0.765,Vector3(0.40,1.53,0.40),"LibraryStandardLamp")
