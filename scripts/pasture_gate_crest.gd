extends RefCounted
## A carved, two-sided finial at the roadside jamb. The actual field, leaf
## and posts still govern everything the player can touch. No text, physics,
## per-frame work or file/GLB dependency is added to an ordinary gate.
const WIDTH:=.37
const HEIGHT:=.29
const WOOD:=Color("be9269")
const OAK:=Color("83694c")
const WAX:=Color("e3c69a")
const GROOVE:=Color("695440")
const PROFILES:={
 # Front-facing cattle: turned-up horn ends and ears frame a long muzzle.
 "cattle":[[.05,.94],[.12,.79],[.24,.77],[.29,.84],[.39,.83],[.44,.78],[.61,.81],[.71,.80],[.80,.76],[.88,.80],[.96,.96],[.97,.78],[.91,.67],[.81,.63],[.91,.59],[.95,.50],[.86,.45],[.77,.50],[.71,.58],[.69,.36],[.65,.18],[.57,.10],[.39,.10],[.32,.18],[.28,.39],[.27,.58],[.19,.46],[.09,.44],[.04,.51],[.09,.61],[.19,.65],[.08,.70],[.03,.79]],
 # A wool corona above a narrowing face; dropped ears not horns.
 "sheep":[[.07,.53],[.13,.64],[.24,.68],[.22,.79],[.29,.88],[.36,.89],[.42,.98],[.52,.97],[.57,.91],[.65,.94],[.73,.88],[.76,.79],[.82,.75],[.80,.65],[.90,.59],[.96,.47],[.91,.38],[.82,.40],[.73,.52],[.67,.39],[.63,.20],[.54,.11],[.44,.11],[.34,.20],[.30,.39],[.26,.52],[.18,.39],[.10,.37],[.04,.44]],
 # Angular ears and a low, broad jaw make the boar crest readable at dusk.
 "pigs":[[.10,.95],[.21,.91],[.34,.79],[.45,.84],[.59,.83],[.68,.78],[.81,.91],[.92,.95],[.88,.66],[.81,.59],[.85,.45],[.83,.32],[.74,.20],[.63,.13],[.37,.13],[.24,.20],[.15,.33],[.14,.46],[.18,.58],[.13,.68]],
 # Chicken shown in profile: lifted tail, breast and three-lobed comb.
 "poultry":[[.03,.63],[.15,.55],[.10,.70],[.26,.59],[.32,.54],[.43,.54],[.52,.63],[.57,.72],[.56,.83],[.60,.91],[.65,.85],[.67,.99],[.73,.92],[.76,.98],[.81,.89],[.82,.82],[.86,.76],[.98,.71],[.85,.67],[.84,.62],[.79,.62],[.80,.48],[.77,.38],[.67,.26],[.55,.19],[.54,.11],[.44,.10],[.43,.19],[.29,.23],[.18,.33],[.12,.43],[.05,.49]]
}
static var _meshes:Dictionary={}
static var _material:StandardMaterial3D

static func mount(zone:String)->MeshInstance3D:
 if not PROFILES.has(zone):return null
 if not _meshes.has(zone):_meshes[zone]=_carve(zone)
 var n:=MeshInstance3D.new()
 n.name="PastureCrest_"+zone
 n.mesh=_meshes[zone]
 if _material==null:
  _material=StandardMaterial3D.new()
  _material.vertex_color_use_as_albedo=true
  _material.roughness=.94
 n.material_override=_material
 n.set_meta("batchable",false)
 return n

