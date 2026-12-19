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
const RING_SIDES := 10

static var _round_post: ArrayMesh
static var _pin_rail: ArrayMesh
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
