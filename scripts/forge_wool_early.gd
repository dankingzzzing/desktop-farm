extends RefCounted
## A fleece gathered at the waist and its first magical spinning, in local gallery coordinates.
## +Y is the upward axis of the model; +Z is its illustrated face.
const CREAM := Color("d1b1a0")
const LIT := Color("dfc4aa")
const FOLD := Color("b28f90")
const ROSE := Color("c29e9b")
const YARN := Color("d1b09c")
const JADE := Color("19777a")
const MINT := Color("328e87")

static func build(parent: Node3D, form: int) -> void:
 var body := Node3D.new()
 body.name = "FleeceSheaf" if form==0 else "WoundFleece"
 parent.add_child(body)
 if form==0:
  _sheaf(body)
 else:
  _ball(body)

static func _surface() -> SurfaceTool:
 var s := SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 return s

static func _mount(root: Node3D, st: SurfaceTool, title: String) -> void:
 var part := MeshInstance3D.new()
 part.name = title
 part.mesh = st.commit()
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo = true
 mat.vertex_color_is_srgb = true
 mat.roughness = .94
 mat.metallic_specular = .18
 part.material_override = mat
 root.add_child(part)

static func _face(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3, outward: Vector3,col: Color) -> void:
 var norm := (c-a).cross(b-a)
 if norm.length_squared()<0.00000000001:return
 if norm.dot(outward)<0.:
  var swap:=c
  c=b
  b=swap
  norm=-norm
 norm=norm.normalized()
 for v: Vector3 in [a,b,c]:
  st.set_normal(norm)
  st.set_color(col)
  st.add_vertex(v)

## Variable ellipse along a curve; its cross section follows either a sphere or the gallery face.
static func _rope(st: SurfaceTool, points: Array[Vector3], widths: PackedFloat32Array, depth: float,
 col: Color, sides: int=8, center: Variant=null) -> void:
 var prev := PackedVector3Array()
 for i in points.size():
  var along := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
  var axis := Vector3(0,0,1) if center==null else (points[i]-Vector3(center)).normalized()
  if absf(along.dot(axis))>.97:axis=Vector3(.91,.415,0)
  var across := along.cross(axis).normalized()
  var normal := across.cross(along).normalized()
  var ring := PackedVector3Array()
  for j in sides:
   var theta := TAU*float(j)/sides
   ring.append(points[i]+widths[i]*(across*cos(theta)+normal*sin(theta)*depth))
  if not prev.is_empty():
   for j in sides:
    var n := (j+1)%sides
    var mid := (points[i]+points[i-1])*.5
    var out := (ring[j]+prev[n])*.5-mid
    var c := col.darkened(.04*(.5+.5*cos(float(j)*1.8+float(i)*.32)))
    _face(st,prev[j],ring[j],ring[n],out,c)
    _face(st,prev[j],ring[n],prev[n],out,c)
  if i==0 or i==points.size()-1:
   var sign_dir := -1. if i==0 else 1.
   for j in sides:_face(st,points[i],ring[j],ring[(j+1)%sides],along*sign_dir,col)
  prev=ring

## Volumes are pinched and twisted together. Longitudinal valleys are modelled into their surfaces.
static func _tuft(root: Node3D, title: String, origin: Vector3, radii: Vector3, skew: float, lobes: int, twist: float, seed_value: float) -> void:
 var st := _surface()
 var rings: Array[PackedVector3Array]=[]
 var centers: Array[Vector3]=[]
 var sectors:=24
 var lat:=9
 for j in lat+1:
  var t:=float(j)/lat
  var s:=pow(maxf(.0,sin(PI*t)),.67)*(1.08-.18*t)
  var phase:=seed_value+twist*(t-.5)
  var core:=origin+Vector3(skew*(t-.5)+.03*sin(TAU*t+seed_value)*s,t*radii.y,0)
  var ring:=PackedVector3Array()
  for i in sectors:
   var a:=TAU*float(i)/sectors+phase*.30
   var ripple:=.866+.155*cos(a*lobes-phase*3.)+.032*sin(3.*a+phase)
   var y:=.017*sin(3.*a+.6*j+seed_value)*s
   ring.append(core+Vector3(radii.x*s*ripple*cos(a),y,radii.z*s*ripple*sin(a)))
  rings.append(ring)
  centers.append(core)
 for j in lat:
  for i in sectors:
   var n:=(i+1)%sectors
   var a:=rings[j][i]
   var b:=rings[j][n]
   var c:=rings[j+1][n]
   var d:=rings[j+1][i]
   var out:=(a+c)*.5-(centers[j]+centers[j+1])*.5
   out.y=(float(j)+.5-lat*.5)*.065
   var angle:float=TAU*(float(i)+.5)/sectors
   var fold:float=.5+.5*cos(angle*lobes-(seed_value+twist*((float(j)+.5)/lat-.5))*2.)
   var tint:Color=FOLD.lerp(LIT,.24+.66*fold).lerp(CREAM,.18)
   _face(st,a,b,c,out,tint)
   _face(st,a,c,d,out,tint.darkened(.014))
 _mount(root,st,title)

