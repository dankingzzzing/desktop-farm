extends RefCounted
## Cottage-local floor shapes double as the movement contract. A higher tier
## opens another room, never swaps a recolor texture over the same hallway.
const Craft=preload("res://scripts/mesh_craft.gd")
const Wing=preload("res://scripts/farmhouse_wing.gd")
var expanded:=false
const MAIN:=Rect2(-1.63,-1.60,3.26,3.24)
const FOYER:=Rect2(-1.39,1.53,2.78,1.36)
const STUDIO:=Rect2(-1.87,-3.46,1.55,1.96)
const RADIUS:=.17
const EYE:=1.12
const EARTH:=Color("59483b")
const WOOD:=Color("9d6847")
const WOOD_LIGHT:=Color("c2875a")
const PINE:=Color("e5b783")
const CREAM:=Color("eadbc0")
const LINEN:=Color("f2deba")
const MOSS:=Color("769981")
const INDIGO:=Color("546674")
const BRASS:=Color("bb9052")
const STONE:=Color("9f8f7c")
const BED:="res://assets/environment/farmhouse_single_bed_cc0.glb"

var root: Node3D
var tier:=1
var floors: Array[Rect2]=[]
var furniture: Array[Rect2]=[]
var markers: Dictionary={}
var lamp: OmniLight3D
var lamp_globe: MeshInstance3D
var lamp_enabled:=true

func build(node: Node3D,grade: int,allow_wing:bool=false) -> void:
 root=node;tier=clampi(grade,1,3);expanded=allow_wing and tier>=2
 floors=[MAIN]
 if tier>=2:floors.append(FOYER)
 if tier>=3:floors.append(STUDIO)
 if expanded:floors.append(Wing.room(tier))
 var base:=Craft.new()
 _floor(base,MAIN,1,0.,"Main")
 _north(base,MAIN,tier>=3)
 _finish_wall(base,MAIN.position.x,MAIN.get_center().y,MAIN.size.y,.14,2.25)
 if expanded:_side_portal(base)
 else:_finish_wall(base,MAIN.end.x,MAIN.get_center().y,MAIN.size.y,.14,2.25)
 _portal_wall(base,MAIN.end.y,MAIN.position.x,MAIN.end.x,0.,.91)
 _ceiling(base,MAIN,2.32)
 base.mount(root)
 if tier>=2:_foyer()
 if tier>=3:_studio()
 if expanded:_living()
 _furnish()
 lamp_enabled=true
 set_lamp(true)

func _floor(c: Craft,r: Rect2,type: int,y: float,key: String) -> void:
 var centre:=r.get_center()
 c.box(Vector3(centre.x,y-.075,centre.y),Vector3(r.size.x,.136,r.size.y),key+"Floor",EARTH)
 var strips:=ceili(r.size.x/.178)
 var xsize:=r.size.x/strips
 for i in strips:
  var x:=r.position.x+(i+.5)*xsize
  var tone:= PINE if type==1 else (_wood_tone(i%3) if type==2 else STONE)
  tone=tone.darkened(.023*float((i*7)%5))
  c.box(Vector3(x,y-.018,centre.y),Vector3(xsize-.006,.032,r.size.y),key+"Planks"+str(i%5),tone)
  if i%3!=0:
   var z:=r.position.y+r.size.y*(.26+.17*float((i*3)%4))
   c.box(Vector3(x,y-.001,z),Vector3(xsize-.009,.005,.013),key+"Endgrain",tone.darkened(.18))

func _wood_tone(i:int) -> Color:
 return [WOOD,WOOD_LIGHT,Color("ae7c59")][i]

func _panel(c: Craft,x: float,z: float,wide: float,height:float=2.26) -> void:
 if wide<.035:return
 c.box(Vector3(x,height*.5,z),Vector3(wide,height,.129),"Limewash",CREAM)
 c.box(Vector3(x,.245,z),Vector3(wide,.49,.142),"Dado",PINE)
 c.box(Vector3(x,.49,z),Vector3(wide,.041,.158),"DadoCap",WOOD)
 c.box(Vector3(x,.061,z),Vector3(wide,.122,.166),"Skirting",WOOD)

func _finish_wall(c: Craft,x:float,z:float,depth:float,thick:float,high:float) -> void:
 c.box(Vector3(x,high*.5,z),Vector3(thick,high,depth),"Limewash",CREAM)
 c.box(Vector3(x,.245,z),Vector3(thick+.020,.49,depth),"Dado",PINE)
 c.box(Vector3(x,.49,z),Vector3(thick+.043,.042,depth),"DadoCap",WOOD)
 c.box(Vector3(x,.061,z),Vector3(thick+.052,.122,depth),"Skirting",WOOD)

