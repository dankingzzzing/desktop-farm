extends RefCounted
## Original counter fit-outs, in workshop-local metres. Decorative furniture
## sits entirely in the existing counter footprint, behind all active tools.
## Tier III is the historic K36/J1–J4 workshop and never receives these props.
const Craft = preload("res://scripts/mesh_craft.gd")
const AtelierJ7 = preload("res://scripts/lapidary_atelier_j7.gd")
const OAK_TOP := .8525
const DISPLAY_AT := Vector3(-.155,1.182,-.538)
const SHELF_AT := Vector3(0.,.096,.003)
const PICK_AT := Vector3(0.,.365,.209)
const APPROACH_AT := Vector3(-.155,0.,.93)
const CEDAR := Color("8e6047")
const ENDGRAIN := Color("6d4c3b")
const HONEY := Color("b3835c")
const SLATE := Color("455752")
const ENAMEL := Color("517970")
const FELT := Color("365951")
const BRASS := Color("c79960")
const CERAMIC := Color("d8cfad")
const LINEN := Color("b6a17c")
const WARM := Color("9f9176")

static func _box(c,at:Vector3,size:Vector3,key:String,tint:Color,tilt:float=0.) -> void:
 var m:=BoxMesh.new()
 m.size=size
 c.add(m,Transform3D(Basis(Vector3.RIGHT,tilt),at),key,tint)

static func _marker(parent:Node3D,key:String,at:Vector3) -> Marker3D:
 var p:=Marker3D.new()
 p.name=key
 p.position=at
 parent.add_child(p)
 return p

static func _group(parent:Node3D,key:String,at:Vector3=Vector3.ZERO) -> Node3D:
 var root:=Node3D.new()
 root.name=key
 root.position=at
 parent.add_child(root)
 return root

static func _rack_box(c,at:Vector3,size:Vector3) -> void:
 # Empty joinery is meant to visibly receive a tool, not look like a solid block.
 _box(c,at,Vector3(size.x,.028,size.z),"HoneyWood",HONEY)
 for sign_ in [-1.,1.]:
  _box(c,at+Vector3(sign_*(size.x*.5-.015),.037,0),Vector3(.030,.05,size.z),"Timber",CEDAR)
  _box(c,at+Vector3(0.,.037,sign_*(size.z*.5-.015)),Vector3(size.x-.060,.05,.030),"Timber",CEDAR)

static func _small_cradle(parent:Node3D) -> void:
 var tray:=_group(parent,"HandSortingCradle",Vector3(1.307,OAK_TOP,-.570))
 var c=Craft.new()
 # Starter wooden trough with separate board ends and a rubbed corner.
 _box(c,Vector3(0.,.038,0.),Vector3(.54,.076,.28),"HoneyWood",HONEY)
 for x in [-.246,.246]:
  _box(c,Vector3(x,.095,-.006),Vector3(.048,.104,.28),"Timber",CEDAR)
 for z in [-.122,-.065,.119]:
  _box(c,Vector3(0.,.091,z),Vector3(.445,.058,.043),"Timber",CEDAR)
 _box(c,Vector3(-.132,.081,.039),Vector3(.152,.016,.104),"Linen",LINEN,.08)
 # Three irregular dull chips, deliberately not finished specimens.
 for i in 3:
  var x:float=[-.155,-.005,.095][i]
  var size:=Vector3(.078+.015*i,.055+.012*i,.069-i*.011)
  var z:float=[.022,-.010,.024][i]
  c.egg(Vector3(x,.089+size.y*.5,z),size,"QuarryChip",WARM,Basis(Vector3.UP,.59+i*.72),6)
 var a:=Vector3(.073,.136,-.080)
 var b:=Vector3(.224,.136,-.047)
 c.rod(a,b,.017,"HoneyWood",HONEY,-1.,7)
 c.rod(a-Vector3(.051,0,.008),a,.024,"Linen",LINEN,-1.,7)
 c.mount(tray)

