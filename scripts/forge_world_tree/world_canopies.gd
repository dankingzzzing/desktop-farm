extends RefCounted
## Native geometry for World Tree +24 to +30. Local +Y points above hilt, +Z front.
const BARK:=Color("604534")
const TIP:=Color("806146")
const ROOT:=Color("38483b")
const LEAVES:=[Color("214f43"),Color("31764c"),Color("4e9153"),Color("79a850"),Color("9bb85c"),Color("a8ce60")]
const SUN:=Vector3(-.24,.58,.80)

class Batch:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	func tri(a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color)->void:
		vertices.append(a);vertices.append(b);vertices.append(c)
		colors.append(ca);colors.append(cb);colors.append(cc)
	func face(a:Vector3,b:Vector3,c:Vector3,ink:Color)->void:
		tri(a,b,c,ink,ink,ink)
	func mount(p:Node3D,label:String,mat:Material,deco:bool)->MeshInstance3D:
		var arr:=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=vertices
		arr[Mesh.ARRAY_COLOR]=colors
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		mesh.surface_set_material(0,mat)
		var n:=MeshInstance3D.new()
		n.name=label
		n.mesh=mesh
		if deco:
			n.set_meta("forge_decoration",true)
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(n)
		return n

static func _material()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func _p(x:float,y:float,z:float,r:float)->Vector4: return Vector4(x,y,z,r)
static func _v(p:Vector4)->Vector3: return Vector3(p.x,p.y,p.z)
static func _at(path:Array[Vector4],u:float)->Vector4:
	var x:=clampf(u,0.,1.)*(path.size()-1)
	var j:=mini(int(x),path.size()-2)
	var t:=x-j
	var a:=path[maxi(0,j-1)]
	var b:=path[j]
	var c:=path[j+1]
	var d:=path[mini(j+2,path.size()-1)]
	return (2.*b+(c-a)*t+(2.*a-5.*b+4.*c-d)*t*t+(-a+3.*b-3.*c+d)*t*t*t)*.5

static func _frame(path:Array[Vector4],t:float)->Basis:
	var axis:=(_v(_at(path,t+.001))-_v(_at(path,t-.001))).normalized()
	var cross:=axis.cross(Vector3.BACK)
	if cross.length_squared()<.0001: cross=axis.cross(Vector3.RIGHT)
	cross=cross.normalized()
	return Basis(cross,axis,cross.cross(axis).normalized())

static func _bark(b:Batch,path:Array[Vector4],ink:Color,n:int=9)->void:
	var count:=(path.size()-1)*5
	var vtx:=PackedVector3Array()
	var tint:=PackedColorArray()
	var phase:float=path[0].x*2.9+path[path.size()-1].y
	for j in count+1:
		var t:=float(j)/count
		var v:=_at(path,t)
		var f:=_frame(path,t)
		for k in n:
			var angle:=k*TAU/n+.12*sin(t*6.+phase)+t*.17
			var radial:=f.x*cos(angle)+f.z*sin(angle)
			var r:=maxf(v.w,.001)*(.99+.102*sin(k*2.91+phase)+.025*cos(t*18.+k))
			var light:=.81+.58*maxf(radial.dot(SUN),-.42)+.08*sin(k*2.+phase)
			var col:=ink*light
			col.a=1.
			vtx.append(_v(v)+radial*r)
			tint.append(col)
	for i in count:
		for j in n:
			var a:=i*n+j
			var c:=i*n+(j+1)%n
			var d:=c+n
			var e:=a+n
			b.tri(vtx[a],vtx[c],vtx[d],tint[a],tint[c],tint[d])
			b.tri(vtx[a],vtx[d],vtx[e],tint[a],tint[d],tint[e])
	for j in n:
		var k:=(j+1)%n
		b.face(_v(path[0]),vtx[j],vtx[k],ink)
		b.face(_v(path[path.size()-1]),vtx[count*n+k],vtx[count*n+j],ink.lightened(.14))

static func _marker(p:Node3D,label:String,pos:Vector3)->Marker3D:
	var m:=Marker3D.new()
	m.name=label
	m.position=pos
	p.add_child(m)
	return m

