extends Node3D
## Physical renderers for the three installed side tables. A caller supplies
## recorded inputs and normalized playback position. No RNG, physics or money.
const SIDE := preload("res://scripts/casino_side.gd")
const PEG_CONTROLS := preload("res://scripts/casino_peg_controls.gd")
const CUP_CONTROLS := preload("res://scripts/casino_cup_controls.gd")
const BRASS := Color("c5a26f")
const IVORY := Color("f5e5c1")
const COBALT := Color("385b78")
const WOOD := Color("52343b")
const LANE_TINT := [Color("78a594"),Color("bd8591"),Color("c5a56d")]
const PEG_Z := [-.58,-.32,-.09,.14,.51]
const PEG_PIN_START := -.42
const PEG_PIN_STEP := .22
const PEG_GATE_LEAD := .055
const DERBY_START := -1.09
const DERBY_STEP := .4725

var _kind: String
var _ball: Node3D
var _peg_controls: Node3D
var _race_controls: Node3D
var _flower: Node3D
var _cup_controls: Node3D
var _pieces: Array[Node3D] = []

# Mount at x=6.5, z=-3 and height 1.24 (peg/cup) or 1.19 (race).
static func build(kind: String) -> Node3D:
	var table := Node3D.new()
	# The factory also runs before this script has an instance. Loading it here
	# binds the behavior without adding a hard self-preload edge.
	table.set_script(load("res://scripts/casino_world_side.gd"))
	table.name = "CasinoWorldSide"
	table.call("_setup", kind)
	return table

func _setup(kind: String) -> void:
	_kind = kind
	match _kind:
		"peg":
			var b := _surface()
			_ellipse(b,Vector3.ZERO,Vector3.ONE*.052,IVORY)
			_ball = _piece("PegMarble",b.commit())
			_peg_controls = PEG_CONTROLS.new().build()
			add_child(_peg_controls)
		"cup":
			var mesh := _cup_model()
			for i in 3:
				_pieces.append(_piece("CeramicCup%d"%i,mesh))
			_flower=_piece("ObservationFlower",_flower_model())
			_flower.rotation.y=.14
			_cup_controls = CUP_CONTROLS.new().build()
			add_child(_cup_controls)
		"race":
			for i in 3:
				_pieces.append(_piece("WoodHorse%d"%i,_horse_model(LANE_TINT[i])))
			_race_controls=preload("res://scripts/casino_race_controls.gd").new().build()
			add_child(_race_controls)
			for lane in 3:_race_controls.call("dress_runner",_pieces[lane],lane)
	present({},0.0)

