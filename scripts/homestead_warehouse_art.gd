extends RefCounted
## Original tier silhouettes wrap the preserved warehouse shell. The imported
## meshes remain the sole source for walk/pointer bounds and building movement.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const HideRoof:=preload("res://shaders/roof_cutaway.gdshader")
const OAK:=Color("805638")
const HONEY:=Color("D8A765")
const CREAM:=Color("E5CC9E")
const BRASS:=Color("BB894C")
const IRON:=Color("434c47")
const BLUE:=Color("4B7373")
const GLASS:=Color("82AFA1")
const TEAL:=Color("41645A")
const CLAY:=Color("AA6545")

static func fit(site: Node3D,grade: int) -> void:
 var dispatch:=site.get_node("DispatchBay") as Node3D
 if grade==1:_plain_door(dispatch)
 _main_roof(dispatch,grade)
 _loading_joinery(dispatch,grade)
 if grade>=2:_freight_arch(site.get_node("FrontCanopy"),grade)
 if grade>=3:_annex(site.get_node("SortingAnnex"))

static func _board(c: Craft,a: Vector3,b: Vector3,depth:float,thick:float,key:String,color:Color) -> void:
 var span:=b-a
 var run:=span.normalized()
 var cross:=Vector3.BACK
 var up:=cross.cross(run).normalized()
 var board:=BoxMesh.new()
 board.size=Vector3(span.length()+.017,thick,depth)
 c.add(board,Transform3D(Basis(run,up,cross),(a+b)*.5),key,color)

static func _flat_roof(c: Craft,profile: Array[Vector2],depth:float,z:float,color:Color) -> void:
 for i in range(1,profile.size()):
  var a:=Vector3(profile[i-1].x,profile[i-1].y,z)
  var b:=Vector3(profile[i].x,profile[i].y,z)
  _board(c,a,b,depth,.092,"Fold%d"%(i%2),color.lightened(.045*float(i%2)))
  for edge in [-1.,1.]:
   var inset:Vector3=Vector3.BACK*float(edge)*(depth*.5-.016)
   c.rod(a+inset,b+inset,.039,"BoundEdge",CREAM,-1.,8)
  if i%2==0:
   c.rod(a-Vector3.BACK*depth*.499,a+Vector3.BACK*depth*.499,.024,"WeldedSeam",BRASS,-1.,6)

static func _plain_door(dispatch: Node3D) -> void:
 var c:=Craft.new()
 # The first warehouse has no front posts: a simple nailed lintel and
 # bellied wooden rain brow over the existing two barn leaves.
 var arc:Array[Vector2]=[Vector2(-1.415,1.925),Vector2(-1.30,2.054),Vector2(-.97,2.177),
  Vector2(0,2.223),Vector2(.97,2.177),Vector2(1.30,2.054),Vector2(1.415,1.925)]
 for i in range(1,arc.size()):
  var a:=Vector3(arc[i-1].x,arc[i-1].y,3.625)
  var b:=Vector3(arc[i].x,arc[i].y,3.625)
  _board(c,a,b,.276,.080,"PineBrow",OAK)
  c.rod(a+Vector3.BACK*.141,b+Vector3.BACK*.141,.042,"PineLip",HONEY,-1.,7)
 for side in [-1.,1.]:
  var s:=float(side)
  var pos:=Vector3(s*1.36,1.43,3.486)
  c.box(pos,Vector3(.122,.966,.086),"JambPatch",OAK)
  c.rod(Vector3(s*1.35,1.77,3.494),Vector3(s*1.17,2.015,3.516),.062,"JambKnee",HONEY,-1.,6)
  for y in [1.15,1.65]:
   var plate:=pos+Vector3(-s*.069,float(y)-pos.y,.055)
   c.rod(plate,plate+Vector3.BACK*.029,.037,"HammerPin",IRON,-1.,8)
 # A matched inset latch on the two existing door leaves, not another wall.
 for x in [-.105,.105]:
  var p:=Vector3(x,1.122,3.478)
  c.rod(p,p+Vector3.BACK*.035,.068,"DoorEscutcheon",IRON,-1.,8)
  c.rod(p+Vector3(0,.041,.035),p+Vector3(0,-.043,.035),.024,"PullLoop",BRASS,-1.,8)
 Trim._mount(dispatch,c,"TimberCratePortal")

