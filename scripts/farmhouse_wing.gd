extends RefCounted
## The same local metre plan drives the exterior, room and F9 footprint.
## The original cottage pivot, door and foundation remain untouched.
const Layout=preload("res://scripts/ranch_layout.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const SIDE_II:=Rect2(1.52,-1.60,1.66,2.88)
const SIDE_III:=Rect2(1.52,-2.06,2.14,3.53)
const PORTAL_Z:=.18
const PORTAL_WIDTH:=1.05
const VARNISH:=Color("9a714f")
const BEAM:=Color("6d503c")
const LIME:=Color("e9d9ba")
const STONE:=Color("a59f87")
const ROOF:=Color("537e72")
const GLASS:=Color("abc9bb")

static func room(tier:int)->Rect2:
 return SIDE_III if tier>=3 else SIDE_II

static func exterior(tier:int)->Rect2:
 return room(tier).grow(.13)

static func reserve_rect()->Rect2:
 var rect:=exterior(3)
 return Rect2(Layout.HOUSE+rect.position,rect.size)

static func _cut_window(c:Craft,a:float,b:float,p:Vector3,side:bool)->void:
 # Real glazing opening, solid skirt, header and jambs on the three free walls.
 var width:=b-a
 var w:=width*.62
 var span:float=(width-w)*.5
 var centre:float=(a+b)*.5
 var wall:=func(u:float,y:float,wide:float,high:float):
  var at:=Vector3(p.x,y,u) if side else Vector3(u,y,p.z)
  var size:=Vector3(.13,high,wide) if side else Vector3(wide,high,.13)
  c.box(at,size,"Limewash",LIME)
 wall.call((a+centre-w*.5)*.5,1.20,span,2.40)
 wall.call((centre+w*.5+b)*.5,1.20,span,2.40)
 wall.call(centre,.46,w,.92)
 wall.call(centre,2.15,w,.50)
 var window:=Vector3(p.x,1.41,centre) if side else Vector3(centre,1.41,p.z)
 c.box(window,Vector3(.058,.98,w) if side else Vector3(w,.98,.058),"WingGlass",GLASS)
 for s:float in [-1.,1.]:
  var q:=window+(Vector3(0.,0.,s*w*.5) if side else Vector3(s*w*.5,0.,0.))
  c.box(q,Vector3(.18,1.10,.09) if side else Vector3(.09,1.10,.18),"CedarFrame",BEAM)
  c.box(window+Vector3.UP*s*.51,Vector3(.22,.085,w+.18) if side else Vector3(w+.18,.085,.22),"CedarFrame",VARNISH)
 c.box(window,Vector3(.138,1.02,.045) if side else Vector3(.045,1.02,.138),"WindowLead",VARNISH)
 c.box(window,Vector3(.138,.044,w) if side else Vector3(w,.044,.138),"WindowLead",VARNISH)

static func mount(parent:Node3D,world:Node3D,tier:int)->Node3D:
 var root:=Node3D.new()
 root.name="LivingWing"
 parent.add_child(root)
 root.position=world.ground_position(Layout.HOUSE)
 var r:=room(tier)
 var mid:=r.get_center()
 var c:=Craft.new()
 var bottom:float=root.position.y-.12
 for x in [r.position.x,r.end.x]:
  for z in [r.position.y,r.end.y]:
   bottom=minf(bottom,world.height_at(Layout.HOUSE.x+x,Layout.HOUSE.y+z)-.08)
 var depth:float=root.position.y+.12-bottom
 c.box(Vector3(mid.x,.12-depth*.5,mid.y),Vector3(r.size.x+.08,depth,r.size.y+.08),"Limestone",STONE)
 for z in [r.position.y,r.end.y]:
  _cut_window(c,r.position.x,r.end.x,Vector3(0,0,z),false)
 _cut_window(c,r.position.y,r.end.y,Vector3(r.end.x,0,0),true)
 for x in [r.position.x,r.end.x]:
  for z in [r.position.y,r.end.y]:
   c.box(Vector3(x,1.27,z),Vector3(.14,2.54,.14),"CornerTimber",BEAM)
 for z in [r.position.y,r.end.y]:
  c.box(Vector3(mid.x,.25,z),Vector3(r.size.x,.15,.18),"SillTimber",BEAM)
  c.box(Vector3(mid.x,2.39,z),Vector3(r.size.x,.16,.19),"EaveTimber",BEAM)
  # Fill the sloping gable with real narrow timber pieces. The exterior
  # closes against the underside of the roof rather than leaving a gap.
  var planks:=ceili(r.size.x/.13)
  for i in planks:
   var step:=r.size.x/float(planks)
   var x:=r.position.x+step*(i+.5)
   var h:float=2.61-tan(.19)*(x-mid.x)
   c.box(Vector3(x,(2.40+h)*.5,z),Vector3(step+.002,h-2.40,.13),"GableCladding",VARNISH)
  var cap:=BoxMesh.new()
  cap.size=Vector3(r.size.x/cos(.19),.10,.16)
  c.add(cap,Transform3D(Basis(Vector3.BACK,-.19),Vector3(mid.x,2.60,z)),"RoofFascia",BEAM)
 c.box(Vector3(r.end.x,2.40,mid.y),Vector3(.17,.15,r.size.y+.14),"EaveTimber",BEAM)
 # Broad, low porch roof grows one genuine bay at LvIII. Colour does not
 # establish the grade: actual floor and window frontage increase together.
 var slope:=Basis(Vector3.BACK,-.19)
 var roof_width:=(r.size.x+.20)/cos(.19)
 var tile:=BoxMesh.new()
 tile.size=Vector3(roof_width,.11,r.size.y+.24)
 c.add(tile,Transform3D(slope,Vector3(mid.x,2.65,mid.y)),"RoofPanels",ROOF)
 var courses:=ceili(r.size.y/.28)
 for i in range(1,courses):
  var z:=lerpf(r.position.y-.10,r.end.y+.10,float(i)/courses)
  var seam:=BoxMesh.new()
  seam.size=Vector3(roof_width,.035,.024)
  c.add(seam,Transform3D(slope,Vector3(mid.x,2.722,z)),"RoofBattens",ROOF.darkened(.20))
 if tier>=3:
  # Wider glazed bay and raised ridge vent are unique to the larger room.
  c.box(Vector3(mid.x,2.88,mid.y-.50),Vector3(.50,.32,.73),"ClerestoryTimber",BEAM)
  c.box(Vector3(mid.x+.262,2.89,mid.y-.50),Vector3(.024,.23,.57),"WingGlass",GLASS)
  c.box(Vector3(mid.x,3.065,mid.y-.50),Vector3(.67,.10,.89),"VentCap",ROOF)
 var glass:Dictionary={"WingGlass":world.window_material} if world.window_material else {}
 for mesh:MeshInstance3D in c.mount(root,glass):
  mesh.layers|=1<<12 # existing WeatherEffects.RAIN_RECEIVER
 var eave:=r.end.x+.095
 var lower_y:=2.65-tan(.19)*(eave-mid.x)
 root.set_meta("drip_a",Vector3(eave,lower_y,r.position.y-.10))
 root.set_meta("drip_b",Vector3(eave,lower_y,r.end.y+.10))
 return root
