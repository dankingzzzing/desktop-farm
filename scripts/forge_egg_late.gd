extends RefCounted
## Egg progression: +Y up, +Z toward gallery camera. All shapes are runtime mesh geometry.
const Craft := preload("res://scripts/mesh_craft.gd")
const IVORY := Color("d4a471")
const INNER := Color("ebcaa0")
const YOLK := Color("ed8c08")
const AQUA := Color("6fbeb8")
const AZURE := Color("2e8b99")
const NIGHT := Color("1b1637")
const VIOLET := Color("743ea5")

class Drift extends Node3D:
 var base: Vector3
 var phase: float
 var rise: float
 var spin: float
 func _ready() -> void:
  base = position
 func _process(delta: float) -> void:
  phase += delta
  position = base + Vector3(0, sin(phase * 1.65) * rise, 0)
  rotation.z += spin * delta

static func build(parent: Node3D, form: int) -> void:
 match form:
  4: _halo(parent)
  5: _rift(parent)
  6: _world(parent)
  7: _universe(parent)

static func _drift(root: Node3D, pos: Vector3, rise: float, spin: float = 0.0, phase: float = 0.0) -> Node3D:
 var d := Drift.new()
 d.position = pos
 d.rise = rise
 d.spin = spin
 d.phase = phase
 root.add_child(d)
 return d

static func _mat(c: Color, emission: float = 0.0, roughness: float = 0.58) -> StandardMaterial3D:
 var out := StandardMaterial3D.new()
 out.albedo_color = c
 out.roughness = roughness
 out.metallic_specular = 0.29
 out.cull_mode = BaseMaterial3D.CULL_DISABLED
 if emission > 0.0:
  out.emission_enabled = true
  out.emission = c
  out.emission_energy_multiplier = emission
 return out

static func _mesh(root: Node3D, mesh: Mesh, label: String, mat: Material, p: Vector3 = Vector3.ZERO) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 node.name = label
 node.mesh = mesh
 node.position = p
 node.material_override = mat
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(node)
 return node

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
 if (b-a).cross(c-a).length_squared() < 0.00000000001:
  return
 st.set_color(tint)
 st.add_vertex(a)
 st.add_vertex(b)
 st.add_vertex(c)

static func _facets(root: Node3D, st: SurfaceTool, label: String, glow: float = 0.0) -> void:
 st.generate_normals()
 var mat := _mat(Color.WHITE)
 mat.vertex_color_use_as_albedo = true
 mat.vertex_color_is_srgb = true
 if glow > 0.0:
  mat.emission_enabled = true
  mat.emission = Color("745db8")
  mat.emission_energy_multiplier = glow
 _mesh(root, st.commit(), label, mat)

static func _tube(root: Node3D, line: PackedVector3Array, widths: PackedFloat32Array, color: Color, label: String, glow: float = 0.0) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var rows: Array[PackedVector3Array] = []
 for i in line.size():
  var tangent := (line[mini(i + 1,line.size()-1)] - line[maxi(i-1,0)]).normalized()
  var side := tangent.cross(Vector3.FORWARD).normalized()
  if side.length_squared() < 0.1: side = Vector3.RIGHT
  var thick := tangent.cross(side).normalized() * 0.38
  var w := widths[i]
  rows.append(PackedVector3Array([line[i]-side*w,line[i]+thick*w,line[i]+side*w,line[i]-thick*w]))
 for i in range(rows.size()-1):
  for j in 4:
   var k := (j+1)%4
   var c := color.lightened(0.21 if j == 1 else 0.0).darkened(0.23 if j >= 2 else 0.0)
   var stripe := 0.07 * sin(float(i)*0.81)
   c = c.lightened(maxf(0.0,stripe)).darkened(maxf(0.0,-stripe))
   _tri(st, rows[i][j],rows[i+1][j],rows[i+1][k],c)
   _tri(st, rows[i][j],rows[i+1][k],rows[i][k],c.darkened(.055))
 _facets(root,st,label,glow)

static func _orb(root: Node3D, p: Vector3, r: float, color: Color, label: String, glow: float = 0.0, scale_y: float = 1.0) -> MeshInstance3D:
 var c := Craft.new()
 c.egg(Vector3.ZERO,Vector3(r*2,r*2*scale_y,r*2),label,color,Basis.IDENTITY,12)
 var row: Dictionary = c.surfaces()[0]
 var node := _mesh(root,row["mesh"],label,_mat(color,glow,.31),p)
 return node

