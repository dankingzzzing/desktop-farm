extends RefCounted
## Original timber profiles fitted to the shipped ranch survey. Coordinates
## and material variants are art-only; no gameplay or collision references.
const Craft := preload("res://scripts/mesh_craft.gd")
const Trim := preload("res://scripts/homestead_trim.gd")
const BARK := Color("986d49")
const BISCUIT := Color("c49d6b")
const CREAM := Color("deb789")
const SAGE := Color("667967")
const PEG := Color("896845")
const CEDAR := Color("b7865b")
const BRASS := Color("cc9f59")
const RING_SIDES := 10

static var _round_post: ArrayMesh
static var _pin_rail: ArrayMesh
static var _stake_mesh: ArrayMesh
static var _panels: Dictionary = {}

## Upward unit meshes. Both stay inside the authored 1x radial envelope.
## Shoulder rings make it read as carved timber, not yellow dowels or cuboids.
static func timber(post:bool) -> ArrayMesh:
	if post and _round_post!=null:return _round_post
	if not post and _pin_rail!=null:return _pin_rail
	var profile:Array[Vector2]=[]
	if post:
		profile=[Vector2(0.,.76),Vector2(.045,.88),Vector2(.12,.96),Vector2(.28,.90),Vector2(.74,.86),Vector2(.89,.93),Vector2(.945,.85),Vector2(.985,.62),Vector2(1.,.27)]
	else:
		profile=[Vector2(0.,.63),Vector2(.033,.88),Vector2(.11,.91),Vector2(.42,.96),Vector2(.75,.88),Vector2(.91,.94),Vector2(.967,.82),Vector2(1.,.60)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in profile.size()-1:
		for col in RING_SIDES:
			for k:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var i:=row+k.y
				var u:=float(col+k.x)/RING_SIDES
				var angle:=u*TAU
				var ring:=profile[i]
				var a:=profile[maxi(0,i-1)]
				var b:=profile[mini(profile.size()-1,i+1)]
				var rise:=b.x-a.x
				var bevel_slope:=clampf((a.y-b.y)/maxf(.001,rise)*(.18 if post else .045),-2.,2.)
				var dir:=Vector2(cos(angle),sin(angle))
				st.set_normal(Vector3(dir.x,bevel_slope,dir.y).normalized())
				st.set_uv(Vector2(u,ring.x))
				st.add_vertex(_ring_timber(angle,ring,post))
	for i in [0,profile.size()-1]:
		var ring:=profile[i]
		for col in RING_SIDES:
			var a:=_ring_timber(float(col)*TAU/RING_SIDES,ring,post)
			var b:=_ring_timber(float(col+1)*TAU/RING_SIDES,ring,post)
			var mid:=Vector3(0,ring.x,0)
			for p:Vector3 in [mid,b,a] if i==0 else [mid,a,b]:
				st.set_normal(Vector3.DOWN if i==0 else Vector3.UP)
				st.set_uv(Vector2(p.x,p.z)*.5+Vector2(.5,.5))
				st.add_vertex(p)
	st.index()
	var result:=st.commit()
	if post:_round_post=result
	else:_pin_rail=result
	return result

static func _ring_timber(angle:float,ring:Vector2,post:bool) -> Vector3:
	var x:=cos(angle)
	var z:=sin(angle)
	var r:=ring.y*(1.+.016*sin(3.*angle+ring.x*7.))
	var bend:=.03*sin(ring.x*PI)
	var wiggle:=.015*sin(ring.x*TAU)
	return Vector3(signf(x)*pow(absf(x),.65)*r+bend,ring.x,signf(z)*pow(absf(z),.65)*r+(wiggle if post else 0.))

## Merge repeated panel profiles into one material and one geometry resource
## per zone style. Rail ends stay inserted into the stationary posts.
static func panel(zone:String,height:float) -> ArrayMesh:
	var key:=[zone,height]
	if _panels.has(key):return _panels[key]
	var kit:=Craft.new()
	var left:=-.50
	var right:=.50
	match zone:
		"sheep":
			for y:float in [.24,.49]:
				timber_span(kit,Vector3(left,height*y,0),Vector3(right,height*y,0),.034,.030,true,CREAM)
			for i in 8:
				var t:=(i+.5)/8.
				var x:=lerpf(-.437,.437,t)
				var crest:=height*(.78+.174*sin(PI*t))
				var tint:=BISCUIT.lerp(CREAM,.21+.16*sin(i*1.98))
				timber_span(kit,Vector3(x,height*.08,.004),Vector3(x,crest,.004),.045,.023,false,tint)
		"pigs":
			for y:float in [.22,.65]:
				timber_span(kit,Vector3(left,height*y,.008),Vector3(right,height*y,.008),.043,.036,true,BARK)
			for i in 8:
				var x:=lerpf(-.451,.451,(i+.5)/8.)
				var crest:=height*(.88+.055*cos(i*.87))
				var tint:=CEDAR.lerp(BISCUIT,.42+.26*cos(i*1.6))
				timber_span(kit,Vector3(x,height*.048,0),Vector3(x,crest,0),.059,.028,false,tint)
		"poultry","rabbits":
			var rabbit:=zone=="rabbits"
			var low:=height*(.23 if rabbit else .19)
			var high:=height*(.88 if rabbit else .86)
			var shade:=CEDAR if rabbit else CREAM
			for y:float in [low,high]:
				timber_span(kit,Vector3(left,y,0),Vector3(right,y,0),.026,.027,true,shade)
			if rabbit:
				net_diamonds(kit,left,right,low,high)
			else:
				for i in 3:
					var y:=lerpf(low,high,(i+1)/4.)
					kit.box(Vector3(0,y,0),Vector3(1.,.009,.009),"Wire",SAGE)
				for i in 8:
					var x:=lerpf(left,right,(i+1)/9.)
					kit.box(Vector3(x,(low+high)*.5,.004),Vector3(.009,high-low,.010),"Wire",SAGE)
	var holder:=Node3D.new()
	Trim._mount(holder,kit,"MergedBoundaryPanel")
	var result: ArrayMesh=(holder.get_child(0) as MeshInstance3D).mesh
	holder.free()
	_panels[key]=result
	return result

static func timber_span(kit:RefCounted,a:Vector3,b:Vector3,r:float,depth:float,rail:bool,color:Color) -> void:
	var delta:=b-a
	if delta.length_squared()<.000001:return
	var matrix:=Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(r,delta.length(),depth))
	kit.add(timber(not rail),Transform3D(matrix,a),color.to_html(),color)