static func _sheaf(root: Node3D) -> void:
 _tuft(root,"TaperedLowerLock",Vector3(0,-.017,0),Vector3(.295,.567,.226),.056,5,1.1,.71)
 _tuft(root,"RolledCrown",Vector3(.003,.473,0),Vector3(.402,.805,.298),.090,4,1.52,1.18)
 var st:=_surface()
 # Two asymmetrical spiral locks fold back into the gathered fleece.
 # Broad nacre-coloured locks grow from inside the sheaf, crest, then turn back into its side.
 _swept_lock(st,[Vector3(-.02,.48,.06),Vector3(-.16,.57,.17),Vector3(-.260,.75,.18),Vector3(-.214,.91,.231),Vector3(-.12,1.063,.235),Vector3(.005,1.18,.149),Vector3(.096,1.233,.077),Vector3(.152,1.187,.038)],[.024,.074,.102,.122,.131,.117,.082,.014],LIT)
 _swept_lock(st,[Vector3(.012,.49,.09),Vector3(-.047,.612,.215),Vector3(-.019,.767,.267),Vector3(.088,.908,.271),Vector3(.197,1.051,.206),Vector3(.223,1.113,.143),Vector3(.198,1.135,.083)],[.012,.063,.102,.127,.126,.080,.014],CREAM)
 _swept_lock(st,[Vector3(-.008,.50,.031),Vector3(-.064,.383,.173),Vector3(-.105,.297,.198),Vector3(-.053,.178,.159),Vector3(.017,.064,.081),Vector3(.011,.004,.013)],[.010,.055,.080,.071,.046,.006],CREAM)
 _lock(st,Vector3(.211,.789,.177),.170,-.29,1.,ROSE)
 _lock(st,Vector3(-.161,1.095,.075),.135,.71,-1.,CREAM)
 _lock(st,Vector3(-.091,.254,.137),.095,1.67,-1.,ROSE)
 _mount(root,st,"DirectionalRolledLocks")
 var tie:=_surface()
 for coil in 2:
  var pts:Array[Vector3]=[];var widths:=PackedFloat32Array()
  for i in 73:
   var a:=TAU*float(i)/72.
   var ply:=a*6.+coil*PI
   var raise:=.017*sin(a+.7)+.019*sin(ply)
   pts.append(Vector3(.003+(.170+.018*cos(ply))*cos(a),.507+raise,(.134+.016*cos(ply))*sin(a)))
   widths.append(.030)
  _rope(tie,pts,widths,.94,JADE if coil==1 else MINT,7,Vector3(0,.503,0))
 _mount(root,tie,"BraidedTealWaist")

static func _swept_lock(st:SurfaceTool, ctrl:Array, sizes:Array,col:Color)->void:
 var pts:Array[Vector3]=[];var w:=PackedFloat32Array()
 for k in ctrl.size()-1:
  for j in 3:
   var t:=float(j)/3.
   var from:Vector3=ctrl[k];var to:Vector3=ctrl[k+1]
   var prev:Vector3=ctrl[maxi(k-1,0)];var following:Vector3=ctrl[mini(k+2,ctrl.size()-1)]
   pts.append(from.cubic_interpolate(to,prev,following,t))
   w.append(lerpf(sizes[k],sizes[k+1],t))
 pts.append(ctrl[-1]);w.append(sizes[-1])
 _rope(st,pts,w,.58,col,8)