static func _gold(root: Node3D, p: Vector3, r: float, label: String) -> void:
 _orb(root,p,r,YOLK,label,.15,.95)
 _orb(root,p+Vector3(-r*.28,r*.28,r*.82),r*.21,Color("ffe2a1"),"YolkGloss",.18,.62).scale.z = .34
 _orb(root,p+Vector3(r*.30,-r*.34,r*.83),r*.084,Color("ffc944"),"YolkBounce",.12,.72).scale.z = .4

static func _speck(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, seed: int) -> void:
 var n := (b-a).cross(c-a).normalized()
 var outward := Vector3(0,0,1 if ((a+b+c).z > 0.0) else -1)
 if n.dot(outward) < 0.0: n = -n
 var u := b-a
 var v := c-a
 var p := a+u*(.21+.09*sin(seed*2.51))+v*(.29+.08*cos(seed*5.63))+n*.002
 var r := .046+.085*absf(sin(seed*1.4))
 var tone := Color("bd8050").lightened(.12*absf(sin(seed*2.13)))
 _tri(st,p-u*r,p-v*r,p+u*r,tone)
 _tri(st,p-u*r,p+u*r,p+v*r*1.16,tone.darkened(.07))

static func _shell_floor(root: Node3D, scale_xy: float = 1.0) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var sizes := [Vector3(.030,.017,.024),Vector3(.21,.087,.11),Vector3(.344,.159,.18),Vector3(.405,.27,.235)]
 for i in 18:
  var a := TAU*i/18.
  var b := TAU*(i+1)/18.
  for j in 3:
   var q: Vector3 = sizes[j]
   var n: Vector3 = sizes[j+1]
   var ra := (.047 if i%2==0 else -.025) if j==2 else 0.0
   var rb := (.047 if i%2==1 else -.025) if j==2 else 0.0
   var p0 := Vector3(q.x*cos(a),q.y,q.z*sin(a))*scale_xy
   var p1 := Vector3(q.x*cos(b),q.y,q.z*sin(b))*scale_xy
   var p2 := Vector3(n.x*cos(a),n.y+ra,n.z*sin(a))*scale_xy
   var p3 := Vector3(n.x*cos(b),n.y+rb,n.z*sin(b))*scale_xy
   var tint := IVORY.lightened(.14 + .12*pow(sin(float(i*25+j*7)),2.0))
   _tri(st,p0,p2,p3,tint)
   _tri(st,p0,p3,p1,tint.darkened(.14))
   if (i+j)%2==0: _speck(st,p0,p3,p1,i*3+j)
   if j==2:
    var u := p2-Vector3(.045*cos(a),.039,.042*sin(a))*scale_xy
    var v := p3-Vector3(.045*cos(b),.039,.042*sin(b))*scale_xy
    var core := Vector3(0,.091,0)*scale_xy
    _tri(st,p2,u,v,INNER)
    _tri(st,p2,v,p3,INNER.lightened(.1))
    _tri(st,u,core,v,IVORY.darkened(.26))
 _facets(root,st,"JaggedShellCradle")

static func _halo(root: Node3D) -> void:
 _shell_floor(root)
 var hub := Vector3(0,.83,0)
 var move := _drift(root,hub,.016,.14)
 var ribbon := PackedVector3Array()
 var widths := PackedFloat32Array()
 for i in 73:
  var a := TAU*i/72.
  var r := .52+.047*cos(a*9)
  ribbon.append(Vector3(r*cos(a),r*sin(a),-.015))
  widths.append(.043+.011*cos(a*9))
 _tube(move,ribbon,widths,AQUA,"NineLobedAlbumenRing")
 for i in 9:
  var a := TAU*i/9.
  var p := Vector3(cos(a),sin(a),.03)*.513
  _orb(move,p,.136,AQUA.lightened(.1),"AlbumenLobe",.02,.94).scale.z = .61
  _gold(move,p+Vector3(0,0,.068),.103,"SmallYolk")
  var n := p.rotated(Vector3.BACK,.17)*.82
  _orb(move,n,.026,Color("e5e0b2"),"AlbumenBubble",.03)
 var middle := _drift(root,hub+Vector3(0,0,.11),.024)
 _gold(middle,Vector3.ZERO,.288,"SunYolk")
 var spoke := PackedVector3Array([Vector3(0,.13,-.08),Vector3(0,.34,-.065),Vector3(-.056,.52,-.04),Vector3(0,.68,-.08)])
 _tube(root,spoke,PackedFloat32Array([.13,.086,.055,.03]),AQUA,"AlbumenStem")

