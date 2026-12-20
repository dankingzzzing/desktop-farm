extends RefCounted
## Original silhouettes for the three fictional elemental crops. Local metres;
## the garden supplies the pose, stage and its saved tint. No game RNG here.
const Craft:=preload("res://scripts/mesh_craft.gd")
const UP:=Vector3.UP
const STEM_PEPPER:=Color("52754a")
const STEM_MINT:=Color("4d826b")
const STEM_BELL:=Color("547471")

static func build(key:String,detailed:bool,_giant:bool,stage:int) -> Array:
	var c:=Craft.new()
	var form:=clampi(stage,1,3)
	match key:
		"ember_pepper":_pepper(c,detailed,form)
		"dew_mint":_mint(c,detailed,form)
		"wind_bell":_bells(c,detailed,form)
	return c.surfaces()

static func _triangle(mesh:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ua:Vector2,ub:Vector2,uc:Vector2) -> void:
	# Godot triangle winding is clockwise viewed from the front.
	var face:=(c-a).cross(b-a)
	if face.length_squared()<1e-16:return
	var normal:=face.normalized()
	mesh.set_normal(normal);mesh.set_uv(ua);mesh.add_vertex(a)
	mesh.set_normal(normal);mesh.set_uv(ub);mesh.add_vertex(b)
	mesh.set_normal(normal);mesh.set_uv(uc);mesh.add_vertex(c)

static func _strip(c:Craft,paths:Array[Vector3],sides:Array[Vector3],widths:Array[float],segments:int,label:String,color:Color) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(paths.size()-1):
		for j in segments:
			var points:Array[Vector3]=[]
			var uvs:Array[Vector2]=[]
			for ix:Vector2i in [Vector2i(j,k),Vector2i(j,k+1),Vector2i(j+1,k+1),Vector2i(j+1,k)]:
				var theta:=TAU*ix.x/segments
				var right:=sides[ix.y]
				var tangent:Vector3=paths[mini(paths.size()-1,ix.y+1)]-paths[maxi(0,ix.y-1)]
				var crossup:=right.cross(tangent.normalized()).normalized()
				var p:=paths[ix.y]+(right*cos(theta)+crossup*sin(theta))*widths[ix.y]
				points.append(p)
				uvs.append(Vector2(float(ix.x)/segments,float(ix.y)/(paths.size()-1)))
			_triangle(st,points[0],points[2],points[1],uvs[0],uvs[2],uvs[1])
			_triangle(st,points[0],points[3],points[2],uvs[0],uvs[3],uvs[2])
	var mesh:=st.commit()
	if mesh!=null:c.add(mesh,Transform3D.IDENTITY,label,color)

static func _tube(c:Craft,shape:Array[Vector2],start:Vector3,down:Vector3,side:Vector3,rings:int,label:String,color:Color, scallop:=false) -> void:
	# The bell uses a continuous section, outer surface → lip → inner surface.
	# Keep a fixed frame while it folds inside so the mouth never gets capped.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wing:=side.normalized()
	var other:=wing.cross(down).normalized()
	for k in range(shape.size()-1):
		for j in rings:
			var p:Array[Vector3]=[]
			var uv:Array[Vector2]=[]
			for ix:Vector2i in [Vector2i(j,k),Vector2i(j,k+1),Vector2i(j+1,k+1),Vector2i(j+1,k)]:
				var a:=TAU*ix.x/rings
				var tip:=cos(5.0*a) if scallop and ix.y in [3,4,5] else 0.
				var profile:=shape[ix.y]
				p.append(start+down*(profile.y+.010*tip)+(wing*cos(a)+other*sin(a))*(profile.x+.005*tip))
				uv.append(Vector2(float(ix.x)/rings,float(ix.y)/(shape.size()-1)))
			_triangle(st,p[0],p[2],p[1],uv[0],uv[2],uv[1])
			_triangle(st,p[0],p[3],p[2],uv[0],uv[3],uv[2])
	c.add(st.commit(),Transform3D.IDENTITY,label,color)

