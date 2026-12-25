extends RefCounted

# The site owns each fitting, not the imported shell: moving a pen or undoing
# a yard preview moves/clears the assembly exactly once. No new walk blockers.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Rules:=preload("res://scripts/homestead_buildings.gd")
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const OAK:=Color("875235")
const ELM:=Color("cd8a47")
const HONEY:=Color("ffbf56")
const IVORY:=Color("ffe6b1")
const TEAL:=Color("31736f")
const IRON:=Color("3d5152")
const COPPER:=Color("c76539")
const GLASS:=Color("8bc7ba")

var wheels: Dictionary={}
var _open: Dictionary={}
var _roofs: Dictionary={}

func set_cutaway(zone: String,active: bool) -> void:
 if zone not in Layout.SHELTERS:return
 _open[zone]=active
 for roof in _roofs.get(zone,[]):roof.visible=not active

func _register(zone: String,root: Node3D) -> void:
 var roofs:=[]
 var q:=("QExterior_"+zone+"/")
 for name in ["RaisedRoofVent","InsulatedBrooder","FeedLoft/RainCask",q+"SoftCanopy",q+"RoofCrown"]:
  var part:=root.get_node_or_null(NodePath(name))
  if part:roofs.append(part)
 _roofs[zone]=roofs
 set_cutaway(zone,_open.get(zone,false))

func fit(world: Node3D,parent: Node3D,id: String,grade: int) -> void:
 if id=="fields":
  wheels.erase("north")
  wheels.erase("south")
 if id=="mill":wheels.erase("mill")
 if id=="coop":_register("poultry",parent)
 if id=="barns":
  for zone in Rules.BARN_ZONES:_register(zone,parent.get_node(NodePath(zone)))
 if grade<2:return
 var full:=grade==3
 match id:
  "fields":
   for side in ["north","south"]:
    var point:=Vector2(Layout.FARM_SLUICE_NORTH.x,-2.26 if side=="north" else 7.37)
    var anchor: Vector3=world.ground_position(point)
    _sluice(parent,anchor,side,full)
   if full:_header(parent.get_node("CanalWaterTower"))
  "mill":_mill(parent,parent.get_node("ConstructionWork"),full)
  "coop":_nursery(parent.get_node("CoopEntrance"),full)
  "house":_cottage(parent.get_node("HouseJoinery"),full)
  "warehouse":_freight(parent.get_node("FrontCanopy"),full)
  "barns":
   for zone in Rules.BARN_ZONES:
    var wing: Node3D=parent.get_node(NodePath(zone))
    var spec: Dictionary=Layout.SHELTERS[zone]
    var root:=Node3D.new()
    root.position=world.ground_position(spec.position)
    root.name="FeedLoft"
    wing.add_child(root)
    _loft(root,spec,zone)
    if full:
     _cistern(root,spec,zone,wing.get_node("RaisedRoofVent").position.y-root.position.y)
     _register(zone,wing)

# Drive the displayed machinery only when the corresponding job is real;
# a preview or last-course frame must not start it or extend any deadline.
func animate(delta: float,ops: RefCounted) -> void:
 for key in wheels:
  var wheel: Node3D=wheels[key]
  if not wheel.is_visible_in_tree():continue
  if key=="mill":
   if Farm.construction.level("mill")>=2 and not ops.mill_batch().is_empty():wheel.rotate_object_local(Vector3.BACK,-delta*2.1)
  elif ops.flow_left(key)>0.:wheel.rotate_object_local(Vector3.BACK,delta*1.65)

static func _plank(c: Craft,p: Vector3,dims: Vector3,rotation: Basis,col: Color) -> void:
 var box:=BoxMesh.new()
 box.size=dims
 c.add(box,Transform3D(rotation,p),col.to_html(),col)