static func _branch(p:Node3D,b:Batch,v:Batch,path:Array[Vector4],ink:Color,id:int=-1)->void:
	_bark(b,path,ink)
	if id<0: return
	var g:=Node3D.new()
	g.name="WTLifePath%02d"%id
	p.add_child(g)
	for s:float in [-1.,1.]:
		var trench:Array[Vector4]=[]
		var lamp:Array[Vector4]=[]
		for j in 13:
			var f:=float(j)/12.
			var t:=lerpf(.10,.92,f)
			var point:=_at(path,t)
			var base:=_frame(path,t)
			var c:=.23*sin(t*10.+id*.71)
			var unit:=base.z*s*cos(c)+base.x*sin(c)
			var q:=_v(point)+unit*point.w*.993
			var radius:=minf(point.w*.15,.013)*(.22+.78*sin(f*PI))
			trench.append(_p(q.x,q.y,q.z,radius))
			q+=unit*radius*.57
			lamp.append(_p(q.x,q.y,q.z,radius*.57))
			if s>0.:
				_marker(g,"WTLifeP_%02d"%j,q+unit*(radius*.91+.004))
		_bark(v,trench,Color("1d5047"),5)
		_bark(v,lamp,Color("69c5a0") if id<4 else Color("529479"),5)

static func _rounded_leaf(b:Batch,base:Vector3,span:Vector3,w:float,ink:Color,roll:float)->void:
	var axis:=span.normalized()
	var side:=Vector3.BACK.cross(axis)
	if side.length_squared()<.001: side=Vector3.RIGHT
	side=side.normalized().rotated(axis,roll)
	var n:=axis.cross(side)
	var cross:=span*.48
	var leaf:=PackedVector3Array([base,
		base+span*.20+side*w*.66+n*.01,
		base+span*.53+side*w,
		base+span*.81+side*w*.78-n*.007,
		base+span+side*w*.14-n*.005,
		base+span*.96-side*w*.40,
		base+span*.75-side*w*.88,
		base+span*.43-side*w*.93+n*.005,
		base+span*.17-side*w*.50])
	var ridge:=base+cross+n*(.012+w*.31)
	var underside:=base+cross-n*(.004+w*.09)
	for k in leaf.size():
		var j:=(k+1)%leaf.size()
		var facet:=ink.darkened(.14 if k>=4 else .055)
		if k in [2,3,4]: facet=facet.lightened(.13)
		b.tri(leaf[k],leaf[j],ridge,facet,facet,ink.lightened(.10))
		b.face(leaf[j],leaf[k],underside,facet.darkened(.20))

static func _leaf_lobe(b:Batch,o:Vector3,size:Vector3,axis:float,tone:Color,tile:float,sides:int=9)->void:
	# Interleaved tiers are individually cut in depth; the exterior is an
	# irregular stepped dome rather than stacked spheres or paper panels.
	var rings:=PackedVector2Array([Vector2(.28,-.66),Vector2(.78,-.49),Vector2(1.,-.10),Vector2(.86,.41),Vector2(.43,.83)])
	var rows:=rings.size()
	var verts:=PackedVector3Array()
	for j in rows:
		for k in sides:
			var a:=k*TAU/sides+.12*(j%2)+tile
			var ridge:=1.+.15*sin(a*3.+tile)+.10*cos(a*5.-tile)+.052*sin(k*5.1+j)
			var p:=Vector3(size.x*cos(a)*ridge*rings[j].x,size.y*(rings[j].y+.083*sin(a*2.+tile)),size.z*sin(a)*ridge*rings[j].x)
			verts.append(o+Vector3(p.x*cos(axis)-p.y*sin(axis),p.y*cos(axis)+p.x*sin(axis),p.z))
	for j in rows-1:
		for k in sides:
			var i:=j*sides+k
			var u:=j*sides+(k+1)%sides
			var a:=verts[i]
			var c:=verts[u]
			var d:=verts[u+sides]
			var e:=verts[i+sides]
			var q:=(a+c+d+e)*.25-o
			var form:=clampf(.41+.49*q.y/size.y+.17*q.z/size.z-.095*q.x/size.x,0.,1.)
			var ink:=tone.darkened(.40).lerp(tone.lightened(.23),form)
			var m:=maxf(.0,sin(i*6.82+tile))*.14
			b.face(a,c,d,ink.darkened(m))
			b.face(a,d,e,ink.lightened(.04+m*.70))
	for k in sides:
		var e:=(rows-1)*sides+k
		var n:=(rows-1)*sides+(k+1)%sides
		var cap:=o+Vector3(-.11*size.x,size.y*.96,.09*size.z)
		b.face(verts[e],verts[n],cap,tone.lightened(.20+sin(k*2.6)*.055))
		b.face(verts[k],o-Vector3(0,.67*size.y,0),verts[(k+1)%sides],tone.darkened(.43))

