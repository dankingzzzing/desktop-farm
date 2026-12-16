extends RefCounted

# The same room is seen from the field, the three cutaways and the bench.
# Props belong to existing furniture / wall footprints; nothing new is pickable.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Paint:=preload("res://scripts/homestead_trim.gd")
const BEAM:=Color("513b31")
const WOOD:=Color("a3673d")
const HONEY:=Color("e4ad65")
const BRASS:=Color("c78941")
const INK:=Color("304446")
const TEAL:=Color("447b74")
const CLOTH:=Color("6d9d8e")
const RUSSET:=Color("b05537")
const LINEN:=Color("f6deb1")
const JADE:=Color("8eb269")

static func dress(workshop: Node3D) -> void:
 var c:=Craft.new()
 _backboard(c)
 _left_table(c)
 _right_table(c)
 _runner(c)
 Paint._mount(workshop,c,"WorkshopJoinery")

static func _backboard(c: Craft) -> void:
 # The pale arch above the ticket reads as the centre of the room at a distance.
 var centre:=Vector3(0.,1.78,-1.755)
 c.box(centre+Vector3(0,.015,0),Vector3(2.04,.085,.075),"lintel",BEAM)
 for i in 14:
  var a:=PI*i/14.
  var b:=PI*(i+1)/14.
  var v:=Vector3(.813*cos(a),.462*sin(a),0.)
  var w:=Vector3(.813*cos(b),.462*sin(b),0.)
  # Triangular fan of marquetry with a wood border.
  var face:=SurfaceTool.new()
  face.begin(Mesh.PRIMITIVE_TRIANGLES)
  face.set_normal(Vector3.BACK)
  for p in [centre,centre+w,centre+v]:face.add_vertex(p)
  var pane:=mini(i,13-i)%3
  c.add(face.commit(),Transform3D.IDENTITY,"pane%d"%pane,[TEAL,CLOTH,INK][pane])
  _rod(c,centre+v,centre+w,.031,"rim",HONEY,-1.,6)
  if i%2==1:_rod(c,centre+Vector3.BACK*.012,centre+v+Vector3.BACK*.012,.009,"lead",BRASS,-1.,5)
 _rod(c,centre+Vector3.BACK*.024,centre+Vector3.BACK*.063,.135,"sun",HONEY,-1.,16)
 _rod(c,centre+Vector3.BACK*.063,centre+Vector3.BACK*.068,.090,"heart",RUSSET,-1.,14)
 for side: float in [-1.,1.]:
  var x:=side*2.58
  var z:=-1.677
  var y:=1.49 if side<0. else 1.65
  var shelf:=Vector3(x,y,z)
  c.box(shelf,Vector3(.82,.062,.288),"board",WOOD)
  c.box(shelf+Vector3(0,-.012,.142),Vector3(.84,.048,.019),"lip",HONEY)
  for dx in [-.295,.295]:
   var foot:=shelf+Vector3(dx,-.237,-.096)
   _rod(c,foot,foot+Vector3(0,.23,0),.037,"support",BEAM,-1.,5)
   _rod(c,foot,foot+Vector3(0,.20,.18),.029,"support",BEAM,-1.,5)
  if side<0.:
   _jar(c,shelf+Vector3(-.20,.032,0),.096,.27,RUSSET)
   _jar(c,shelf+Vector3(.025,.032,0),.084,.23,TEAL)
   _jar(c,shelf+Vector3(.207,.032,.03),.069,.16,LINEN)
   c.box(shelf+Vector3(-.072,-.263,-.097),Vector3(.268,.395,.019),"paper",LINEN)
   for i in 4:
    c.box(shelf+Vector3(-.102,-.208-i*.047,-.085),Vector3(.163-.023*(i%3),.008,.01),"ink",INK)
   _rod(c,shelf+Vector3(-.069,-.105,-.09),shelf+Vector3(-.069,-.105,-.057),.025,"wax",RUSSET,-1.,7)
  else:
   _pot(c,shelf+Vector3(.19,.032,0))
   for i in 3:
    var book:=shelf+Vector3(-.146,.064+.066*i,.015*(i%2))
    c.box(book,Vector3(.312,.060,.20),"leather%d"%i,[INK,RUSSET,TEAL][i])
    c.box(book+Vector3(.016,0,.10),Vector3(.227,.034,.008),"paper",LINEN)
   _drape(c,shelf+Vector3(.016,-.086,.003))