func _wheel(parent: Node3D,p: Vector3,r: float,key: String) -> void:
 var mill:=key=="mill"
 var root:=Node3D.new()
 root.name="LineShaft" if mill else "Paddle_"+key
 parent.add_child(root)
 root.position=p
 if not mill:root.rotation.y=PI*.5
 wheels[key]=root
 var c:=Craft.new()
 var count:=12 if mill else 10
 for i in count:
  var a:=TAU*i/count
  var rot:=Basis(Vector3.BACK,a)
  var tip:=rot.x*r
  var end:=tip.rotated(Vector3.BACK,TAU/count)
  if i%2==0:c.rod(Vector3.ZERO,tip,.035,"Spokes",ELM,-1.,5)
  for side in [-1.,1.]:
   var d: Vector3=Vector3.BACK*side*(.05 if mill else .101)
   c.rod(tip+d,end+d,.036,"Flange",IRON if mill else OAK,-1.,5)
  if mill:
   _plank(c,tip,Vector3(.099,.083,.123),rot,HONEY)
  else:
   _plank(c,tip,Vector3(.125,.048,.243),rot,COPPER if i%2 else ELM)
 c.rod(Vector3.FORWARD*.155,Vector3.BACK*.155,.093,"Hub",OAK,-1.,10)
 c.rod(Vector3.BACK*.148,Vector3.BACK*.18,.064,"Key",HONEY,-1.,8)
 Trim._mount(root,c,"DrivenWheel")

func _sluice(parent: Node3D,at: Vector3,side: String,full: bool) -> void:
 var frame:=Node3D.new()
 frame.name="Race_"+side
 frame.position=at
 parent.add_child(frame)
 var c:=Craft.new()
 # A low glazed inspection vault: this is the mechanical telltale for the
 # separate gravity sluice, never a second pumping machine.
 var p:=Vector3.UP*.104
 c.box(p-Vector3.UP*.071,Vector3(.245,.052,.266),"StoneSill",Color("858776"))
 for side_:float in [-1.,1.]:
  c.box(p+Vector3(side_*.096,-.019,0.),Vector3(.028,.138,.22),"CastBearing",IRON)
  c.box(p+Vector3(0.,-.012,side_*.119),Vector3(.219,.132,.030),"StoneSill",Color("858776"))
  c.rod(p+Vector3(.079*side_,0,0),p+Vector3(.121*side_,0,0),.019,"Pin",HONEY,-1.,8)
 # Protect one half of the window, leaving the short indicator vanes visible.
 for i in 3:c.box(p+Vector3(0.,.095,-.100+i*.033),Vector3(.237,.014,.010),"ServiceGrate",IRON)
 Trim._mount(frame,c,"WheelStand")
 _wheel(frame,p,.255,side)
 var rotor:Node3D=wheels[side]
 rotor.scale=Vector3.ONE*.315

static func _header(anchor: Node3D) -> void:
 var c:=Craft.new()
 # A short bell roof, braces and reinforcing hoops warm the original metal tank.
 for i in 4:
  var leg:=Vector3(.36,0,.36).rotated(Vector3.UP,i*PI*.5)
  c.rod(leg+Vector3.UP*.137,leg+Vector3.UP*1.139,.052,"Post",OAK,-1.,5)
  c.rod(leg+Vector3.UP*.52,leg.rotated(Vector3.UP,PI*.5)+Vector3.UP*1.095,.033,"Lath",ELM,-1.,5)
 c.box(Vector3.UP*1.131,Vector3(.99,.091,.99),"Deck",TEAL)
 for y in [1.247,2.117,2.359]:
  c.rod(Vector3.UP*y,Vector3.UP*(y+.069),.534,"Band",HONEY,-1.,12)
 c.rod(Vector3.UP*2.347,Vector3.UP*2.473,.551,"Rim",OAK,.489,12)
 c.rod(Vector3.UP*2.466,Vector3.UP*2.677,.596,"Canopy",TEAL,.247,12)
 c.rod(Vector3.UP*2.67,Vector3.UP*2.859,.256,"Pot",COPPER,.042,12)
 Trim._mount(anchor,c,"BellHeader")