static func _pepper(c:Craft,detail:bool,stage:int) -> void:
	# Branching canopy with asymmetric pendant, tapered peppers. The only
	# produce material is the ripe pod itself, preserving the saved tint.
	var stemkey:="MAT_EmberPepper_stem"
	var sections:=7 if detail else 5
	var lh:=.46 if stage==1 else (.53 if stage==2 else .58)
	var fork:=Vector3(.015,lh*.46,-.017)
	c.rod(Vector3.ZERO,fork,.015,stemkey,STEM_PEPPER,.011,sections)
	c.rod(fork,Vector3(-.046,lh,.026),.011,stemkey,STEM_PEPPER,.0055,sections)
	for j in (4 if stage==3 else 3):
		var phi:=.62+float(j)*2.33
		var d:=Vector3(cos(phi),0,sin(phi))
		var start:=Vector3(0.,lh*(.43+j*.115),0.)
		var bend:=start+d*(.077+j*.006)+UP*.065
		var tip:=start+d*(.156 if j!=3 else .128)+UP*.095
		c.rod(start,bend,.009,stemkey,STEM_PEPPER,.006,sections)
		c.rod(bend,tip,.006,stemkey,STEM_PEPPER,.0035,sections)
		for side:float in [-1.,1.]:
			var wing:=d.rotated(UP,side*(.83+j*.08))
			var at:=bend if side<0 else tip
			var leafend:=at+wing*(.155-j*.012)+UP*(-.028 if side<0 else .022)
			c.leaf(at,at+wing*.083+UP*.077,leafend,.036-j*.002,"MAT_EmberPepper_leaf",Color("5a874c"),side*.41)
		if stage==1:
			if j>1:continue
			var p:=tip+d*.024-UP*.019
			c.rod(tip,p,.004,stemkey,STEM_PEPPER,.003,5)
			for k in 5:
				var ray:=Vector3(cos(k*TAU/5.),0,sin(k*TAU/5.))*.036
				c.leaf(p,p+ray*.56+UP*.011,p+ray-UP*.006,.011,"MAT_Pepper_flower",Color("f4ead3"))
			c.egg(p+UP*.006,Vector3(.022,.015,.022),"MAT_EmberPepper_flower_eye",Color("d4b061"),Basis.IDENTITY,6)
			continue
		if stage==2 and j==2:continue
		var shoulder:=tip+d*.047-UP*.063
		c.rod(tip,tip+d*.034-UP*.012,.005,stemkey,STEM_PEPPER,.004,sections)
		c.rod(tip+d*.034-UP*.012,shoulder,.004,stemkey,STEM_PEPPER,.0035,sections)
		var scale:=.54 if stage==2 else (1.22 if j==2 else 1.-j*.094)
		var hook:=d.rotated(UP,-.5 if j%2==0 else .62)
		var horizontal:=Vector3(-hook.z,0.,hook.x)
		c.rod(shoulder-UP*.017*scale,shoulder,.027*scale,stemkey,STEM_PEPPER,.010*scale,sections)
		var centers:Array[Vector3]=[]
		var orient:Array[Vector3]=[]
		var widths:Array[float]=[]
		for ring:Vector3 in [Vector3(0,0,0),Vector3(.007,-.017,.031),Vector3(.014,-.066,.040),Vector3(.036,-.125,.033),Vector3(.072,-.174,.022),Vector3(.111,-.196,.011),Vector3(.145,-.186,0)]:
			centers.append(shoulder+(hook*ring.x+UP*ring.y)*scale)
			orient.append(horizontal)
			widths.append(ring.z*scale)
		var fruitkey:="MAT_Produce_Pepper_set" if stage==2 else ("MAT_Produce_ember_pepper" if j%2==0 else "MAT_Produce_ember_pepper_dark")
		var fruitcolor:=Color("91a352") if stage==2 else (Color("e77042") if j%2==0 else Color("c74934"))
		_strip(c,centers,orient,widths,12 if detail else 7,fruitkey,fruitcolor)

static func _mint(c:Craft,detail:bool,stage:int) -> void:
	# Opposite decussate leaves, fitted close to the square-sided stems.
	# Fleshy folded tops cradle individual drops instead of bearing berries.
	var stalkkey:="MAT_DewMint_square_stem"
	var spread:=.65 if stage==1 else (.86 if stage==2 else 1.)
	for stem in (2 if stage==1 else 3):
		var phi:=.5+stem*2.399
		var d:=Vector3(cos(phi),0.,sin(phi))
		var h:=(.30+(.084 if stem==0 else 0.)-stem*.041)*spread
		var tip:=d*.075*spread+UP*h
		c.rod(d*.02,tip,.009,stalkkey,STEM_MINT,.006,4)
		for tier in (2 if stage==1 else 3):
			var at:=tip*(.26+tier*.24)+d*.006
			var direction:=d.rotated(UP,1.57*tier+.34*stem)
			for side:float in [-1.,1.]:
				var forward:=direction*side
				var length:=(.158 if tier==0 else (.149 if tier==1 else .116))*spread
				var width:=(.056 if tier!=2 else .046)*spread
				var leafkey:="MAT_DewMint_rim_leaves" if tier==2 else "MAT_Element_dew_mint_leaf"
				_cup(c,at,forward,length,width,detail,leafkey,Color("63b29c") if tier==2 else Color("428b73"))
				if tier==2 and stage>=2 and (side>0 or (stage==3 and stem==0)):
					var p:=at+forward*length*.56+UP*.016
					var drop:=.033 if stage==3 else .015
					c.egg(p+UP*drop*.40,Vector3(drop*.99,drop*1.33,drop*.99),"MAT_Produce_dew_mint" if stage==3 else "MAT_Produce_Mint_set",Color("94dbd5"),Basis.IDENTITY,9 if detail else 6)
					if stage==3 and detail:
						c.egg(p+UP*drop*.87+forward*.0035,Vector3(.009,.006,.006),"MAT_DewMint_droplet_glint",Color("dbf0df"),Basis.IDENTITY,5)

