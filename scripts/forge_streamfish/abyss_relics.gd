extends RefCounted
## Fantasy creatures in the Streamfish relic progression. Body space: Y up, +Z front.

const VIOLET := Color("4c255f")
const SUCKER := Color("be789f")
const TEAL := Color("21656a")
const DEEP := Color("23394e")
const GOLD := Color("b88540")

class Geometry extends RefCounted:
	var st := SurfaceTool.new()
	var skinned := false
	func _init(wants_skin := false) -> void:
		skinned = wants_skin
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	func _vertex(v: Vector3, col: Color, n: Vector3, t: float) -> void:
		st.set_normal(n)
		st.set_color(col)
		if skinned:
			var u := clampf(t*6.0,0.0,6.0)
			var i := mini(5,floori(u))
			var f := u-float(i)
			st.set_bones(PackedInt32Array([i,i+1,0,0]))
			st.set_weights(PackedFloat32Array([1.0-f,f,0.0,0.0]))
		st.add_vertex(v)
	func face(a:Vector3,b:Vector3,c:Vector3,col:Color,out:Vector3,ta:=0.0,tb:=0.0,tc:=0.0) -> void:
		var n := (c-a).cross(b-a)
		if n.length_squared() < 1e-14:
			return
		n = n.normalized()
		if n.dot(out) >= 0.0:
			_vertex(a,col,n,ta)
			_vertex(b,col,n,tb)
			_vertex(c,col,n,tc)
		else:
			_vertex(a,col,-n,ta)
			_vertex(c,col,-n,tc)
			_vertex(b,col,-n,tb)
	func mount(host: Node3D, label: String, mat: Material, decorative := false) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.name = label
		mi.material_override = mat
		if decorative:
			mi.set_meta("forge_visual_only",true)
		host.add_child(mi)
		return mi

class AbyssMotion extends Node3D:
	var limbs: Array[Skeleton3D] = []
	var phases: Array[float] = []
	var hinges: Array[Node3D] = []
	var iris: Node3D
	var upper_lid: Node3D
	var lower_lid: Node3D
	var age := 0.0
	func pose(t: float) -> void:
		age = t
		for k in limbs.size():
			var sk := limbs[k]
			var signal_phase := phases[k]
			for j in sk.get_bone_count():
				var f := float(j)/6.0
				var envelope := f*f*float(sk.get_meta("wave",.029))
				var a := t*2.14+signal_phase-f*4.25
				var off := Vector3(sin(a),.66*cos(a*.86),.74*sin(a*.81+.7))*envelope
				sk.set_bone_pose_position(j,sk.get_bone_rest(j).origin+off)
				sk.set_bone_pose_rotation(j,Quaternion(Vector3.BACK,envelope*1.35*sin(a)))
		for i in hinges.size():
			var sign_x := -1.0 if i==0 else 1.0
			var open := .5+.5*sin(t*1.36-.73)
			hinges[i].rotation.y = sign_x*lerpf(.012,.109,open)
			hinges[i].rotation.z = -sign_x*lerpf(.004,.034,open)
		if iris != null:
			var cycle := fposmod(t+.48,3.18)
			var closed := smoothstep(.05,.175,cycle)*(1.0-smoothstep(.18,.40,cycle))
			iris.scale.y = lerpf(float(iris.get_meta("aperture_scale",1.0)),.037,closed)
			upper_lid.position.y = iris.position.y+lerpf(float(get_meta("lid_aperture",.36)),.013,closed)
			lower_lid.position.y = iris.position.y+lerpf(-float(get_meta("lid_aperture",.36)),-.013,closed)
	func _process(delta: float) -> void:
		pose(age+delta)

static var _pigment: StandardMaterial3D
static var _eye_pigment: StandardMaterial3D

static func _paint(shiny := false) -> StandardMaterial3D:
	if shiny and _eye_pigment != null:
		return _eye_pigment
	if not shiny and _pigment != null:
		return _pigment
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = .39 if shiny else .78
	if shiny:
		m.emission_enabled = true
		m.emission = Color("2a5b24")
		m.emission_energy_multiplier = .21
		_eye_pigment = m
	else:
		_pigment = m
	return m

static func _at(p: PackedVector3Array, t: float) -> Vector3:
	var u := clampf(t,0.0,1.0)*float(p.size()-1)
	var k := mini(floori(u),p.size()-2)
	var h := u-float(k)
	var a := p[k]
	var b := p[k+1]
	var old := p[k-1] if k>0 else a-(b-a)*.64
	var tail := p[k+2] if k+2<p.size() else b+(b-a)*.64
	return a.cubic_interpolate(b,old,tail,h)

static func _sweep(g: Geometry, p: PackedVector3Array, width: float, color: Color, sides := 8) -> void:
	const SEG := 31
	var rings: Array[PackedVector3Array] = []
	for i in SEG+1:
		var t := float(i)/float(SEG)
		var at := _at(p,t)
		var dir := (_at(p,t+.003)-_at(p,t-.003)).normalized()
		var lr := Vector3.BACK.cross(dir).normalized()
		if lr.length_squared()<.01:
			lr=Vector3.UP.cross(dir).normalized()
		var toward := dir.cross(lr)
		var row := PackedVector3Array()
		var radius := width*(.022+.978*pow(1.0-t,1.05))
		for j in sides:
			var a := TAU*float(j)/float(sides)+.10*sin(i*.41)
			row.append(at+(lr*cos(a)+toward*sin(a)*.86)*radius*(1.0+.058*sin(j*2.13)))
		rings.append(row)
	for i in SEG:
		var t := float(i)/float(SEG)
		var next := float(i+1)/float(SEG)
		var mid := _at(p,(t+next)*.5)
		for j in sides:
			var k := (j+1)%sides
			var a := rings[i][j]
			var b := rings[i+1][j]
			var c := rings[i+1][k]
			var d := rings[i][k]
			var normal := (a+b+c+d)*.25-mid
			var shade := .48+.28*normal.normalized().z+.13*sin(j*2.91+i*.28)
			var ink := color.darkened(.30).lerp(color.lightened(.22),shade)
			g.face(a,b,c,ink,normal,t,next,next)
			g.face(a,c,d,ink.lightened(.035),normal,t,next,t)
	for j in sides:
		g.face(p[0],rings[0][j],rings[0][(j+1)%sides],color.darkened(.20),p[0]-p[1])