static func net_diamonds(kit:RefCounted,left:float,right:float,low:float,high:float) -> void:
	# Trim the diagonal wires at the same real horizontal rail and opening.
	# Unlike alpha mesh this remains legible by shape with low draw/overdraw.
	var climb:=high-low
	var run:=.145
	for side:float in [-1.,1.]:
		for i in range(-2,ceili((right-left)/run)+2):
			var a:=left+float(i)*run
			var b:=a+side*run*1.7
			var start:=clampf(minf((left-a)/(b-a),(right-a)/(b-a)),0.,1.)
			var stop:=clampf(maxf((left-a)/(b-a),(right-a)/(b-a)),0.,1.)
			if stop-start<.002:continue
			kit.rod(Vector3(lerpf(a,b,start),low+start*climb,side*.003),Vector3(lerpf(a,b,stop),low+stop*climb,side*.003),.0045,"DiamondWillowWire",SAGE,.0045,5)

# Display-only grade attachment. The guard posts are at the surveyed gate
# ends, strictly outside the working aperture / hinge's pickable corridor.
static func gate_posts(parent:Node3D,zone:String,width:float,height:float,ends:Array[Vector3],grade:int) -> void:
	if grade<1 or ends.size()!=2:return
	var c:=Craft.new()
	var farm:=zone=="farm" or zone.begins_with("field_")
	var bridge:=zone=="field_link" and grade==3
	for i in 2:
		var sign_z:float=-1. if i==0 else 1.
		var joint:=ends[i]
		var inside_y:=.037
		var post_radius:=.063 if farm else .064
		var cap:=joint+Vector3.UP*(height-.027)
		c.rod(cap,cap+Vector3.UP*.034,post_radius,"WeatherCap",CREAM,post_radius*.61,8)
		if grade>=2:
			# A flared shoe follows the stationary gate jamb, not the rotating
			# leaf. Offset towards fence, never towards the opening.
			var boot:=joint+Vector3(0,inside_y,sign_z*.062)
			if zone=="poultry" or zone=="rabbits":
				c.rod(boot-Vector3.UP*.021,boot+Vector3.UP*.117,.074,"WoodFoot",CEDAR,.066,8)
				c.rod(boot+Vector3.UP*.093,boot+Vector3.UP*.112,.073,"MetalBand",SAGE,.073,8)
			else:
				c.rod(boot-Vector3.UP*.035,boot+Vector3.UP*.122,.087,"StoneSocket",Color("938776"),.067,8)
				c.rod(boot+Vector3.UP*.105,boot+Vector3.UP*.134,.071,"StoneShoulder",Color("baac93"),.060,8)
			c.rod(boot+Vector3.UP*(height*.56),boot+Vector3.UP*(height*.63),.064,"ForgedCollar",SAGE,.063,8)
		if grade>=2 and not farm:
			# Stationary enamel finial, coloured by pen. Clearance stays unchanged.
			var enamel:Color={"poultry":Color("cc743f"),"rabbits":Color("b57b87"),"cattle":Color("597c89"),"pigs":Color("b75949"),"sheep":Color("879756")}.get(zone,SAGE)
			var top:=cap+Vector3.UP*.034
			c.rod(top,top+Vector3.UP*.029,.042,"GlazedCollar",enamel,.054,8)
			c.rod(top+Vector3.UP*.029,top+Vector3.UP*.066,.054,"GlazedCrown",enamel,.021,8)
			if grade==3:
				c.rod(top+Vector3.UP*.066,top+Vector3.UP*.084,.023,"BrassStud",BRASS,.012,8)
		if grade>=3 and not farm:
			var arm:=joint+Vector3(0,height*.48,sign_z*.010)
			var end:=joint+Vector3(0,height*.18,sign_z*minf(.32,width*.19))
			c.rod(arm,end,.031,"BracedHeel",PEG,.025,8)
			c.rod(end-Vector3.BACK*.012,end+Vector3.BACK*.012,.034,"BronzeThroughPin",BRASS,.025,7)
		if bridge:
			# Retain the gate-side edges of the original short bridge over
			# GardenIrrigation. No fake new decking or barrier between jambs.
			var heel:=joint+Vector3(.105,.035,sign_z*.111)
			var high:=joint+Vector3(.152,.196,sign_z*.115)
			c.rod(heel,high,.053,"RecessedBridgeCheek",SAGE,.048,8)
			c.rod(high+Vector3.LEFT*.28,high+Vector3.RIGHT*.19,.046,"CurvedBridgeBinding",Color("739487"),.037,8)
			c.rod(high+Vector3.UP*.033,high+Vector3.UP*.081,.031,"CastBridgePeg",BRASS,.025,8)
	Trim._mount(parent,c,"JoinedBoundary")