func _piece(label: String, mesh: ArrayMesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name=label
	m.mesh=mesh
	add_child(m)
	return m

func present(data: Dictionary, progress: float) -> void:
	var p := clampf(progress,0.0,1.0)
	match _kind:
		"peg":
			var drill:bool=data.get("practice",false)==true
			var compatible:bool=drill==_peg_controls.call("practice_readout_active") and (not drill or data.get("id")=="peg")
			_peg(data.get("values",[]) if compatible and data.get("ok",true) else [],p,drill)
		"cup": _cups(data,p)
		"race": _derby(data.get("values",[]) if data.get("ok",true) and data.get("id","race")=="race" else [],p,str(data.get("choice","")))

func _peg(path: Variant, p: float, drill:=false) -> void:
	if not path is Array or path.size()!=5 or not path[0] is int or path[0]<0 or path[0]>2:
		_hide_peg_result()
		return
	var turns:=0
	for i in range(1,5):
		if not path[i] is int or (path[i]!=path[i-1] and path[i]!=path[i-1]+1):
			_hide_peg_result()
			return
		if drill:turns=(turns<<1)|int(path[i]>path[i-1])
	_ball.visible=true
	var t := clampf(p*1.5/.33,0.0,4.0)
	var i := mini(int(t),3)
	var f := t-float(i)
	var point := _peg_seat(path[i],i)
	var next := _peg_seat(path[i+1],i+1)
	# Bend into the recorded left/right lane before reaching the actual pin.
	# A straight line cuts through the second half of the real peg layout.
	# This is only a geometric interpolation: the four timings, both
	# endpoints and final payout pocket are identical to the stored sample.
	var local_z:=lerpf(float(PEG_Z[i]),float(PEG_Z[i+1]),f)
	var pin_z:=PEG_PIN_START+PEG_PIN_STEP*i
	var side:=smoothstep(float(PEG_Z[i]),pin_z-PEG_GATE_LEAD,local_z)
	var pose:=point.lerp(next,f)
	pose.x=lerpf(point.x,next.x,side)
	_ball.position=pose+(Basis(Vector3.RIGHT,.46)*Vector3.UP)*sin(PI*f)*.018
	_ball.rotation.x=t*TAU*.26
	if drill:
		_peg_controls.call("set_practice_witness",path[0] if p>=1.0 else -1,path[4]+1 if p>=1.0 else -1,turns if p>=1.0 else -1)
	elif p>=1.0:
		var slot:int=path[4]
		_peg_controls.call("set_landing",slot,SIDE.MULTIPLIERS[slot])
	else:_peg_controls.call("set_landing",-1,-1)

func _hide_peg_result() -> void:
	# Do not plant a token in the left release slot before a player chooses
	# a release lane or commits the round. The ready machine has no ball.
	_ball.visible=false
	_peg_controls.call("set_practice_witness",-1,-1)
	_peg_controls.call("set_landing",-1,-1)

func _peg_seat(c: int, r: int) -> Vector3:
	var x := (float(c)-float(r+2)*.5)*.243
	return Vector3(0,0,-.05) + Basis(Vector3.RIGHT,.46)*Vector3(x,.153+.052,PEG_Z[r])

func _cup_seat(i: int) -> Vector3:
	return Vector3((i-1)*.67,.031,.03)

func _cups(data: Dictionary, p: float) -> void:
	_flower.visible=false
	for i in 3:
		_pieces[i].position=_cup_seat(i)
	if data.has("start"):
		_cup_controls.set_reveal_receipt(-1,-1)
		if not data.get("start") is int or not data.get("swaps") is Array or SIDE.cup_end(data)<0:return
		var time := p*3.55
		if time<.80:
			var start: int = data.start
			_flower.position=_cup_seat(start)
			_flower.visible=true
			_pieces[start].position.y+=.255*(1.0-smoothstep(.42,.80,time))
		else:
			var r := (time-.80)/.90
			var step := int(r)
			if step<3:
				var swap: Array = data.swaps[step]
				var a: int = swap[0]
				var b: int = swap[1]
				var f := smoothstep(.04,.98,r-step)
				var lift := sin(PI*f)
				# Even an outer pair can pass each other and the intervening cup.
				# Both cups return to the same neutral models when motion is over.
				_pieces[a].position=_cup_seat(a).lerp(_cup_seat(b),f)+Vector3(0,.412,-.233)*lift
				_pieces[b].position=_cup_seat(b).lerp(_cup_seat(a),f)+Vector3(0,.242,.428)*lift
		return
	var path: Variant = data.get("values",[])
	if not path is Array or path.size()!=2 or not path[1] is int or path[1] not in [0,1,2]:
		_cup_controls.set_reveal_receipt(-1,-1)
		return
	var selected := _cup_receipt_selection(data,path)
	# Bare positional replay is a legacy preview, not a confirmed paid reveal.
	var bare_replay: bool = not data.has("id") and not data.has("selected") and not data.has("choice") and data.get("ok",true)==true
	if selected<0 and not bare_replay:
		_cup_controls.set_reveal_receipt(-1,-1)
		return
	var found: int = path[1]
	var lift := .255*smoothstep(.15,.92,p)
	_flower.position=_cup_seat(found)
	_pieces[found].position.y+=lift
	# Once the committed lift starts, the real porcelain rim occludes the flower
	# from each eye position. A fixed late visibility switch left bare felt
	# under a raised rim, followed by petals appearing out of thin air.
	_flower.visible=lift>0.0 if selected>=0 else p>=.68
	_cup_controls.set_reveal_receipt(selected if p>=1. else -1,found if selected>=0 and p>=1. else -1)

func _cup_receipt_selection(data: Dictionary, path: Array) -> int:
	var selected: Variant = data.get("selected")
	if data.get("ok")!=true or data.get("id")!="cup" or not path[0] is int or path[0] not in [0,1,2]:
		return -1
	if not selected is int or selected not in [0,1,2] or data.get("choice")!=CUP_CONTROLS.LANES[selected]:
		return -1
	return selected

func _derby(path: Variant, p: float, ticket:String) -> void:
	var positions := [0.0,0.0,0.0]
	var activity := -1
	var hop := 0.0
	var pitch:=0.0
	var valid:=_derby_valid(path)
	_race_controls.call("set_finish",int(path[-1]) if valid and p>=1. else -1,ticket)
	var duration:float=.20+.19*path.size() if valid else .20
	_race_controls.call("set_starting_gate",p*duration/.20 if valid else 0.,
		ticket if valid and p<1. else "")
	if valid:
		# Reserve the wind-up at the start. The last beat now ends at the
		# flagged finish, not 80 ms before the real line judge reacts.
		var shown := float(path.size()) if p>=1. else clampf((duration*p-.20)/.19,0.0,float(path.size()))
		var step := mini(int(shown),path.size())
		for i in step:
			positions[path[i]]+=1.0
		if step<path.size():
			activity=path[step]
			var f := fmod(shown,1.0)
			positions[activity]+=smoothstep(0.0,1.0,f)
			# A single cam-driven stride, applied only to the horse recorded on this beat.
			hop=pow(sin(PI*f),2.0)*.028
			pitch=sin(TAU*f)*.050
	for lane in 3:
		var piece := _pieces[lane]
		piece.position=Vector3(DERBY_START+DERBY_STEP*positions[lane],hop if lane==activity else 0.0,.48*(lane-1))
		piece.rotation.z=pitch if lane==activity else 0.0

func _derby_valid(path: Variant) -> bool:
	if not path is Array or path.size()<4 or path.size()>10:
		return false
	var steps := [0,0,0]
	for i in path.size():
		var lane: Variant = path[i]
		if not lane is int or lane<0 or lane>2:
			return false
		steps[lane]+=1
		if steps[lane]==4:
			return i==path.size()-1
	return false

static func _cup_model() -> ArrayMesh:
	var b := _surface()
	_lathe(b,Vector3.ZERO,[Vector2(.220,.009),Vector2(.238,.014),Vector2(.241,.034),
		Vector2(.234,.044),Vector2(.181,.164),Vector2(.12,.265),Vector2(.111,.279),
		Vector2(.106,.287),Vector2(.0001,.287)],IVORY)
	_lathe(b,Vector3.ZERO,[Vector2(.240,.018),Vector2(.241,.027),Vector2(.238,.038)],COBALT)
	_lathe(b,Vector3.ZERO,[Vector2(.063,.286),Vector2(.073,.295),Vector2(.058,.307),Vector2(.029,.311),
		Vector2(.041,.318),Vector2(.036,.336),Vector2(.022,.344),Vector2(.0001,.344)],IVORY)
	_lathe(b,Vector3.UP*.293,[Vector2(.071,.000),Vector2(.071,.009),Vector2(.059,.014)],COBALT)
	# Identical cobalt design on two sides, fitted to the sloping ceramic.
	for s: float in [-1.0,1.0]:
		var foot := Vector3(0,.074,s*.224)
		var stem := Vector3(0,.156,s*.188)
		var tip := Vector3(0,.214,s*.156)
		_rod(b,foot,stem,.006,COBALT)
		_rod(b,stem,tip,.005,COBALT)
		_ellipse(b,tip,Vector3(.010,.018,.007),COBALT)
		for x: float in [-1.0,1.0]:
			var leaf := Vector3(x*.045,.166,s*.181)
			_rod(b,Vector3(0,.126,s*.201),leaf,.005,COBALT)
			_ellipse(b,leaf,Vector3(.027,.010,.009),COBALT,Basis(Vector3.BACK,x*.63))
	return b.commit()

static func _flower_model() -> ArrayMesh:
	var b := _surface()
	_rod(b,Vector3(0,.01,.035),Vector3(0,.038,-.005),.010,Color("62826d"))
	for i in 5:
		var theta := i*TAU/5.0
		var tip := Vector3(cos(theta)*.040,.037,sin(theta)*.040)
		_ellipse(b,tip,Vector3(.026,.012,.019),IVORY,Basis(Vector3.UP,-theta))
	_ellipse(b,Vector3.UP*.046,Vector3(.024,.015,.024),BRASS)
	return b.commit()

static func _horse_model(tint: Color) -> ArrayMesh:
	var b := _surface()
	_rod(b,Vector3(-.25,.032,0),Vector3(.25,.032,0),.029,BRASS)
	_ellipse(b,Vector3(-.033,.190,0),Vector3(.176,.104,.089),tint)
	for x: float in [-1.0,1.0]:
		for z: float in [-1.0,1.0]:
			var hoof := Vector3(x*.143,.037,z*.052)
			var knee := Vector3(x*.119,.094,z*.059)
			_rod(b,hoof,knee,.023,tint)
			_rod(b,knee,Vector3(x*.097,.165,z*.046),.027,tint)
	_rod(b,Vector3(.067,.197,0),Vector3(.179,.337,0),.068,tint)
	_ellipse(b,Vector3(.217,.33,0),Vector3(.083,.059,.047),tint,Basis(Vector3.BACK,-.17))
	_rod(b,Vector3(.078,.251,0),Vector3(.145,.34,0),.025,WOOD)
	_rod(b,Vector3(-.173,.207,0),Vector3(-.235,.150,0),.022,WOOD)
	_rod(b,Vector3(-.235,.150,0),Vector3(-.239,.10,0),.017,WOOD)
	_ellipse(b,Vector3(-.025,.286,0),Vector3(.073,.027,.061),IVORY)
	_ellipse(b,Vector3(-.025,.302,0),Vector3(.065,.013,.045),WOOD)
	for z: float in [-1.0,1.0]:
		_rod(b,Vector3(.164,.356,z*.021),Vector3(.165,.405,z*.035),.022,tint)
		_ellipse(b,Vector3(.207,.356,z*.039),Vector3(.009,.010,.007),WOOD)
		_rod(b,Vector3(-.01,.29,z*.053),Vector3(.192,.319,z*.035),.006,BRASS)
	_rod(b,Vector3(.263,.32,-.041),Vector3(.263,.32,.041),.012,WOOD)
	return b.commit()

static func _surface() -> SurfaceTool:
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.56
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	b.set_material(m)
	return b

static func _quad(b: SurfaceTool, a: Vector3, c: Vector3, d: Vector3, e: Vector3, n: Vector3, color: Color) -> void:
	for p: Vector3 in [a,d,c,a,e,d]:
		b.set_color(color)
		b.set_normal(n)
		b.add_vertex(p)

static func _lathe(b: SurfaceTool, origin: Vector3, profile: Array[Vector2], tint: Color) -> void:
	for i in profile.size()-1:
		var lo := profile[i]
		var hi := profile[i+1]
		for j in 16:
			var t := j*TAU/16.0
			var u := (j+1)*TAU/16.0
			var a := Vector3(cos(t)*lo.x,lo.y,sin(t)*lo.x)
			var c := Vector3(cos(u)*lo.x,lo.y,sin(u)*lo.x)
			var d := Vector3(cos(u)*hi.x,hi.y,sin(u)*hi.x)
			var e := Vector3(cos(t)*hi.x,hi.y,sin(t)*hi.x)
			var n := (d-c).cross(c-a).normalized()
			_quad(b,origin+a,origin+c,origin+d,origin+e,n,tint)

static func _ellipse(b: SurfaceTool, origin: Vector3, dim: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	# Vertex-lit facets stay discernible in the distance; no per-piece shader
	# or duplicating drawing batches to separate tiny features.
	for i in 6:
		var h := -PI*.5+.001+(PI-.002)*i/6.0
		var v := -PI*.5+.001+(PI-.002)*(i+1)/6.0
		for j in 12:
			var t := j*TAU/12.0
			var u := (j+1)*TAU/12.0
			var a := basis*(Vector3(cos(t)*cos(h),sin(h),sin(t)*cos(h))*dim)
			var c := basis*(Vector3(cos(u)*cos(h),sin(h),sin(u)*cos(h))*dim)
			var d := basis*(Vector3(cos(u)*cos(v),sin(v),sin(u)*cos(v))*dim)
			var e := basis*(Vector3(cos(t)*cos(v),sin(v),sin(t)*cos(v))*dim)
			var n := (d-c).cross(c-a).normalized()
			_quad(b,origin+a,origin+c,origin+d,origin+e,n,tint)

static func _rod(b: SurfaceTool, a: Vector3, c: Vector3, width: float, tint: Color) -> void:
	var direction := (c-a).normalized()
	var u := direction.cross(Vector3.UP if absf(direction.y)<.95 else Vector3.BACK).normalized()*width*.5
	var v := u.cross(direction).normalized()*width*.5
	var edges: Array[Vector3] = [u+v,-u+v,-u-v,u-v]
	for i in 4:
		var j := (i+1)%4
		_quad(b,a+edges[i],a+edges[j],c+edges[j],c+edges[i],(edges[i]+edges[j]).normalized(),tint)
	_quad(b,a+edges[3],a+edges[2],a+edges[1],a+edges[0],-direction,tint)
	_quad(b,c+edges[0],c+edges[1],c+edges[2],c+edges[3],direction,tint)