static func _rift(root: Node3D) -> void:
 _shell_floor(root,.91)
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var outline := PackedVector3Array([Vector3(-.07,.21,0),Vector3(-.16,.36,.02),Vector3(-.13,.44,.02),Vector3(-.26,.63,0),Vector3(-.20,.76,.03),Vector3(-.31,.89,.01),Vector3(-.24,1.01,.02),Vector3(-.23,1.14,.01),Vector3(-.11,1.23,0),Vector3(-.10,1.39,.025),Vector3(.015,1.61,.00),Vector3(.077,1.39,.03),Vector3(.08,1.22,0),Vector3(.21,1.13,.03),Vector3(.20,1.00,.04),Vector3(.28,.84,.01),Vector3(.21,.69,.02),Vector3(.22,.54,.02),Vector3(.11,.4,.02),Vector3(.03,.24,0)])
 var core := Vector3(0,.86,.085)
 for i in outline.size():
  var a := outline[i]
  var b := outline[(i+1)%outline.size()]
  var c := (a-core)*.82+core+Vector3(0,0,.026)
  var d := (b-core)*.82+core+Vector3(0,0,.026)
  _tri(st,a,b,d,VIOLET.lightened(.26).darkened(.08*(i%3)))
  _tri(st,a,d,c,Color("ac79c7"))
  _tri(st,c,d,core,NIGHT.lightened(.13*pow(sin(float(i*77)),2.0)))
 _facets(root,st,"JaggedAmethystWindow",.075)
 for i in 17:
  var x := (.058+.075*absf(sin(i*6.1)))*sin(i*4.73)
  var y := .37+fmod(i*.264,1.00)
  _spark(root,Vector3(x,y,.14),.020+.017*float(i%3),Color("b78ff0"))
 for half in 2:
  var p := PackedVector3Array()
  var w := PackedFloat32Array()
  for i in 35:
   var t := i/34.
   var a := t*TAU*1.02 + half*PI - .98
   p.append(Vector3(cos(a)*(.42+.14*sin(PI*t)), .20+1.40*t, sin(a)*.25))
   w.append(.011+.105*pow(maxf(0.0,sin(PI*t)),.62))
  _tube(root,p,w,AQUA.lightened(.08*half),"AlbumenHelix")
  for i in 35:
   p[i] += Vector3(.018,-.028,.041)
   w[i] *= .39
  _tube(root,p,w,Color("b6d8c5"),"HelixGlint")
 var pearl := _drift(root,Vector3(0,.879,.225),.028)
 _gold(pearl,Vector3.ZERO,.153,"RiftYolk")

static func _spark(root: Node3D, p: Vector3, r: float, color: Color) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var v := PackedVector3Array([Vector3(-r,0,0),Vector3(-r*.16,r*.18,0),Vector3(0,r*1.65,0),Vector3(r*.16,r*.18,0),Vector3(r,0,0),Vector3(r*.16,-r*.18,0),Vector3(0,-r*1.65,0),Vector3(-r*.16,-r*.18,0)])
 for i in 8:
  _tri(st,v[i],v[(i+1)%8],Vector3(0,0,.008),color)
 st.generate_normals()
 _mesh(root,st.commit(),"FourPointStar",_mat(color,.28),p)

# Irregular aperture ring with curvature and thickness, open only at front.
static func _frame(root: Node3D, split: bool) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var span := .68 if split else .605
 var height := .68 if split else .753
 var center := .83
 var steps := 30
 var sections := [[0,steps]] if not split else [[-5,5],[10,20]]
 for sec: Array in sections:
  for i in range(sec[0],sec[1]):
   var rows: Array[PackedVector3Array] = []
   for j in [i,i+1]:
    var a: float = TAU*float(j)/steps
    var egg := 1.0-.20*sin(a) if not split else 1.0-.10*sin(a)
    var crack := 1.0 + .064*sin(j*2.35) + .075*sin(j*3.66)
    var outer := Vector3(span*egg*cos(a),center+height*sin(a),-.035)
    var shoulder := Vector3(outer.x*.975,center+(outer.y-center)*.96,.130)
    var inside := Vector3(outer.x*crack*.765,center+(outer.y-center)*crack*.776,.29)
    if split:
     outer.x += signf(cos(a))*.130
     shoulder.x += signf(cos(a))*.131
     inside.x += signf(cos(a))*.088
    var rim := inside + Vector3(-.034*cos(a),-.034*sin(a),-.035)
    var back := Vector3(outer.x*.81, center+(outer.y-center)*.86,-.30)
    rows.append(PackedVector3Array([back,outer,shoulder,inside,rim]))
   for k in 4:
    var tint := IVORY.lightened(.12+.16*pow(sin(float(i*21+k*9)),2.0))
    if k==3: tint = INNER.lightened(.25)
    _tri(st,rows[0][k], rows[1][k], rows[1][k+1], tint)
    _tri(st,rows[0][k], rows[1][k+1], rows[0][k+1],tint.darkened(.15))
    if k==2 and i%4!=1: _speck(st,rows[0][k],rows[1][k+1],rows[0][k+1],i)
 _facets(root,st,"PartedEggshell" if split else "BrokenEggAperture")