static func _cups(g: Geometry, pts: PackedVector3Array, width: float, n: int, paint: Color, slant: float) -> void:
	for i in n:
		var t := lerpf(.16,.79,float(i)/maxf(1.0,float(n-1)))
		var at := _at(pts,t)
		var dir := (_at(pts,t+.003)-_at(pts,t-.003)).normalized()
		var left := Vector3.BACK.cross(dir).normalized()
		if left.length_squared()<.01: left=Vector3.RIGHT
		var front := dir.cross(left).normalized()
		var normal := (front+left*slant).normalized()
		var cross := dir.cross(normal).normalized()
		var thick := width*(.022+.978*pow(1.0-t,1.05))
		var site := at+normal*thick*.81
		var scal := maxf(.010,thick*.55)
		var profile := PackedVector2Array([Vector2(.91,-.22),Vector2(1.0,.17),Vector2(.78,.47),Vector2(.52,.41),Vector2(.32,.12),Vector2(.0,.065)])
		var colors := [paint.darkened(.22),paint,paint.lightened(.26),paint.darkened(.1),paint.darkened(.46)]
		for k in range(profile.size()-1):
			var q := profile[k]*scal
			var r := profile[k+1]*scal
			for j in 7:
				var ang := TAU*float(j)/7.0
				var end := TAU*float(j+1)/7.0
				var u := dir*cos(ang)+cross*sin(ang)
				var v := dir*cos(end)+cross*sin(end)
				var a := site+q.x*u+q.y*normal
				var b := site+q.x*v+q.y*normal
				var c := site+r.x*v+r.y*normal
				var d := site+r.x*u+r.y*normal
				var toward := normal if k>=2 else (normal*.43+(u+v)*.80).normalized()
				g.face(a,b,c,colors[k],toward,t,t,t)
				g.face(a,c,d,colors[k],toward,t,t,t)

static func _tentacle(rig:AbyssMotion, tag:String, points:Array[Vector3], width:float, ink:Color, cups:Color, phase:float, n:=6,wave:=.044) -> void:
	var pts := PackedVector3Array(points)
	var holder := Node3D.new()
	holder.name=tag
	rig.add_child(holder)
	var sk := Skeleton3D.new()
	sk.name="PeristalticRig"
	sk.set_meta("wave",wave)
	holder.add_child(sk)
	for i in 7:
		var label := "RootJoint" if i==0 else ("MovingTip" if i==6 else "SwayJoint%02d"%i)
		sk.add_bone(label)
		sk.set_bone_rest(i,Transform3D(Basis.IDENTITY,_at(pts,float(i)/6.0)))
		sk.set_bone_pose_position(i,sk.get_bone_rest(i).origin)
	var bat := Geometry.new(true)
	_sweep(bat,pts,width,ink,10)
	_cups(bat,pts,width,n,cups,.24*sin(phase))
	var limb := bat.mount(holder,"ContinuousArmWithSuctionCups",_paint())
	limb.skin=sk.create_skin_from_rest_transforms()
	limb.skeleton=NodePath("../PeristalticRig")
	rig.limbs.append(sk)
	rig.phases.append(phase)

static func _volume(g: Geometry, o: Vector3, size: Vector3, ink: Color, phase := .0, sides := 16, tiers := 9) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in tiers+1:
		var t := float(i)/float(tiers)
		var a := PI*t
		var row := PackedVector3Array()
		for j in sides:
			var f := float(j)/float(sides)*TAU
			var s := pow(maxf(0.0,sin(a)),.83)
			var ripple := 1.0+s*(.060*sin(f*3.+phase)+.038*sin(f*5.0+a))
			var x := cos(f)*size.x*s*ripple*(1.0+.24*sin(a*1.34))
			var y := cos(a)*size.y
			var z := sin(f)*size.z*s*ripple*(.98+.10*cos(a*.83))
			row.append(o+Vector3(x,y,z))
		rings.append(row)
	for i in tiers:
		for j in sides:
			var k := (j+1)%sides
			var a := rings[i][j]; var b := rings[i+1][j]
			var c := rings[i+1][k]; var d := rings[i][k]
			var direction := ((a+b+c+d)*.25-o)
			var value := .42+.30*direction.normalized().y+.17*direction.normalized().z+.075*sin(i*2.3+j*2.9)
			var col := ink.darkened(.34).lerp(ink.lightened(.19),value)
			g.face(a,b,c,col,direction)
			g.face(a,c,d,col.lightened(.049),direction)

static func _eye_shape(g: Geometry, o:Vector3, width:float, height:float, depth:float, ink:Color, segments:=24) -> void:
	var rings := PackedFloat32Array([0.0,.36,.65,.87,1.0])
	for k in range(rings.size()-1):
		var r0 := rings[k]
		var r1 := rings[k+1]
		for i in segments:
			var a := TAU*float(i)/float(segments)
			var b := TAU*float(i+1)/float(segments)
			var s := 1.0
			var e := 1.0
			var l := Vector2(cos(a)*width*s,sin(a)*height)
			var q := Vector2(cos(b)*width*e,sin(b)*height)
			var u := o+Vector3(l.x*r0,l.y*r0,depth*sqrt(1.-r0*r0))
			var v := o+Vector3(q.x*r0,q.y*r0,u.z-o.z)
			var w := o+Vector3(q.x*r1,q.y*r1,depth*sqrt(1.-r1*r1))
			var x := o+Vector3(l.x*r1,l.y*r1,w.z-o.z)
			var tint := ink.darkened(.29*k/4.0).lightened(.075+.071*sin(i*6.77)+.089*sin(a))
			g.face(u,v,w,tint,Vector3.BACK)
			g.face(u,w,x,tint.darkened(.06),Vector3.BACK)

