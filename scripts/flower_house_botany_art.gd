extends RefCounted
## The existing three nursery flowers. Geometry only: no time, crop, coin,
## yield, pot coordinates, or nursery state is read or written here.
const Craft=preload("res://scripts/mesh_craft.gd")
const LEAF:=Color("56854e")
const FRESH:=Color("84a964")
const LEAF_SHADE:=Color("55785b")
const CORAL:=Color("f57a67")
const CINNABAR:=Color("d84642")
const GOLD:=Color("f0b948")
const VIOLET:=Color("917bd1")
const IRIS_LIGHT:=Color("c2a8f0")
const IRIS_SHADE:=Color("7359b3")

# Straight plant segments do not need the primitive mesh's axial rings.
class PlantCraft extends Craft:
 func add(mesh:Mesh,t:Transform3D,label:String,color:Color):
  if mesh is CylinderMesh:mesh.rings=0
  if mesh is SphereMesh:
   # Godot's pole ring repeats coincident points. The tiny pods magnify
   # their degenerate seams in shadow and should keep only real triangles.
   var raw:=mesh.surface_get_arrays(0)
   var points:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
   var source:PackedInt32Array=raw[Mesh.ARRAY_INDEX]
   var valid:=PackedInt32Array()
   for i in range(0,source.size(),3):
    var a:=t*points[source[i]]
    var b:=t*points[source[i+1]]
    var d:=t*points[source[i+2]]
    if (b-a).cross(d-a).length_squared()<.000000000000000001:continue
    valid.append(source[i]);valid.append(source[i+1]);valid.append(source[i+2])
   if valid.is_empty():return
   raw[Mesh.ARRAY_INDEX]=valid
   var fixed:=ArrayMesh.new()
   fixed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,raw)
   mesh=fixed
  super.add(mesh,t,label,color)

static func build(c:Craft,base:Vector3,species:String,stage:int,seed:int) -> void:
 if stage<1:return
 # Asymmetric stable growth per existing pot; preserve the soil contact and
 # leave headroom between neighboring terracotta containers.
 var turn:=float(seed)*2.399963
 var vigor:=.91+.10*(.5+.5*sin(turn*2.11))
 var axis:=Vector3(cos(turn),0,sin(turn))
 match species:
  "daisy":_daisy(c,base,axis,vigor,stage)
  "poppy":_poppy(c,base,axis,vigor,stage)
  "iris":_iris(c,base,axis,vigor,stage)

static func _daisy(c:Craft,base:Vector3,axis:Vector3,vigor:float,stage:int) -> void:
 # Low spoon-leaf rosette. At anthesis the diameter grows, not the height.
 for i in range(4 if stage==1 else 6):
  var d:=axis.rotated(Vector3.UP,TAU*i/(4. if stage==1 else 6.))
  var length:=vigor*(.091 if stage==1 else (.118+.016*sin(i*1.73)))
  _blade(c,base,base+d*length*.53+Vector3.UP*.027,base+d*length+Vector3.UP*(.028+.014*cos(i*2.1)),.026 if stage==1 else .030,.004,LEAF if i%2==0 else FRESH)
 if stage==1:return
 var stem:=base+axis*.019+Vector3.UP*(.203*vigor)
 c.rod(base,stem,.010,"Stem",LEAF,.0065,6)
 if stage==2:
  c.egg(stem+Vector3.UP*.022,Vector3(.062,.059,.062),"DaisyBud",FRESH,Basis.IDENTITY,8)
  return
 var disk:=stem+Vector3.UP*.017
 c.rod(stem,disk+Vector3.UP*.023,.042,"YellowDisk",GOLD,.037,11)
 for i in 11:
  var d:=axis.rotated(Vector3.UP,TAU*i/11.)
  var onset:=disk+d*.026
  _blade(c,onset,disk+d*.071+Vector3.UP*.003,disk+d*(.119+.009*cos(i*2.1))-Vector3.UP*.026,.020,.004,Color("fff6d5") if i%3!=0 else Color("f8e9cb"))

static func _poppy(c:Craft,base:Vector3,axis:Vector3,vigor:float,stage:int) -> void:
 # Lobed alternating leaves grow along a wiry raised stem, separated from
 # the daisy's flat rosette even while all flowers are still green.
 var head:=base+axis*.025+Vector3.UP*(vigor*float([.0,.286,.456,.478][stage]))
 var shoulder:=head-axis*.025-Vector3.UP*(.045 if stage>1 else .017)
 c.rod(base,shoulder,.012,"PoppyStem",LEAF_SHADE,.008,6)
 c.rod(shoulder,head,.0086,"PoppyStem",LEAF_SHADE,.0063,6)
 for i in range(3 if stage==1 else 4):
  var d:=axis.rotated(Vector3.UP,2.399963*i)
  var start:=base.lerp(shoulder,.21+.18*i)
  var mid:=start+d*(.055-.006*i)+Vector3.UP*.022
  var tip:=start+d*(.109-.009*i)+Vector3.UP*(.045-.006*i)
  _blade(c,start,mid,tip,.022,.006,LEAF_SHADE)
  for j in 2:
   var wing:=d.cross(Vector3.UP)*(1. if j==0 else -1.)
   var fork:=start.lerp(mid,.65+j*.27)
   var lobe:=mid+d*.035+wing*.034
   _blade(c,fork,fork.lerp(lobe,.58)+Vector3.UP*.006,lobe,.012,.002,FRESH)
 if stage==1:return
 if stage==2:
  var drop:=head+axis*.028-Vector3.UP*.032
  c.rod(head,drop,.007,"PoppyStem",LEAF_SHADE,.0055,5)
  var pose:=Basis(Quaternion(Vector3.UP,(head-drop).normalized()))
  c.egg(drop,Vector3(.062,.097,.063),"HangingBud",FRESH,pose,8)
  return
 var centre:=head+Vector3.UP*.009
 c.rod(head,head+Vector3.UP*.026,.033,"PoppyEye",Color("403044"),.029,9)
 for i in 4:
  var d:=axis.rotated(Vector3.UP,TAU*i/4.)
  _blade(c,centre+d*.012,centre+d*.060+Vector3.UP*.044,centre+d*.117+Vector3.UP*(.063+.012*sin(i*1.71)),.073,.026,CORAL if i%2==0 else CINNABAR)
 c.egg(centre+Vector3.UP*.029,Vector3(.045,.026,.042),"PoppyCapsule",Color("3f5339"),Basis.IDENTITY,8)

