extends RefCounted

# Painted fittings follow the existing GLB profiles in vessel coordinates.
# A single cached surface per design, never per supply tick or per animal.
const JADE:=Color("317d7c")
const AMBER:=Color("b65b2e")
const MILK:=Color("ffe9b7")
const BRASS:=Color("e9a648")
const IRON:=Color("414e49")
const OCHRE:=Color("ddb05d")
const SEGMENTS:=32
var tool: SurfaceTool
var curved_mark:=Vector2.ZERO

func make(model: String) -> ArrayMesh:
 tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 match model:
  "bowl_feed","bowl_water":_bowl(model=="bowl_water")
  "drinker_poultry","pond_feeder","feeder_poultry":_hopper(model=="drinker_poultry",.2 if model=="pond_feeder" else 0.)
  "trough_feed","trough_water":_wood(model=="trough_water")
  "trough_pig_feed":_stone()
  _:return null
 var paint:=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.roughness=.67
 tool.set_material(paint)
 tool.index()
 return tool.commit()

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
 if curved_mark.x>0.:
  a=_project(a);b=_project(b);c=_project(c);d=_project(d)
 tool.set_color(tint)
 tool.set_normal((c-a).cross(b-a).normalized())
 for p in [a,b,c,a,c,d]:tool.add_vertex(p)

# Bend the stamp around the taper so side views don't reveal a floating decal.
func _project(p: Vector3) -> Vector3:
 var radius:=curved_mark.x-(p.y-curved_mark.y)*.06
 var rim:=Vector2(p.x,p.z).normalized()*radius
 return Vector3(rim.x,p.y,rim.y)

# A lathed annulus rather than a capped cylinder: the feed must stay visible.
func _ring(y: float,r: float,y2: float,r2: float,tint: Color) -> void:
 for i in SEGMENTS:
  var angle:=TAU*i/SEGMENTS
  var a:=Vector3(cos(angle),0,sin(angle))
  var b:=Vector3(cos(angle+TAU/SEGMENTS),0,sin(angle+TAU/SEGMENTS))
  _quad(a*r+Vector3.UP*y,b*r+Vector3.UP*y,b*r2+Vector3.UP*y2,a*r2+Vector3.UP*y2,tint)

func _bowl(water: bool) -> void:
 var glaze:=JADE if water else AMBER
 _ring(.072,.244,.139,.238,glaze)
 _ring(.139,.238,.142,.233,MILK)
 _ring(.142,.233,.142,.205,MILK)
 _ring(.063,.2445,.069,.244,BRASS)
 # Repeat around the entire bowl, including the side facing away from spawn.
 for i in 6:
  var outward:=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/6.)
  _emblem(outward*.244+Vector3.UP*.105,outward,.027,water)

func _hopper(water: bool,h: float) -> void:
 if water:
  _ring(.127,.232,.175,.229,JADE)
  _ring(.327,.221,.358,.219,JADE)
  _ring(.375,.215,.396,.2,BRASS)
  _ring(.11,.35,.113,.293,JADE)
 else:
  _ring(h+.134,.181,h+.162,.179,AMBER)
  _ring(h+.354,.169,h+.398,.166,AMBER)
  _ring(h+.45,.231,h+.469,.205,BRASS)
  _ring(h+.553,.085,h+.594,.025,BRASS)
  _ring(h+.11,.33,h+.104,.27,BRASS)
 curved_mark=Vector2(.228 if water else .176,h+.252)
 for i in 4:
  var outward:=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/4.)
  _emblem(outward*(.228 if water else .177)+Vector3.UP*(h+.252),outward,.07,water,JADE if water else AMBER)
 curved_mark=Vector2.ZERO

func _wood(water: bool) -> void:
 for side: float in [-1.,1.]:
  var n:=Vector3.BACK*side
  for pos: float in [-.78,.78]:
   # Fold the strap over the bevel and turn it onto the top board.
   var a:=Vector3.RIGHT*(pos-.054)
   var b:=Vector3.RIGHT*(pos+.054)
   var curve: Array[Vector3]=[n*.444+Vector3.UP*.275,n*.444+Vector3.UP*.625,n*.434+Vector3.UP*.653,n*.405+Vector3.UP*.664,n*.372+Vector3.UP*.664]
   for i in curve.size()-1:
    if side>0:_quad(a+curve[i],a+curve[i+1],b+curve[i+1],b+curve[i],IRON)
    else:_quad(b+curve[i],b+curve[i+1],a+curve[i+1],a+curve[i],IRON)
   for y in [.318,.572]:
    _diamond(n*.447+Vector3(pos,y,0),Vector3.RIGHT*.029*side,Vector3.UP*.029,BRASS)
  var center:=n*.447+Vector3.UP*.451
  _diamond(center,Vector3.RIGHT*.219*side,Vector3.UP*.155,MILK)
  _diamond(center+n*.002,Vector3.RIGHT*.191*side,Vector3.UP*.136,JADE if water else AMBER)
  _emblem(center+n*.005,n,.089,water)

func _stone() -> void:
 # Fired-clay tiles sit flush along both limestone lips, clear of the feed.
 for side: float in [-1.,1.]:
  for i in range(-4,5):
   var p:=Vector3(.3*side,.297,i*.141)
   _diamond(p,Vector3.RIGHT*.026,Vector3.FORWARD*.055,AMBER if i%2 else OCHRE)
  var n:=Vector3.RIGHT*side
  var x:=Vector3.UP.cross(n)
  var center:=n*.3508+Vector3.UP*.164
  _emblem(center,n,.084,false,AMBER)
  for direction: float in [-1.,1.]:
   var axis:=x*direction
   _diamond(center+axis*.13,x*.028,Vector3.UP*.028,OCHRE)
   _diamond(center+axis*.385,x*.204,Vector3.UP*.009,AMBER)
   _diamond(center+axis*.64,x*.026,Vector3.UP*.026,OCHRE)

func _diamond(center: Vector3,right: Vector3,up: Vector3,tint: Color) -> void:
 _quad(center-up,center-right,center+up,center+right,tint)

func _emblem(center: Vector3,n: Vector3,s: float,water: bool,tint: Color=MILK) -> void:
 var x:=Vector3.UP.cross(n)*s
 var y:=Vector3.UP*s
 if water:
  _quad(center-x*.17-y*.9,center-x*.49-y*.67,center+x*.49-y*.67,center+x*.17-y*.9,tint)
  _quad(center-x*.49-y*.67,center-x*.59-y*.16,center+x*.59-y*.16,center+x*.49-y*.67,tint)
  _quad(center-x*.59-y*.16,center-x*.04+y,center+x*.04+y,center+x*.59-y*.16,tint)
 else:
  _diamond(center+y*.61,x*.23,y*.39,tint)
  for sign_x: float in [-1.,1.]:
   for step in 2:
    var base:=center-y*(.87-step*.54)
    var leaf:=base+x*.65*sign_x+y*.62
    var mid:=(leaf+base)*.5
    _diamond(mid,x*.16-y*.16*sign_x,(leaf-base)*.5,tint)