static func _main_roof(dispatch: Node3D,grade: int) -> void:
 var c:=Craft.new()
 if grade==1:
  # Small wooden finials on the single original gable. No fake second roof.
  c.rod(Vector3(0,3.352,.30),Vector3(0,3.352,3.31),.054,"PineRidge",OAK,-1.,8)
  for z in [.31,3.30]:
   c.rod(Vector3(0,3.350,z),Vector3(0,3.425,z),.067,"Socket",OAK,-1.,8)
   c.rod(Vector3(0,3.417,z),Vector3(0,3.467,z),.050,"RoofPeg",HONEY,.046,8)
   c.rod(Vector3(0,3.466,z),Vector3(0,3.489,z),.046,"RoofPeg",HONEY,.024,8)
 elif grade==2:
  # Long ventilating ridge for the loading warehouse. Open slots, recessed
  # wooden backing and a full curved cap read from rooftop and eye height.
  c.box(Vector3(0,3.285,1.68),Vector3(.912,.205,2.77),"Foot",OAK)
  c.box(Vector3(0,3.505,1.68),Vector3(.694,.287,2.67),"Recess",IRON)
  for side in [-1.,1.]:
   var x:=.438*float(side)
   c.box(Vector3(x,3.148,1.68),Vector3(.114,.244,2.77),"SeatedFlashing",OAK)
   for z in [.327,1.213,2.100,3.031]:
    c.box(Vector3(x,3.514,z),Vector3(.081,.347,.073),"Rib",OAK)
   for y in [3.427,3.518,3.609]:
    c.box(Vector3(x,float(y),1.68),Vector3(.047,.041,2.71),"Louver",CREAM)
   var z0:=1.68+float(side)*1.384
   for y in [3.427,3.518,3.609]:
    c.box(Vector3(0,float(y),z0),Vector3(.821,.038,.053),"Louver",CREAM)
  var cap:Array[Vector2]=[Vector2(-.615,3.653),Vector2(-.53,3.789),Vector2(-.309,3.888),Vector2(0,3.934),
   Vector2(.309,3.888),Vector2(.53,3.789),Vector2(.615,3.653)]
  _flat_roof(c,cap,2.91,1.68,TEAL)
  for z in [.242,3.118]:
   for i in range(1,cap.size()):
    var a:=Vector3(cap[i-1].x,cap[i-1].y,float(z))
    var b:=Vector3(cap[i].x,cap[i].y,float(z))
    Trim._quad(c,a,b,Vector3(b.x,3.640,b.z),Vector3(a.x,3.640,a.z),TEAL)
 else:
  # Two independent north-lights: the three returns down from the ridges
  # have open sight-lines to separate glazed, framed witness slots.
  c.box(Vector3(0,3.285,1.68),Vector3(1.71,.251,2.79),"Foot",OAK)
  c.box(Vector3(0,3.572,1.68),Vector3(1.63,.379,2.71),"MonitorBody",TEAL)
  # Two full-depth downstands overlap the true sloping roof to avoid an
  # airborne monitor; the shadow line stops exactly where the panels meet.
  for side in [-1.,1.]:
   c.box(Vector3(float(side)*.749,3.077,1.68),Vector3(.201,.432,2.79),"SeatedFlashing",OAK)
   c.box(Vector3(0,3.205,1.68+float(side)*1.395),Vector3(1.64,.134,.059),"EndFlashing",BRASS)
  var profile:Array[Vector2]=[Vector2(-.941,3.705),Vector2(-.55,4.142),Vector2(-.343,4.185),
   Vector2(-.283,3.747),Vector2(.23,4.216),Vector2(.431,4.252),Vector2(.496,3.770),Vector2(.926,3.903)]
  for i in range(1,profile.size()):
   var a:=profile[i-1]
   var b:=profile[i]
   var glazed:=b.y<a.y-.32
   var pa:=Vector3(a.x,a.y,1.68)
   var pb:=Vector3(b.x,b.y,1.68)
   _board(c,pa,pb,2.88,.067 if glazed else .091,"SkylightGlass" if glazed else "SeamedRoof",
    GLASS if glazed else BLUE)
   for side in [-1.,1.]:
    var edge:=Vector3.BACK*(1.43*float(side))
    c.rod(pa+edge,pb+edge,.040,"RidgeLath",CREAM,-1.,7)
    # Each section has its own front and rear closed roof profile.
    Trim._quad(c,pa+edge,pb+edge,Vector3(pb.x,3.676,pb.z),Vector3(pa.x,3.676,pa.z),BLUE.darkened(.08))
   if glazed:
    for z in [.356,.982,1.681,2.334,3.001]:
     var bar:=Vector3(0,0,float(z)-1.68)
     c.rod(pa+bar,pb+bar,.024,"GlazingBars",CREAM,-1.,6)
    c.rod(pa-Vector3.BACK*1.451,pa+Vector3.BACK*1.451,.039,"MetalBinding",BRASS,-1.,8)
    c.rod(pb-Vector3.BACK*1.451,pb+Vector3.BACK*1.451,.032,"MetalBinding",BRASS,-1.,8)
 Trim._mount(dispatch,c,"ThreeGradeWarehouseRoof")
 var art:=dispatch.get_node("ThreeGradeWarehouseRoof") as MeshInstance3D
 art.set_meta("freight_roof_grade",grade)
 var roof:=ShaderMaterial.new()
 roof.shader=HideRoof
 roof.set_shader_parameter("base_color",Color("b1ada1"))
 roof.set_shader_parameter("surface_kind",2)
 roof.set_shader_parameter("roughness_value",.88)
 roof.set_shader_parameter("detail_strength",.002)
 art.material_override=roof