static func _jar(c: Craft,p: Vector3,r: float,h: float,glaze: Color) -> void:
 var key:="glaze"+glaze.to_html()
 _rod(c,p,p+Vector3.UP*h*.64,r*.78,key,glaze,r,10)
 _rod(c,p+Vector3.UP*h*.64,p+Vector3.UP*h*.83,r,key,glaze,r*.66,10)
 _rod(c,p+Vector3.UP*h*.83,p+Vector3.UP*h*.92,r*.70,"lip",HONEY,-1.,10)
 _rod(c,p+Vector3.UP*h*.92,p+Vector3.UP*h,r*.53,"support",BEAM,-1.,9)
 _rod(c,p+Vector3.UP*h*.38,p+Vector3.UP*h*.45,r*.957,"paper",LINEN,-1.,10)

static func _pot(c: Craft,p: Vector3) -> void:
 _rod(c,p,p+Vector3.UP*.165,.083,"terracotta",RUSSET,.112,10)
 _rod(c,p+Vector3.UP*.15,p+Vector3.UP*.19,.123,"rim",HONEY,-1.,10)
 _rod(c,p+Vector3.UP*.19,p+Vector3.UP*.196,.102,"support",BEAM,-1.,10)
 for i in 8:
  var start:=p+Vector3.UP*.191
  var end:=Vector3(cos(i*2.4),0,.45*sin(i*2.4)+.21)
  var v: Vector3=end*(.14+.035*(i%3))
  c.leaf(start,start+v*.54+Vector3.UP*(.44-.03*(i%4)),start+v+Vector3.UP*(.06+.033*(i%3)),.046,"green%d"%(i%2),JADE if i%2 else TEAL,.33)

static func _drape(c: Craft,p: Vector3) -> void:
 # A folded cloth hangs off the small rail above the basin.
 _rod(c,p-Vector3.RIGHT*.281,p+Vector3.RIGHT*.281,.021,"support",BEAM)
 for i in 4:
  var x:=(i-1.5)*.093
  var length:=.392+.021*(i%2)
  var tab:=p+Vector3(x,-length*.5,.022*(i%2))
  c.box(tab,Vector3(.097,length,.031),"stripe%d"%(i%2),CLOTH if i%2 else TEAL)
  c.box(tab+Vector3(0,-length*.5+.055,.015),Vector3(.094,.024,.009),"paper",LINEN)

static func _left_table(c: Craft) -> void:
 # This side is for plans and orders. The card is tucked under a brass clip.
 var p:=Vector3(-2.622,.767,.385)
 c.box(p,Vector3(.499,.014,.218),"folio",TEAL)
 c.box(p+Vector3(.01,.012,0),Vector3(.454,.011,.194),"paper",LINEN)
 for i in 4:
  c.box(p+Vector3(.096,.019,-.072+i*.042),Vector3(.139-.028*(i%2),.003,.008),"ink",INK)
 c.box(p+Vector3(-.20,.028,0),Vector3(.035,.021,.123),"lead",BRASS)
 _jar(c,Vector3(-2.961,.76,.338),.061,.13,INK)
 # The cabinet panels align with the two open faces under the original bench.
 for i in 3:
  var drawer:=Vector3(-2.366,.252+i*.164,.136)
  c.box(drawer,Vector3(.072,.149,.58),"drawer%d"%(i%2),WOOD if i%2 else BEAM)
  c.box(drawer+Vector3(.037,0,0),Vector3(.018,.052,.19),"lip",HONEY)
  _rod(c,drawer+Vector3(.044,0,0),drawer+Vector3(.073,0,0),.028,"ink",INK)
 for i in 2:
  var p0:=Vector3(-2.735,.884+i*.165,.997)
  _rod(c,p0-Vector3.RIGHT*.214,p0+Vector3.RIGHT*.214,.079,"paper",LINEN,-1.,12)
  for x in [-.145,.145]:
   var mid: Vector3=p0+Vector3.RIGHT*x
   _rod(c,mid-Vector3.RIGHT*.017,mid+Vector3.RIGHT*.017,.084,"wax",RUSSET,-1.,10)
  _rod(c,p0+Vector3.RIGHT*.214,p0+Vector3.RIGHT*.217,.044,"board",WOOD,-1.,10)
 c.box(Vector3(-2.734,.783,.997),Vector3(.437,.046,.17),"support",BEAM)