## Original split stakes, with an angular profile. Neither asset
## import nor shared fence shader needs modifications for this phase.
static func rough_stake() -> ArrayMesh:
	if _stake_mesh!=null:return _stake_mesh
	var bottom:=PackedVector3Array()
	var rim:=PackedVector3Array()
	var tip:=PackedVector3Array()
	var cuts:=[.83,.69,.92,.81,.72]
	var heights:=[.82,.87,.89,.91,.86]
	for i in cuts.size():
		var angle:float=TAU*i/5.
		var r:float=cuts[i]
		var x:=cos(angle)*r
		var z:=sin(angle)*r
		bottom.append(Vector3(x*.88,0,z*.88))
		rim.append(Vector3(x,heights[i]-.10,z))
		tip.append(Vector3(x*.63+.11,heights[i],z*.63))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in bottom.size():
		var j:=(i+1)%bottom.size()
		_stake_triangle(st,bottom[i],bottom[j],rim[j],false)
		_stake_triangle(st,bottom[i],rim[j],rim[i],false)
		_stake_triangle(st,rim[i],rim[j],tip[j],false)
		_stake_triangle(st,rim[i],tip[j],tip[i],false)
	for i in range(1,cuts.size()-1):
		_stake_triangle(st,bottom[0],bottom[i+1],bottom[i],true)
		_stake_triangle(st,tip[0],tip[i],tip[i+1],true)
	st.index()
	_stake_mesh=st.commit()
	return _stake_mesh

static func _stake_triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,end:bool) -> void:
	var normal:Vector3=(c-a).cross(b-a).normalized()
	for p:Vector3 in [a,b,c]:
		st.set_uv(Vector2(p.x*.5+.5,p.z*.5+.5) if end else Vector2(atan2(p.z,p.x)/TAU+.5,p.y))
		st.set_normal(normal)
		st.add_vertex(p)