static func _dish(root: Node3D, size: Vector2, label: String, low: Color, high: Color) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var mid := Vector3(0,.83,-.29)
 for i in 32:
  var a := TAU*i/32.
  var b := TAU*(i+1)/32.
  var edge_a := Vector3(cos(a)*size.x*(1.0-.15*sin(a)),sin(a)*size.y,.27)+mid
  var edge_b := Vector3(cos(b)*size.x*(1.0-.15*sin(b)),sin(b)*size.y,.27)+mid
  var tone := lerpf(0.08,0.85,(sin((a+b)*.5)+1.0)*.5)
  _tri(st,mid,edge_a,edge_b,low.lerp(high,tone))
 _facets(root,st,label)

static func _cliff(root: Node3D, p: Vector3, radius: float, turf: Color, stone: Color, seed: int) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var ridge := PackedVector3Array()
 for i in 10:
  var a := TAU*i/10.
  var r := radius*(.82+.21*absf(sin(i*8.71+seed)))
  ridge.append(p+Vector3(cos(a)*r,.025*absf(cos(i*4.7+seed)),sin(a)*r*.79))
 for i in 10:
  var a := ridge[i]
  var b := ridge[(i+1)%10]
  var z := Vector3(.006*sin(i*6.1),-.034,.01*cos(i*7.4))
  var zz := Vector3(.015*cos(i*8.7),-.119-.035*absf(cos(i*4.77)),.009*sin(i*9.1))
  _tri(st,p+Vector3(0,.016,0),b,a,turf.lightened(.06*absf(sin(i*3.12+seed))))
  _tri(st,a,b,b+z,turf.darkened(.26))
  _tri(st,a,b+z,a+z,turf.darkened(.2))
  _tri(st,a+z,b+z,b+zz,stone.lightened(.17*absf(sin(i*4.73+seed))))
  _tri(st,a+z,b+zz,a+zz,stone.darkened(.19*absf(cos(i*3.19+seed))))
 _facets(root,st,"SculptedMossCliff")

static func _world(root: Node3D) -> void:
 _dish(root,Vector2(.52,.618),"EggWorldSky",Color("194b67"),Color("428e9b"))
 _frame(root,false)
 var c := Craft.new()
 var turf_colors := [Color("6c951e"),Color("6b831c"),Color("859f26"),Color("456e27")]
 var stones := [Color("6c6845"),Color("85805a"),Color("676247")]
 for side: float in [-1.0,1.0]:
  for i in 3:
   var x: float = side*(.286+.056*cos(i*1.7))
   var y := .43 + i*.104 + .025*side
   var z := .155-i*.136
   _cliff(root,Vector3(x,y,z),.175,turf_colors[i],stones[i],i+int(side)*2)
   for j in 3:
    var t := i*7.3+j*5.1+side
    var q := Vector3(x+sin(t)*.096,y+.023,z+cos(t)*.082)
    var h := .039 + .033*absf(sin(t))
    c.rod(q,q+Vector3(0,h,0),.011,"SaplingBark",Color("6b482a"),.007,5)
    c.egg(q+Vector3(0,h,0),Vector3(.092,.089,.083),"TerraceCanopy%d"%(j%3),turf_colors[(j+1)%4],Basis.IDENTITY,7)
    c.egg(q+Vector3(.031*sin(t),h+.023,.009),Vector3(.065,.058,.065),"TerraceCanopyDetail",Color("88a531"),Basis.IDENTITY,7)
    c.egg(Vector3(x+sin(t)*.134,y-.078,z+cos(t)*.101),Vector3(.045,.131,.054),"CliffGrain",Color("8b8462"),Basis(Vector3.BACK,.05*sin(t)),6)
 c.rod(Vector3(0,.293,.12),Vector3(0,.32,.12),.154,"AzureBasin",Color("27a8ad"),.181,14)
 c.rod(Vector3(0,.626,-.121),Vector3(0,.64,-.121),.116,"HighSpring",Color("31a3b9"),.129,12)
 for i in 3:
  var q := Vector3(-.25+i*.243,.963+.017*sin(i*7.4),-.05)
  for j in 3:
   c.egg(q+Vector3(j*.049,absf(sin(j*5.1))*.028,0),Vector3(.089,.05,.047),"PocketCloud",Color("c8e0d5"),Basis.IDENTITY,7)
 c.mount(root)
 var river := PackedVector3Array([Vector3(-.105,.657,-.233),Vector3(-.057,.649,-.163),Vector3(0,.649,-.077),Vector3(.006,.615,.013),Vector3(.018,.504,.055),Vector3(.03,.380,.123),Vector3(.048,.343,.173),Vector3(.063,.336,.217)])
 _tube(root,river,PackedFloat32Array([.045,.088,.105,.11,.093,.096,.10,.066]),Color("2ba7bb"),"CurvingWatercourse",.03)
 for i in 4:
  var x := (i-1.5)*.045
  var p := PackedVector3Array([Vector3(x,.649,-.012),Vector3(x,.619,.04),Vector3(x*.97,.567,.085),Vector3(x*.95,.397,.133),Vector3(x*1.16,.341,.190)])
  _tube(root,p,PackedFloat32Array([.008,.014,.011,.011,.007]),Color("86d7d0").lightened(.15*float(i%2)),"CascadeWhitewater",.035)
 for i in 6:
  var a := i*TAU/6.
  var mist := _drift(root,Vector3(cos(a)*.101,.367+sin(a)*.016,.178+sin(a)*.034),.013,0,a)
  _orb(mist,Vector3.ZERO,.018,Color("cae7d1"),"RollingFoam",.06,.6)
 _gold(root,Vector3(.009,1.136,.039),.113,"WorldSun")