static func _right_table(c: Craft) -> void:
 # Staggered sample drawers, a little stoneware and the day's open register.
 for i in 3:
  var p:=Vector3(2.573,.74,-.48+i*.225)
  var h:=.086+i*.042
  c.box(p+Vector3.UP*h*.48,Vector3(.249,h,.195),"case%d"%(i%2),TEAL if i%2 else WOOD)
  c.box(p+Vector3.UP*h,Vector3(.258,.019,.207),"ink",INK)
  c.box(p+Vector3(-.125,h*.44,0.),Vector3(.035,.039,.091),"rim",HONEY)
 # A folded runner underneath the register wraps over the front of the table.
 var runner:=Vector3(2.702,.744,.432)
 c.box(runner,Vector3(.556,.008,.672),"stripe0",TEAL)
 for col in 7:
  var z:=runner.z+.093*(col-3)
  var h:=.155+.022*sin(col*1.7)
  var hem:=Vector3(2.418,.747-h,z)
  c.box(hem+Vector3(0,h*.5,0),Vector3(.015,h,.094),"stripe%d"%(col%2),CLOTH if col%2 else TEAL)
  c.box(hem+Vector3(-.008,.031,0),Vector3(.006,.018,.091),"rim",HONEY)
 _jar(c,Vector3(2.636,.748,.292),.087,.216,CLOTH)
 _jar(c,Vector3(2.533,.748,.468),.093,.27,RUSSET)
 var base:=Vector3(2.711,.748,.664)
 c.box(base+Vector3.UP*.012,Vector3(.411,.024,.173),"binder",INK)
 for i in 2:
  var leaf:=base+Vector3((i-.5)*.191,.032,0.)
  c.box(leaf,Vector3(.179,.022,.155),"paper",LINEN)
  for row in 3:
   c.box(leaf+Vector3(0,.012,-.043+row*.035),Vector3(.119,.004,.007),"ink",INK)

static func _runner(c: Craft) -> void:
 # Quiet inlaid tile, flush enough to leave the real walking surface unchanged.
 var p:=Vector3(0,.093,1.24)
 c.box(p,Vector3(2.71,.006,.712),"weave",TEAL)
 for side in [-1.,1.]:
  c.box(p+Vector3(0,.004,side*.296),Vector3(2.638,.004,.035),"rim",HONEY)
  c.box(p+Vector3(side*1.298,.004,0),Vector3(.029,.004,.567),"rim",HONEY)
 for i in 7:
  var mid:=p+Vector3((i-3)*.370,.004,0)
  var tile:=BoxMesh.new()
  tile.size=Vector3(.193,.004,.193)
  c.add(tile,Transform3D(Basis(Vector3.UP,PI*.25),mid),"tile%d"%(i%2),INK if i%2 else CLOTH)
  _rod(c,mid+Vector3.UP*.002,mid+Vector3.UP*.005,.048 if i!=3 else .077,"paper",LINEN,-1.,4)

# Smooth sides do not need the four intermediate rings on a stock cylinder.
static func _rod(c: Craft,a: Vector3,b: Vector3,r: float,label: String,color: Color,top: float=-1.,detail: int=8) -> void:
 var d:=b-a
 var mesh:=CylinderMesh.new()
 mesh.bottom_radius=r
 mesh.top_radius=r if top<0. else top
 mesh.height=d.length()
 mesh.radial_segments=detail
 mesh.rings=0
 c.add(mesh,Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(a+b)*.5),label,color)
