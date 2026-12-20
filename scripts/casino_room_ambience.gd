extends Node3D
## A distant night tender beyond the observatory glass. One static mesh is
## nudged slowly about its mooring; it does not read input, time a game, emit
## sound or shade the playable room. All coordinates are inside the river.
const MOORING := Vector3(-7.35, 1.441, -24.85)
const CYCLE_SEC := 90.0 # Common multiple of every sway period, so wrapping is seamless.
const STATIONS := [
	Vector3(-1.68, .11, .15), Vector3(-1.44, .36, .025),
	Vector3(-.32, .415, .0), Vector3(.83, .37, .025), Vector3(1.57, .18, .125),
	Vector3(1.85, .027, .235),
]

var _moving: bool
var _seconds := 0.0
var _tender: MeshInstance3D

func _init(allow_motion := true) -> void:
	name = "RiverEveningTender"
	_moving = allow_motion

func _ready() -> void:
	position = MOORING
	_tender = MeshInstance3D.new()
	_tender.name = "MooringTenderHull"
	_tender.mesh = _tender_mesh()
	_tender.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tender)
	_pose()
	set_process(_moving)

func set_motion_allowed(allowed: bool) -> void:
	# Freeze exactly where it was, without a replay, fade or clock catch-up.
	_moving = allowed
	if is_node_ready():
		set_process(allowed)

func _process(delta: float) -> void:
	_seconds = fposmod(_seconds + delta, CYCLE_SEC)
	_pose()

func _pose() -> void:
	_tender.position = Vector3(.31*sin(TAU*_seconds/30.), .029*sin(TAU*_seconds/9.),
		.104*sin(TAU*_seconds/18.))
	_tender.rotation = Vector3(.014*sin(TAU*_seconds/15.), -.07+.065*sin(TAU*_seconds/30.),
		.021*sin(TAU*_seconds/9.))

static func _tender_mesh() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hull := Color("233d48")
	var shear := Color("786e60")
	var deck := Color("5e5d59")
	for i in STATIONS.size()-1:
		var stern: Vector3 = STATIONS[i]
		var bow: Vector3 = STATIONS[i+1]
		var top_stern := .22 + stern.z
		var top_bow := .22 + bow.z
		for side: float in [-1.,1.]:
			var p := Vector3(stern.x, top_stern, side*stern.y)
			var q := Vector3(bow.x, top_bow, side*bow.y)
			var r := Vector3(bow.x, -.13+bow.z*.5, side*bow.y*.51)
			var t := Vector3(stern.x, -.13+stern.z*.5, side*stern.y*.51)
			_quad(s,p,q,r,t,hull,Vector3.BACK*side)
			var seam := Vector3(0,.043,0)
			_quad(s,p+seam,q+seam,q,p,shear,Vector3.BACK*side)
		_quad(s,Vector3(stern.x,top_stern,stern.y),Vector3(bow.x,top_bow,bow.y),
			Vector3(bow.x,top_bow,-bow.y),Vector3(stern.x,top_stern,-stern.y),deck,Vector3.UP)
	for edge: int in [0,STATIONS.size()-1]:
		var p: Vector3 = STATIONS[edge]
		var top := .22+p.z
		var stern := Vector3(p.x,top,p.y)
		var bow := Vector3(p.x,top,-p.y)
		var keel := -.13+p.z*.5
		_quad(s,stern,bow,Vector3(p.x,keel,-p.y*.51),Vector3(p.x,keel,p.y*.51),hull,
			Vector3.LEFT if edge == 0 else Vector3.RIGHT)

	# Narrow wood wheelhouse with three differently sized warm windows on both
	# sides. The geometry, not a point light or a flashing texture, gives scale.
	var cabin := Color("4e595d")
	var roof := Color("333d46")
	_box(s,Vector3(-.22,.43,0),Vector3(1.54,.43,.61),cabin)
	_box(s,Vector3(-.22,.665,0),Vector3(1.66,.095,.73),roof)
	var ridge := Vector3(-.22,.735,0)
	_quad(s,ridge+Vector3(-.84,0,0),ridge+Vector3(.84,0,0),Vector3(.62,.688,.37),
		Vector3(-1.06,.688,.37),roof.lightened(.16),Vector3.UP)
	_quad(s,ridge+Vector3(-.84,0,0),ridge+Vector3(.84,0,0),Vector3(.62,.688,-.37),
		Vector3(-1.06,.688,-.37),roof,Vector3.UP)
	for side: float in [-1.,1.]:
		for i in 3:
			var w := .268 if i == 2 else .20
			var x := -.72+i*.45
			_box(s,Vector3(x,.497,side*.309),Vector3(w+.067,.214,.036),roof)
			_box(s,Vector3(x,.497,side*.333),Vector3(w,.149,.013),
				Color("cbb58d") if i == 2 else Color("a58969"))
			_box(s,Vector3(x,.484,side*.342),Vector3(w,.016,.009),Color("585653"))
		_box(s,Vector3(-.95,.192,side*.401),Vector3(.205,.126,.064),roof)
		_box(s,Vector3(.31,.171,side*.397),Vector3(.205,.126,.064),roof)
	_box(s,Vector3(.49,.52,0),Vector3(.079,.94,.079),roof)
	_box(s,Vector3(.49,.958,0),Vector3(.127,.135,.125),shear)
	_box(s,Vector3(.49,.969,.065),Vector3(.089,.076,.014),Color("c7b3a6"))
	_box(s,Vector3(-1.23,.31,0),Vector3(.38,.108,.46),shear.darkened(.25))
	_box(s,Vector3(1.13,.379,0),Vector3(.55,.083,.38),deck.darkened(.18))

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.set_material(mat)
	s.index()
	return s.commit()

static func _box(s: SurfaceTool,p: Vector3, size: Vector3, tint: Color) -> void:
	var h := size*.5
	var a := p+Vector3(-h.x,-h.y,h.z)
	var b := p+Vector3(h.x,-h.y,h.z)
	var c := p+Vector3(h.x,h.y,h.z)
	var d := p+Vector3(-h.x,h.y,h.z)
	var e := p+Vector3(-h.x,-h.y,-h.z)
	var f := p+Vector3(h.x,-h.y,-h.z)
	var g := p+Vector3(h.x,h.y,-h.z)
	var n := p+Vector3(-h.x,h.y,-h.z)
	_quad(s,a,b,c,d,tint,Vector3.BACK)
	_quad(s,b,f,g,c,tint.darkened(.12),Vector3.RIGHT)
	_quad(s,f,e,n,g,tint.darkened(.09),Vector3.FORWARD)
	_quad(s,e,a,d,n,tint.darkened(.16),Vector3.LEFT)
	_quad(s,d,c,g,n,tint.lightened(.06),Vector3.UP)
	_quad(s,e,f,b,a,tint.darkened(.27),Vector3.DOWN)

static func _quad(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,
	tint: Color, outward: Vector3) -> void:
	s.set_color(tint.srgb_to_linear())
	_tri(s,a,b,c,outward)
	_tri(s,a,c,d,outward)

static func _tri(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,outward: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var clockwise := normal.dot(outward) >= 0.
	s.set_normal(normal if clockwise else -normal)
	s.add_vertex(a)
	s.add_vertex(b if clockwise else c)
	s.add_vertex(c if clockwise else b)