func _portal_wall(c:Craft,z:float,left:float,right:float,cx:float,width:float) -> void:
 var a:=cx-width*.5;var b:=cx+width*.5
 _panel(c,(left+a)*.5,z,a-left)
 _panel(c,(b+right)*.5,z,right-b)
 c.box(Vector3(cx,2.083,z),Vector3(width,.36,.136),"OverDoor",CREAM)
 _frame(c,Vector3(cx,0.,z),width,1.90)

func _north(c:Craft,r:Rect2,opened:bool) -> void:
 if opened:_portal_wall(c,r.position.y,r.position.x,r.end.x,-.96,.99)
 else:_panel(c,r.get_center().x,r.position.y,r.size.x)

func _frame(c: Craft,p: Vector3,width:float,high:float) -> void:
 for side: float in [-1.,1.]:
  c.box(p+Vector3(side*(width*.5+.030),high*.50,0.),Vector3(.072,high,.158),"DoorJamb",WOOD)
 c.box(p+Vector3(0.,high,.0),Vector3(width+.16,.093,.175),"DoorHead",WOOD)
 c.box(p+Vector3(0.,.01,0.),Vector3(width+.03,.022,.13),"Sill",PINE)

func _ceiling(c:Craft,r:Rect2,height:float) -> void:
 var mid:=r.get_center()
 c.box(Vector3(mid.x,height+.07,mid.y),Vector3(r.size.x,.15,r.size.y),"Ceiling",CREAM.darkened(.13))
 for i in 3:
  var z:=lerpf(r.position.y,r.end.y,(i+.5)/3.)
  c.box(Vector3(mid.x,height-.022,z),Vector3(r.size.x,.115,.105),"TimberTie",WOOD)

func _foyer() -> void:
 var c:=Craft.new()
 _floor(c,FOYER,2,-.004,"CoveredEntry")
 _portal_wall(c,FOYER.end.y,FOYER.position.x,FOYER.end.x,0.,.91)
 _ceiling(c,FOYER,2.30)
 for side: float in [-1.,1.]:
  var x:=side*1.39
  for z in [1.60,2.78]:
   c.box(Vector3(x,1.14,z),Vector3(.105,2.28,.11),"PorchPost",WOOD)
   c.box(Vector3(x,.155,z),Vector3(.17,.31,.175),"PorchFoot",STONE)
  c.box(Vector3(x,.355,2.18),Vector3(.13,.72,1.27),"PorchSkirt",WOOD.darkened(.03))
  c.box(Vector3(x,.755,2.18),Vector3(.179,.085,1.30),"PorchRail",PINE)
  for i in 4:
   c.box(Vector3(x,.945,1.72+float(i)*.28),Vector3(.052,.32,.058),"PorchSlat",WOOD_LIGHT)
 _bench(c,Vector3(.987,0.,2.23),.57,.50)
 c.box(Vector3(-.92,1.37,2.79),Vector3(.605,.17,.04),"CoatRack",WOOD)
 for i in 3:
  var start:=Vector3(-1.115+i*.185,1.41,2.77)
  c.rod(start,start+Vector3(0,.029,-.088),.021,"CoatPeg",BRASS,.014,6)
 c.box(Vector3(0.,.006,2.27),Vector3(.69,.015,.767),"EntryMossRunner",MOSS)
 c.mount(root)
 furniture.append(Rect2(.70,1.973,.574,.50))

func _studio() -> void:
 var c:=Craft.new()
 _floor(c,STUDIO,3,.002,"DaylightWorkroom")
 _ceiling(c,STUDIO,2.37)
 _finish_wall(c,STUDIO.position.x,STUDIO.get_center().y,STUDIO.size.y,.14,2.30)
 _finish_wall(c,STUDIO.end.x,STUDIO.get_center().y,STUDIO.size.y,.14,2.30)
 _panel(c,-1.69,-3.43,.35)
 _panel(c,-.49,-3.43,.27)
 c.box(Vector3(-1.13,.45,-3.43),Vector3(.91,.89,.13),"DeepWindowWall",CREAM)
 c.box(Vector3(-1.13,2.13,-3.43),Vector3(.91,.48,.13),"DeepWindowWall",CREAM)
 _window(c,Vector3(-1.13,1.385,-3.34),.96,.96)
 _desk(c,Vector3(-1.11,0,-3.112),1.14,.45)
 c.box(Vector3(-1.14,.005,-2.301),Vector3(.44,.011,1.105),"SunroomRunner",INDIGO)
 c.mount(root)
 furniture.append(Rect2(-1.68,-3.338,1.14,.44))
 markers["plans"]=Vector3(-1.05,.84,-3.01)
 var sun:=OmniLight3D.new();sun.name="WorkroomCasementLight";root.add_child(sun)
 sun.position=Vector3(-1.12,1.82,-3.17);sun.light_color=Color("e9f6e0")
 sun.omni_range=2.7;sun.light_energy=.89;sun.shadow_enabled=false