static func _small_pupils(parent: Node3D, p:Vector3, w:float, hooded:bool) -> void:
	var b := Geometry.new()
	for side in [-1.,1.]:
		var x:float=side
		var a := p+Vector3(x*w*.31,w*.11,.0)
		var end := p+Vector3(x*w*.95,w*.27,-.012)
		var f := (end-a).normalized()
		var k := a.lerp(end,.54)+Vector3.DOWN*w*.21+Vector3.BACK*.012
		var upper := a.lerp(end,.58)+Vector3.UP*w*.047
		var amber := Color("efbf54") if hooded else Color("c6e078")
		b.face(a,end,k,amber,Vector3.BACK)
		b.face(a,upper,end,amber.lightened(.22),Vector3.BACK)
		var mid := a.lerp(end,.57)+Vector3.BACK*.018
		b.face(mid-f*w*.062,mid+f*w*.075,mid+Vector3.DOWN*w*.125,Color("172326"),Vector3.BACK)
		b.face(a+Vector3.UP*w*.10,upper+Vector3.UP*w*.24,end+Vector3.UP*w*.09,DEEP.darkened(.05),Vector3.BACK)
	b.mount(parent,"WatchfulRecessedEyes",_paint(true),true)

static func _iris_rays(g:Geometry,o:Vector3) -> void:
	for i in 35:
		var a := TAU*float(i)/35.0+.025*sin(i*2.61)
		var t0 := .49+.095*sin(i*2.49)
		var t1 := .88+.068*cos(i*1.92)
		var sl := .006+.010*absf(sin(i*3.82))
		var p0 := o+Vector3(cos(a)*.225*t0,sin(a)*.292*t0,.091*sqrt(1.-t0*t0))
		var p1 := o+Vector3(cos(a+sl)*.225*t1,sin(a+sl)*.292*t1,.091*sqrt(1.-t1*t1))
		var p2 := o+Vector3(cos(a-sl)*.225*t1,sin(a-sl)*.292*t1,.091*sqrt(1.-t1*t1))
		var hue := Color("628b2d").lerp(Color("a0be36"),.46+.39*sin(i*2.14))
		g.face(p0,p1,p2,hue,Vector3.BACK)