static func _lock(st: SurfaceTool,p: Vector3,r: float,angle:float,side:float,col: Color) -> void:
 var pts:Array[Vector3]=[];var w:=PackedFloat32Array()
 for i in 25:
  var t:=float(i)/24.
  var a:=angle+side*TAU*(.86*t+.04)
  var radius:=r*lerpf(1.,.055,t)
  pts.append(p+Vector3(radius*cos(a),radius*sin(a),r*(.13+.46*t-.94*(1.-smoothstep(0.,.31,t)))))
  w.append(r*lerpf(.44,.060,t)*lerpf(.74,1.,minf(t*8.,1.)))
 _rope(st,pts,w,.86,col,8)

static func _ball(root: Node3D) -> void:
 var org:=Vector3(0,.386,0)
 var rad:=Vector3(.375,.388,.29)
 # A shaded foundation means the gaps in the wound fibre show natural contact shadow.
 _tuft(root,"YarnHeart",Vector3(0,.002,0),Vector3(.351,.774,.268),.012,3,.17,.10)
 var base:=_surface()
 # Continuous unwinding helix about a diagonal axis. The front and the back are both finished.
 var pts:Array[Vector3]=[];var w:=PackedFloat32Array()
 for i in 281:
  var t:=float(i)/280.
  var a:=TAU*(9.20*t+.13)
  var h:=lerpf(-.972,.972,t)
  var circ:=sqrt(maxf(0.,1.-h*h))
  var pos:=Vector3(circ*cos(a),h,circ*sin(a)).rotated(Vector3.BACK,.58)
  pts.append(org+pos*rad)
  w.append(.046)
 _rope(base,pts,w,.66,YARN,8,org)
 _mount(root,base,"ContinuousDiagonalYarn")
 # A second group of almost parallel loops spirals across the first winding and breaks the pattern.
 var top:=_surface()
 for i in 4:
  var band:Array[Vector3]=[];var ww:=PackedFloat32Array()
  for j in 61:
   var a:=TAU*float(j)/60.
   var lat:float=-.39+.186*i+.046*sin(2.*a+.4)
   var c:=sqrt(1.-lat*lat)
   var dir:=Vector3(c*cos(a),lat,c*sin(a)).rotated(Vector3.BACK,-.82)
   var offset:=.018+.013*smoothstep(-.35,.32,dir.z)
   band.append(org+dir*(rad+Vector3.ONE*offset))
   ww.append(.043)
  _rope(top,band,ww,.79,LIT.lerp(ROSE,.22+float(i%2)*.18),8,org)
 _mount(root,top,"OverwoundHanks")
 # Long unbroken strand leaves the ball and draws a generous question-mark curl above it.
 var loose:=_surface()
 var ctrl:Array[Vector3]=[Vector3(.19,.31,.271),Vector3(.067,.47,.329),Vector3(-.147,.65,.232),Vector3(-.223,.79,.087),Vector3(-.190,.895,.025),Vector3(-.022,.986,.008),Vector3(.188,1.068,0),Vector3(.247,1.198,.006),Vector3(.175,1.319,.021),Vector3(.015,1.354,.026),Vector3(-.149,1.292,.034),Vector3(-.222,1.171,.054),Vector3(-.157,1.104,.067),Vector3(-.057,1.127,.074),Vector3(-.037,1.181,.075)]
 var curve:Array[Vector3]=[];var ww:=PackedFloat32Array()
 for k in ctrl.size()-1:
  for j in 3:
   var t:=float(j)/3.
   var p:=ctrl[k].cubic_interpolate(ctrl[k+1],ctrl[maxi(0,k-1)],ctrl[mini(k+2,ctrl.size()-1)],t)
   curve.append(p)
   var f:=(k+t)/(ctrl.size()-1.)
   ww.append(lerpf(.052,.010,pow(f,3.))*(.82+.18*sin(minf(1.,f/.12)*PI*.5)))
 curve.append(ctrl[-1]);ww.append(.006)
 _rope(loose,curve,ww,.84,CREAM,8)
 _mount(root,loose,"LiftedHookedStrand")
