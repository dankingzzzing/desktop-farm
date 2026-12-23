extends RefCounted
## +18 seed-pod sapling and +21 windswept bonsai. All dimensions follow body-space Y-up/forward +Z.

class Batch extends RefCounted:
	var st := SurfaceTool.new()
	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	func face(a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
		var n := (c-a).cross(b-a)
		if n.length_squared() < 1e-14:
			return
		var order := [a,b,c]
		if n.dot(outward) < 0.0:
			order = [a,c,b]
			n = -n
		n = n.normalized()
		for v: Vector3 in order:
			st.set_color(color)
			st.set_normal(n)
			st.add_vertex(v)
	func show_mesh(root: Node3D, label: String, glow := false) -> MeshInstance3D:
		var m := StandardMaterial3D.new()
		m.resource_name = label
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = .83
		if glow:
			m.emission_enabled = true
			m.emission = Color("5bd5a5")
			m.emission_energy_multiplier = .32
		var inst := MeshInstance3D.new()
		inst.name = label
		inst.mesh = st.commit()
		inst.material_override = m
		root.add_child(inst)
		return inst

const WOOD := Color("915528")
const SUN_BARK := Color("bd813e")
const LIGHT_WOOD := Color("d5aa5f")
const MOSS := Color("3a5827")
const GREEN := Color("6d9238")
const YOUNG_GREEN := Color("adbd52")

static func _grow(p: Batch, pts: PackedVector3Array, radii: PackedFloat32Array, color: Color, sides := 9, fluted := false, preserve_from := 0) -> void:
	var rings: Array[PackedVector3Array] = []
	var centers := PackedVector3Array()
	var resolution := (pts.size()-1) * 5
	for i in range(resolution+1):
		var k := mini(floori(float(i)/5.0),pts.size()-2)
		var u := float(i-k*5)/5.0
		var a := pts[k]
		var b := pts[k+1]
		var old := pts[maxi(0,k-1)] if k>0 and k!=preserve_from else a-(b-a)*.5
		var nxt := pts[mini(pts.size()-1,k+2)] if k<pts.size()-2 else b+(b-a)*.5
		if preserve_from>0 and k==preserve_from-1:
			# Match the inherited trunk tangent without pulling the new lower segment wide.
			nxt = a+(pts[k+2]-b)*.40
		var center := a.cubic_interpolate(b,old,nxt,u)
		var d := (a.cubic_interpolate(b,old,nxt,u+.004)-center).normalized()
		var left := d.cross(Vector3.BACK)
		if left.length_squared() < .03:
			left = d.cross(Vector3.UP)
		left = left.normalized()
		var front := left.cross(d).normalized()
		var ring := PackedVector3Array()
		var radius := lerpf(radii[k],radii[k+1],u)
		var grain_i := i-preserve_from*5
		for j in sides:
			var f := float(j)/float(sides)
			var angle := TAU*f + (.095*sin(float(grain_i)*.20)+.025*float(grain_i) if fluted else .022*sin(float(grain_i)*.4))
			var scallop := 1.0 + (.11*sin(float(j)*2.4)+.03*sin(float(j)*3.6+float(grain_i)*.2) if fluted else .05*sin(float(j)*2.2))
			ring.append(center+(left*cos(angle)+front*sin(angle)*.82)*radius*scallop)
		rings.append(ring)
		centers.append(center)
	for i in resolution:
		for j in sides:
			var j2 := (j+1)%sides
			var a := rings[i][j]
			var b := rings[i+1][j]
			var c := rings[i+1][j2]
			var d := rings[i][j2]
			var normal := (a+b+c+d)*.25-(centers[i]+centers[i+1])*.5
			var grain_i := i-preserve_from*5
			var streak := .50 + .26*sin(j*2.12) + .10*sin(grain_i*.69+j*2.81)
			var tint := color.darkened(.28).lerp(color.lightened(.20),streak)
			p.face(a,b,c,tint,normal)
			p.face(a,c,d,tint.lightened(.022*sin(float(grain_i)*2.08+float(j))),normal)
	for j in sides:
		p.face(pts[0],rings[0][j],rings[0][(j+1)%sides],color.darkened(.22),pts[0]-pts[1])
		p.face(pts[-1],rings[-1][j],rings[-1][(j+1)%sides],color,pts[-1]-pts[-2])

# A narrow petiole, rib and folded edges keep every blade legible at forge scale.
static func _leaf(p: Batch, start: Vector3, tip: Vector3, width: float, tint: Color, tilt: float) -> void:
	var delta := tip-start
	var axis := delta.normalized()
	var flank := axis.cross(Vector3.UP).normalized().rotated(axis,tilt)
	var face := flank.cross(axis).normalized()
	var profile := PackedVector2Array([
		Vector2(.0,.0),Vector2(.22,.66),Vector2(.49,1.0),Vector2(.73,.82),Vector2(1.0,.0)
	])
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var ridge := PackedVector3Array()
	for s in profile:
		var span := s.y*width
		var c := start.lerp(tip,s.x)+face*sin(PI*s.x)*delta.length()*.12
		ridge.append(c+face*span*.32)
		left.append(c-flank*span*.93-face*span*.065)
		right.append(c+flank*span)
	for i in 4:
		var light := tint.lightened(.055 + .038*float(i%2))
		var shade := tint.darkened(.15-.015*float(i))
		p.face(ridge[i],ridge[i+1],left[i+1],light,face)
		p.face(ridge[i],left[i+1],left[i],light,face)
		p.face(ridge[i],right[i+1],ridge[i+1],shade,face)
		p.face(ridge[i],right[i],right[i+1],shade,face)
		var floor_a := ridge[i]-face*.008*profile[i].y
		var floor_b := ridge[i+1]-face*.008*profile[i+1].y
		p.face(floor_a,floor_b,left[i+1],tint.darkened(.30),-face)
		p.face(floor_a,left[i+1],left[i],tint.darkened(.30),-face)
		p.face(floor_a,right[i+1],floor_b,tint.darkened(.27),-face)
		p.face(floor_a,right[i],right[i+1],tint.darkened(.27),-face)

static func _sapling_spray(p: Batch, size: Vector3, phase: float) -> void:
	# Leaf fans at three heights: elder leaves hang out and down, middle veins
	# open to the light, and compact fresh tips rise above. Gaps between boughs
	# still show the bare branch even though the clusters now have real volume.
	for layer in 3:
		for i in (10 if layer < 2 else 8):
			var a := TAU*float(i)*.618033988+phase*.42+layer*.84
			var direction := Vector3(cos(a)*size.x*1.17,0.0,sin(a)*size.z*1.13)
			var outer := (.98 if layer==0 else (1.05 if layer==1 else .75))+.17*sin(i*2.19+phase)
			var base := direction*(.034+.045*layer)+Vector3.UP*(-.024+.036*layer+.010*sin(i*2.63))
			var height := -.022 if layer==0 else (.056 if layer==1 else .110)
			var tip := direction*outer+Vector3.UP*(height+.030*cos(i*2.24+phase))
			var twist := (1.02+.35*sin(a*1.58+.26))*(-1.0 if (i+layer)%2==0 else 1.0)
			var hue := Color("477735").lerp(Color("a1bc50"),.32+.16*float(layer)+.19*sin(i*2.1+phase))
			_leaf(p,base,tip,size.z*(.31 if layer==1 else .26),hue,twist)
	# The petioles visibly fork above the parent branch, not outside the leaf fan.
	for sign_x: float in [-1.0,1.0]:
		var v := Vector3(sign_x*size.x*.64,.023,-.015*sin(phase*sign_x))
		_grow(p,PackedVector3Array([Vector3.ZERO,v*.51+Vector3.DOWN*.008,v]),PackedFloat32Array([.011,.007,.002]),SUN_BARK,5)


static func _cloud_canopy(p: Batch, size: Vector3, phase: float) -> void:
	# Build one irregular padded cloud per branch, with an undulating scalloped
	# perimeter and ridge facets; the deeper green underside makes gaps visible.
	const RINGS := [0.0,.36,.66,.93,1.00,.82,0.0]
	const HEIGHTS := [1.02,.98,.74,.32,-.12,-.56,-.66]
	const SIDES := 23
	var rows: Array[PackedVector3Array] = []
	for j in RINGS.size():
		var row := PackedVector3Array()
		var r: float = RINGS[j]
		for i in SIDES:
			var a := TAU*float(i)/float(SIDES)
			var scallop := 1.0+.09*sin(7.0*a+phase)+.055*sin(11.0*a-phase*.7)+.045*cos(3.0*a+phase)
			var dx := cos(a)*r*scallop
			var dz := sin(a)*r*(scallop+.050*cos(a*4.0+phase))
			var uplift := (sin(a*5.0+phase)*.19+cos(a*8.0-phase)*.11)*r
			row.append(Vector3(size.x*(dx+.052*sin(phase)),.012+size.y*(HEIGHTS[j]+uplift-.17*dx),size.z*dz))
		rows.append(row)
	for j in range(RINGS.size()-1):
		for i in SIDES:
			var k := (i+1)%SIDES
			var a := rows[j][i]
			var b := rows[j+1][i]
			var c := rows[j+1][k]
			var d := rows[j][k]
			var normal := ((a+b+c+d)*.25-Vector3.UP*.018)
			normal.y *= 3.5
			var base := Color("648e3e").lerp(Color("8ead4e"),.28+.25*cos(i*.91+phase))
			if j >= 4:
				base = base.lerp(Color("305b36"),.55+.21*float(j-4))
			else:
				base = base.lerp(Color("b4bf62"),.24*float(4-j)/4.0)
			p.face(a,b,c,base,normal)
			p.face(a,c,d,base.lightened(.055),normal)
	for i in 20:
		var a := TAU*float(i)/20.0 + .2*phase
		var v := Vector3(cos(a)*size.x,0,sin(a)*size.z)
		var outer := .92+.13*sin(i*2.4+phase)
		var start := v*(outer-.29)+Vector3.UP*(.024+size.y*.53)
		var tip := v*outer+Vector3.UP*(.013+size.y*(.54+.39*sin(i*1.46+phase)))
		var col := Color("5e9044").lerp(Color("9dba55"),.36+.30*cos(i*2.26+phase))
		_leaf(p,start,tip,size.z*(.133+.033*sin(i*2.35)),col,.40*sin(i*1.92))

static func _bough(root: Node3D, label: String, point: Vector3, size: Vector3, phase: float, sapling := false) -> void:
	var wind := Node3D.new()
	wind.name = label
	wind.position = point
	wind.rotation.z = .015*sin(phase)
	wind.set_meta("wt_wind",true)
	wind.set_meta("forge_wind_axis","rotation:z")
	root.add_child(wind)
	var greenery := Batch.new()
	if sapling:
		_sapling_spray(greenery,size,phase)
	else:
		_cloud_canopy(greenery,size*Vector3(1.21,1.22,1.16),phase)
	greenery.show_mesh(wind,"LayeredFoliage")


static func _roots(p: Batch, sapling: bool) -> void:
	for i in (7 if sapling else 8):
		var a := float(i)*2.399963+(.14 if sapling else .61)
		var extension := (.29 if sapling else .42)*(.79+.18*sin(float(i)*2.63))
		var dir := Vector3(cos(a),0,sin(a)*.68)
		var twist := Vector3(-sin(a),0,cos(a)*.74)*(.036 if i%2==0 else -.061)
		var rise := .087 if sapling else .13
		if not sapling and i in [0,4,6]:
			# These roots drape down the lower trunk and disappear into the same seat.
			# The other roots still flare outward to retain the old bonsai silhouette.
			_grow(p,PackedVector3Array([
				Vector3(-.035,.206,0)+dir*.070,
				Vector3(-.050,.122,.003)+dir*(.117+.006*sin(i)-(.028 if i==6 else 0.0)),
				Vector3(-.052,.063,.006)+dir*(.074 if i==6 else .100)+twist*.25,
				Vector3(-.023,.019,0)+dir*.058+twist*.12,
				Vector3(0,-.025,0)+dir*.033
			]),PackedFloat32Array([.044,.041,.028,.019,.008]),SUN_BARK if i==0 else WOOD,7,true)
			continue
		_grow(p,PackedVector3Array([
			Vector3(-.020,rise+.15,0),dir*extension*.33+Vector3(0,rise+.059,0),
			dir*extension*.70+twist+Vector3(0,rise-.025+.037*sin(i),0),
			dir*extension+twist+Vector3(0,rise-.064+.014*sin(i*2.3),0)
		]),PackedFloat32Array([.066,.052,.027,.004]), SUN_BARK if i%3==1 else WOOD,7,true)
		if not sapling and i%2==0:
			var at := dir*extension*.55+Vector3(0,rise,0)
			_grow(p,PackedVector3Array([at,at+dir*.08+twist*1.24+Vector3.DOWN*.037,at+dir*.12+twist*1.93+Vector3.DOWN*.074]),PackedFloat32Array([.021,.012,.002]),WOOD,6)

static func _pool_and_pod(root: Node3D) -> void:
	var p := Batch.new()
	for n in 7:
		var a := TAU*float(n)/7.0+.07
		var side := Vector3(-sin(a),0,cos(a))
		var ray := Vector3(cos(a),0,sin(a))
		var front := maxf(0.0,sin(a))
		var h := .284-.130*front+.034*cos(n*2.1)
		var reach := .35+.04*sin(n*2.93)
		# A petal is a shallow, beveled solid with a wooden rib, not a separate rock.
		var c0 := ray*.055+Vector3.UP*.031
		var c1 := ray*.179+Vector3.UP*.058
		var c2 := ray*.262+Vector3.UP*(h*.45)
		var c3 := ray*reach+Vector3.UP*h
		var arch := [c0,c1+side*.076,c2+side*.092,c3,c2-side*.092,c1-side*.076]
		var mid := c1.lerp(c2,.69)+Vector3.UP*.022
		for i in 6:
			var v: Vector3 = arch[i]
			var w: Vector3 = arch[(i+1)%6]
			var shade := SUN_BARK.lerp(LIGHT_WOOD,.43+.13*cos(n*1.87)+.17*cos(i+float(n)*2.25))
			p.face(mid,v,w,shade,Vector3.UP)
			var low := Vector3.DOWN*.027
			p.face(mid+low,v+low,w+low,WOOD.darkened(.1),Vector3.DOWN)
			p.face(v,v+low,w+low,WOOD.lerp(LIGHT_WOOD,.36),((v+w)*.5-mid).normalized())
			p.face(v,w+low,w,WOOD.lerp(LIGHT_WOOD,.36),((v+w)*.5-mid).normalized())
		_grow(p,PackedVector3Array([c0+Vector3.UP*.005,mid+Vector3.UP*.001,c3+Vector3.UP*.001]),PackedFloat32Array([.015,.021,.004]),LIGHT_WOOD,6)
	p.show_mesh(root,"SevenWoodySpearPetals")
	var water := CylinderMesh.new()
	water.top_radius = .211
	water.bottom_radius = .162
	water.height = .027
	water.radial_segments = 32
	var disk := MeshInstance3D.new()
	disk.name = "LivingTealSapPool"
	disk.position.y = .101
	disk.mesh = water
	var shader := Shader.new()
	shader.code = """shader_type spatial;
	varying vec2 pool_xz;
	void vertex() {
		pool_xz = VERTEX.xz;
	}
	void fragment() {
		float r = length(pool_xz);
		float rings = pow(.5+.5*sin(r*75.-TIME*3.0),7.);
		float radial = smoothstep(0.,.21,r);
		ALBEDO = mix(vec3(.09,.54,.40),vec3(.026,.20,.18),radial)+vec3(.035,.17,.13)*rings;
		EMISSION = vec3(.038,.26,.18)*(.6+.32*rings)*(1.-.62*radial);
		ROUGHNESS = .36;
	}"""
	var sm := ShaderMaterial.new()
	sm.shader = shader
	disk.material_override = sm
	disk.set_meta("forge_visual_only",true)
	root.add_child(disk)

static func _sapling(root: Node3D) -> void:
	_pool_and_pod(root)
	var p := Batch.new()
	_roots(p,true)
	_grow(p,PackedVector3Array([Vector3(-.014,.154,.004),Vector3(.022,.40,0),Vector3(.063,.63,.014),Vector3(.014,.88,-.016),Vector3(.006,1.115,0),Vector3(.066,1.243,-.01)]),PackedFloat32Array([.084,.070,.051,.038,.027,.005]),SUN_BARK,10,true)
	_grow(p,PackedVector3Array([Vector3(.020,.49,0),Vector3(-.075,.65,.003),Vector3(-.215,.72,.046),Vector3(-.365,.85,.072)]),PackedFloat32Array([.042,.031,.021,.005]),WOOD,8)
	_grow(p,PackedVector3Array([Vector3(.065,.57,.010),Vector3(.13,.71,.018),Vector3(.25,.79,.021),Vector3(.351,.93,.050)]),PackedFloat32Array([.038,.028,.018,.004]),SUN_BARK,8)
	_grow(p,PackedVector3Array([Vector3(.022,.765,-.006),Vector3(-.060,.88,-.074),Vector3(-.215,1.02,-.085)]),PackedFloat32Array([.029,.018,.004]),SUN_BARK,7)
	_grow(p,PackedVector3Array([Vector3(.018,.94,0),Vector3(.121,1.035,.028),Vector3(.224,1.105,.032)]),PackedFloat32Array([.025,.017,.004]),LIGHT_WOOD,7)
	p.show_mesh(root,"SaplingTrunkAndRoots")
	_bough(root,"CanopySway01",Vector3(-.334,.869,.071),Vector3(.190,.052,.135),.9,true)
	_bough(root,"CanopySway02",Vector3(.328,.949,.053),Vector3(.192,.048,.135),2.2,true)
	_bough(root,"CanopySway03",Vector3(-.191,1.035,-.086),Vector3(.168,.046,.122),4.75,true)
	_bough(root,"CanopySway04",Vector3(.230,1.109,.027),Vector3(.171,.054,.131),1.34,true)
	_bough(root,"CanopySway05",Vector3(.064,1.244,-.008),Vector3(.212,.058,.158),2.95,true)

static func _bonsai(root: Node3D) -> void:
	var p := Batch.new()
	_roots(p,false)
	var guide := PackedVector3Array([Vector3(-.041,.119,0),Vector3(.080,.31,-.017),Vector3(.166,.488,.006),Vector3(.098,.667,.028),Vector3(-.083,.834,.001),Vector3(-.126,1.023,-.003),Vector3(.017,1.157,.002),Vector3(.270,1.256,.015)])
	var girth := PackedFloat32Array([.127,.109,.087,.072,.061,.049,.036,.009])
	# One continuous S-shaped trunk; the slender bottom disappears under the brass rim.
	var seated_guide := PackedVector3Array([Vector3(0,-.031,0),Vector3(-.012,.020,.002),Vector3(-.053,.074,.005)])
	seated_guide.append_array(guide)
	var seated_girth := PackedFloat32Array([.039,.044,.066])
	seated_girth.append_array(girth)
	seated_girth[3] = .105
	_grow(p,seated_guide,seated_girth,SUN_BARK,12,true,3)
	# Interleaved golden ridges wrap upward following the living trunk.
	for strand in 3:
		var path := PackedVector3Array()
		var widths := PackedFloat32Array()
		for i in 19:
			var t := float(i)/18.0
			var u := t*(guide.size()-1)
			var k := mini(int(u),guide.size()-2)
			var frac := u-float(k)
			var a := guide[k]
			var b := guide[k+1]
			var center := a.cubic_interpolate(b,guide[maxi(k-1,0)],guide[mini(k+2,guide.size()-1)],frac)
			var r := lerpf(girth[k],girth[k+1],frac)
			var angle := TAU*(float(strand)/3.0+t*1.28)+.4
			path.append(center+Vector3(cos(angle)*r*.91,0,sin(angle)*r*.71))
			widths.append(r*(.32 if strand==0 else .26))
		if strand==0:
			# Carry one old golden grain through the new curve, not a broad new band.
			var grain := PackedVector3Array([
				Vector3(.013,-.026,.029),Vector3(.014,.021,.030),
				Vector3(-.009,.063,.033),Vector3(.017,.098,.037)
			])
			grain.append_array(path)
			var grain_width := PackedFloat32Array([.006,.009,.015,.027])
			grain_width.append_array(widths)
			_grow(p,grain,grain_width,LIGHT_WOOD,7,false,4)
		else:
			_grow(p,path,widths,SUN_BARK,7)
	_grow(p,PackedVector3Array([Vector3(.130,.407,.015),Vector3(-.057,.503,.013),Vector3(-.295,.548,.025),Vector3(-.443,.594,.073)]),PackedFloat32Array([.063,.044,.026,.009]),SUN_BARK,9,true)
	_grow(p,PackedVector3Array([Vector3(.118,.623,0),Vector3(.232,.674,.059),Vector3(.345,.746,.063),Vector3(.437,.763,.070)]),PackedFloat32Array([.053,.039,.027,.006]),SUN_BARK,9,true)
	_grow(p,PackedVector3Array([Vector3(-.076,.829,-.015),Vector3(-.225,.87,-.053),Vector3(-.389,.960,-.054)]),PackedFloat32Array([.046,.033,.007]),SUN_BARK,8,true)
	p.show_mesh(root,"GoldenBraidedSTrunkAndExposedRoots")
	_bough(root,"CanopySway01",Vector3(-.346,.605,.073),Vector3(.244,.058,.184),.42)
	_bough(root,"CanopySway02",Vector3(.351,.776,.065),Vector3(.239,.060,.197),2.16)
	_bough(root,"CanopySway03",Vector3(-.322,.971,-.054),Vector3(.227,.058,.189),4.16)
	_bough(root,"CanopySway04",Vector3(.199,1.275,.015),Vector3(.326,.078,.217),5.35)

static func _fx_hooks(form: Node3D, level: int) -> void:
	var path := Node3D.new()
	path.name = "WTLifePathSapwood"
	path.set_meta("wt_life_width",.0055 if level==18 else .007)
	form.add_child(path)
	var control: Array[Vector3]
	var emitters: Array[Vector3]
	if level == 18:
		control = [Vector3(-.040,.115,.144),Vector3(-.018,.235,.069),Vector3(.022,.400,.069),Vector3(.063,.630,.065),Vector3(.014,.880,.021),Vector3(.006,1.115,.030),Vector3(.063,1.230,.008)]
		emitters = [Vector3(-.350,.900,.145),Vector3(.337,.970,.142)]
	else:
		control = [Vector3(-.041,.119,.10),Vector3(.080,.310,.082),Vector3(.166,.488,.085),Vector3(.098,.667,.094),Vector3(-.083,.834,.060),Vector3(-.126,1.023,.044),Vector3(.017,1.157,.039),Vector3(.249,1.250,.031)]
		emitters = [Vector3(-.423,.629,.160),Vector3(.443,.807,.140),Vector3(.342,1.310,.120)]
	for i in control.size():
		var hook := Marker3D.new()
		hook.name = "WTLifeP_%02d" % i
		hook.position = control[i]
		path.add_child(hook)
	for i in emitters.size():
		var hook := Marker3D.new()
		hook.name = "WTLeafEmitter%02d" % i
		hook.position = emitters[i]
		form.add_child(hook)

static func build(root: Node3D, level: int) -> void:
	if level != 18 and level != 21:
		return
	var form := Node3D.new()
	form.name = "OpenPodSapling" if level==18 else "WindsweptBonsai"
	root.add_child(form)
	if level == 18:
		_sapling(form)
	else:
		_bonsai(form)
	_fx_hooks(form,level)
