extends RefCounted
## The real outside egg station is separate from the coop entrance. Geometry
## stays inside its old wooden desk and the front reach of the existing drawer.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const WOOD:=Color("9a7051")
const OAK:=Color("ce9c68")
const CREAM:=Color("f2d7a4")
const SAGE:=Color("75978a")
const DARK:=Color("4b665d")
const HONEY:=Color("d4a253")

static func _panel(c:Craft,center:Vector3,size:Vector3,axis:Vector3,angle:float,label:String,color:Color)->void:
 var m:=BoxMesh.new()
 m.size=size
 c.add(m,Transform3D(Basis(axis,angle),center),label,color)

static func _arc(c:Craft,middle:float,radius:float,spring:float,rise:float,depth:float)->void:
 for j in 8:
  var a:=PI*j/8.
  var b:=PI*(j+1)/8.
  var p:=Vector3(middle+cos(a)*radius,spring+sin(a)*rise,depth)
  var q:=Vector3(middle+cos(b)*radius,spring+sin(b)*rise,depth)
  c.rod(p,q,.017,"BentAsh",CREAM,-1.,7)

static func make(anchor:Node3D,grand:bool)->MeshInstance3D:
 var c:=Craft.new()
 # A recessed back and four broad feet give the opening real depth.
 for side:float in [-1.,1.]:
  for z:float in [-.13,.17]:
   c.box(Vector3(side*.354,.224,z),Vector3(.09,.448,.088),"Foot",WOOD)
  c.box(Vector3(side*.391,.536,-.024),Vector3(.065,.208,.368),"Cheek",OAK)
 c.box(Vector3(0,.22,-.125),Vector3(.706,.068,.068),"Rail",WOOD)
 c.box(Vector3(0,.558,-.194),Vector3(.812,.275,.044),"ShadowBack",DARK)
 # Same old sliding tray/handle location; open in front and not interactive by itself.
 c.box(Vector3(0,.459,.158),Vector3(.73,.061,.456),"Pullout",OAK)
 c.box(Vector3(0,.475,.371),Vector3(.738,.095,.034),"DrawerLip",WOOD)
 for x:float in [-.112,.112]:c.rod(Vector3(x,.462,.384),Vector3(x,.462,.405),.014,"Handle",HONEY)
 c.rod(Vector3(-.112,.462,.405),Vector3(.112,.462,.405),.017,"Handle",HONEY,-1.,9)
 # Short willow weaves laid under the eggs, rather than parallel white sticks.
 c.box(Vector3(0,.495,.176),Vector3(.661,.012,.283),"MatBody",Color("ae885c"))
 for j in 12:
  var x:float=-.299+j*.054
  c.rod(Vector3(x,.505,.044),Vector3(x+sin(j*2.)*.016,.503,.309-absf(x)*.04),.005,"Rush",Color("d6b681"),-1.,5)
 for j in 8:
  var z:float=.058+j*.033
  for k in 4:
   var x:float=-.323+k*.161
   c.rod(Vector3(x,.505+(j+k)%2*.005,z),Vector3(x+.16,.507,(z+.005*cos(k+j))),.004,"Weft",Color("ceb184"),-1.,5)
 if not grand:
  # Single weather-hood: little lean-to gable ends and one wide open eye.
  # Five individually edged larch shingles follow a single back-to-front
  # pitch. Short outer shakes and the raised front edge expose the bent hood.
  for j in 5:
   var x:float=(j-2)*.173
   var l:float=.40+.024*(2-absi(j-2))
   var height:float=.777+.005*(j%2)
   _panel(c,Vector3(x,height,-.054),Vector3(.174,.033,l),Vector3.RIGHT,.19,"Shake%d"%(j%2),SAGE.lightened(.047*(j%2)))
   var lip:=Vector3(x,height-sin(.19)*l*.5,-.054+cos(.19)*l*.5)
   c.rod(lip-Vector3.RIGHT*.079,lip+Vector3.RIGHT*.079,.014,"ShakeEdge",DARK,-1.,8)
  for s:float in [-1.,1.]:
   c.box(Vector3(s*.389,.638,.165),Vector3(.054,.180,.054),"Mullion",WOOD)
  _arc(c,0.,.385,.636,.092,.198)
 else:
  # Twin Dutch bonnets: two little gables from the player path instead of
  # another vent on the coop. Divider stops well *behind* the three eggs.
  for mid:float in [-.207,.207]:
   for s:float in [-1.,1.]:
    _panel(c,Vector3(mid+s*.104,.786,-.001),Vector3(.256,.045,.483),Vector3.BACK,-s*.49,"Bonnet",SAGE)
    _panel(c,Vector3(mid+s*.105,.77,.237),Vector3(.25,.041,.029),Vector3.BACK,-s*.49,"Barge",CREAM)
   c.rod(Vector3(mid,.853,-.228),Vector3(mid,.853,.236),.028,"Ridge",DARK,-1.,8)
   _arc(c,mid,.187,.636,.099,.19)
  c.box(Vector3(0,.622,-.01),Vector3(.034,.192,.21),"NestDivider",WOOD)
  for x:float in [-.397,0.,.397]:
   c.box(Vector3(x,.665,.166),Vector3(.043,.136,.053),"HeaderPost",OAK)
   c.rod(Vector3(x,.616,.163),Vector3(x,.613,.203),.017,"Button",HONEY,-1.,8)
 Trim._mount(anchor,c,"TwinNestGallery" if grand else "SingleNestWindow")
 return anchor.get_child(-1) as MeshInstance3D

static func fill(tray:Node3D)->void:
 var c:=Craft.new()
 c.egg(Vector3.ZERO,Vector3(.12,.153,.125),"Egg",Color("fff0ce"),Basis.IDENTITY,10)
 var part:=c.mount(tray)[0]
 part.name="TrayEgg1"
 part.position=Vector3(0,.557,.212)
 for i in [1,2]:
  var copy:=MeshInstance3D.new()
  copy.name="TrayEgg%d"%(i+1)
  copy.mesh=part.mesh
  copy.material_override=part.material_override
  copy.position=Vector3(-.216 if i==1 else .216,.557,.207)
  copy.rotation.z=.16 if i==1 else -.17
  tray.add_child(copy)
