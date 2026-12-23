extends RefCounted
## Independent streamfish end forms. Local upright +Y, front +Z, guard at Y=0.
const DARK:=Color("10232e")
const SLATE:=Color("253945")
const REEF:=Color("244b3f")
const PEAK:=Color("46675a")
const EDGE:=Color("285143")
const LIGHT:=Vector3(-.36,.59,.74)
const EYE:=Color("90ffa9")
const TENTACLE_A:=Color("1f4238")
const TENTACLE_B:=Color("16332f")

class Pulse extends Node3D:
	var elapsed:=0.0
	var fins:Array[Node3D]=[]
	var whips:Array[Node3D]=[]
	var sites:Array[Vector3]=[]
	var king:=false
	func pose(t:float)->void:
		for i in fins.size():
			var sign_side:float=-1. if i==0 else 1.
			var amplitude:float=.078 if king else .068
			fins[i].rotation.y=sign_side*(.06+sin(t*.96+.37)*amplitude)
			fins[i].rotation.z=sign_side*(.012+.024*sin(t*.79+.62))
			fins[i].rotation.x=.033*sin(t*.67+i*.60)
		for i in whips.size():
			var phase:=i*.72
			whips[i].rotation.x=.124*sin(t*1.22+phase)
			whips[i].rotation.y=.13*cos(t*1.036+phase)
			whips[i].rotation.z=.098*sin(t*1.13+phase+.22)
			whips[i].position=sites[i]+Vector3(.009*sin(t*1.20+phase),.008*cos(t*1.08+phase),.011*sin(t*.86+phase))
	func _process(delta:float)->void:
		elapsed+=delta
		pose(elapsed)