static func _iris(c:Craft,base:Vector3,axis:Vector3,vigor:float,stage:int) -> void:
 # Basal sword blades make a folded fan rather than leaves pasted to a stem.
 var fan:=axis.cross(Vector3.UP)
 for i in range(4 if stage==1 else 5):
  var signed:=float(i)-(1.5 if stage==1 else 2.)
  var tip:=base+fan*(signed*.047)+Vector3.UP*((.329 if stage==1 else .425)*vigor-absf(signed)*.038)
  var bread:=base+fan*(signed*.022)+Vector3.UP*(.15-absf(signed)*.009)
  _blade(c,base,bread,tip,.031-.003*absf(signed),.010,LEAF if i%2==0 else FRESH,axis)
 if stage==1:return
 var mid:=base+Vector3.UP*(.28*vigor)-axis*.008
 var neck:=base+Vector3.UP*(.531*vigor)+fan*.019
 c.rod(base,mid,.013,"FlowerStem",LEAF,.011,6)
 c.rod(mid,neck,.011,"FlowerStem",LEAF,.008,6)
 if stage==2:
  for i in 3:
   var d:=axis.rotated(Vector3.UP,TAU*i/3.)
   _blade(c,neck-Vector3.UP*.044,neck+d*.033+Vector3.UP*.019,neck+Vector3.UP*.130+d*.012,.030,.008,VIOLET if i==1 else LEAF_SHADE)
  return
 var heart:=neck+Vector3.UP*.018
 for i in 3:
  var d:=axis.rotated(Vector3.UP,TAU*i/3.)
  # Outer falls are broad veils held well below the erect inner standards.
  _blade(c,heart+d*.016,heart+d*.090+Vector3.UP*.031,heart+d*(.101+.011*cos(i*2.2))-Vector3.UP*.092,.057,.011,IRIS_SHADE)
  _blade(c,heart+d*.029+Vector3.UP*.008,heart+d*.053+Vector3.UP*.019,heart+d*.079+Vector3.UP*.004,.010,.001,GOLD)
  var upright:=d.rotated(Vector3.UP,PI/3.)
  _blade(c,heart+upright*.015,heart+upright*.061+Vector3.UP*.069,heart+upright*.033+Vector3.UP*(.145+.009*sin(i*2.19)),.041,.010,IRIS_LIGHT)

# Widen a curved centre line and fold its edges into a true two-sided petal.
# Explicit back faces let the small models look solid from above and below.
static func _blade(c:Craft,a:Vector3,b:Vector3,d:Vector3,width:float,crease:float,color:Color,wing:Vector3=Vector3.ZERO) -> void:
 var vertical:=Vector3.UP
 var along:=(d-a).normalized()
 if wing==Vector3.ZERO:
  wing=along.cross(Vector3.UP)
  if wing.length_squared()<.01:wing=Vector3.RIGHT
 wing=wing.normalized()
 var fold:=wing.cross(along).normalized()
 if fold.dot(vertical)<0.:fold=-fold
 if absf(along.dot(vertical))>.92:fold=wing.cross(Vector3.UP).normalized()
 var slab:=SurfaceTool.new()
 slab.begin(Mesh.PRIMITIVE_TRIANGLES)
 var previous:=PackedVector3Array()
 for j in 5:
  var t:=float(j)/4.
  var center:=a.lerp(b,t).lerp(b.lerp(d,t),t)
  var profile:=sqrt(maxf(0.,sin(t*PI)))*(.72+.28*t)
  var edge:=crease*profile
  var span:=wing*width*profile
  var next:=PackedVector3Array([center-span+fold*edge,center,center+span+fold*edge])
  if j>0:
   for k in 2:
    _face(slab,previous[k],next[k],next[k+1])
    _face(slab,previous[k],next[k+1],previous[k+1])
  previous=next
 c.add(slab.commit(),Transform3D.IDENTITY,"Petal"+color.to_html(),color)

static func _face(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3) -> void:
 var cross:Vector3=(c-a).cross(b-a)
 if cross.length_squared()<.000000000003:return
 var normal:=cross.normalized()
 for point in [a,b,c]:
  tool.set_normal(normal);tool.add_vertex(point)
 for point in [a,c,b]:
  tool.set_normal(-normal);tool.add_vertex(point)