func _side_portal(c:Craft)->void:
 var a:=Wing.PORTAL_Z-Wing.PORTAL_WIDTH*.5
 var b:=Wing.PORTAL_Z+Wing.PORTAL_WIDTH*.5
 _finish_wall(c,MAIN.end.x,(MAIN.position.y+a)*.5,a-MAIN.position.y,.14,2.25)
 _finish_wall(c,MAIN.end.x,(b+MAIN.end.y)*.5,MAIN.end.y-b,.14,2.25)
 c.box(Vector3(MAIN.end.x,2.09,Wing.PORTAL_Z),Vector3(.15,.35,Wing.PORTAL_WIDTH),"SideLintel",CREAM)
 for z in [a,b]:
  c.box(Vector3(MAIN.end.x,.96,z),Vector3(.19,1.92,.085),"SideJamb",WOOD)
 c.box(Vector3(MAIN.end.x,1.96,Wing.PORTAL_Z),Vector3(.19,.095,Wing.PORTAL_WIDTH+.10),"SideDoorHead",WOOD)
 c.box(Vector3(MAIN.end.x,.015,Wing.PORTAL_Z),Vector3(.25,.020,Wing.PORTAL_WIDTH),"OakThreshold",PINE)

func _living()->void:
 var r:=Wing.room(tier)
 var c:=Craft.new()
 _floor(c,r,1,.002,"LivingWing")
 _ceiling(c,r,2.31)
 _panel(c,r.get_center().x,r.position.y,r.size.x)
 _panel(c,r.get_center().x,r.end.y,r.size.x)
 _finish_wall(c,r.end.x,r.get_center().y,r.size.y,.14,2.28)
 # East wall window seat, and one larger reading table at LvIII. The clear
 # lane lies between the jamb and the furniture, measured by furniture AABB.
 var p:=Vector3(r.end.x-.215,0.,r.position.y+.53)
 _bench(c,p,.34,.88)
 furniture.append(Rect2(p.x-.17,p.z-.44,.34,.88))
 var bounds:=Rect2(r.position.x+.32,r.position.y+.12,.62,.39)
 c.box(Vector3(bounds.get_center().x,.34,bounds.get_center().y),Vector3(bounds.size.x,.68,bounds.size.y),"BookChest",WOOD)
 c.box(Vector3(bounds.get_center().x,.70,bounds.get_center().y),Vector3(bounds.size.x+.08,.06,bounds.size.y+.05),"OakChestTop",PINE)
 furniture.append(bounds)
 for z in [r.position.y+.065,r.end.y-.065]:
  _window(c,Vector3(r.get_center().x,1.41,z),r.size.x*.62,.98)
 var east_glass:=Vector3(r.end.x-.081,1.41,r.get_center().y)
 c.box(east_glass,Vector3(.043,.98,r.size.y*.62),"LivingEastGlass",Color("aac4c1"))
 for z in [-r.size.y*.31,0.,r.size.y*.31]:
  c.box(east_glass+Vector3(-.016,0,z),Vector3(.065,1.08,.060),"LivingEastCasement",WOOD)
 for y in [-.51,0.,.51]:
  c.box(east_glass+Vector3(-.026,y,0),Vector3(.080,.051,r.size.y*.62+.09),"LivingEastCasement",PINE)
 c.box(Vector3(r.get_center().x,.01,r.get_center().y+.22),Vector3(r.size.x*.58,.019,1.03),"LivingMossRunner",MOSS)
 if tier>=3:
  var book:=Vector3(r.end.x-.40,.12,r.end.y-.30)
  c.box(book+Vector3.UP*.31,Vector3(.51,.80,.25),"ReadingCabinet",WOOD)
  for i in range(5):
   c.box(book+Vector3(-.20+.092*i,.82,.015),Vector3(.074,.22,.15),"Books",LINEN if i%2 else INDIGO)
  furniture.append(Rect2(book.x-.28,book.z-.16,.56,.32))
 c.mount(root)
 var light:=OmniLight3D.new()
 root.add_child(light)
 light.name="LivingWingDaylight"
 light.position=Vector3(r.get_center().x,1.76,r.end.y-.28)
 light.light_color=Color("f0f6dc");light.light_energy=.80;light.omni_range=3.3
 light.shadow_enabled=false