static func _tool_rail(parent:Node3D) -> void:
 var rack:=_group(parent,"CaliperAndTrays",Vector3(-.320,1.20,-.59))
 var c=Craft.new()
 # Tall arrangement: tools hang at eye level; removable trays are below.
 _box(c,Vector3(0,.279,-.054),Vector3(.822,.475,.065),"Timber",CEDAR)
 for j in 5:
  _box(c,Vector3(-.319+j*.160,.285,-.016),Vector3(.109,.392,.027),"HoneyWood",HONEY)
 for y in [.11,.465]:
  _box(c,Vector3(0,y,.013),Vector3(.858,.051,.048),"DarkWood",ENDGRAIN)
 for j in 3:
  var x:float=-.273+j*.270
  _rack_box(c,Vector3(x,.025,.035),Vector3(.225,0.,.197))
  _box(c,Vector3(x,.070,.034),Vector3(.154,.014,.116),"Felt",FELT)
  c.rod(Vector3(x,.405,.003),Vector3(x,.405,.048),.013,"Brass",BRASS,-1.,6)
  if j==0:
   # Caliper is a real open fork silhouette, not an icon on the backboard.
   c.rod(Vector3(x-.062,.414,.056),Vector3(x+.085,.414,.056),.014,"Brass",BRASS,-1.,7)
   for arm in [-.050,.055]:
    c.rod(Vector3(x+arm,.414,.058),Vector3(x+arm,.274,.058),.012,"Brass",BRASS,-1.,6)
    c.rod(Vector3(x+arm,.274,.058),Vector3(x+arm*.61,.250,.065),.010,"ToolMetal",SLATE,-1.,6)
  else:
   var tilt:float=-.040 if j==1 else .022
   c.rod(Vector3(x,.395,.056),Vector3(x+tilt,.255,.072),.024,"HoneyWood",HONEY,.017,7)
   c.rod(Vector3(x+tilt,.255,.072),Vector3(x+tilt*.94,.176,.074),.010,"ToolMetal",SLATE,.019,6)
 c.mount(rack)

static func _layout_bench(parent:Node3D) -> void:
 var bench:=_group(parent,"PrecisionLayoutBench",Vector3(-.278,OAK_TOP,-.56))
 var c=Craft.new()
 # Raised tool bridge leaves the loose stones and active tools on the main
 # bench alone. The feet are on the same counter even when terrain varies.
 for x in [-.382,.384]:
  _box(c,Vector3(x,.146,-.036),Vector3(.070,.29,.202),"DarkWood",ENDGRAIN)
  c.rod(Vector3(x,.069,.038),Vector3(x,.285,-.097),.020,"Brass",BRASS,-1.,7)
 _box(c,Vector3(0.,.308,.013),Vector3(.867,.066,.343),"HoneyWood",HONEY)
 _box(c,Vector3(0.,.343,.013),Vector3(.835,.022,.320),"Enamel",ENAMEL)
 # Left: opened tool wells/short abrasive bars. Right: ceramic rinse tray
 # and two dry blocks; these are storage, not alternate progression buttons.
 for i in 3:
  var x:float=-.314+i*.103
  _rack_box(c,Vector3(x,.366,.053),Vector3(.088,0.,.192))
  var p:=Vector3(x,.416,.017+.008*i)
  c.rod(p,p+Vector3(0.,.001,.069),.011,"ToolMetal",SLATE,-1.,6)
  c.rod(p-Vector3(0.,0.,.058),p,.019,"HoneyWood",HONEY,-1.,6)
 var basin:=Vector3(.224,.376,.018)
 _box(c,basin,Vector3(.259,.034,.210),"Ceramic",CERAMIC)
 for x in [-.113,.113]:
  _box(c,basin+Vector3(x,.026,0),Vector3(.028,.034,.210),"Ceramic",CERAMIC)
 for z in [-.094,.094]:
  _box(c,basin+Vector3(0,.026,z),Vector3(.223,.034,.021),"Ceramic",CERAMIC)
 _box(c,basin+Vector3(.012,.021,.004),Vector3(.176,.008,.139),"Enamel",ENAMEL)
 # Fine scale strip and a narrow inspection grip on the rear upright.
 _box(c,Vector3(.006,.432,-.115),Vector3(.784,.142,.026),"DarkWood",ENDGRAIN)
 _box(c,Vector3(.006,.465,-.094),Vector3(.697,.049,.013),"Brass",BRASS)
 for i in 15:
  var y:=.477 if i%5==0 else .468
  _box(c,Vector3(-.307+i*.045,y,-.085),Vector3(.005,.022 if i%5==0 else .014,.004),"ToolMetal",SLATE)
 c.mount(bench)