func _mill(parent: Node3D,frame: Node3D,full: bool) -> void:
 var c:=Craft.new()
 var axle:=Vector3(.095,.76,.754)
 c.rod(Vector3(-.55,.76,0),Vector3(.095,.76,0),.118,"Shaft",IRON)
 c.rod(Vector3(.095,.76,0),axle,.093,"Shaft",IRON)
 for side in [-1.,1.]:
  var post:=Vector3(.095+side*.404,.76,.515)
  c.rod(post,post-Vector3.UP*.665,.059,"Posts",ELM,-1.,4)
  c.rod(post,Vector3(.095,.76,.515),.067,"Frame",OAK,-1.,4)
  c.rod(post,Vector3(.095,.369,.515),.032,"Posts",ELM,-1.,4)
 c.box(Vector3(.095,.301,.52),Vector3(.947,.129,.159),"Base",TEAL)
 Trim._mount(frame,c,"MillTransfer")
 _wheel(frame,axle,.337,"mill")
 if not full:return
 var silo: Node3D=parent.get_node("MillGrainSilo")
 c=Craft.new()
 # Actual ground heights differ on opposite sides of this hill.
 var into: Vector3=frame.position+Vector3(-1.64,1.44,.11)-silo.position
 var start:=Vector3(.32,2.27,.082)
 c.rod(start,into,.124,"Chute",ELM,-1.,8)
 for ratio in [.13,.57,.88]:
  var p:=start.lerp(into,ratio)
  c.rod(p,p+start.direction_to(into)*.084,.148,"Ring",IRON,-1.,8)
 c.box(Vector3(.616,1.05,.084),Vector3(.16,1.833,.166),"Post",OAK)
 c.rod(Vector3(.616,1.433,.084),start.lerp(into,.48),.056,"Post",OAK,-1.,4)
 Trim._mount(silo,c,"GrainChute")

# The feed boxes sit against the rear wall; ties and support brackets finish
# above the straw. The animal's entry, bed centres and new water corner stay free.
static func _loft(root: Node3D,spec: Dictionary,zone: String) -> void:
 var c:=Craft.new()
 var count: int={"pigs":3,"rabbits":5,"meadow":2,"cattle":4,"sheep":3}[zone]
 var h: float=spec.clearance*.63
 var p:=Vector3(-spec.width*.22,h,.228)
 var w:=float(count)*.335
 c.box(p,Vector3(w+.065,.094,.245),"Floor",OAK)
 c.box(p+Vector3(0,.135,-.056),Vector3(w+.067,.268,.111),"RackWall",ELM)
 for i in count:
  var bay:=p+Vector3((i+.5)*.335-w*.5,.138,.027)
  c.rod(bay-Vector3.UP*.09,bay+Vector3.UP*(.128+.056*cos(i*3.4)),.091,"Hay",HONEY,.139,6)
 for i in count+1:
  var start:=p+Vector3(i*.335-w*.5,-.012,.097)
  c.rod(start,start+Vector3(0,.285,.045),.028,"Rail",IVORY,-1.,4)
 c.box(p+Vector3(0,.267,.136),Vector3(w+.049,.053,.053),"Floor",OAK)
 for s in [-1.,1.]:
  var post:=p+Vector3(s*w*.46,0,-.094)
  c.box(Vector3(post.x,(h+.27)*.5,post.z),Vector3(.075,h+.27,.113),"Frame",TEAL)
  c.rod(post-Vector3.UP*.174,post+Vector3.BACK*.184,.035,"Floor",OAK,-1.,5)
 # High, open trusses keep the bed row and the centre passage clear.
 var height: float=spec.clearance+.082
 for side in [-1.,1.]:
  var x: float=side*(spec.width*.5-.106)
  c.box(Vector3(x,height,spec.depth*.5),Vector3(.086,.092,spec.depth-.092),"Yoke",ELM)
  for i in (3 if zone=="cattle" else 2):
   var z: float=lerpf(.15,spec.depth-.143,i/(2. if zone=="cattle" else 1.))
   var at:=Vector3(x,height,z)
   c.box(at-Vector3.UP*(height*.50),Vector3(.091,height,.102),"Upright",TEAL)
   var brace:=.448 if i==0 else -.448
   c.rod(at-Vector3.UP*.272,at+Vector3(0,0,brace),.039,"Floor",OAK,-1.,4)
   c.box(at-Vector3.UP*.282,Vector3(.119,.056,.128),"Band",ELM)
 Trim._mount(root,c,"DryRack")