static func _cup(c:Craft,a:Vector3,d:Vector3,length:float,width:float,detail:bool,key:String,col:Color) -> void:
	# A folded center and lifted, serrated edge are visible even from the
	# opposite aisle. The curvature is real mesh, not a painted leaf sprite.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=(10 if detail else 6)
	var s:=d.cross(UP)
	for i in count:
		for sign:float in [-1.,1.]:
			var p:Array[Vector3]=[]
			var uv:Array[Vector2]=[]
			for q:Vector2i in [Vector2i(i,0),Vector2i(i,1),Vector2i(i+1,1),Vector2i(i+1,0)]:
				var t:=float(q.x)/count
				var profile:=pow(maxf(0.,sin(PI*t)),.76)*(1.16-.28*t)
				var edge:=1. if q.x%2==0 else .81
				var raise:=length*(.15*t+.38*t*t-.16*sin(PI*t))
				if q.y==1:raise+=width*profile*(.48+.20*edge)
				p.append(a+d*(length*t)+s*(sign*q.y*width*profile*edge)+UP*raise)
				uv.append(Vector2(.5+.5*sign*q.y,t))
			for tri in [Vector3i(0,1,2),Vector3i(0,2,3),Vector3i(2,1,0),Vector3i(3,2,0)]:
				_triangle(st,p[tri.x],p[tri.y],p[tri.z],uv[tri.x],uv[tri.y],uv[tri.z])
	c.add(st.commit(),Transform3D.IDENTITY,key,col)

static func _bells(c:Craft,detail:bool,stage:int) -> void:
	# Thin stems with alternating lateral arches and discrete hanging clocks;
	# keep the lowest petal well above the narrow basal foliage.
	var stalkkey:="MAT_WindBell_canes"
	var hscale:=.69 if stage==1 else (.91 if stage==2 else 1.)
	for j in 2:
		var d:=Vector3(cos(j*2.399+.57),0,sin(j*2.399+.57))
		var base:=d*.023
		var lower:=base+d*.025+UP*.36*hscale
		var arch:=base+d*.108+UP*(.66-j*.13)*hscale
		c.rod(base,lower,.010,stalkkey,STEM_BELL,.006,6)
		c.rod(lower,arch,.006,stalkkey,STEM_BELL,.0036,6)
		for n in 3:
			var wing:=d.rotated(UP,1.4+n*2.45)
			var a:=base.lerp(lower,.18+n*.27)
			c.leaf(a,a+wing*(.084-n*.013)+UP*.061,a+wing*(.143-n*.026)+UP*.044,.021-n*.004,"MAT_Element_wind_bell_leaf",Color("729c76"),n*.31)
		for branch in (1 if j==1 or stage==1 else 2):
			var dir:=d.rotated(UP,-.47 if branch==0 else 1.66)
			var crown:=arch if branch==0 else arch.lerp(lower,.34)
			var knot:=crown+dir*.049+UP*.010
			var flower:=crown+dir*(.093 if branch==0 else .115)-UP*.033
			c.rod(crown,knot,.0045,stalkkey,STEM_BELL,.0033,5)
			c.rod(knot,flower,.0033,stalkkey,STEM_BELL,.0024,5)
			var down:=(Vector3.DOWN+dir*.52).normalized()
			var wing:=Vector3(-dir.z,0,dir.x)
			var size:=1.0 if j==0 and branch==0 else .80
			if stage<3:
				# Green bud sheath → swollen violet closed bud; no premature hole.
				var ratio:=.52 if stage==1 else .81
				var bud: Array[Vector2]=[]
				for r:Vector2 in [Vector2(0.,0.),Vector2(.021,.011),Vector2(.030,.035),Vector2(.027,.062),Vector2(.014,.079),Vector2(0.,.084)]:
					bud.append(r*size*ratio)
				_tube(c,bud,flower,down,wing,10 if detail else 6,"MAT_WindBell_closed_bud" if stage==2 else "MAT_WindBell_green_bud",Color("9a98bc") if stage==2 else Color("86a382"))
				continue
			var bell:Array[Vector2]=[]
			for r:Vector2 in [Vector2(.005,-.003),Vector2(.022,.011),Vector2(.041,.040),Vector2(.059,.073),Vector2(.070,.109),Vector2(.063,.104),Vector2(.049,.068),Vector2(.028,.040),Vector2(.012,.013)]:
				bell.append(r*size)
			_tube(c,bell,flower,down,wing,20 if detail else 10,"MAT_Produce_wind_bell",Color("a993cb"),true)
			var clapper:=flower+down*.079*size
			c.rod(flower+down*.013,clapper,.003,"MAT_WindBell_pistil",Color("e7c880"),.0024,5)
			c.egg(clapper,Vector3(.014,.023,.014),"MAT_WindBell_pistil",Color("e7c880"),Basis(Quaternion(UP,down)),7 if detail else 5)