static func _gallery_cabinet(parent:Node3D) -> void:
 var cabinet:=_group(parent,"DisplayCabinet",DISPLAY_AT)
 var c=Craft.new()
 # Two shallow cantilever brackets rise from the existing counter. The sides
 # and empty felt shelf provide a real enclosure. Side glazing stays clear of the front.
 for x in [-.465,.465]:
  var post:=Vector3(x,OAK_TOP-DISPLAY_AT.y+.176,-.083)
  _box(c,post,Vector3(.054,.352,.124),"DarkWood",ENDGRAIN)
  c.rod(post+Vector3(0,-.151,-.052),post+Vector3(0,.171,.181),.021,"Brass",BRASS,-1.,7)
 _box(c,Vector3(0,.341,-.162),Vector3(1.013,.665,.065),"DarkWood",ENDGRAIN)
 _box(c,Vector3(0,.362,-.122),Vector3(.922,.520,.016),"Felt",FELT)
 for side in [-1.,1.]:
  var x:float=.505*side
  AtelierJ7.cabinet_wing(c,x,CEDAR)
  _box(c,Vector3(x,.335,.207),Vector3(.075,.686,.037),"HoneyWood",HONEY)
  c.rod(Vector3(x,.090,.231),Vector3(x,.617,.231),.007,"Brass",BRASS,-1.,6)
 _box(c,Vector3(0,.064,.003),Vector3(1.034,.061,.381),"HoneyWood",HONEY)
 # Felt deck top equals DisplayShelf.y; slots are empty until collection exists.
 _box(c,Vector3(0,SHELF_AT.y-.006,.003),Vector3(.966,.012,.330),"Felt",FELT)
 _box(c,Vector3(0,.065,.201),Vector3(1.045,.034,.026),"Brass",BRASS)
 _box(c,Vector3(0,.445,.003),Vector3(.968,.036,.342),"HoneyWood",HONEY)
 _box(c,Vector3(0,.466,.003),Vector3(.914,.006,.306),"Felt",FELT)
 _box(c,Vector3(0,.664,.010),Vector3(1.085,.075,.421),"DarkWood",ENDGRAIN)
 _box(c,Vector3(0,.708,.008),Vector3(1.118,.027,.460),"HoneyWood",HONEY)
 # Board and two pull handles are physically below the front of the trays.
 _box(c,Vector3(0,.009,.004),Vector3(1.021,.066,.346),"Enamel",ENAMEL)
 for x in [-.247,.247]:
  _box(c,Vector3(x,.011,.187),Vector3(.462,.050,.027),"DarkWood",ENDGRAIN)
  c.rod(Vector3(x-.045,.013,.211),Vector3(x+.045,.013,.211),.010,"Brass",BRASS,-1.,8)
 var deck:=_marker(cabinet,"DisplayShelf",SHELF_AT)
 _marker(deck,"SlotA",Vector3(-.244,0.,0.))
 _marker(deck,"SlotB",Vector3(.244,0.,0.))
 _marker(cabinet,"DisplayUpperShelf",Vector3(0,.469,.003))
 _marker(cabinet,"DisplayInteraction",PICK_AT)
 _marker(parent,"DisplayApproach",APPROACH_AT)
 c.mount(cabinet,{"SideGlass":AtelierJ7.cabinet_glass()})

static func build(parent:Node3D,tier:int) -> Node3D:
 var fit:=_group(parent,"WorkshopFitout")
 fit.set_meta("tier",tier)
 match tier:
  1:_small_cradle(fit)
  2:_tool_rail(fit)
  4:_layout_bench(fit)
  5:_gallery_cabinet(fit)
 return fit

## Optional anchors for the later collection loop. They do not sell,
## duplicate, or mount a workpiece, and are absent on other tiers.
static func display_shelf(fit:Node3D) -> Marker3D:
 if not is_instance_valid(fit):return null
 return fit.get_node_or_null("DisplayCabinet/DisplayShelf") as Marker3D

static func display_interaction(fit:Node3D) -> Marker3D:
 if not is_instance_valid(fit):return null
 return fit.get_node_or_null("DisplayCabinet/DisplayInteraction") as Marker3D