# Fixed to each species' own roof profile. End the riser exactly on the float
# post of _barn_water, not on the animal or the ground beside it.
static func _cistern(root: Node3D,spec: Dictionary,zone: String,ridge: float) -> void:
 var c:=Craft.new()
 var shape: Array={
  "cattle":[.435,.39,.77,10,TEAL],"sheep":[.363,.32,.63,8,Color("519395")],
  "pigs":[.328,.12,.516,8,Color("557b88")],"rabbits":[.306,.078,.412,6,COPPER],
  "meadow":[.332,.28,.69,12,Color("9e5938")]}[zone]
 var r: float=shape[0]
 var h: float=shape[2]
 var n: int=shape[3]
 var p:=Vector3(spec.width*.333,ridge-shape[1],spec.depth*(.61 if zone=="cattle" else .49))
 c.box(p-Vector3.UP*.130,Vector3(r*1.81,.311,r*1.87),"Cradle",OAK)
 c.box(p+Vector3.UP*.033,Vector3(r*2.24,.093,r*2.20),"Plate",ELM)
 if zone in ["pigs","rabbits"]:
  # Low vaulted roofs carry a horizontal barrel in a two-piece cradle.
  var center:=p+Vector3.UP*(r*.74)
  var end:=Vector3.BACK*r*.96
  c.rod(center-end,center+end,r*.69,"Barrel",shape[4],-1.,n)
  for s in [-1.,1.]:
   var chime: Vector3=center+end*s
   c.rod(chime-Vector3.BACK*.043,chime+Vector3.BACK*.043,r*.745,"Band",IVORY,-1.,n)
   c.rod(chime,chime+Vector3.BACK*.053*s,r*.524,"Lid",TEAL,-1.,n)
   c.box(p+Vector3(0,r*.34,r*.5*s),Vector3(1.61*r,.185,.076),"Cradle",OAK)
  c.rod(center+Vector3.UP*r*.6,center+Vector3.UP*r*.905,.066,"Stopper",HONEY,.085)
 else:
  c.rod(p+Vector3.UP*.056,p+Vector3.UP*h,r,"Staves",shape[4],r*.961,n)
  for y in [.115,h-.058]:
   c.rod(p+Vector3.UP*(y-.033),p+Vector3.UP*(y+.033),r+.017,"Hoops",IVORY,-1.,n)
  var lid:=p+Vector3.UP*h
  var rise: float=r*(.71 if zone=="sheep" else .36)
  c.rod(lid,lid+Vector3.UP*rise,r*1.16,"Lid",HONEY if zone!="meadow" else TEAL,r*.30,n)
  c.rod(lid+Vector3.UP*(rise-.015),lid+Vector3.UP*(rise+.088),r*.29,"Cap",OAK,r*.177,n)
  var rail:=p+Vector3(0,(h+.06)*.5,r*.95)
  c.box(rail,Vector3(.164,h-.196,.09),"GaugeFrame",OAK)
  c.box(rail+Vector3.BACK*.053,Vector3(.094,h-.263,.024),"Glass",GLASS)
 var inlet:=Vector3(spec.width*.91*.4+.26,.468,.28)
 var elbow:=Vector3(inlet.x,p.y+.159,inlet.z)
 var run:=Vector3(inlet.x,elbow.y,p.z)
 c.rod(p+Vector3.UP*.159,run,.053,"Pipe",COPPER)
 c.rod(run,elbow,.053,"Pipe",COPPER)
 c.rod(inlet,elbow,.047,"Pipe",COPPER)
 for bend in [run,elbow]:
  c.rod(bend-Vector3.UP*.065,bend+Vector3.UP*.065,.072,"Ferrule",HONEY)
 Trim._mount(root,c,"RainCask")

static func _nursery(anchor: Node3D,full: bool) -> void:
 var c:=Craft.new()
 # The elevated nest goes inside the original non-walkable recess.
 for i in 4:
  var p:=Vector3((i-1.5)*.665,1.008,.318)
  c.box(p,Vector3(.659,.42,.377),"Nest",ELM)
  c.box(p+Vector3(0,0,.187),Vector3(.553,.317,.029),"Mouth",Color("683d29"))
  c.box(p+Vector3(0,-.128,.23),Vector3(.641,.065,.124),"Straw",HONEY)
  c.box(p+Vector3(0,.213,.037),Vector3(.665,.057,.499),"Cover",TEAL)
 for s in [-1.,1.]:
  var inner:=Vector3(s*1.488,1.32,1.388)
  c.box(inner,Vector3(.080,.081,2.426),"Beam",ELM)
  for z in [-.81,.22,.92]:
   var point: Vector3=inner+Vector3.BACK*z
   c.rod(point,point+Vector3(-s*.51,.232,0),.04,"Beam",ELM,-1.,4)
  var hinge:=Vector3(s*.983,1.44,2.723)
  c.rod(hinge,hinge+Vector3(-s*.392,.237,0),.045,"Bracket",OAK,-1.,4)
 c.box(Vector3(0,1.54,2.742),Vector3(2.034,.103,.123),"Lintel",ELM)
 Trim._mount(anchor,c,"NestLoft")
 if not full:return
 c=Craft.new()
 for s in [-1.,1.]:
  var knot:=Vector3(s*1.125,1.124,2.795)
  for i in 3:
   var a:=Vector3(s*(.882+i*.131),1.509,2.775)
   var b:=knot+Vector3(s*(i-1)*.039,0,.011)
   var d:=Vector3(s*(1.087+i*.072),.812+i*.042,2.789)
   c.rod(a,b,.088,"Cloth"+str(i),COPPER.lightened(i*.108),.033,7)
   c.rod(b,d,.032,"Cloth"+str(i),COPPER.lightened(i*.108),.072,7)
  c.rod(knot-Vector3.UP*.029,knot+Vector3.UP*.035,.105,"Tie",HONEY,-1.,8)
 c.rod(Vector3(-1.167,1.524,2.777),Vector3(1.167,1.524,2.777),.078,"Roll",COPPER,-1.,10)
 for x in [-.89,-.429,.429,.89]:
  c.rod(Vector3(x,1.524,2.777),Vector3(x+.067,1.524,2.777),.085,"Belt",IVORY)
 Trim._mount(anchor,c,"WinterDrapes")