static func _tufts(b:Batch,leaves_body:Batch,leaves:Batch,pts:Array[Vector3],scale:float,dense:bool,seed:int)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed
	var stage:=seed%100
	var arms:=6 if dense else 4
	for i in pts.size():
		var p:=pts[i]
		var sign_x:=signf(p.x)
		var high:=clampf((p.y-.82)/.53,0.,1.)
		var odd:=sin(i*2.412)
		var radius:=.093 if stage==24 else (.109 if stage==27 else .128)
		var r:=radius*(.87+.20*high+.14*odd)
		var top:=stage==24 and p.y>1.155
		var center:=p+Vector3(sign_x*r*(.26 if top else .08),r*(.44 if stage==24 else .55),-r*.33)
		if stage==30 and p.y<1.29 and absf(p.x)>.41 and absf(p.x)<.61:
			# Step the low pads back behind the existing pendant windows.
			center.z-=r*.51
		var rz:=r*(1.02 if stage==24 else 1.24)
		var rx:=r*(1.39 if top else (1.10 if stage==27 else 1.16))
		var ry:=r*(.66 if top else (.81 if stage==27 else .82))
		var inner:=top and absf(p.x)<.25
		if inner:
			# Preserve a true central opening all the way through both crowns.
			rx=minf(rx,(absf(center.x)-.045)*.81)
		var tint:Color=Color("234d3e").lerp(Color("638848"),.57+.32*odd)
		if stage==30:
			tint=Color("1d4035").lerp(Color("698d46"),.31+.45*high+.16*odd)
		_leaf_lobe(leaves_body,center,Vector3(rx,ry,rz),sign_x*odd*.115,tint,odd*.60)
		# Broader secondary pads give diffuse volume on the rear and breakup on
		# the lower face without hiding the existing golden fruit or its stem.
		var secondary:=center+Vector3(-sign_x*r*(.28 if inner else .47),r*.24,-rz*.49)
		var offset_x:=r*.79
		if inner:
			offset_x=minf(offset_x,(absf(secondary.x)-.048)*.79)
		_leaf_lobe(leaves,secondary,Vector3(maxf(.025,offset_x),r*.58,rz*.80),
			-.17*odd,tint.darkened(.12),odd+.73,8)
		if dense:
			var behind:=center+Vector3(r*.21*odd,r*(.49 if stage==30 else .32),-r*.99)
			_leaf_lobe(leaves,behind,Vector3(r*.82,r*.65,rz*.69),.10*odd,tint.lightened(.09+.065*high),odd+1.44,7)
			if stage==30:
				var edge:=center+Vector3(r*.42*odd,r*.51,r*.63)
				_leaf_lobe(leaves,edge,Vector3(r*.78,r*.76,rz*.65),.13*odd,tint.lerp(Color("838e4d"),.28+.27*high),odd+.24,7)
		# Independent round leaves form overlapping shingles over the canopy, not
		# disconnected chips around the edge. Vary length, tint and facing.
		var covers:=13 if stage==24 else (17 if stage==27 else 22)
		for k in covers:
			var h:=float(k)/float(covers-1)
			var th:=k*2.399963+.42*odd
			var ring:=.77+.12*cos(h*PI)
			var face_z:=sin(th)
			var o:=center+Vector3(cos(th)*rx*ring,ry*(.10+.67*h),face_z*rz*ring)
			o+=Vector3(.006*odd,0,r*.17*signf(face_z))
			var dt:=Vector3(cos(th)*.50,.21+.48*h+rng.randf_range(-.36,.28),face_z*.72).normalized()
			var length:=r*rng.randf_range(.67,1.05)
			var wide:=r*rng.randf_range(.265,.40)
			var d:=dt*length
			if inner and (absf(o.x+d.x)-wide)<.039:
				d.x=sign_x*maxf(.004,absf(d.x)*.6)
			var green:=Color("365e43").lerp(Color("88ae55"),clampf(.19+.64*h+rng.randf_range(-.25,.35),0.,1.))
			if h>.52 and (k%4==0 or (stage==30 and k%7==1)):
				green=green.lerp(Color("d2bc6b") if stage==30 else Color("b6bf62"),.65 if stage==30 else .47)
			if stage==30 and h<.37: green=green.lerp(Color("285444"),.44)
			if face_z<0.:green=green.darkened(.1)
			_rounded_leaf(leaves,o,d,wide,green,rng.randf_range(-.53,.64))
		# A few larger leafy tips beyond the lobe break the outline and show
		# backlighting at gameplay distance, with protected fruit gaps below.
		for j in arms:
			var a:=j*TAU/arms+.35*sin(i*2.12)
			var spread:=Vector3(.72*cos(a),.37+.55*sin(a),sin(a*.8+j*.53)*.69)*(r*.69)
			var end:=center+spread
			if j<2: _bark(b,[_p(p.x,p.y,p.z,.0074*scale),_p(end.x,end.y,end.z,.0018)],TIP,5)
			for k in 2:
				var theta:=a+(k-.5)*.72+rng.randf_range(-.29,.30)
				var zdir:=(.50 if k%2==0 else -.61)
				var o:=center+spread*float(k+1)*.43+Vector3(0,r*.21,float(k-1)*rz*.47)
				var d:=Vector3(cos(theta),sin(theta)*.74,zdir).normalized()*(r*rng.randf_range(.79,1.14))
				var wide:=r*rng.randf_range(.25,.34)
				if inner and absf(o.x+d.x)-wide<.041:
					d.x=sign_x*maxf(.004,absf(d.x)*.58)
				var sw:=clampi(rng.randi_range(2,5)-int(o.z<-.07),0,5)
				var ink:Color=LEAVES[sw]
				_rounded_leaf(leaves,o,d,wide,ink.lerp(tint,.29),rng.randf_range(-.58,.60))