static func _universe(root: Node3D) -> void:
 _dish(root,Vector2(.727,.596),"DeepSpaceBowl",Color("151630"),Color("332654"))
 _frame(root,true)
 _shell_floor(root,.87)
 var center := Vector3(0,.846,.157)
 var arms := _drift(root,center,.009,.23)
 for arm in 4:
  var path := PackedVector3Array()
  var w := PackedFloat32Array()
  for i in 38:
   var t := i/37.
   var a := .58+arm*PI*.5+t*TAU*.91
   var r := .05+t*.536
   path.append(Vector3(cos(a)*r,sin(a)*r*.85,-.013+t*.010+arm*.015))
   w.append(.005+.074*pow(maxf(0.0,sin(PI*t)),.71))
  var colors := [Color("9c5edf"),Color("4d82cb"),Color("aa70d6"),Color("629fd4")]
  _tube(arms,path,w,colors[arm],"SpiralNebula",.10)
  for i in path.size():
   path[i].z += .021
   w[i] *= .35
  _tube(arms,path,w,Color("dbb9db").lerp(AQUA,.21*arm),"NebulaLuminousCore",.075)
 for i in 21:
  var a := i*2.39996
  var r := .16+.40*sqrt(i/20.)
  _spark(arms,Vector3(cos(a)*r,sin(a)*r*.84,.063+.014*sin(7.*i)),.009+.013*float(i%4),Color("ffca61") if i%4==0 else Color("c6d8f0"))
 _gold(root,center+Vector3(0,0,.104),.177,"GalaxyYolkSun")
 var moons := [Vector3(.389,1.16,.258),Vector3(-.415,.984,.25),Vector3(-.303,.557,.235),Vector3(.429,.617,.247)]
 var palette := [Color("b355a4"),Color("549dd2"),Color("8559b0"),Color("e0878f")]
 for i in 4:
  var moon := _drift(root,moons[i],.017,0.0,i*1.7)
  _orb(moon,Vector3.ZERO,.064+.012*(i%2),palette[i],"MiniaturePlanet",.055)
  if i==3:
   var path := PackedVector3Array()
   var widths := PackedFloat32Array()
   for j in 33:
    var a := TAU*j/32.
    path.append(Vector3(.114*cos(a),.039*sin(a),.082*sin(a)).rotated(Vector3.BACK,.32))
    widths.append(.009)
   _tube(moon,path,widths,Color("e7af56"),"YolkPlanetRing",.07)
 for i in 6:
  var x := sin(i*4.77)*.74
  var y: float = [.31,1.48,.37,1.46,.26,1.45][i]
  var shard := _drift(root,Vector3(x,y,.169),.021,.13*(i%3-1),i*1.4)
  _orb(shard,Vector3.ZERO,.04+.012*(i%2),IVORY.lightened(.2),"FloatingShellChip",0.0,.7).scale.x = 1.3