static func _carve(zone:String)->ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # The little square foot is mortised into the existing post, not mounted
 # at a fixed world-space height. Its grain and edge belong to the same mesh.
 _solid(st,[[.35,-.035],[.65,-.035],[.62,.10],[.56,.16],[.43,.16],[.38,.10]],.054,OAK,WAX)
 _solid(st,PROFILES[zone],.037,WOOD,WAX)
 match zone:
  "cattle":
   _solid(st,[[.32,.30],[.40,.33],[.59,.33],[.68,.28],[.66,.16],[.58,.12],[.39,.12],[.32,.17]],.043,WAX,WOOD)
   for x:float in [.42,.58]:_spot(st,x,.25,.019,.047)
   for x:float in [.34,.65]:_spot(st,x,.57,.014,.041)
  "sheep":
   _solid(st,[[.32,.65],[.39,.69],[.46,.64],[.53,.69],[.62,.64],[.70,.66],[.65,.47],[.61,.26],[.53,.16],[.44,.17],[.36,.28]],.043,OAK,WOOD)
   for x:float in [.40,.60]:_spot(st,x,.53,.015,.047)
  "pigs":
   _solid(st,[[.29,.40],[.34,.47],[.65,.47],[.71,.40],[.69,.29],[.61,.24],[.39,.24],[.31,.29]],.046,WAX,WOOD)
   for x:float in [.43,.57]:_spot(st,x,.36,.022,.050)
   for x:float in [.32,.69]:_spot(st,x,.58,.016,.041)
  "poultry":
   _solid(st,[[.24,.49],[.40,.48],[.54,.54],[.65,.57],[.62,.46],[.56,.36],[.44,.32],[.34,.35]],.043,OAK,WOOD)
   _spot(st,.76,.74,.016,.041)
 st.index()
 return st.commit()

static func _spot(st:SurfaceTool,x:float,y:float,r:float,side:float)->void:
 var rim:Array=[]
 for i in 8:
  var a:=TAU*float(i)/8.
  rim.append([x+cos(a)*r,y+sin(a)*r*WIDTH/HEIGHT])
 _solid(st,rim,side,GROOVE,OAK)

static func _solid(st:SurfaceTool,points:Array,d:float,face:Color,edge:Color)->void:
 var p:=PackedVector2Array()
 var center:=Vector2.ZERO
 for v:Array in points:
  var q:=Vector2(float(v[0]),float(v[1]))
  p.append(q);center+=q
 center/=p.size()
 var ix:=Geometry2D.triangulate_polygon(p)
 assert(ix.size()>0)
 var inner:=PackedVector2Array()
 for q in p:inner.append(q.lerp(center,.048))
 for sign_x:float in [-1.,1.]:
  var out:=Vector3.RIGHT*sign_x
  for j in range(0,ix.size(),3):
   _tri(st,_v(inner[ix[j]],d*sign_x),_v(inner[ix[j+1]],d*sign_x),_v(inner[ix[j+2]],d*sign_x),out,face)
  for i in p.size():
   var k:=(i+1)%p.size()
   var a:=_v(p[i],(d-.004)*sign_x)
   var b:=_v(p[k],(d-.004)*sign_x)
   var c:=_v(inner[k],d*sign_x)
   var e:=_v(inner[i],d*sign_x)
   _tri(st,a,b,c,out,edge);_tri(st,a,c,e,out,edge)
 var clockwise:=Geometry2D.is_polygon_clockwise(p)
 for i in p.size():
  var k:=(i+1)%p.size()
  var a:=_v(p[i],-d+.004);var b:=_v(p[k],-d+.004)
  var c:=_v(p[k],d-.004);var e:=_v(p[i],d-.004)
  var exterior:=(b-a).cross(Vector3.RIGHT)
  if clockwise:exterior=-exterior
  _tri(st,a,b,c,exterior,OAK);_tri(st,a,c,e,exterior,OAK)

static func _v(p:Vector2,x:float)->Vector3:
 return Vector3(x,p.y*HEIGHT,(.5-p.x)*WIDTH)

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3,col:Color)->void:
 var n:=(c-a).cross(b-a)
 if n.length_squared()<1e-17:return
 if n.dot(out)<0.:
  var tmp:=b;b=c;c=tmp;n=-n
 n=n.normalized()
 for q in [a,b,c]:
  st.set_color(col);st.set_normal(n);st.add_vertex(q)