static func _amber(b:Batch,s:float,fruit:bool)->void:
	var n:=7 if fruit else 8
	var h:= -s*.86 if fruit else 0.
	var profile:=[Vector2(.003,-1.08),Vector2(.55,-.77),Vector2(.97,-.20),Vector2(.80,.45),Vector2(.003,1.)]
	for i in profile.size()-1:
		var l:Vector2=profile[i]*s
		var r:Vector2=profile[i+1]*s
		for j in n:
			var a:=j*TAU/n+.15
			var e:=(j+1)*TAU/n+.15
			var v1:=Vector3(l.x*cos(a),l.y+h,l.x*sin(a)*.79)
			var v2:=Vector3(l.x*cos(e),l.y+h,l.x*sin(e)*.79)
			var v3:=Vector3(r.x*cos(e),r.y+h,r.x*sin(e)*.79)
			var v4:=Vector3(r.x*cos(a),r.y+h,r.x*sin(a)*.79)
			var tone:=clampf(.35+.30*sin(a+.68)+.14*i,0.,1.)
			var c:=Color("b0631a").lerp(Color("ffd253"),tone)
			var hot:=c.lerp(Color("fff0a1"),.59 if j%3==1 and i>0 else .18)
			b.tri(v1,v2,v3,c,c,hot)
			b.tri(v1,v3,v4,c,hot,hot)

static func _seed(root:Node3D,wood:Batch,at:Vector3,top:Vector3,r:float,m:Material)->void:
	var q:=Vector3(at.x,at.y+r*.85,at.z)
	var mid:=(q+top)*.5+Vector3(.008,0,0)
	_bark(wood,[_p(top.x,top.y,top.z,.013),_p(mid.x,mid.y,mid.z,.008),_p(q.x,q.y,q.z,.004)],TIP,6)
	var node:=_marker(root,"WorldTreeSeedSocket",at)
	var a:=Batch.new()
	_amber(a,r,false)
	a.mount(node,"FacetedAmberWorldSeed",m,true)

static func _fruit(group:Node3D,wood:Batch,anchors:Array[Vector3],m:Material,last:bool)->void:
	for k in anchors.size():
		var a:=anchors[k]
		var s:=a+Vector3(.012*sin(k*2.72),-.043-.008*cos(k*4.7),.014)
		_bark(wood,[_p(a.x,a.y,a.z,.009),_p(s.x,s.y,s.z,.004)],TIP,5)
		var sock:=_marker(group,"FruitSocket%02d"%k,s)
		var rad:=.028+.007*(.5+.5*sin(k*1.92))
		if last: rad*=1.13
		sock.set_meta("wt_fruit_length",rad*.88)
		var fruit:=Batch.new()
		_amber(fruit,rad,true)
		fruit.mount(sock,"HangingAmberFruit",m,true)
static func _roots(p:Node3D,b:Batch,v:Batch,last:bool)->void:
	var r:=.098 if last else .073
	_bark(b,[_p(0,-.015,0,r),_p(-.029,.083,.012,r*1.04),_p(-.041,.221,.019,r*.78),_p(-.018,.300,-.006,r*.51)],ROOT.lerp(BARK,.41),11)
	var count:=6 if last else 3
	for i in count:
		var a:=i*TAU/count+.36
		var x:=cos(a)*(.43 if last else .19)
		var z:=sin(a)*(.19 if last else .081)
		var y:=.153+.075*sin(i*2.224)
		var path:Array[Vector4]=[_p(0,.027,0,r*.80),_p(x*.24,.069,z*.40,r*.67),_p(x*.63,.087+y*.26,z*.79,r*.42),_p(x,y,z,.004)]
		_branch(p,b,v,path,BARK.lerp(ROOT,.50+.22*sin(a)),4+i if last and i<3 else -1)