func _window(c:Craft,p:Vector3,w:float,h:float) -> void:
 for side: float in [-1.,1.]:
  c.box(p+Vector3(side*w*.5,0.,0.),Vector3(.070,h+.10,.065),"Casement",WOOD)
  c.box(p+Vector3(0.,side*h*.5,0.),Vector3(w+.097,.070,.081),"Casement",WOOD)
 c.box(p+Vector3(0.,0.,-.024),Vector3(w-.078,h-.068,.026),"PaleGlass",Color("aac4c1"))
 c.box(p,Vector3(.040,h,.037),"GlazingBar",PINE)
 c.box(p,Vector3(w,.034,.037),"GlazingBar",PINE)
 c.box(p+Vector3(0.,-h*.5-.032,.034),Vector3(w+.191,.047,.149),"BroadSill",PINE)

func _bench(c:Craft,p:Vector3,w:float,d:float) -> void:
 c.box(p+Vector3.UP*.365,Vector3(w,.083,d),"JoinerySeat",WOOD_LIGHT)
 c.box(p+Vector3(0.,.494,.202),Vector3(w,.210,.066),"JoinerySeat",PINE)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   c.box(p+Vector3(x*(w*.5-.052),.165,z*(d*.5-.06)),Vector3(.076,.33,.078),"JoineryLeg",WOOD)
 c.box(p+Vector3(.066,.416,-.022),Vector3(w*.61,.050,d*.68),"SeatPad",MOSS)

func _desk(c:Craft,p:Vector3,w:float,d:float) -> void:
 c.box(p+Vector3.UP*.739,Vector3(w,.081,d),"OakDesk",WOOD_LIGHT)
 c.box(p+Vector3(0.,.639,d*.31),Vector3(w-.095,.136,.065),"OakApron",WOOD)
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   c.box(p+Vector3(x*(w*.5-.067),.355,z*(d*.5-.057)),Vector3(.076,.71,.076),"OakLeg",WOOD)
 c.box(p+Vector3(-.075,.783,.024),Vector3(.355,.012,.230),"ClosedLedger",INDIGO)
 for i in 2:
  var page:=p+Vector3(-.164+i*.168,.793,.025)
  c.box(page,Vector3(.157,.013,.202),"LedgerPaper",LINEN)
  for row in 4:
   c.box(page+Vector3(.012,.008,-.053+row*.035),Vector3(.09-.014*float((row+i)%3),.002,.008),"LedgerInk",EARTH)
 c.rod(p+Vector3(.215,.793,.079),p+Vector3(.296,.797,-.048),.012,"LedgerPen",BRASS,.008,8)