static func _freight_arch(porch: Node3D,grade:int) -> void:
 var c:=Craft.new()
 var hood:Array[Vector2]=[]
 if grade==2:
  hood=[Vector2(-1.643,2.314),Vector2(-1.51,2.453),Vector2(-1.24,2.557),
   Vector2(-.72,2.625),Vector2(0,2.654),Vector2(.72,2.625),Vector2(1.24,2.557),
   Vector2(1.51,2.453),Vector2(1.643,2.314)]
 else:
  hood=[Vector2(-1.643,2.329),Vector2(-1.568,2.488),Vector2(-1.276,2.56),Vector2(-.876,2.587),
   Vector2(-.718,2.730),Vector2(-.431,2.793),Vector2(0,2.834),Vector2(.431,2.793),
   Vector2(.718,2.730),Vector2(.876,2.587),Vector2(1.276,2.56),
   Vector2(1.568,2.488),Vector2(1.643,2.329)]
 _flat_roof(c,hood,1.354,0.,TEAL if grade==2 else BLUE)
 for j in 3:
  var shift:=Vector3.BACK*(-.48+.435*j)
  for i in range(1,hood.size()):
   var a:=Vector3(hood[i-1].x,hood[i-1].y-.093,0)+shift
   var b:=Vector3(hood[i].x,hood[i].y-.093,0)+shift
   c.rod(a,b,.038,"Cradle",OAK,-1.,6)
 for side in [-1.,1.]:
  var s:=float(side)
  c.rod(Vector3(s*1.446,2.142,.49),Vector3(s*1.146,2.463,.49),.043,"CartBrace",HONEY,-1.,6)
  if grade==3:
   c.rod(Vector3(s*.726,2.424,.654),Vector3(s*.497,2.728,.654),.035,"CartBrace",OAK,-1.,6)
 if grade==3:
  c.rod(Vector3(0,2.664,.679),Vector3(0,2.664,.714),.123,"Seal",BRASS,-1.,12)
  c.rod(Vector3(0,2.664,.713),Vector3(0,2.664,.729),.087,"SealInset",TEAL,-1.,12)
  c.rod(Vector3(-.042,2.664,.73),Vector3(.042,2.664,.73),.014,"SealLine",CREAM,-1.,6)
 Trim._mount(porch,c,"CurvedLoadingPortal")
 porch.get_node("CurvedLoadingPortal").set_meta("freight_roof_grade",grade)

static func _annex(annex: Node3D) -> void:
 var c:=Craft.new()
 # Two real raised sash modules wrap the exterior corners of the sorting
 # annex and remain inside its reserved survey. Counter & third roof stay.
 for x in [-.609,.609]:
  for z in [-.887,.869]:
   c.box(Vector3(float(x),1.19,float(z)),Vector3(.102,.671,.091),"SashPost",OAK)
 for z in [-.916,.918]:
  var zf:=float(z)
  c.box(Vector3(0,.853,zf),Vector3(1.256,.076,.108),"SashCoping",OAK)
  c.box(Vector3(0,1.474,zf),Vector3(1.274,.084,.114),"SashCoping",OAK)
  for j in 3:
   var x:=(j-1)*.369
   c.box(Vector3(x,1.163,zf),Vector3(.317,.489,.063),"ThickGlass",GLASS)
   c.box(Vector3(x,1.182,zf+signf(zf)*.039),Vector3(.322,.027,.034),"Mullion",CREAM)
 for z in [-.61,0.,.61]:
  var side:=Vector3(.696,1.183,float(z))
  c.box(side,Vector3(.047,.492,.407),"ThickGlass",GLASS)
  c.box(side+Vector3.RIGHT*.033,Vector3(.027,.489,.031),"Mullion",CREAM)
 for y in [.914,1.427]:
  c.box(Vector3(.703,float(y),0),Vector3(.067,.065,1.959),"SashCoping",OAK)
 Trim._mount(annex,c,"SortingCornerWindows")

## Loading rails are genuine narrow wooden/iron shapes on the existing door
## plane. They do not add a duplicate door, new collider or invented storage.
static func _loading_joinery(dispatch:Node3D,grade:int)->void:
 var c:=Craft.new()
 var front:=3.553
 for side:float in [-1.,1.]:
  var centre:=side*.776
  # The rails and hangers sit proud of the older leaves, never coplanar.
  c.box(Vector3(centre,1.767,front),Vector3(1.28,.056,.043),"DoorTrack",IRON)
  for x:float in [centre-.425,centre+.425]:
   c.box(Vector3(x,1.686,front+.027),Vector3(.065,.173,.036),"RollerStrap",IRON)
   c.rod(Vector3(x,1.770,front+.044),Vector3(x,1.770,front+.067),.048,"RollerDisc",BRASS,-1.,10)
  if grade>=2:
   c.box(Vector3(side*1.475,.58,front),Vector3(.114,.768,.105),"LoadingJamb",OAK)
   for y:float in [.28,.48,.68]:
    c.box(Vector3(side*1.475,y,front+.067),Vector3(.12,.035,.03),"RubRail",IRON)
  if grade==3:
   for x:float in [side*.29,side*.53]:
    c.rod(Vector3(x,1.735,front+.042),Vector3(x,1.735,front+.067),.018,"TrackFastener",BRASS,-1.,8)
 Trim._mount(dispatch,c,"VisibleHangingJoinery")