static func _arch24(p:Node3D,b:Batch,v:Batch,bulk:Batch,l:Batch,fruit:Node3D,m:Material)->void:
	_roots(p,b,v,false)
	_branch(p,b,v,[
		_p(0,.016,.012,.053),_p(.127,.159,.031,.060),_p(.096,.317,.079,.071),
		_p(-.176,.484,.060,.071),_p(-.318,.675,.017,.064),_p(-.354,.877,-.014,.057),
		_p(-.240,1.077,-.027,.041),_p(-.077,1.204,.008,.031),_p(.042,1.229,.041,.010)
	],BARK,0)
	_branch(p,b,v,[
		_p(.010,.025,-.010,.047),_p(-.136,.159,-.024,.059),_p(-.086,.317,-.059,.064),
		_p(.107,.411,-.055,.061),_p(.305,.597,-.029,.061),_p(.340,.817,.011,.054),
		_p(.282,1.036,.040,.043),_p(.125,1.166,.037,.032),_p(-.016,1.207,.014,.011)
	],BARK.lightened(.08),1)
	_bark(b,[_p(-.295,.692,-.025,.029),_p(-.450,.735,-.052,.023),_p(-.457,.858,-.026,.006)],TIP)
	_bark(b,[_p(-.290,.975,.006,.031),_p(-.428,1.023,.018,.026),_p(-.507,1.098,.020,.005)],TIP)
	_bark(b,[_p(.308,.660,.015,.031),_p(.433,.732,.024,.022),_p(.475,.812,.037,.006)],TIP)
	_bark(b,[_p(.256,1.078,-.019,.026),_p(.333,1.165,-.029,.022),_p(.409,1.226,-.040,.007)],TIP)
	_bark(b,[_p(-.074,1.198,.020,.027),_p(-.178,1.248,-.027,.016),_p(-.224,1.293,-.040,.004)],TIP)
	# Separate hanging cloud canopies: two horizontal layered pads, open in the middle.
	_bark(b,[_p(-.241,1.078,-.027,.020),_p(-.302,1.189,-.029,.016),_p(-.383,1.233,-.018,.004)],TIP)
	_bark(b,[_p(.285,1.018,.033,.020),_p(.251,1.153,.009,.014),_p(.231,1.221,-.006,.004)],TIP)
	_tufts(b,bulk,l,[Vector3(-.450,.794,-.029),Vector3(-.499,1.084,.020),Vector3(-.318,1.052,.020),
		Vector3(-.381,1.206,-.025),Vector3(-.291,1.256,-.039),Vector3(-.209,1.269,-.015),Vector3(-.128,1.225,.019),
		Vector3(.145,1.183,-.027),Vector3(.234,1.226,.001),Vector3(.328,1.239,-.025),Vector3(.415,1.205,-.039),
		Vector3(.455,.780,.034),Vector3(.365,.920,-.035)],.77,false,7124)
	_seed(p,b,Vector3(0,.725,.036),Vector3(-.045,1.208,.024),.095,m)
	_fruit(fruit,b,[Vector3(-.444,.803,-.025),Vector3(.414,1.220,-.035)],m,false)
	_marker(p,"WTLeafEmitter00",Vector3(-.513,1.080,.031))
	_marker(p,"WTLeafEmitter01",Vector3(.419,1.205,-.028))
	_marker(p,"WTLeafEmitter02",Vector3(.475,.805,.039))

static func _grove_pad(solid:Batch, leaves:Batch,c:Vector3,pad:Vector3,seed:int,warmth:float)->void:
	# Compact shadow hulls tie each shelf together. Hundreds of small leaves sit
	# across its real concave/convex surface, replacing the old chunky caps.
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed*20+1917
	var leaf_ink:=Color("234f38").lerp(Color("436943"),rng.randf_range(.16,.82))
	var step_x:=rng.randf_range(-.040,.039)
	_leaf_lobe(solid,c,pad,.09*sin(seed),leaf_ink,-.21*cos(seed),8)
	var under:=c+Vector3(step_x,-pad.y*.23,-pad.z*.16)
	_leaf_lobe(leaves,under,pad*Vector3(.87,.85,.87),-.05*cos(seed),leaf_ink.darkened(.18),.25,7)
	var count:=43 if warmth>.30 else 36
	for j in count:
		var h:=float(j)/float(count-1)
		var phi:=j*2.399963+seed*.19
		var t:=lerpf(-.42,.96,h)
		var hoop:=sqrt(maxf(.0,1.-t*t))
		var cu:=cos(phi)
		var su:=sin(phi)
		var o:=c+Vector3(pad.x*cu*hoop,pad.y*t,pad.z*su*hoop)
		var n:=Vector3(cu*hoop,t,su*hoop).normalized()
		o+=n*rng.randf_range(.006,.024)
		var q:=Vector3(.62*cu+rng.randf_range(-.65,.65),.26+t*.22+rng.randf_range(-.49,.53),.55*su+rng.randf_range(-.58,.58))
		var d:=q.normalized()*rng.randf_range(.030,.061)*(.97+.13*warmth)
		var w:=rng.randf_range(.010,.025)
		var tone:=clampf(.34+h*.49+rng.randf_range(-.20,.23),0.,1.)
		var green:=Color("28513b").lerp(Color("83a34b"),tone)
		if rng.randf()<warmth*(.16+.30*h):
			green=Color("87913c").lerp(Color("d1b252"),rng.randf_range(.21,.82))
		if t<.10: green=green.darkened(.12)
		_rounded_leaf(leaves,o,d,w,green,rng.randf_range(-.70,.73))
	# On the leading edge a thinner, tightly staggered layer shows round leaves
	# from normal forge distance and breaks up the outline against a plain sky.
	for j in 17:
		var wv:=float(j)/16.
		var a:=TAU*wv+seed*.27
		var face:=1. if j%2==0 else -1.
		var o:=c+Vector3(cos(a)*pad.x*.80,sin(a)*pad.y*.82,face*(pad.z*.71+rng.randf_range(-.008,.015)))
		var q:=Vector3(.75*cos(a),.70*sin(a)+.26,face*rng.randf_range(.18,.56)).normalized()
		var col:=Color("376247").lerp(Color("8ca44d"),rng.randf_range(.38,.86))
		if j%4==0 and warmth>.30: col=col.lerp(Color("c5a74d"),.48)
		_rounded_leaf(leaves,o,q*rng.randf_range(.033,.057),rng.randf_range(.010,.025),col,rng.randf_range(-.51,.58))