func _furnish() -> void:
 var c:=Craft.new()
 var bed_area:=Rect2(-1.46,-.35 if tier>=3 else -1.27,.77,1.38)
 var style:=Vector3(bed_area.get_center().x,0,bed_area.get_center().y)
 if not _asset_bed(style,bed_area.size):
  c.box(style+Vector3.UP*.24,Vector3(.77,.14,1.38),"BedFrame",WOOD)
  c.box(style+Vector3(0.,.45,-.630),Vector3(.77,.55,.14),"BedFrame",PINE)
  c.box(style+Vector3(0.,.359,-.04),Vector3(.70,.13,1.17),"WoolCover",MOSS)
  c.box(style+Vector3(0.,.432,-.443),Vector3(.56,.083,.26),"Pillow",LINEN)
 furniture.append(bed_area)
 _desk(c,Vector3(.94,0.,-1.17),.83,.58)
 furniture.append(Rect2(.525,-1.46,.83,.58))
 _window(c,Vector3(.94,1.55,-1.520),.91,.71)
 c.box(Vector3(.24,.010,.13),Vector3(1.24,.018,1.45),"MainWoolRug",MOSS)
 for i in 2:
  var x:=.24+(-1.+i*2.)*.586
  c.box(Vector3(x,.021,.13),Vector3(.017,.003,1.40),"MainRugBinding",LINEN)
 for z in [-.545,.805]:
  for i in 11:
   var x:=.24+(i-5)*.10
   c.box(Vector3(x,.013,z),Vector3(.021,.006,.127),"MainRugFringe",PINE)
 var lp:=Vector3(1.165,.785,-1.167)
 c.rod(lp,lp+Vector3.UP*.045,.140,"LampFoot",STONE,.108,10)
 c.rod(lp+Vector3.UP*.049,lp+Vector3.UP*.288,.024,"LampStem",BRASS,.019,10)
 c.rod(lp+Vector3.UP*.237,lp+Vector3.UP*.388,.166,"LinenLampShade",LINEN,.097,12)
 c.box(lp+Vector3(-.16,.024,.15),Vector3(.095,.036,.088),"LampSwitch",BRASS)
 c.mount(root)
 lamp_globe=MeshInstance3D.new();lamp_globe.name="CottageLampBulb";root.add_child(lamp_globe)
 var orb:=SphereMesh.new();orb.radius=.034;orb.height=.068;orb.radial_segments=12;orb.rings=4
 lamp_globe.mesh=orb;lamp_globe.position=lp+Vector3.UP*.265
 var glow:=StandardMaterial3D.new();glow.albedo_color=LINEN;glow.emission_enabled=true;glow.emission=Color("ffc78c")
 lamp_globe.material_override=glow
 lamp=OmniLight3D.new();lamp.name="WorkingTableLamp";root.add_child(lamp);lamp.position=lp+Vector3(0.,.265,.075)
 lamp.light_color=Color("ffcc96");lamp.omni_range=2.65;lamp.shadow_enabled=true
 markers["lamp"]=lp+Vector3(-.16,.05,.15)
 markers["exit"]=Vector3(0.,1.01,(FOYER.end.y if tier>=2 else MAIN.end.y)-.045)
 var doors:=Craft.new()
 var p:Vector3=markers.exit
 doors.box(Vector3(0.,.94,p.z),Vector3(.84,1.85,.056),"DoorLeaf",MOSS.darkened(.17))
 for x in [-.31,-.16,0.,.16,.31]:
  doors.box(Vector3(x,.93,p.z-.037),Vector3(.021,1.66,.017),"LeafGroove",EARTH)
 doors.rod(Vector3(.30,1.04,p.z-.018),Vector3(.30,1.04,p.z-.103),.041,"Latch",BRASS,-1.,10)
 doors.mount(root)
 var fill:=OmniLight3D.new();fill.name="CasementBounce";root.add_child(fill)
 fill.position=Vector3(.64,1.548,-1.21);fill.light_color=Color("e7f0df")
 fill.omni_range=3.8;fill.light_energy=.53;fill.shadow_enabled=false

func _asset_bed(at:Vector3,size:Vector2) -> bool:
 if not ResourceLoader.exists(BED):return false
 var source:=load(BED) as PackedScene
 if source==null:return false
 var model:=source.instantiate() as Node3D
 if model==null:return false
 root.add_child(model);model.name="QuaterniusSingleBed"
 var box:=AABB();var has_box:=false
 for raw in model.find_children("*","MeshInstance3D",true,false):
  var mesh:=raw as MeshInstance3D
  var b: AABB=model.global_transform.affine_inverse()*mesh.global_transform*mesh.mesh.get_aabb()
  box=box.merge(b) if has_box else b;has_box=true
 if not has_box or minf(box.size.x,minf(box.size.y,box.size.z))<.0005:model.queue_free();return false
 if box.size.x>box.size.z:
  model.rotation.y=PI*.5
  box=Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)*box
 model.scale=Vector3(size.x/box.size.x,.58/box.size.y,size.y/box.size.z)
 var floor_anchor:=Vector3(box.get_center().x,box.position.y,box.get_center().z)
 model.position=at-floor_anchor*model.scale
 return true

func set_lamp(on:bool) -> void:
 lamp_enabled=on
 lamp.light_energy=1.15 if on else 0.
 lamp_globe.visible=on

func start() -> Vector2:
 return Vector2(0.,(FOYER.end.y if tier>=2 else MAIN.end.y)-.42)

func can_stand(p:Vector2) -> bool:
 for block in furniture:
  if block.grow(RADIUS).has_point(p):return false
 for edge in 9:
  var at:=p+(Vector2.ZERO if edge==8 else Vector2.from_angle(float(edge)*TAU/8.)*RADIUS)
  var inside:=false
  for area in floors:
   if area.has_point(at):inside=true;break
  if not inside:return false
 # Prevent stepping through either of the decorative partitions, which have
 # open centered doorways and floor rectangles overlapping under the sills.
 if tier>=2 and absf(p.y-MAIN.end.y)<RADIUS+.05 and absf(p.x)>.91*.5-RADIUS:return false
 if tier>=3 and absf(p.y-MAIN.position.y)<RADIUS+.05 and p.x<=MAIN.end.x and absf(p.x+.96)>.99*.5-RADIUS:return false
 if expanded and absf(p.x-MAIN.end.x)<RADIUS+.06 and p.y>=MAIN.position.y and p.y<=MAIN.end.y and absf(p.y-Wing.PORTAL_Z)>Wing.PORTAL_WIDTH*.5-RADIUS-.04:return false
 return true