static func _eye_relic(rig:AbyssMotion) -> void:
	var center := Vector3(0,.824,.080)
	var head := Geometry.new()
	# A compact dark eye socket is buried in the coils; the tentacles are the hilt.
	_volume(head,Vector3(0,.822,-.061),Vector3(.321,.305,.136),Color("281536"),2.4,18,10)
	var collar := PackedVector3Array([Vector3(0,.010,-.025),Vector3(-.028,.13,-.012),Vector3(-.024,.31,-.019),Vector3(.022,.479,-.044)])
	_sweep(head,collar,.10,Color("2d173a"),11)
	head.mount(rig,"DarkOcularSocketUnderTheCoils",_paint())
	var eye := Node3D.new()
	eye.name="BlinkIris"
	eye.position=center
	eye.scale=Vector3(.90,.75,1.0)
	eye.set_meta("aperture_scale",.75)
	rig.add_child(eye)
	rig.iris=eye
	rig.set_meta("lid_aperture",.304)
	var b := Geometry.new()
	_eye_shape(b,Vector3.ZERO,.341,.412,.151,Color("424c2b"),32)
	_eye_shape(b,Vector3(.0,.009,.076),.286,.379,.118,Color("9cad3e"),40)
	_eye_shape(b,Vector3(.008,.009,.124),.225,.292,.089,Color("6ca029"),42)
	_iris_rays(b,Vector3(.008,.009,.126))
	_eye_shape(b,Vector3(.008,.014,.205),.063,.255,.015,Color("243329"),26)
	var slit := Geometry.new()
	var cu := Vector3(.007,.014,.233)
	for j in 22:
		var a := TAU*float(j)/22.0
		var b_angle := TAU*float(j+1)/22.0
		var u := cu+Vector3(.047*cos(a),.242*sin(a),-.012)
		var v := cu+Vector3(.047*cos(b_angle),.242*sin(b_angle),-.012)
		slit.face(cu,u,v,Color("090d11").lerp(Color("15201b"),.42+.33*cos(a)),Vector3.BACK)
	var dark := StandardMaterial3D.new()
	dark.vertex_color_use_as_albedo=true
	dark.vertex_color_is_srgb=true
	dark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	slit.mount(eye,"BlackAbyssSlit",dark,true)
	_eye_shape(b,Vector3(-.061,.147,.213),.025,.039,.010,Color("c7df87"),14)
	_eye_shape(b,Vector3(.050,-.028,.219),.014,.020,.013,Color("afc56a"),12)
	b.mount(eye,"EmeraldEyeFacetAndSlit",_paint(true))
	for i in 2:
		var side := 1.0 if i==0 else -1.0
		var lid := Node3D.new()
		lid.name="UpperBlinkLid" if i==0 else "LowerBlinkLid"
		lid.position=Vector3(0,center.y+side*.302,.194)
		rig.add_child(lid)
		var rim := Geometry.new()
		var sweep := PackedVector3Array([Vector3(-.298,-side*.137,.019),Vector3(-.240,-side*.071,.049),Vector3(-.112,-side*.011,.059),Vector3(.071,side*.008,.065),Vector3(.235,-side*.067,.041),Vector3(.304,-side*.137,.016)])
		for k in sweep.size():
			sweep[k]*=Vector3(.90,.87,1.0)
		_sweep(rim,sweep,.028,Color("352045"),9)
		rim.mount(lid,"FoldedVioletEdge",_paint(),true)
		if i==0: rig.upper_lid=lid
		else: rig.lower_lid=lid
	# Lower stem is a short braid, then the strands trade depth around the eye.
	_tentacle(rig,"OcularArm01",[Vector3(-.030,.061,.024),Vector3(.052,.160,.063),Vector3(.060,.241,-.004),Vector3(-.111,.350,.172),Vector3(-.252,.456,.190),Vector3(-.337,.603,.184),Vector3(-.330,.825,.215),Vector3(-.219,1.033,.247),Vector3(-.112,1.140,.087),Vector3(-.165,1.281,.037),Vector3(-.258,1.319,.064),Vector3(-.307,1.238,.152),Vector3(-.264,1.192,.177),Vector3(-.222,1.230,.193)],.091,Color("39214f"),SUCKER.darkened(.25),.39,12,.033)
	_tentacle(rig,"OcularArm02",[Vector3(.028,.057,.016),Vector3(-.044,.154,-.018),Vector3(-.047,.241,.066),Vector3(.101,.338,.152),Vector3(.238,.492,.239),Vector3(.291,.669,.244),Vector3(.336,.856,.198),Vector3(.248,1.043,.243),Vector3(.109,1.166,.198),Vector3(.199,1.286,.125),Vector3(.305,1.275,.061),Vector3(.350,1.201,.114),Vector3(.305,1.164,.164),Vector3(.274,1.206,.185)],.096,Color("46255b"),SUCKER.darkened(.15),2.31,12,.039)
	_tentacle(rig,"OcularArm03",[Vector3(-.010,.012,-.032),Vector3(.048,.125,-.029),Vector3(.093,.230,.147),Vector3(-.042,.325,.177),Vector3(-.254,.379,.121),Vector3(-.343,.435,.071),Vector3(-.317,.521,.106),Vector3(-.239,.542,.149),Vector3(-.203,.471,.172),Vector3(-.236,.435,.168),Vector3(-.268,.468,.179)],.079,Color("56306c"),SUCKER.darkened(.20),3.9,8,.032)
	_tentacle(rig,"OcularArm04",[Vector3(.005,.013,.004),Vector3(-.062,.132,.103),Vector3(-.109,.261,.069),Vector3(.005,.331,-.037),Vector3(.205,.359,-.036),Vector3(.294,.404,.050),Vector3(.307,.474,.100),Vector3(.250,.515,.117),Vector3(.219,.459,.137),Vector3(.246,.428,.165)],.070,Color("301c46"),SUCKER.darkened(.35),5.1,7,.034)
	_tentacle(rig,"OcularArm05",[Vector3(-.066,.173,-.060),Vector3(.021,.240,-.117),Vector3(.253,.357,-.141),Vector3(.350,.499,-.094),Vector3(.394,.683,-.031),Vector3(.375,.853,.031),Vector3(.351,.996,.061),Vector3(.389,1.092,.065),Vector3(.436,1.071,.111),Vector3(.454,1.001,.137),Vector3(.413,.973,.162),Vector3(.391,1.010,.153)],.094,Color("3b244f"),SUCKER.darkened(.19),4.7,9,.035)
	_tentacle(rig,"OcularCrest",[Vector3(-.095,.644,-.085),Vector3(-.270,.82,-.064),Vector3(-.274,1.041,-.037),Vector3(-.111,1.175,.014),Vector3(.044,1.296,.069),Vector3(.087,1.402,.051),Vector3(.015,1.434,.090),Vector3(-.049,1.393,.150),Vector3(-.010,1.355,.185),Vector3(.029,1.389,.175)],.087,Color("4a285e"),SUCKER.darkened(.17),5.4,10,.030)


const RISING_OCT_ROWS := [
	Vector4(-.014,.077,.073,0.0),Vector4(.027,.087,.077,.002),
	Vector4(.071,.155,.114,-.004),Vector4(.130,.224,.157,-.012),
	Vector4(.207,.268,.193,-.023),Vector4(.264,.286,.216,-.027),
	Vector4(.302,.289,.222,-.028),Vector4(.338,.284,.225,-.029),
	Vector4(.380,.269,.212,-.046),Vector4(.441,.222,.185,-.063),
	Vector4(.509,.147,.132,-.072),Vector4(.561,.077,.07,-.079),
	Vector4(.588,0.0,0.0,-.083)
]

static func _mantle_socket(v:Vector3) -> float:
	var across := (absf(v.x)-.139)/.067
	var height := (v.y-.313)/.031
	return exp(-across*across-height*height)

static func _mantle_face(x:float,y:float,delta:=0.0) -> Vector3:
	var k := 0
	while k+1<RISING_OCT_ROWS.size()-1 and (RISING_OCT_ROWS[k+1] as Vector4).x<y:
		k+=1
	var a:Vector4=RISING_OCT_ROWS[k]
	var b:Vector4=RISING_OCT_ROWS[k+1]
	var h:=clampf((y-a.x)/(b.x-a.x),0.,1.)
	var p:=a.lerp(b,h)
	var circle:=sqrt(maxf(.01,1.0-pow(x/maxf(.008,p.y),2.0)))
	var phi:=atan2(circle,x/maxf(.008,p.y))
	var rad:=1.0+.026*cos(6.0*phi+.47)+.018*sin(phi+float(k)*.36)
	var v:=Vector3(x,y,p.w+circle*p.z*rad)
	v.z-=.047*_mantle_socket(v)*circle
	v.z+=.015*pow(maxf(0.0,1.0-absf(x)/.104),1.45)*smoothstep(.23,.38,y)
	v.z+=delta
	return v