static func _shelves(bulk:Batch,leaves:Batch,pts:Array[Vector3],pad:Vector3,seed:int,warmth:float)->void:
	for j in pts.size():
		var at:=pts[j]
		var s:=pad*Vector3(.91+.18*sin(j*1.163),.92+.12*cos(j*2.78),.94+.10*sin(j*2.7))
		_grove_pad(bulk,leaves,at,s,seed+j*17,warmth)

static func _fruit27(p:Node3D,b:Batch,v:Batch,bulk:Batch,l:Batch,fruit:Node3D,m:Material)->void:
	_roots(p,b,v,false)
	# The braid is compact like a growing tree trunk, not an empty oval.
	_branch(p,b,v,[
		_p(-.008,-.010,-.008,.078),_p(-.043,.235,.003,.079),_p(.015,.449,-.009,.061),
		_p(.026,.672,-.014,.059),_p(-.017,.885,-.044,.052),_p(.018,1.128,-.079,.038),
		_p(.052,1.324,-.083,.007)
	],BARK.lightened(.05),0)
	_branch(p,b,v,[
		_p(.023,.032,.027,.046),_p(.051,.232,.045,.047),_p(-.035,.423,.043,.041),
		_p(-.024,.624,.057,.034),_p(-.129,.803,.024,.036),_p(-.264,.992,-.011,.034),
		_p(-.396,1.147,-.051,.022),_p(-.543,1.219,-.059,.004)
	],ROOT.lerp(BARK,.56),1)
	_branch(p,b,v,[
		_p(-.036,.045,.051,.044),_p(-.066,.229,.023,.046),_p(.043,.460,.037,.037),
		_p(.092,.646,.044,.034),_p(.161,.841,.001,.034),_p(.312,1.009,-.026,.032),
		_p(.430,1.126,-.068,.026),_p(.551,1.161,-.069,.004)
	],BARK.darkened(.16),2)
	_bark(b,[_p(-.027,.478,-.011,.041),_p(-.220,.622,-.028,.036),_p(-.410,.731,-.037,.027),_p(-.577,.784,-.019,.007)],TIP)
	_bark(b,[_p(.120,.675,.025,.032),_p(.224,.736,.057,.029),_p(.430,.765,.049,.027),_p(.593,.835,.031,.005)],TIP.darkened(.07))
	_bark(b,[_p(-.059,.831,-.038,.025),_p(-.247,.920,-.108,.023),_p(-.440,1.103,-.141,.021),_p(-.528,1.115,-.129,.004)],ROOT.lerp(BARK,.6))
	_bark(b,[_p(.005,.923,-.026,.023),_p(.107,1.041,.057,.024),_p(.237,1.191,.081,.015),_p(.396,1.265,.103,.003)],TIP)
	_bark(b,[_p(.037,.712,-.044,.032),_p(.168,.844,-.122,.026),_p(.352,.950,-.144,.022),_p(.515,.968,-.137,.005)],ROOT.lerp(BARK,.48))
	_shelves(bulk,l,[
		Vector3(-.532,1.165,-.027),Vector3(-.445,1.214,-.098),Vector3(-.337,1.244,.038),
		Vector3(-.226,1.275,-.025),Vector3(-.106,1.298,-.110),Vector3(.029,1.313,.008),
		Vector3(.153,1.286,-.074),Vector3(.257,1.271,.055),Vector3(.372,1.242,-.011),
		Vector3(.475,1.216,-.072),Vector3(.545,1.172,.035),Vector3(-.251,1.184,.114),Vector3(.141,1.203,.121)
	],Vector3(.132,.079,.114),400,.13)
	_shelves(bulk,l,[
		Vector3(-.564,.801,-.040),Vector3(-.467,.837,.010),Vector3(-.362,.851,-.044),Vector3(-.275,.835,.074),
		Vector3(-.414,.921,-.119),Vector3(.259,.858,-.090),Vector3(.339,.835,.069),
		Vector3(.449,.839,-.009),Vector3(.553,.837,-.046),Vector3(.466,.927,-.131)
	],Vector3(.124,.074,.122),773,.18)
	_shelves(bulk,l,[Vector3(-.459,.973,-.128),Vector3(-.330,1.071,.073),Vector3(-.266,1.030,-.057),
		Vector3(.349,1.012,.073),Vector3(.464,.995,-.142)
	],Vector3(.101,.061,.083),218,.13)
	# Gold focal seed fronts the tight braid, while the lower flank pendants
	# hang below rather than being embedded inside the new mid crown.
	_seed(p,b,Vector3(0,.749,.147),Vector3(.052,.911,.120),.081,m)
	_fruit(fruit,b,[Vector3(-.468,.800,.101),Vector3(-.273,.792,.141),
		Vector3(.313,.817,.146),Vector3(.507,.802,.098),Vector3(.411,1.180,.134)],m,false)
	_marker(p,"WTLeafEmitter00",Vector3(-.572,.835,.116))
	_marker(p,"WTLeafEmitter01",Vector3(.584,.889,.111))
	_marker(p,"WTLeafEmitter02",Vector3(.440,1.283,.118))