static func _cottage(anchor: Node3D,full: bool) -> void:
 var c:=Craft.new()
 for s in [-1.,1.]:
  var p:=Vector3(.536*s,3.334,1.867)
  c.box(p,Vector3(.274,.571,.075),"Shutter",TEAL)
  for i in 4:c.box(p+Vector3(0,(i-1.5)*.117,.046),Vector3(.244,.029,.038),"Louver",GLASS)
 c.box(Vector3(0,3.002,1.869),Vector3(1.468,.082,.228),"Sill",ELM)
 Trim._mount(anchor,c,"LoftShutters")
 if not full:return
 c=Craft.new()
 # Paired flush roof lights on the slope opposite the chimney.
 var axis:=Basis(Vector3.BACK,.715)
 var p:=Vector3(-1.13,3.79,.104)
 c.box(p-Vector3.UP*.317,Vector3(.697,.443,1.442),"Cheeks",OAK)
 _plank(c,p,Vector3(1.19,.125,1.594),axis,TEAL)
 _plank(c,p+axis.y*.064,Vector3(1.018,.055,1.425),axis,GLASS)
 for j in [-1.,0.,1.]:
  _plank(c,p+axis.y*.103+axis.z*j*.715,Vector3(1.146,.047,.066),axis,IVORY)
  _plank(c,p+axis.y*.108+axis.x*j*.506,Vector3(.046,.061,1.47),axis,IVORY)
 Trim._mount(anchor,c,"WorkshopLights")

static func _freight(anchor: Node3D,full: bool) -> void:
 var c:=Craft.new()
 for s in [-1.,1.]:
  var p:=Vector3(s*1.44,1.818,.447)
  c.rod(p,p+Vector3(-s*.593,.29,0),.075,"Knee",TEAL,-1.,4)
  c.rod(p+Vector3.BACK*.057,p+Vector3.BACK*.11,.069,"Pin",HONEY,-1.,8)
 Trim._mount(anchor,c,"LoadingBraces")
 if not full:return
 var annex: Node3D=anchor.get_parent().get_node("SortingAnnex")
 c=Craft.new()
 # A sorting rack let into the front wall, not cargo left on the delivery lane.
 c.box(Vector3(0,.427,.943),Vector3(1.291,.627,.142),"Counter",OAK)
 for i in 3:
  var p:=Vector3((i-1)*.401,.439,1.019)
  c.box(p,Vector3(.374,.511,.060),"Slot"+str(i),[TEAL,COPPER,ELM][i])
  for j in [-1.,1.]:
   var tab:=p+Vector3(0,.119*j,.038)
   c.box(tab,Vector3(.305,.174,.026),"Drawer",IVORY)
   c.box(tab+Vector3.BACK*.027,Vector3(.113,.046,.039),"Handle",IRON)
 c.box(Vector3(0,.766,.965),Vector3(1.419,.064,.211),"Top",ELM)
 for x in [-.547,.547]:
  c.rod(Vector3(x,.789,.99),Vector3(x,1.531,.99),.034,"Post",OAK,-1.,5)
 for i in 7:
  _plank(c,Vector3((i-3)*.211,1.575,.936),Vector3(.208,.058,.413),Basis(Vector3.RIGHT,.268),TEAL if i%2==0 else IVORY)
 Trim._mount(annex,c,"ParcelCounter")