static func _octopus_head(g:Geometry) -> void:
	# The continuous mantle ends inside the brass socket at y=-.014; the mantle
	# itself seats on the guard, not a spacer, stalk, or curled arm.
	const SIDES:=40
	var vert:Array[PackedVector3Array]=[]
	for j in RISING_OCT_ROWS.size():
		var d:Vector4=RISING_OCT_ROWS[j]
		var row:=PackedVector3Array()
		for k in SIDES:
			var a:=TAU*float(k)/float(SIDES)
			var rad:=1.0+.026*cos(6.0*a+.47)+.018*sin(a+float(j)*.36)
			var front:=sin(a)
			var v:=Vector3(cos(a)*d.y*rad,d.x,d.w+front*d.z*rad)
			if front>.26:
				v.z-=.047*_mantle_socket(v)*front
				v.z+=.015*pow(maxf(0.0,1.0-absf(v.x)/.104),1.45)*smoothstep(.23,.38,v.y)
			row.append(v)
		vert.append(row)
	for j in range(vert.size()-1):
		for k in SIDES:
			var n: int=(k+1)%SIDES
			var a:=vert[j][k];var b:=vert[j+1][k];var c:=vert[j+1][n];var d:=vert[j][n]
			var m:Vector3=(a+b+c+d)*.25
			var out:=Vector3(m.x,.61*(m.y-.277),m.z+.041)
			var y:=smoothstep(.025,.548,m.y)
			var f:=.39+.21*sin(float(k)*TAU/float(SIDES))+.13*sin(k*2.19+j*.89)
			var base:=Color("111f30").lerp(Color("25594f"),clampf(f*y+.11,0.,1.))
			base=base.lerp(Color("142433"),.72*_mantle_socket(m))
			g.face(a,b,c,base,out)
			g.face(a,c,d,base.lightened(.045+.019*sin(j*2.14)),out)
	for k in SIDES:
		g.face(Vector3(0,-.014,0),vert[0][k],vert[0][(k+1)%SIDES],Color("142f39"),Vector3.DOWN)

static func _green_cephalopod_eyes(root:Node3D) -> void:
	var eyes:=Geometry.new()
	for s:float in [-1.,1.]:
		var skin:=PackedVector2Array([
			Vector2(s*.057,.303),Vector2(s*.098,.331),Vector2(s*.153,.346),Vector2(s*.222,.359),
			Vector2(s*.204,.310),Vector2(s*.171,.286),Vector2(s*.118,.281),Vector2(s*.076,.291)
		])
		var o:=Vector2(s*.140,.312)
		for k in skin.size():
			var n: int=(k+1)%skin.size()
			var a:=_mantle_face(skin[k].x,skin[k].y,.0075)
			var b:=_mantle_face(skin[n].x,skin[n].y,.0075)
			var c:=_mantle_face(o.x,o.y,.012)
			eyes.face(a,b,c,Color("162b30"),Vector3.BACK)
			var u:=o.lerp(skin[k],.78)
			var v:=o.lerp(skin[n],.78)
			var ca:=_mantle_face(u.x,u.y,.013)
			var cb:=_mantle_face(v.x,v.y,.013)
			eyes.face(c+Vector3.BACK*.006,ca,cb,Color("94c84b").lerp(Color("c2e763"),.53+.23*sin(k*1.81)),Vector3.BACK)
		var pos:=_mantle_face(s*.141,.312,.020)
		_eye_shape(eyes,pos,.028,.028,.003,Color("506f29"),18)
		_eye_shape(eyes,pos+Vector3.BACK*.004,.010,.027,.004,Color("10261d"),14)
		_eye_shape(eyes,pos+Vector3(-s*.008,.010,.009),.007,.008,.003,Color("dbecae"),12)
		var back:=Geometry.new()
		var cap:=PackedVector3Array()
		for k in 4:
			cap.append(_mantle_face(skin[k].x,skin[k].y+.016,.011))
		_sweep(back,cap,.017,Color("335a58"),9)
		back.mount(root,"IntegratedFaceBrowLeft" if s<0 else "IntegratedFaceBrowRight",_paint(),true)
	eyes.mount(root,"SunkenLimeEyesUnderCarvedBrow",_paint(true),true)