static func _king30(p:Node3D,b:Batch,v:Batch,bulk:Batch,l:Batch,fruit:Node3D,m:Material)->void:
	_roots(p,b,v,true)
	_branch(p,b,v,[
		_p(-.018,.018,-.024,.089),_p(-.050,.217,-.034,.078),_p(-.019,.402,-.031,.073),
		_p(.028,.607,-.045,.077),_p(.015,.800,-.027,.061),_p(-.017,1.021,-.079,.050),
		_p(.047,1.198,-.074,.036),_p(.029,1.397,-.052,.008)
	],BARK,0)
	_branch(p,b,v,[
		_p(.040,.020,.049,.052),_p(.066,.225,.047,.053),_p(-.064,.385,.061,.046),
		_p(-.091,.554,.086,.044),_p(-.133,.729,.056,.031),_p(-.297,.876,.077,.034),
		_p(-.557,1.056,.052,.026),_p(-.699,1.121,.025,.006)
	],ROOT.lerp(BARK,.47),1)
	_branch(p,b,v,[
		_p(-.048,.020,.052,.053),_p(-.070,.201,.022,.055),_p(.053,.388,.079,.049),
		_p(.106,.591,.076,.043),_p(.116,.764,.063,.038),_p(.326,.935,.073,.032),
		_p(.537,1.060,.101,.023),_p(.700,1.123,.075,.004)
	],BARK.lightened(.046),2)
	_branch(p,b,v,[
		_p(-.027,.130,.004,.040),_p(.093,.350,.015,.045),_p(.072,.547,.002,.038),
		_p(-.071,.724,.042,.033),_p(-.121,.902,.001,.031),_p(-.251,1.124,-.034,.018),_p(-.375,1.261,-.029,.004)
	],ROOT.lerp(BARK,.54),3)
	_bark(b,[_p(-.039,.366,-.012,.041),_p(-.236,.515,.047,.041),
		_p(-.446,.646,.031,.035),_p(-.636,.687,.036,.024),_p(-.763,.722,.046,.008)],TIP)
	_bark(b,[_p(.040,.475,-.019,.047),_p(.265,.600,.011,.040),
		_p(.472,.731,.068,.031),_p(.670,.756,.085,.026),_p(.779,.793,.076,.006)],TIP)
	_bark(b,[_p(-.013,.654,-.049,.040),_p(-.265,.786,-.120,.032),
		_p(-.453,.902,-.184,.026),_p(-.645,.947,-.141,.005)],ROOT.lerp(BARK,.55))
	_bark(b,[_p(.071,.710,-.047,.036),_p(.227,.795,-.123,.035),
		_p(.459,.926,-.159,.026),_p(.677,.980,-.148,.005)],ROOT.lerp(BARK,.52))
	_bark(b,[_p(.017,1.009,-.048,.028),_p(.172,1.164,.045,.024),_p(.343,1.260,.063,.023),_p(.476,1.285,.064,.005)],TIP)
	_bark(b,[_p(-.018,1.060,-.075,.031),_p(-.187,1.217,-.146,.024),_p(-.351,1.284,-.155,.016),_p(-.494,1.289,-.095,.004)],TIP)
	_shelves(bulk,l,[
		Vector3(-.467,1.249,-.107),Vector3(-.367,1.289,.040),Vector3(-.242,1.321,-.097),
		Vector3(-.155,1.271,.100),Vector3(-.123,1.341,-.062),Vector3(.000,1.358,.060),
		Vector3(.104,1.320,-.104),Vector3(.183,1.300,.117),Vector3(.238,1.335,-.041),
		Vector3(.365,1.288,.048),Vector3(.459,1.249,-.068)
	],Vector3(.129,.079,.131),602,.81)
	_shelves(bulk,l,[Vector3(-.426,1.194,-.059),Vector3(-.265,1.188,.095),
		Vector3(.291,1.209,.098),Vector3(.499,1.194,-.018)
	],Vector3(.107,.064,.101),521,.62)
	_shelves(bulk,l,[
		Vector3(-.696,1.090,-.006),Vector3(-.568,1.135,.038),Vector3(-.509,1.100,-.107),
		Vector3(-.390,1.094,.125),Vector3(-.311,1.160,-.171),Vector3(-.205,1.080,.045),
		Vector3(-.092,1.151,-.061),Vector3(.028,1.095,.095),Vector3(.139,1.154,-.108),
		Vector3(.240,1.104,.137),Vector3(.382,1.149,-.122),Vector3(.488,1.121,.127),
		Vector3(.561,1.118,-.047),Vector3(.690,1.110,.058)
	],Vector3(.133,.092,.121),918,.68)
	_shelves(bulk,l,[Vector3(-.561,.951,.071),Vector3(.539,.990,.071)],Vector3(.109,.064,.087),301,.47)
	_shelves(bulk,l,[
		Vector3(-.753,.743,-.024),Vector3(-.635,.780,.019),Vector3(-.514,.791,-.083),
		Vector3(-.423,.825,.091),Vector3(-.315,.879,-.065),Vector3(-.199,.900,.036),
		Vector3(.027,.923,-.115),Vector3(.189,.884,.063),Vector3(.315,.870,-.091),
		Vector3(.416,.858,.110),Vector3(.539,.833,-.068),Vector3(.661,.839,.060),Vector3(.760,.816,-.027)
	],Vector3(.137,.097,.130),330,.45)
	# The lowest understory is braced against the outer branches, offset to
	# the rear so the gold pendants remain readable over a dark leafy backdrop.
	_shelves(bulk,l,[Vector3(-.714,.645,-.082),Vector3(-.572,.665,-.050),Vector3(-.424,.693,-.057),
		Vector3(.433,.720,-.045),Vector3(.575,.701,-.072),Vector3(.704,.676,-.076)
	],Vector3(.120,.085,.093),213,.28)
	# The seed is a foreground focal gem; retain the palm-side seed gap under
	# the front lower foliage with six front pendants and two rear ones.
	_seed(p,b,Vector3(0,.747,.192),Vector3(.015,.883,.121),.094,m)
	_fruit(fruit,b,[
		Vector3(-.668,.729,.102),Vector3(-.520,.777,.130),Vector3(-.307,.847,.148),
		Vector3(.294,.853,.148),Vector3(.522,.819,.137),Vector3(.648,.781,.128),
		Vector3(-.498,.852,-.145),Vector3(.529,.905,-.164)
	],m,true)
	_marker(p,"WTLeafEmitter00",Vector3(-.771,.830,.140))
	_marker(p,"WTLeafEmitter01",Vector3(.780,.901,.147))
	_marker(p,"WTLeafEmitter02",Vector3(.492,1.245,.158))


static func build(root:Node3D,level:int)->void:
	if level not in [24,27,30]: return
	var model:=Node3D.new()
	model.name="WorldTreeCanopy%d"%level
	root.add_child(model)
	var fruit:=Node3D.new()
	fruit.name="WorldTreeFruitSockets"
	model.add_child(fruit)
	var branch:=Batch.new()
	var sap:=Batch.new()
	var bulk:=Batch.new()
	var leaves:=Batch.new()
	var m:=_material()
	match level:
		24: _arch24(model,branch,sap,bulk,leaves,fruit,m)
		27: _fruit27(model,branch,sap,bulk,leaves,fruit,m)
		30: _king30(model,branch,sap,bulk,leaves,fruit,m)
	branch.mount(model,"InterwovenHeartwood",m,false)
	sap.mount(model,"TealBarkVeins",m,true)
	var wind:=Node3D.new()
	wind.name="UpperCanopyWindRig"
	wind.set_meta("wt_wind",true)
	model.add_child(wind)
	bulk.mount(wind,"PrimaryCrownVolume",m,false)
	leaves.mount(wind,"UpperCanopyLeaves",m,true)