class Batch:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	func tri(a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color)->void:
		vertices.append(a);vertices.append(b);vertices.append(c)
		colors.append(ca);colors.append(cb);colors.append(cc)
	func flat(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
		tri(a,b,c,col,col,col)
	func attach(parent:Node3D,label:String,mat:Material,deco:bool=false)->MeshInstance3D:
		var arr:=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=vertices
		arr[Mesh.ARRAY_COLOR]=colors
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		mesh.surface_set_material(0,mat)
		var n:=MeshInstance3D.new()
		n.name=label;n.mesh=mesh
		if deco:
			n.set_meta("forge_decoration",true)
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(n)
		return n

static func _mat()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

static func _glow()->StandardMaterial3D:
	var m:=_mat()
	m.emission_enabled=true
	m.emission=Color("16dd6a")
	m.emission_energy_multiplier=.89
	return m

static func _pt(x:float,y:float,z:float,r:float)->Vector4:return Vector4(x,y,z,r)
static func _xyz(p:Vector4)->Vector3:return Vector3(p.x,p.y,p.z)
static func _spline(p:Array[Vector4],t:float)->Vector4:
	var s:=clampf(t,0.,1.)*(p.size()-1)
	var i:=mini(int(s),p.size()-2)
	var u:=s-i
	var a:=p[maxi(0,i-1)]
	var b:=p[i]
	var c:=p[i+1]
	var d:=p[mini(i+2,p.size()-1)]
	return (b*2.+(c-a)*u+(a*2.-b*5.+c*4.-d)*u*u+(-a+b*3.-c*3.+d)*u*u*u)*.5

static func _tube(b:Batch,curve:Array[Vector4],ink:Color,sides:int=8,deep:float=1.,faceted:bool=false)->void:
	var rows:=(curve.size()-1)*5
	var points:=PackedVector3Array()
	var tones:=PackedColorArray()
	for i in rows+1:
		var t:=float(i)/rows
		var p:=_spline(curve,t)
		var tangent:=(_xyz(_spline(curve,t+.001))-_xyz(_spline(curve,t-.001))).normalized()
		var s:=tangent.cross(Vector3.BACK)
		if s.length_squared()<.01:s=tangent.cross(Vector3.UP)
		s=s.normalized()
		var f:=s.cross(tangent).normalized()
		for j in sides:
			var a:=TAU*j/sides+t*.14
			var n:=s*cos(a)+f*sin(a)
			var r:=maxf(.0008,p.w)*(1.+.068*cos(j*2.18+t*3.4))
			points.append(_xyz(p)+r*(s*cos(a)+f*sin(a)*deep))
			var l:=clampf(.38+.60*n.dot(LIGHT)+.055*cos(j*3.1+t*8.4),.13,.95)
			var tip:=.11*pow(t,2.) if deep>.8 else .02
			var shine:=ink.lerp(Color("78a17b"),.21*l*l+tip*.20)
			var q:=.67+.68*l + .05*sin(t*8.+j*1.5)
			tones.append(Color(shine.r*q,shine.g*q,shine.b*q,1.))
	for i in rows:
		for j in sides:
			var a:=i*sides+j
			var c:=i*sides+(j+1)%sides
			var d:=c+sides
			var e:=a+sides
			if faceted:
				var tone:=tones[a].lerp(tones[c],.49).lerp(tones[d],.17)
				b.flat(points[a],points[c],points[d],tone.darkened(.08+.066*sin(j*6.64+i*.43)))
				b.flat(points[a],points[d],points[e],tone.lightened(.033+.033*sin(j*3.73+i*.315)))
			else:
				b.tri(points[a],points[c],points[d],tones[a],tones[c],tones[d])
				b.tri(points[a],points[d],points[e],tones[a],tones[d],tones[e])
	for j in sides:
		var k:=(j+1)%sides
		b.flat(points[j],_xyz(curve[0]),points[k],ink.darkened(.31))
		b.flat(points[rows*sides+k],_xyz(curve.back()),points[rows*sides+j],ink)

static func _crag(b:Batch,o:Vector3,r:Vector3,ink:Color,lean:float=0.,lobes:int=10,twist:float=.0)->void:
	var rows:=[Vector2(.18,-1.0),Vector2(.72,-.67),Vector2(1.0,-.16),Vector2(.85,.49),Vector2(.39,.87),Vector2(.08,1.)]
	var ps:=PackedVector3Array()
	for j in rows.size():
		for i in lobes:
			var a:=TAU*i/lobes+twist+.107*(j%2)
			var shape:Vector2=rows[j]
			var ridge:=1.+.11*sin(i*3.0+j*.8)+.08*cos(i*1.8-j*1.4)
			var p:=Vector3(cos(a)*r.x*shape.x*ridge+lean*shape.y*r.x,
				r.y*shape.y,sin(a)*r.z*shape.x*ridge)
			ps.append(o+p)
	for j in rows.size()-1:
		for i in lobes:
			var a:=j*lobes+i
			var c:=j*lobes+(i+1)%lobes
			var d:=c+lobes
			var e:=a+lobes
			var tone:=clampf(.44+((ps[a]+ps[d])*.50-o).normalized().dot(LIGHT)*.47,.10,.95)
			var shade:=ink.darkened(.39).lerp(ink.lightened(.36),tone)
			b.flat(ps[a],ps[c],ps[d],shade.darkened(.043*sin(a*4.51)))
			b.flat(ps[a],ps[d],ps[e],shade.lightened(.094*sin(a*1.8)))
	for i in lobes:
		var g:=(rows.size()-1)*lobes
		var k:=(i+1)%lobes
		b.flat(o+Vector3(0,-r.y,0),ps[i],ps[k],ink.darkened(.38))
		b.flat(o+Vector3(lean*r.x,r.y,0),ps[g+k],ps[g+i],ink.lightened(.25))

static func _eye(b:Batch,sign_side:float,y:float,w:float,z:float,layer:int)->void:
	var cy:=y
	var s:=sign_side
	var outline:=PackedVector3Array([Vector3(s*.027,cy-.012,z+.038),Vector3(s*.074,cy+.014,z+.026),Vector3(s*(.078+w*.68),cy+.049,z-.016),Vector3(s*(.079+w),cy+.048,z-.032),Vector3(s*(.073+w*.67),cy+.010,z-.009),Vector3(s*.080,cy-.024,z+.025)])
	if layer==0:
		var center:=Vector3(s*.089,cy+.010,z+.010)
		for i in outline.size():
			var a:=outline[i]
			var e:=outline[(i+1)%outline.size()]
			var edge:=center+(a-center)*1.27
			var right:=center+(e-center)*1.27
			b.flat(center,edge,right,Color("101e24"))
		return
	var c:=Vector3(s*.083,cy+.009,z+.065)
	for j in outline.size():
		b.tri(c,outline[j]+Vector3(0,0,.017),outline[(j+1)%outline.size()]+Vector3(0,0,.018),Color("c5ffab"),Color("64d87a"),EYE)

static func _shield(b:Batch,center:Vector3,edge:PackedVector3Array,ink:Color,depth:float)->void:
	# Raised bones are terraced into a volumetric shield, not flat decals.
	var apex:=center+Vector3(-.019,.031,depth)
	var a_back:=center-Vector3(.009,.008,depth*.37)
	for j in edge.size():
		var k:=(j+1)%edge.size()
		var a:=edge[j]
		var c:=edge[k]
		var far:=a.lerp(a_back,.19)-Vector3(0,.006,depth*.60)
		var next:=c.lerp(a_back,.19)-Vector3(0,.006,depth*.60)
		var cut:=a.lerp(apex,.31)+Vector3(0,.005,.010)
		var rise:=c.lerp(apex,.31)+Vector3(0,.005,.010)
		var tone:=ink.lerp(ink.lightened(.20),.44+.48*cos(j*.82))
		b.flat(a,far,next,tone.darkened(.32))
		b.flat(a,next,c,tone.darkened(.20))
		b.flat(a,c,cut,tone.darkened(.07+.03*sin(j*4.7)))
		b.flat(c,rise,cut,tone)
		b.tri(cut,rise,apex,tone,tone.lightened(.10),tone.lightened(.11))
		b.flat(far,a_back,next,tone.darkened(.41))

static func _face(p:Node3D,body:Batch,trim:Batch,king:bool)->void:
	var psize:=1.19 if king else 1.03
	var y:=1.033 if king else 1.032
	var cr:=.216 if king else .182
	_crag(body,Vector3(0,y+.021,.004),Vector3(cr,.220,.166),SLATE.lerp(REEF,.26),0.,12)
	_crag(body,Vector3(0,y-.116,.099),Vector3(.147*psize,.137,.115),DARK.lerp(TENTACLE_A,.75),0.,12,.39)
	var horn:=.20 if king else .183
	var outline:=PackedVector3Array([
		Vector3(-horn,y+.074,.107),Vector3(-horn*1.03,y+.188,.056),
		Vector3(-horn*.65,y+.289,.039),Vector3(-horn*.27,y+.250,.103),
		Vector3(0,y+.312,.094),Vector3(horn*.31,y+.261,.085),
		Vector3(horn*.70,y+.282,.029),Vector3(horn,y+.191,.049),Vector3(horn*.98,y+.073,.121),
		Vector3(horn*.57,y+.086,.159),Vector3(0,y+.046,.180),Vector3(-horn*.58,y+.084,.154)])
	_shield(body,Vector3(0,y+.154,.116),outline,Color("33564a") if king else Color("384c43"),.093)
	# Broken, aged-gold insets sit along the forehead's face, not as horns.
	for s:float in [-1.,1.]:
		_tube(trim,[_pt(s*.031,y+.271,.132,.0028),_pt(s*.054,y+.243,.166,.0033),_pt(s*.091,y+.235,.169,.0038),
			_pt(s*.125,y+.214,.141,.0041),_pt(s*.148,y+.186,.115,.0018)],Color("938358"),5,.48)
		if king:
			# Short jaw-behind ridges sweep sideways; no bull silhouette.
			_tube(body,[_pt(s*.168,y+.108,.026,.043),_pt(s*.219,y+.165,.010,.041),
				_pt(s*.250,y+.220,-.019,.023),_pt(s*.263,y+.241,-.032,.0024)],Color("25483f"),8,.66,true)
	_tube(trim,[_pt(0,y+.261,.187,.0031),_pt(-.027,y+.216,.208,.0038),_pt(0,y+.182,.223,.0038),
		_pt(.027,y+.216,.208,.0038),_pt(0,y+.261,.187,.0031)],Color("a1915c"),5,.52)
	var light:=Batch.new()
	for s:float in [-1.,1.]:
		var brow:=PackedVector3Array([
			Vector3(s*.014,y+.035,.229),Vector3(s*.068,y+.106,.246),Vector3(s*.139*psize,y+.121,.176),
			Vector3(s*.197*psize,y+.092,.115),Vector3(s*.203*psize,y+.045,.130),
			Vector3(s*.106*psize,y+.045,.212),Vector3(s*.050,y-.003,.250)])
		var eyey:=y-.010
		_eye(body,s,eyey,.094*psize,.180,0)
		_shield(body,Vector3(s*.091,y+.058,.176),brow,Color("42685a") if king else Color("41584d"),.081)
		_eye(light,s,eyey,.092*psize,.189,1)
		var cheek:=PackedVector3Array([Vector3(s*.086,y-.055,.202),Vector3(s*.167*psize,y+.006,.166),
			Vector3(s*.206*psize,y-.070,.095),Vector3(s*.179*psize,y-.156,.127),Vector3(s*.138*psize,y-.139,.188),
			Vector3(s*.099,y-.114,.218)])
		_shield(body,Vector3(s*.152,y-.065,.132),cheek,Color("2d5246"),.073)
		_tube(body,[_pt(s*.169*psize,y-.157,.122,.027),_pt(s*.218*psize,y-.070,.076,.046),_pt(s*.209*psize,y+.003,.039,.021),_pt(s*.257*psize,y+.037,.005,.003)],Color("1a4539"),8,.65)
	_tube(body,[_pt(0,y-.091,.249,.020),_pt(0,y-.005,.256,.021),_pt(0,y+.057,.229,.033),_pt(0,y+.126,.227,.022),_pt(0,y+.175,.208,.008)],Color("44685a"),8,.61)
	light.attach(p,"StreamEmeraldEyes",_glow(),true)


static func _wing_tip(s:float,i:int,king:bool)->Vector3:
	var spread:=PackedVector3Array([
		Vector3(.406,.567,-.086),Vector3(.535,.495,-.094),Vector3(.634,.329,-.080),Vector3(.714,.111,-.070),
		Vector3(.705,-.086,-.050),Vector3(.637,-.333,-.022),Vector3(.523,-.641,.027)])
	if not king:
		spread=PackedVector3Array([
			Vector3(.176,.558,-.071),Vector3(.242,.493,-.074),Vector3(.286,.350,-.062),
			Vector3(.297,.180,-.071),Vector3(.276,.038,-.060),Vector3(.223,-.103,-.023),Vector3(.173,-.278,.003)])
	var p:=spread[i]
	p.x*=s
	return p

static func _film_ink(king:bool,t:float,w:float,panel:int,edge:bool=false)->Color:
	var fan:=float(panel)/5.
	var fold:=sin(PI*w)
	var deep:=Color("111f23")
	var forest:=Color("224139") if king else Color("213e35")
	var jade:=Color("557d49") if king else Color("3b6945")
	var light:=clampf((.55+fan*.29)*exp(-pow((t-.72)/.34,2.))*(.30+.70*fold),0.,1.)
	var tone:=deep.lerp(forest,.43+.52*t).lerp(jade,light*.91)
	tone=tone.darkened(.12*cos(w*PI)+.045*sin(t*22.+panel*1.7))
	if edge:tone=tone.lightened(.028)
	return tone


static func _wing_axis(s:float,i:int,t:float,king:bool)->Vector3:
	var v:=_wing_tip(s,i,king)
	var wing_back:=.028*cos(i*.6)
	var shoulder:=Vector3(s*.005,-.015,.009)
	var q:=Vector3(v.x*.52+s*.026,v.y*.44+.069,-.11+wing_back)
	if i==0: q.y=v.y*.56+.060
	return shoulder*(1.-t)*(1.-t)+q*2.*t*(1.-t)+v*t*t

static func _wing_surface(s:float,j:int,t:float,w:float,king:bool)->Vector3:
	var a:=_wing_axis(s,j,t,king)
	var b:=_wing_axis(s,j+1,t,king)
	var v:=a.lerp(b,w)
	var scoop:=sin(w*PI)*pow(t,.69)
	v.x-=s*scoop*(.064 if king else .049)
	v.y-=(.020+.027*float(j)/6.)*scoop
	v.z-=.069*pow(sin(w*PI),.91)*sin(t*PI*.92)
	return v

static func _wing(parent:Pulse,s:float,king:bool,m:Material)->void:
	var joint:=Node3D.new()
	joint.name="StreamWingLeft" if s<0. else "StreamWingRight"
	joint.position=Vector3(s*(.178 if king else .150),.850 if king else .814,-.086)
	parent.add_child(joint)
	parent.fins.append(joint)
	var ribs:=Batch.new()
	var film:=Batch.new()
	var crest:=Batch.new()
	for j in 7:
		var vtx:Array[Vector4]=[]
		for k in 8:
			var t:=float(k)/7.
			var at:=_wing_axis(s,j,t,king)
			var r:=lerpf(.021 if king else .017,.0021,t)
			if j==0:r*=1.54
			elif j%2!=0:r*=.63
			vtx.append(_pt(at.x,at.y,at.z,r))
		_tube(ribs,vtx,Color("172e33").lerp(Color("2f5249"),.31+.14*sin(j)),7,.75,true)
		if j==6:continue
		var rg:=13
		var row:=5
		for ni in rg:
			var t:=float(ni)/rg
			var u:=float(ni+1)/rg
			for wi in row:
				var a:=float(wi)/row
				var c:=float(wi+1)/row
				var p1:=_wing_surface(s,j,t,a,king)
				var p2:=_wing_surface(s,j,u,a,king)
				var p3:=_wing_surface(s,j,u,c,king)
				var p4:=_wing_surface(s,j,t,c,king)
				var c1:=_film_ink(king,t,a,j)
				var c2:=_film_ink(king,u,a,j)
				var c3:=_film_ink(king,u,c,j)
				var c4:=_film_ink(king,t,c,j,true)
				film.tri(p1,p2,p3,c1,c2,c3)
				film.tri(p1,p3,p4,c1,c3,c4)
		if j in [0,3]:
			var v1:=_wing_surface(s,j,.57,.23,king)+Vector3(0,0,.008)
			var v2:=_wing_surface(s,j,.76,.54,king)+Vector3(0,0,.006)
			var v3:=_wing_surface(s,j,.87,.65,king)+Vector3(0,0,.009)
			_tube(crest,[_pt(v1.x,v1.y,v1.z,.0036),_pt(v2.x,v2.y,v2.z,.0028),_pt(v3.x,v3.y,v3.z,.0007)],Color("3f7354"),5)
	var seam:Array[Vector4]=[]
	for j in 6:
		for k in 3:
			var w:=float(k)/3.
			var q:=_wing_surface(s,j,1.,w,king)
			seam.append(_pt(q.x,q.y,q.z,lerpf(.017,.009,float(j*3+k)/18.)))
	var end:=_wing_tip(s,6,king)
	seam.append(_pt(end.x,end.y,end.z,.0013))
	_tube(ribs,seam,Color("203f3a"),7,.68,true)
	ribs.attach(joint,"StreamWingSpars",m,false)
	film.attach(joint,"StreamWingMembrane",m,true)
	crest.attach(joint,"StreamWingVenation",m,true)

static func _sucker(b:Batch,o:Vector3,r:float,ink:Color)->void:
	# The cup is dished into its real extrusion rather than a disk sticker.
	for i in 8:
		var a:=i*TAU/8.0
		var e:=(i+1)*TAU/8.0
		var u:=Vector3(cos(a),sin(a)*.80,.0)
		var v:=Vector3(cos(e),sin(e)*.80,.0)
		var q:=o+u*r
		var w:=o+v*r
		var q1:=o+u*r*.54+Vector3(0,0,r*.24)
		var w1:=o+v*r*.54+Vector3(0,0,r*.24)
		b.flat(q,w,q1,ink)
		b.flat(w,w1,q1,ink.lightened(.1))
		b.flat(q1,w1,o+Vector3(0,0,-r*.06),ink.darkened(.47))

static func _fronds(root:Pulse,king:bool,m:Material)->void:
	# A braided S-beard cascades into the grip, instead of short straight whiskers.
	for i in 8:
		var s:float=-1. if i%2==0 else 1.
		var k:=int(i/2.)
		var fan:=float(k)/3.0
		var phase:=cos(i*3.93)*.025
		var start:=Vector3(s*(.032+.040*k),(.940 if king else .917)+.006*k,.244-.027*k)
		var trail:=(.880 if king else .806)-.096*k
		var rw:=(.082 if king else .066)*(1.-.091*k)
		var shift:=(.105 if king else .095)+.047*k
		var offset:=(.28 if i%4<2 else -.45)
		var c:Array[Vector4]=[
			_pt(0.,.003,0.,rw*.78),
			_pt(s*(-.037+.004*k),-trail*.177,.028,rw),
			_pt(s*(.001+.032*k),-trail*.352,.057+.013*offset,rw*.85),
			_pt(s*shift*.90,-trail*.545,.038-.025*offset,rw*.72),
			_pt(s*(shift*.71-.014),-trail*.727,.070+.031*offset,rw*.53),
			_pt(s*(shift*.15-.032),-trail*.843,.085+.005*offset,rw*.42),
			_pt(s*(shift*.34-.024),-trail*.950,.101+.007*offset,rw*.27),
			_pt(s*(shift*.73-.041+phase),-trail+.009*k,.125,.0024)]
		for j in c.size():
			c[j].z-=fan*.047
		var pivot:=Node3D.new()
		pivot.name="StreamTentacle%02d"%(i+1)
		pivot.position=start
		root.add_child(pivot)
		root.whips.append(pivot)
		root.sites.append(start)
		var b:=Batch.new()
		var cups:=Batch.new()
		var ink:=TENTACLE_A.lerp(TENTACLE_B,.39+.27*sin(i*1.4))
		if king: ink=ink.lerp(Color("246c52"),.18+.12*cos(i*4.8))
		_tube(b,c,ink,9,.84,true)
		if i in [0,1,2,5]:
			var trace:Array[Vector4]=[]
			for a in 16:
				var t:=lerpf(.136,.91,float(a)/15.)
				var x:=_spline(c,t)
				var e:=_xyz(x)+Vector3(-s*x.w*.50,.001,x.w*.69)
				trace.append(_pt(e.x,e.y,e.z,.0031*sin(PI*float(a)/15.)+.0010))
			_tube(cups,trace,Color("5d8654") if i<2 else Color("7e7546"),5,.62)
		for n in 11:
			var t:=lerpf(.24,.91,float(n)/10.)
			var v:=_spline(c,t)
			var q:=_xyz(v)+Vector3(s*v.w*.40,.0001,v.w*.81)
			_sucker(cups,q,v.w*.36,Color("476b50").lerp(Color("7b8553"),float(n)/10.))
			var a:=q+Vector3(-.004,.004,v.w*.19)
			var d:=q+Vector3(-.002,.006,v.w*.18)
			_tube(cups,[_pt(a.x,a.y,a.z,.0018),_pt(d.x,d.y,d.z,.0010)],Color("7aa877"),4)
		b.attach(pivot,"StreamTentacleFlesh",m,i>=2)
		cups.attach(pivot,"StreamTentacleCupRecesses",m,true)


static func _arm(b:Batch,trim:Batch,s:float)->void:
	# From shoulder to outward elbow and raised palm, the silhouette stays
	# broad. Clockwise right/left variation breaks a hanging symmetric pose.
	var off:=.019 if s<0. else -.016
	var push:=.023 if s>0. else .004
	_tube(b,[_pt(s*.16,.831+off,-.031,.126),_pt(s*.287,.828+off,.010,.137),
		_pt(s*.416,.752+off,.066,.124),_pt(s*.519,.651+off,.139,.112),
		_pt(s*.570,.576+off,.231+push,.092),_pt(s*.566,.535+off,.292+push,.073),
		_pt(s*.570,.503+off,.304+push,.074)],Color("214f44"),8,.78,true)
	# Overlapping tapered armour scales read as one carved elbow and shoulder.
	var plate0:=PackedVector3Array([Vector3(s*.195,.847+off,.119),Vector3(s*.260,.911+off,.086),
		Vector3(s*.387,.913+off,.054),Vector3(s*.466,.843+off,.020),Vector3(s*.477,.767+off,.057),
		Vector3(s*.401,.759+off,.125),Vector3(s*.326,.798+off,.174),Vector3(s*.256,.794+off,.163)])
	_shield(b,Vector3(s*.333,.835+off,.124),plate0,Color("2f5c4e"),.076)
	var plate1:=PackedVector3Array([Vector3(s*.401,.781+off,.113),Vector3(s*.473,.782+off,.090),
		Vector3(s*.551,.716+off,.096),Vector3(s*.570,.647+off,.140),Vector3(s*.530,.613+off,.199),
		Vector3(s*.452,.644+off,.194),Vector3(s*.415,.709+off,.187)])
	_shield(b,Vector3(s*.488,.706+off,.166),plate1,Color("284b41"),.075)
	var plate2:=PackedVector3Array([Vector3(s*.495,.675+off,.195),Vector3(s*.553,.695+off,.176),
		Vector3(s*.616,.638+off,.200),Vector3(s*.631,.572+off,.271+push),Vector3(s*.584,.536+off,.320+push),
		Vector3(s*.524,.552+off,.301+push),Vector3(s*.483,.610+off,.253)])
	_shield(b,Vector3(s*.558,.606+off,.257+push),plate2,Color("315f52"),.061)
	_tube(trim,[_pt(s*.251,.895+off,.110,.0050),_pt(s*.331,.887+off,.158,.0071),
		_pt(s*.407,.855+off,.147,.0068),_pt(s*.455,.803+off,.118,.0012)],Color("928050"),6,.55)
	_tube(trim,[_pt(s*.470,.674+off,.211,.0056),_pt(s*.513,.629+off,.265,.0071),
		_pt(s*.563,.596+off,.333+push,.0069),_pt(s*.609,.592+off,.299+push,.0051)],Color("9b8750"),6,.62)
	_tube(trim,[_pt(s*.510,.550+off,.308+push,.0062),_pt(s*.550,.521+off,.356+push,.0069),
		_pt(s*.598,.519+off,.371+push,.0069),_pt(s*.636,.541+off,.331+push,.002)],Color("746946"),6,.55)
	_shield(b,Vector3(s*.574,.508+off,.306+push),PackedVector3Array([
		Vector3(s*.504,.535+off,.301+push),Vector3(s*.554,.565+off,.317+push),
		Vector3(s*.629,.547+off,.314+push),Vector3(s*.658,.486+off,.315+push),
		Vector3(s*.598,.457+off,.340+push),Vector3(s*.524,.460+off,.328+push)]),Color("2a5547"),.055)
	# Spread forefingers grip empty space; knuckles follow the palm fan and
	# the double bends turn the aged black talons back towards the core.
	for j in 4:
		var x:=.503+.039*j
		var y:=.478+off+.011*cos(j*1.43)
		var z:=.325+push-.006*absf(j-2.)
		var open:=(float(j)-1.41)*.022
		var len:=.086+.016*sin(j*1.60)
		_tube(b,[_pt(s*x,y,z,.031),_pt(s*(x+open),y-.030,z+.031,.031),
			_pt(s*(x+open*1.22),y-len*.63,z+.059,.022),_pt(s*(x+open*.68-.024),y-len*.82,z+.077,.013)],Color("2d5846"),7,.78,true)
		_tube(b,[_pt(s*(x+open),y-len*.57,z+.064,.020),_pt(s*(x+open*.70-.011),y-len*.79,z+.094,.016),
			_pt(s*(x+open*.31-.033),y-len*.91,z+.096,.011),_pt(s*(x-.057),y-len*.83,z+.096,.001)],Color("445545"),7,.69,true)
		_tube(trim,[_pt(s*x,y-.008,z+.027,.0030),_pt(s*(x+open*.86),y-.034,z+.053,.0041),
			_pt(s*(x+open*1.17),y-.051,z+.067,.0010)],Color("8b7b51"),5,.67)
	_tube(b,[_pt(s*.543,.515+off,.302+push,.036),_pt(s*.478,.512+off,.353+push,.034),
		_pt(s*.447,.476+off,.373+push,.022),_pt(s*.463,.433+off,.392+push,.013),
		_pt(s*.499,.419+off,.408+push,.002)],Color("315d4a"),8,.81,true)


static func _helmed(p:Pulse,king:bool,mat:Material)->void:
	var body:=Batch.new()
	var trim:=Batch.new()
	# Thick ancient upper torso with pronounced chest taper and a narrow seat.
	_tube(body,[_pt(0.,-.012,0.,.079),_pt(.007,.075,-.005,.079),_pt(.027,.229,.017,.093),
		_pt(-.021,.438,-.020,.142 if king else .094),_pt(-.022,.627,-.028,.226 if king else .128),
		_pt(.004,.798,-.032,.258 if king else .149),_pt(0.,.958,-.032,.134),_pt(0.,1.086,-.048,.070)],
			Color("1a3631"),14,.79)
	for s:float in [-1.,1.]:
		var n:=.172 if king else .113
		_shield(body,Vector3(s*n,.724,.107),PackedVector3Array([
			Vector3(s*.042,.814,.150),Vector3(s*(n+.025),.891,.076),Vector3(s*(n+.109),.806,.028),
			Vector3(s*(n+.075),.663,.089),Vector3(s*(n+.012),.612,.133),Vector3(s*.036,.660,.166)]),
			Color("305548") if king else Color("2a4a40"),.106)
		for j in (4 if king else 3):
			var yy:=.526-.092*j
			var x:=n*.64-.012*j
			_tube(body,[_pt(s*.029,yy-.023,.061,.045),_pt(s*x,yy-.008,.083,.048),
				_pt(s*(x+.038),yy+.061,.075,.035),_pt(s*(x+.064),yy+.086,.043,.003)],Color("234b40"),8,.80)
		_tube(body,[_pt(s*.028,.020,.032,.040),_pt(s*.102,.111,.075,.056),_pt(s*.150,.212,.121,.059),
			_pt(s*.095,.314,.169,.045),_pt(s*.032,.344,.190,.022),_pt(s*.018,.411,.190,.003)],Color("204d3d"),10,.84)
		_tube(trim,[_pt(s*.057,.074,.097,.004),_pt(s*.110,.127,.136,.005),_pt(s*.132,.211,.165,.0042),
			_pt(s*.090,.284,.204,.0029)],Color("887c47"),5,.61)
		if king: _arm(body,trim,s)
	_face(p,body,trim,king)
	body.attach(p,"StreamSovereignCarvedBody",mat,false)
	trim.attach(p,"StreamSovereignInsets",mat,true)


# +30 only: separate paired leviathan wings. The layers are in real depth and
# the broad contact envelope is never obtained by scaling the host body.
static func _leviathan_bone(id:int,t:float,side:float)->Vector3:
	var bars:Array[Vector4]=[]
	match id:
		0: bars=[_pt(.000,.002,.011,0),_pt(.169,.257,-.068,0),_pt(.389,.563,-.082,0),_pt(.604,.738,-.116,0),_pt(.728,.753,-.075,0)]
		1: bars=[_pt(.014,.004,.008,0),_pt(.305,.338,-.062,0),_pt(.612,.569,-.109,0),_pt(.916,.648,-.134,0),_pt(1.075,.522,-.102,0)]
		2: bars=[_pt(.023,-.007,.019,0),_pt(.297,.252,-.080,0),_pt(.646,.462,-.101,0),_pt(1.088,.407,-.138,0),_pt(1.339,.215,-.119,0)]
		3: bars=[_pt(.038,-.023,.028,0),_pt(.337,.275,-.074,0),_pt(.719,.300,-.144,0),_pt(1.194,.135,-.113,0),_pt(1.399,-.062,-.051,0)]
		4: bars=[_pt(.059,-.033,.037,0),_pt(.315,.118,-.075,0),_pt(.717,.100,-.094,0),_pt(1.249,-.213,-.088,0),_pt(1.183,-.718,.066,0)]
		5: bars=[_pt(.080,-.043,.041,0),_pt(.296,.028,-.034,0),_pt(.558,-.096,-.028,0),_pt(.731,-.237,-.042,0),_pt(.776,-.438,.033,0)]
	var p:=_xyz(_spline(bars,t))
	p.x*=side
	# Opposite sides differ by a subtle underwater twist, not size:
	# they still leave the same real attachment and no gap at the shoulder.
	p.z+=.028*side*sin(t*PI)*(.58+.075*id)
	p.y+=.017*side*sin(t*PI*.93)*(float(id)-1.3)/3.4
	return p

static func _leviathan_skin(i:int,t:float,s:float,side:float,front:float)->Vector3:
	var a:=_leviathan_bone(i,t,side)
	var b:=_leviathan_bone(i+1,t,side)
	var f:=sin(s*PI)
	var c:=a.lerp(b,s)
	var withdrawal:=f*pow(t,3.1)
	var inset:float=.055+float(i)*.018
	if i==4: inset=.22
	c.x-=side*withdrawal*inset
	c.y+=withdrawal*(.043+.028*float(i)) + .014*f*sin(t*PI)
	c.z-=f*(.120+.010*i)*sin(PI*t*.89)*(.53+.47*sin(PI*t*.65))
	# Tapered cross section: thick where it hangs off the bones, nearly sharp
	# at the scallop rim. This also holds when the camera sees the rear face.
	var body:=.007+.021*sin(t*PI*.92)*(1.-.45*f)
	c.z+=front*body*.51
	return c

static func _leviathan_lacquer(i:int,t:float,s:float,back:bool)->Color:
	var rib:=pow(absf(cos(s*PI)),2.4)
	var sheet:=sin(s*PI)
	var reach:=clampf(t,0.,1.)
	var gain:=pow(sin(PI*reach*.80),.68)
	var vent:=.16+.75*gain*sheet*(.64+.062*i)
	var phosphor:=.14*exp(-pow((t-.75)/.22,2.))*(.62+.38*sheet)
	var shadow:=Color("101c24")
	var sea:=Color("1c4138")
	var green:=Color("4a794f")
	var jade:=Color("70a85c")
	var pigment:=shadow.lerp(sea,maxf(.21,.62*reach-.21*rib))
	pigment=pigment.lerp(green,vent).lerp(jade,phosphor)
	var bands:=.030*sin(s*9.2+t*23.+sin(t*12.+i)*.99)+.012*sin(t*39.-s*31.+i*.26)
	pigment=pigment.darkened(.093*rib+bands+.10*pow(t,5.)+(.12 if back else .0))
	return pigment

static func _leviathan_wing(owner:Pulse,side:float,mat:Material)->void:
	var bank:=Node3D.new()
	bank.name="StreamWingLeft" if side<0. else "StreamWingRight"
	bank.position=Vector3(side*.171,.814,-.112)
	bank.set_meta("stream_leviathan",true)
	owner.add_child(bank)
	owner.fins.append(bank)
	var spars:=Batch.new()
	var membranes:=Batch.new()
	var lace:=Batch.new()
	# Two actual layers join round the edge; a wing casting edge-on shadows
	# still has a closed surface rather than a plane or sprite.
	const SPAN:=24
	const CROSS:=14
	for i in 5:
		for slice in SPAN:
			var t:=float(slice)/SPAN
			var u:=float(slice+1)/SPAN
			for j in CROSS:
				var a:=float(j)/CROSS
				var b:=float(j+1)/CROSS
				for front:float in [-1.,1.]:
					var p1:=_leviathan_skin(i,t,a,side,front)
					var p2:=_leviathan_skin(i,u,a,side,front)
					var p3:=_leviathan_skin(i,u,b,side,front)
					var p4:=_leviathan_skin(i,t,b,side,front)
					var c1:=_leviathan_lacquer(i,t,a,front<0.)
					var c2:=_leviathan_lacquer(i,u,a,front<0.)
					var c3:=_leviathan_lacquer(i,u,b,front<0.)
					var c4:=_leviathan_lacquer(i,t,b,front<0.)
					membranes.tri(p1,p2,p3,c1,c2,c3)
					membranes.tri(p1,p3,p4,c1,c3,c4)
		for e in CROSS:
			var a:=float(e)/CROSS
			var b:=float(e+1)/CROSS
			var ax:=_leviathan_skin(i,1.,a,side,1.)
			var bx:=_leviathan_skin(i,1.,b,side,1.)
			var cx:=_leviathan_skin(i,1.,b,side,-1.)
			var dx:=_leviathan_skin(i,1.,a,side,-1.)
			membranes.flat(ax,bx,cx,Color("18332e"))
			membranes.flat(ax,cx,dx,Color("18332e"))
		for end:float in [0.,1.]:
			if (i!=0 or end!=0.) and (i!=4 or end!=1.): continue
			for j in SPAN:
				var t:=float(j)/SPAN
				var u:=float(j+1)/SPAN
				var a:=_leviathan_skin(i,t,end,side,1.)
				var b:=_leviathan_skin(i,u,end,side,1.)
				var c:=_leviathan_skin(i,u,end,side,-1.)
				var d:=_leviathan_skin(i,t,end,side,-1.)
				membranes.flat(a,b,c,Color("172a2b"))
				membranes.flat(a,c,d,Color("172a2b"))
	for i in 6:
		var trace:Array[Vector4]=[]
		for j in 14:
			var u:=float(j)/13.
			var p:=_leviathan_bone(i,u,side)
			p.z+=.019
			var base:= (.046 if i==0 else (.027 if i in [2,4] else .020))
			var r:=lerpf(base,.006 if i<4 else .0019,pow(u,.72))
			if i==0:
				r*=1.+.23*exp(-pow((u-.85)/.145,2.))
			trace.append(_pt(p.x,p.y,p.z,r))
		_tube(spars,trace,Color("234144") if i==0 else Color("294643"),7,.73,true)
		if i==0:
			# Traces in the weathered leading knuckle are used sparingly.
			var gold:Array[Vector4]=[]
			for j in 7:
				var u:=lerpf(.55,.90,float(j)/6.)
				var p:=_leviathan_bone(i,u,side)+Vector3(-side*.011,.002,.041)
				gold.append(_pt(p.x,p.y,p.z,.0026+.001*sin(PI*float(j)/6.)))
			_tube(lace,gold,Color("636043"),5,.56)
	var outer:Array[Vector4]=[]
	for i in 5:
		for k in 8:
			var w:=float(k)/8.
			var p:=_leviathan_skin(i,1.,w,side,.38)
			var r:=lerpf(.015,.0045,(float(i)+w)/5.)
			outer.append(_pt(p.x,p.y,p.z,r))
	var tip:=_leviathan_bone(5,1.,side)
	outer.append(_pt(tip.x,tip.y,tip.z,.0012))
	_tube(spars,outer,Color("203934"),6,.68,true)
	for i in [1,2,4]:
		var rami:Array[Vector4]=[]
		for j in 7:
			var f:=float(j)/6.
			var p:=_leviathan_skin(i,lerpf(.35,.81,f),.21+.28*f,side,1.)+Vector3(0,0,.0027)
			rami.append(_pt(p.x,p.y,p.z,.0025*sin(PI*f)+.0006))
		_tube(lace,rami,Color("476e54"),5,.57)
	# Outer fins remain real for camera fit and animation, but the hammer
	# hits the unchanged sovereign body rather than a flapping skin edge.
	spars.attach(bank,"StreamWingSpars",mat,true)
	membranes.attach(bank,"StreamWingMembrane",mat,true)
	lace.attach(bank,"StreamWingVenation",mat,true)


static func build(root:Node3D,level:int)->void:
	if level!=27 and level!=30:return
	var p:=Pulse.new()
	p.king=level==30
	p.name="StreamAbyssSovereign%d"%level
	root.add_child(p)
	var m:=_mat()
	if p.king:
		_leviathan_wing(p,-1.,m)
		_leviathan_wing(p,1.,m)
	else:
		_wing(p,-1.,p.king,m)
		_wing(p,1.,p.king,m)
	_helmed(p,p.king,m)
	_fronds(p,p.king,m)
	if p.king:
		var rune:=Marker3D.new()
		rune.name="StreamRuneAnchor"
		rune.position=Vector3(0.,1.021,-.202)
		rune.set_meta("stream_rune_radius",.53)
		rune.set_meta("stream_rune_height_ratio",.78)
		p.add_child(rune)
	p.pose(0.)

static func animate(root:Node3D,time:float)->void:
	if root is Pulse:
		(root as Pulse).elapsed=time
		(root as Pulse).pose(time)