static func _octopus(rig:AbyssMotion) -> void:
	var head:=Geometry.new()
	_octopus_head(head)
	var mantle:=head.mount(rig,"AngularLayeredDeepTealMantle",_paint())
	mantle.set_meta("streamfish_oriented_mantle","head_low_crown_arms_up")
	_green_cephalopod_eyes(rig)
	var seat:=Marker3D.new()
	seat.name="MantleGuardSeat"
	seat.position.y=.002
	rig.add_child(seat)
	var paths:Array=[
		[Vector3(-.176,.374,.036),Vector3(-.294,.505,.104),Vector3(-.463,.618,.131),Vector3(-.563,.805,.130),Vector3(-.555,.960,.134),Vector3(-.463,1.038,.136),Vector3(-.381,.967,.149),Vector3(-.412,.904,.180),Vector3(-.465,.931,.188)],
		[Vector3(.175,.378,.024),Vector3(.288,.525,.075),Vector3(.472,.648,.074),Vector3(.572,.825,.144),Vector3(.574,1.005,.118),Vector3(.497,1.112,.127),Vector3(.419,1.069,.158),Vector3(.408,1.002,.182),Vector3(.468,.986,.192)],
		[Vector3(-.112,.434,.045),Vector3(-.212,.589,.136),Vector3(-.345,.794,.194),Vector3(-.403,.992,.206),Vector3(-.361,1.167,.129),Vector3(-.291,1.242,.137),Vector3(-.225,1.199,.161),Vector3(-.244,1.133,.187),Vector3(-.296,1.132,.176)],
		[Vector3(.103,.423,.064),Vector3(.194,.589,.172),Vector3(.312,.772,.197),Vector3(.386,.959,.214),Vector3(.366,1.163,.153),Vector3(.298,1.278,.114),Vector3(.216,1.259,.129),Vector3(.211,1.180,.168),Vector3(.257,1.169,.177)],
		[Vector3(-.075,.429,.116),Vector3(.112,.651,.213),Vector3(.056,.846,.257),Vector3(-.121,1.013,.229),Vector3(-.194,1.231,.159),Vector3(-.120,1.397,.109),Vector3(.010,1.430,.149),Vector3(.060,1.336,.193),Vector3(-.019,1.318,.209)],
		[Vector3(.070,.455,.011),Vector3(-.101,.648,.124),Vector3(-.063,.861,.131),Vector3(.129,1.036,.080),Vector3(.174,1.207,.050),Vector3(.107,1.353,.084),Vector3(.028,1.381,.110),Vector3(-.029,1.330,.119),Vector3(.006,1.271,.126)],
		[Vector3(-.146,.408,-.091),Vector3(-.275,.580,-.160),Vector3(-.380,.795,-.169),Vector3(-.422,.974,-.091),Vector3(-.374,1.104,-.078),Vector3(-.303,1.140,-.044),Vector3(-.271,1.079,.025)],
		[Vector3(.184,.354,.012),Vector3(.325,.486,.149),Vector3(.473,.533,.211),Vector3(.554,.634,.193),Vector3(.542,.771,.153),Vector3(.471,.811,.162),Vector3(.405,.744,.192),Vector3(.430,.691,.207)]
	]
	var colors:=PackedColorArray([Color("244f50"),Color("21474e"),Color("265557"),Color("306961"),Color("173d46"),Color("285c52"),Color("193844"),Color("254952")])
	var widths:=PackedFloat32Array([.077,.079,.069,.080,.089,.086,.059,.073])
	for i in paths.size():
		var points:Array[Vector3]=[]
		points.assign(paths[i])
		var cups:=Color("587473").lerp(Color("746d84"),.50+.31*sin(i*2.42))
		_tentacle(rig,"OctopusLimb%02d"%i,points,widths[i],colors[i],cups,i*1.28,9 if i<6 else 7,.059 if i<4 else (.037 if i<6 else .049))

static func _coffin_matte(chroma:Color)->StandardMaterial3D:
	var paint:=_paint().duplicate() as StandardMaterial3D
	paint.albedo_color=chroma
	paint.metallic_specular=.18
	paint.roughness=.93
	return paint

static func _coffin_canonical_ribs() -> Array:
	return [
		PackedVector3Array([Vector3(.278,1.321,-.067),Vector3(.382,1.220,-.051),Vector3(.461,1.000,-.070),Vector3(.407,.801,-.063),Vector3(.306,.567,-.034),Vector3(.183,.347,.004),Vector3(.085,.142,.060),Vector3(.020,.005,.125)]),
		PackedVector3Array([Vector3(.278,1.321,-.062),Vector3(.351,1.157,.002),Vector3(.417,.962,.019),Vector3(.365,.763,.041),Vector3(.269,.540,.072),Vector3(.163,.336,.091),Vector3(.078,.141,.121),Vector3(.023,.020,.148)]),
		PackedVector3Array([Vector3(.278,1.319,-.056),Vector3(.307,1.109,.051),Vector3(.364,.954,.081),Vector3(.316,.724,.108),Vector3(.221,.531,.134),Vector3(.134,.327,.159),Vector3(.071,.141,.173),Vector3(.015,.031,.167)]),
		PackedVector3Array([Vector3(.277,1.317,-.051),Vector3(.213,1.086,.077),Vector3(.239,.903,.119),Vector3(.242,.710,.148),Vector3(.187,.496,.172),Vector3(.112,.296,.178),Vector3(.054,.111,.195),Vector3(.006,.036,.177)]),
		PackedVector3Array([Vector3(.275,1.314,-.047),Vector3(.153,1.055,.059),Vector3(.155,.883,.106),Vector3(.158,.703,.173),Vector3(.143,.486,.208),Vector3(.081,.279,.211),Vector3(.030,.103,.204),Vector3(-.013,.020,.166)])
	]


static func _coffin_fold_surface(ribs:Array,j:int,t:float,u:float)->Vector3:
	var l:=_at(ribs[j],t)
	var r:=_at(ribs[j+1],t)
	var belly:=sin(PI*u)*sin(PI*t)
	var curved:=l.lerp(r,u)
	curved.z-=belly*(.021+.006*j)
	curved.x+=.009*belly*sin(t*TAU+.77*j)
	curved.y+=.010*belly*sin(t*5.+j*.78)
	return curved

static func _coffin_local(v:Vector3,s:float,hinge:Vector3)->Vector3:
	return Vector3(s*v.x,v.y,v.z)-hinge

static func _coffin_wing(rig:AbyssMotion,i:int)->void:
	var s:float=-1.0 if i==0 else 1.0
	var h:=Node3D.new()
	h.name="CoffinWingLeft" if i==0 else "CoffinWingRight"
	h.position=Vector3(s*.237,.933,-.040)
	rig.add_child(h)
	rig.hinges.append(h)
	var ribs:=_coffin_canonical_ribs()
	var membrane:=Geometry.new()
	var inks:Array[Color]=[Color("151a23"),Color("211d2b"),Color("28232e"),Color("332936")]
	const N:=31
	const M:=5
	for j in 4:
		for a in N:
			for c in M:
				var t:=float(a)/N
				var t2:=float(a+1)/N
				var u:=float(c)/M
				var u2:=float(c+1)/M
				var p:=_coffin_local(_coffin_fold_surface(ribs,j,t,u),s,h.position)
				var q:=_coffin_local(_coffin_fold_surface(ribs,j,t2,u),s,h.position)
				var r:=_coffin_local(_coffin_fold_surface(ribs,j,t2,u2),s,h.position)
				var v:=_coffin_local(_coffin_fold_surface(ribs,j,t,u2),s,h.position)
				var shade:=.73+.09*sin(t*22.0+u*2.1+j)+.08*sin(a*5.7+c*2.1+i*.5)
				var tint:=inks[j].darkened(.35).lerp(inks[j].lightened(.24),shade)
				membrane.face(p,q,r,tint,Vector3.BACK)
				membrane.face(p,r,v,tint.darkened(.076),Vector3.BACK)
				var d:=Vector3.FORWARD*lerpf(.031,.015,t)
				membrane.face(p+d,r+d,q+d,tint.darkened(.22),Vector3.FORWARD)
				membrane.face(p+d,v+d,r+d,tint.darkened(.34),Vector3.FORWARD)
				if c==0 and j==0:
					membrane.face(p,p+d,q,tint.darkened(.29),Vector3(s*.9,.16,0))
					membrane.face(q,p+d,q+d,tint.darkened(.29),Vector3(s*.9,.16,0))
				if c==M-1 and j==3:
					membrane.face(v,r+d,r,tint.darkened(.18),Vector3(-s*.9,.05,0))
					membrane.face(v,v+d,r+d,tint.darkened(.18),Vector3(-s*.9,.05,0))
				if a==0 or a==N-1:
					membrane.face(p,p+d,v+d,tint.darkened(.18),Vector3.UP)
					membrane.face(p,v+d,v,tint.darkened(.18),Vector3.UP)
	membrane.mount(h,"ContinuousCarvedWingShell",_coffin_matte(Color("836594")))
	var bones:=Geometry.new()
	for k:int in [0,2,4]:
		var row:=PackedVector3Array()
		for z in range(1,(ribs[k] as PackedVector3Array).size()):
			var p:Vector3=ribs[k][z]
			row.append(_coffin_local(p,s,h.position)+Vector3.BACK*(.008 if k>0 else .010))
		var tint:=Color("3a2938").lightened(.025*k)
		_sweep(bones,row,.024 if k==0 else .021-k*.0015,tint,7)
		if k in [0,2,4]:
			var dorsal:=PackedVector3Array()
			for p:Vector3 in row:dorsal.append(p-Vector3.BACK*.040)
			_sweep(bones,dorsal,.020 if k==0 else .013,tint.darkened(.12),7)
	var forearm:=PackedVector3Array()
	for p:Vector3 in [Vector3(.214,.838,-.078),Vector3(.304,1.062,-.047),Vector3(.371,1.197,-.037),Vector3(.304,1.287,-.053),Vector3(.278,1.326,-.066)]:
		forearm.append(_coffin_local(p,s,h.position))
	_sweep(bones,forearm,.032,Color("433141"),7)
	bones.mount(h,"CoffinFoldedWingPhalanges",_coffin_matte(Color("97849e")))

static func _coffin_profile()->PackedVector4Array:
	return PackedVector4Array([Vector4(.682,.057,.073,.130),Vector4(.759,.135,.104,.128),Vector4(.847,.183,.125,.133),Vector4(.929,.206,.139,.126),Vector4(1.006,.201,.141,.125),Vector4(1.080,.177,.129,.115),Vector4(1.151,.139,.103,.102),Vector4(1.205,.072,.063,.092),Vector4(1.228,.007,.009,.079)])

static func _coffin_head_front(x:float,y:float)->float:
	var shape:=_coffin_profile()
	var k:=0
	while k<shape.size()-2 and y>shape[k+1].x:k+=1
	var span:=shape[k].lerp(shape[k+1],clampf(inverse_lerp(shape[k].x,shape[k+1].x,y),0.0,1.0))
	var u:=sqrt(maxf(0.,1.-pow(x/span.y,2.)))
	return span.w+u*span.z+.027*exp(-pow(x/.044,2.)-pow((y-.925)/.099,2.))

static func _coffin_head23(g:Geometry)->void:
	var shape:=_coffin_profile()
	var rows:Array[PackedVector3Array]=[]
	const N:=22
	for a in shape.size():
		var p:=shape[a]
		var row:=PackedVector3Array()
		for j in N:
			var t:=TAU*(float(j)+.18*float(a%2))/N
			var x:=p.y*sin(t)*(.974+.027*sin(3.0*t))
			var front:=cos(t)
			var z:=p.w+p.z*front
			if front>0:
				z+=.027*exp(-pow(x/.044,2.)-pow((p.x-.925)/.099,2.))
			row.append(Vector3(x,p.x,z))
		rows.append(row)
	for a in shape.size()-1:
		for j in N:
			var jj:=(j+1)%N
			var a0:=rows[a][j]
			var a1:=rows[a+1][j]
			var b1:=rows[a+1][jj]
			var b0:=rows[a][jj]
			var n:=(a0+a1+b1+b0)*.25-Vector3(0.,(shape[a].x+shape[a+1].x)*.5,shape[a].w)
			var shade:=.5+.14*cos(j*.15)+.10*sin(a*2.3+j*2.17)
			var ink:=Color("293524").lerp(Color("546342"),shade)
			g.face(a0,a1,b1,ink,n)
			g.face(a0,b1,b0,ink.lightened(.095),n)

static func _coffin_face_patch(x:float,y:float,f:float)->Vector3:
	return Vector3(x,y,_coffin_head_front(x,y)+f)

static func _idol_face(rig:AbyssMotion)->void:
	var shut:=Geometry.new()
	for s:float in [-1.,1.]:
		var slit:=PackedVector3Array()
		for j in 12:
			var t:=float(j)/11.0
			var x:=s*lerpf(.039,.171,t)
			var y:=lerpf(.960,1.012,t)-.029*sin(t*PI)
			var p:=_coffin_face_patch(x,y,.006)
			slit.append(p)
			if j>0:
				var q:=slit[j-1]
				var bell:=.016*sin(t*PI)+.004
				var crest:=_coffin_face_patch(p.x,y+bell,.012+bell*.38)
				var prev:=_coffin_face_patch(q.x,q.y+bell,.012+bell*.38)
				var top:=_coffin_face_patch(p.x,y+bell*1.62,.002)
				var prev_top:=_coffin_face_patch(q.x,q.y+bell*1.62,.002)
				shut.face(q,p,crest,Color("697253"),Vector3.BACK)
				shut.face(q,crest,prev,Color("646d54"),Vector3.BACK)
				shut.face(prev,crest,top,Color("555e46"),Vector3.BACK)
				shut.face(prev,top,prev_top,Color("535d45"),Vector3.BACK)
				shut.face(q,p,p+Vector3.DOWN*.0038,Color("22271f"),Vector3.BACK)
				shut.face(q,p+Vector3.DOWN*.0038,q+Vector3.DOWN*.0038,Color("22271f"),Vector3.BACK)
	var rune:=PackedVector2Array([Vector2(0,1.144),Vector2(.020,1.108),Vector2(0.,1.084),Vector2(-.020,1.108),Vector2(0.,1.144)])
	for i in rune.size()-1:
		var p:=rune[i]
		var q:=rune[i+1]
		var v:=2.3e-3*(q-p).orthogonal().normalized()
		var a:=_coffin_face_patch(p.x-v.x,p.y-v.y,.007)
		var b:=_coffin_face_patch(q.x-v.x,q.y-v.y,.007)
		var c:=_coffin_face_patch(q.x+v.x,q.y+v.y,.007)
		var d:=_coffin_face_patch(p.x+v.x,p.y+v.y,.007)
		shut.face(a,b,c,Color("9d7d42"),Vector3.BACK)
		shut.face(a,c,d,Color("846639"),Vector3.BACK)
	for s:float in [-1.,1.]:
		var a:=_coffin_face_patch(s*.009,1.112,.008)
		var b:=_coffin_face_patch(s*.030,1.129,.007)
		var c:=_coffin_face_patch(s*.022,1.113,.008)
		shut.face(a,b,c,Color("82693f"),Vector3.BACK)
	shut.mount(rig,"ClosedIdolEyesAndEtchedForehead",_coffin_matte(Color("adb292")),true)

static func _idol(rig:AbyssMotion)->void:
	_coffin_wing(rig,0)
	_coffin_wing(rig,1)
	var body:=Geometry.new()
	_coffin_head23(body)
	_volume(body,Vector3(0,.506,-.003),Vector3(.183,.340,.157),Color("36363a"),2.0,13,9)
	_volume(body,Vector3(0,.116,.028),Vector3(.065,.125,.085),Color("3d4440"),2.8,13,8)
	body.mount(rig,"CoffinIdolStoneMantle",_coffin_matte(Color("b2bc91")))
	_idol_face(rig)
	var paths:Array=[
		[Vector3(-.044,.883,.180),Vector3(-.067,.760,.279),Vector3(-.056,.652,.304),Vector3(.054,.554,.310),Vector3(.113,.439,.287),Vector3(.086,.299,.240),Vector3(-.027,.166,.232),Vector3(-.006,.056,.161)],
		[Vector3(-.104,.860,.149),Vector3(-.155,.741,.243),Vector3(-.147,.623,.287),Vector3(-.066,.536,.322),Vector3(.051,.484,.355),Vector3(.131,.412,.318),Vector3(.102,.287,.261),Vector3(.019,.193,.247)],
		[Vector3(.108,.859,.147),Vector3(.159,.743,.260),Vector3(.186,.607,.268),Vector3(.109,.488,.282),Vector3(-.068,.413,.320),Vector3(-.142,.330,.301),Vector3(-.113,.237,.261),Vector3(-.028,.122,.230)],
		[Vector3(.031,.883,.188),Vector3(.073,.770,.297),Vector3(.052,.700,.323),Vector3(-.034,.627,.348),Vector3(-.107,.546,.312),Vector3(-.105,.423,.287),Vector3(-.029,.345,.274),Vector3(.017,.296,.255)],
		[Vector3(-.138,.838,.134),Vector3(-.219,.705,.201),Vector3(-.230,.600,.218),Vector3(-.192,.502,.247),Vector3(-.206,.429,.246),Vector3(-.150,.346,.238),Vector3(-.076,.339,.244)],
		[Vector3(.140,.838,.128),Vector3(.221,.720,.225),Vector3(.233,.624,.223),Vector3(.195,.536,.238),Vector3(.202,.444,.244),Vector3(.155,.376,.236),Vector3(.123,.347,.251)],
		[Vector3(-.015,.867,.190),Vector3(-.029,.775,.325),Vector3(.018,.683,.355),Vector3(.099,.635,.330),Vector3(.128,.572,.294),Vector3(.111,.505,.302)]
	]
	var grades:=PackedFloat32Array([.069,.063,.062,.047,.033,.033,.031])
	var colors:Array[Color]=[Color("4d5c4d"),Color("5a6347"),Color("465344"),Color("58634d"),Color("435141"),Color("4d5840"),Color("626d50")]
	for i in paths.size():
		var points:Array[Vector3]=[]
		points.assign(paths[i])
		var tag:="IdolFaceTendril%02d"%i
		_tentacle(rig,tag,points,grades[i],colors[i],Color("414537"),i*1.49,2 if i in [4,5] else 0,.029 if i<4 else .019)
		var limb:=rig.get_node_or_null(tag+"/ContinuousArmWithSuctionCups") as MeshInstance3D
		if limb!=null:limb.material_override=_coffin_matte(Color("b5bc9b"))

static func build(root:Node3D, level:int) -> void:
	if level not in [18,21,24]:
		return
	var rig := AbyssMotion.new()
	rig.name="AbyssRelicMotion"
	root.add_child(rig)
	match level:
		18: _eye_relic(rig)
		21: _octopus(rig)
		24: _idol(rig)
	rig.pose(0.0)

