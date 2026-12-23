extends RefCounted

# Diorama details follow the axe of the root (+X) and sit on its forge-facing side (+Y).
const Craft = preload("res://scripts/mesh_craft.gd")
const GRASS := Color("92b440")
const GRASS_EDGE := Color("678b29")
const LOAM := Color("744428")
const LOAM_LIGHT := Color("a56b3c")
const CLAY := Color("f18a23")
const CLAY_DARK := Color("b55319")
const CARROT := Color("ff9b24")
const LEAF := Color("83b829")
const LEAF_LIGHT := Color("b8d94d")
const BARK := Color("6e442a")
const WOOD := Color("965a31")
const WOOD_LIGHT := Color("d7a76a")
const STONE := Color("887c69")
const STONE_LIGHT := Color("c0ae86")
const IVORY := Color("efd99d")
const ROOF := Color("ac4030")
const ROOF_LIGHT := Color("d4633d")
const WATER := Color("399fd4")
const WHITEWATER := Color("a9e4f8")

static func dress(parent: Node3D, stage: int) -> void:
 if stage < 3 or stage > 7:
  return
 if stage == 4 or stage == 5:
  _ridge_village(parent,stage)
  return
 var terrain := Craft.new()
 if stage == 3:
  _field(terrain, Vector3(-.105,.218,.105), .105, .125, -.4, 4)
  _field(terrain, Vector3(.258,.210,-.115), .122, .116, .35, 5)
  _field(terrain, Vector3(.618,.151,.044), .108, .092, -.38, 3)
 else:
  _settlement(terrain, stage)
 var garden := Node3D.new()
 garden.name = ["SeedTerraces","WatermillFarm","WindmillVillage","SkyHamlets","HarvestPlanet"][stage-3]
 parent.add_child(garden)
 terrain.mount(garden)

static func _settlement(c: RefCounted, stage: int) -> void:
 var width: float = [.176,.226,.245,.271][stage-4]
 var lift := .160 if stage == 7 else 0.
 var low := Vector3(-.055,.230+lift,.039)
 var mid := Vector3(.325,.264+lift,-.058)
 var high := Vector3(.651,.232+lift,.017)
 _ledge(c,low, .225,width, .10)
 _ledge(c,mid, .230,width*.94, .10)
 _ledge(c,high,.190,width*.87, .09)
 _field(c,low + Vector3(-.030,.019,.012),.131,width*.61,-.12,6)
 _field(c,mid + Vector3(-.040,.019,.004),.102,width*.56,.26,5)
 _fence(c,low + Vector3(-.021,.018,.119),.167,.094,.10)
 _fence(c,high + Vector3(.003,.018,-.092),.135,.089,.45)
 _path(c,[low+Vector3(.128,.027,.025),mid+Vector3(-.122,.025,.065),mid+Vector3(.077,.023,.091),high+Vector3(-.106,.025,.081),high+Vector3(.031,.026,.050)])
 _tree(c, high + Vector3(-.054,.019,-.097),.83)
 _tree(c, mid + Vector3(.109,.019,-.118),.83)
 _tree(c, low + Vector3(-.123,.017,-.082),.7)
 if stage == 4:
  _house(c,high + Vector3(.013,.020,.016),.96,false)
  _wheel(c,mid + Vector3(.115,.072,.124),.91)
  _stream(c,[mid+Vector3(.039,.040,.101),mid+Vector3(.108,.024,.145),mid+Vector3(.111,-.021,.195),mid+Vector3(.116,-.113,.236)],.047)
  return
 _mill(c,high + Vector3(.051,.017,-.012), .95)
 _house(c,mid+Vector3(.053,.020,-.039),1.04,false)
 _house(c,low+Vector3(.109,.018,-.064),.75,true)
 _arch(c,mid+Vector3(-.134,.023,.120),.90)
 _stream(c,[high+Vector3(-.059,.031,.088),high+Vector3(-.117,.029,.119),mid+Vector3(.107,.045,.157),mid+Vector3(-.018,.022,.152),mid+Vector3(-.135,.018,.126),low+Vector3(.155,.024,.148),low+Vector3(.070,.019,.191),low+Vector3(.075,-.106,.283)],.042)
 if stage == 5:
  _house(c,high+Vector3(-.119,.024,-.103),.61,true)
  return
 if stage == 6:
  var west := Vector3(-.112,.216,.382)
  var east := Vector3(.784,.254,-.397)
  _islet(c,west,.154)
  _islet(c,east,.145)
  _house(c,west+Vector3(-.027,.021,-.008),.79,false)
  _tree(c,west+Vector3(.044,.020,.027),.70)
  _mill(c,east+Vector3(.019,.020,-.019),.76)
  _field(c,east+Vector3(-.048,.022,.015),.042,.065,.30,3)
  _rope_bridge(c,low+Vector3(.074,.021,.177),west+Vector3(.061,.025,-.110))
  _rope_bridge(c,high+Vector3(.009,.020,-.147),east+Vector3(-.010,.023,.103))
  _stream(c,[west+Vector3(-.006,.029,.059),west+Vector3(-.031,.012,.111),west+Vector3(-.042,-.091,.136),west+Vector3(-.035,-.162,.152)],.033)
 else:
  # The last settlement is one continuous garden, not separate floating fragments.
  _ledge(c,Vector3(.247,.333,-.252),.23,.138,.073)
  _field(c,Vector3(.232,.352,-.275),.121,.090,-.15,5)
  _house(c,Vector3(.129,.355,-.264),.67,true)
  _ledge(c,Vector3(.467,.327,.229),.25,.136,.072)
  _tree(c,Vector3(.420,.350,.282),.78)
  _tree(c,Vector3(.523,.351,.267),.72)
  _stream(c,[Vector3(.696,.404,-.098),Vector3(.571,.405,-.122),Vector3(.480,.359,-.223),Vector3(.360,.356,-.281),Vector3(.253,.341,-.312),Vector3(.210,.241,-.367)],.035)

static func _ledge(c: RefCounted,p: Vector3,rx: float,rz: float,thickness: float) -> void:
 c.egg(p-Vector3.UP*thickness*.41,Vector3(rx*2.,thickness*1.55,rz*2.),"CarrotTerraceClay",CLAY, Basis.IDENTITY,10)
 c.egg(p-Vector3.UP*.011,Vector3(rx*1.98,.049,rz*1.98),"GrassHem",GRASS_EDGE,Basis.IDENTITY,12)
 c.egg(p+Vector3.UP*.004,Vector3(rx*1.94,.033,rz*1.91),"Pasture",GRASS,Basis.IDENTITY,12)
 for i in range(6):
  var a := float(i)*.45+.42
  var x := p.x+cos(a)*rx*.93
  var z := p.z+sin(a)*rz*.96
  var h := .023+float(i%3)*.012
  c.egg(Vector3(x,p.y-.022,z),Vector3(.037,h*2.,.031),"MossDrapes",GRASS_EDGE,Basis.IDENTITY,6)

static func _islet(c: RefCounted,p: Vector3,r: float) -> void:
 c.rod(p-Vector3.UP*.189,p-Vector3.UP*.028,.008,"SkyClay",CLAY_DARK,r*.91,9)
 _ledge(c,p,r,r*.88,.083)
 for i in range(4):
  var a:=float(i)*1.57
  c.egg(p+Vector3(cos(a)*r*.54,-.089,sin(a)*r*.54),Vector3(.063,.113,.066),"SkyClayEdge",CLAY,Basis.IDENTITY,6)

static func _field(c: RefCounted,p: Vector3,rx: float,rz: float,tilt: float,cols: int) -> void:
 var basis := Basis(Vector3.UP,tilt)
 c.egg(p-Vector3.UP*.014,Vector3(rx*2.,.058,rz*2.),"VegetableLoam",LOAM,basis,12)
 for row in range(2):
  var offset := (-.32+float(row)*.64)*rz
  for col in range(cols):
   var length_f := (float(col)+.5)/float(cols)*1.55-.775
   var local := Vector3(length_f*rx,.012,offset+sin(float(col)*.85+row)*rz*.055)
   var pos := p+basis*local
   var size := clampf(rx*.18,.014,.029)
   c.egg(pos-Vector3.UP*.008,Vector3(size*1.8,.027,size*1.67),"TilledMounds",LOAM_LIGHT,Basis.IDENTITY,6)
   _sprout(c,pos,size, float(col+row))
 for i in range(5):
  var a:=float(i)*2.27+.71
  var pos:=p+basis*Vector3(cos(a)*rx*.88,-.002,sin(a)*rz*.86)
  c.egg(pos,Vector3(.024,.016,.021),"GardenPebbles",STONE_LIGHT,Basis.IDENTITY,6)

static func _sprout(c: RefCounted,p: Vector3,s: float,seed: float) -> void:
 c.rod(p-Vector3.UP*s*.80,p+Vector3.UP*s*.40,s*.23,"MiniCarrots",CARROT,s*.70,7)
 for i in range(3):
  var t := seed*.48+float(i)*2.22
  var tip := p+Vector3(cos(t)*s*.81,s*(1.07+float(i)*.13),sin(t)*s*.81)
  c.leaf(p+Vector3.UP*s*.43,p.lerp(tip,.54)+Vector3.UP*s*.28,tip,s*.28,"CarrotStems" if i==1 else "CarrotLeafBits",LEAF_LIGHT if i==1 else LEAF)

static func _tree(c: RefCounted,p: Vector3,s: float) -> void:
 c.rod(p,p+Vector3.UP*.072*s,.014*s,"TreeTrunks",BARK,.010*s,7)
 for i in range(5):
  var a:=float(i)*2.398
  var d:=Vector3(cos(a)*.035,.069+float(i%2)*.024,sin(a)*.029)*s
  var color: String=["TreeCanopy","TreeSunlit"][i%2]
  c.egg(p+d,Vector3(.080,.077,.075)*s,color,LEAF if i%2==0 else LEAF_LIGHT,Basis.IDENTITY,7)

static func _fence(c: RefCounted,p: Vector3,rx: float,rz: float,angle: float) -> void:
 var previous:=Vector3.ZERO
 for i in range(7):
  var t:=angle+float(i)*PI/6.
  var q:=p+Vector3(cos(t)*rx,0.,sin(t)*rz)
  c.rod(q-Vector3.UP*.010,q+Vector3.UP*.052,.0087,"FencePosts",WOOD_LIGHT,.008,6)
  if i>0:
   for h in [.015,.033]:
    c.rod(previous+Vector3.UP*h,q+Vector3.UP*h,.007,"FenceRails",WOOD,.007,6)
  previous=q

static func _path(c: RefCounted,points: Array[Vector3]) -> void:
 for i in range(points.size()-1):
  for k in range(4):
   var a := float(k)/4.
   var p := points[i].lerp(points[i+1],a)
   c.egg(p,Vector3(.071,.015,.053),"SandPath",STONE_LIGHT,Basis(Vector3.UP,.11*float(k)),7)

static func _rotbox(c: RefCounted,p: Vector3,size: Vector3,basis: Basis,key: String,color: Color) -> void:
 var mesh:=BoxMesh.new()
 mesh.size=size
 c.add(mesh,Transform3D(basis,p),key,color)

static func _house(c: RefCounted,p: Vector3,s: float,barn: bool) -> void:
 var walls: Color=Color("c17b44") if barn else IVORY
 c.box(p+Vector3(0.,.041,0.)*s,Vector3(.124,.090,.099)*s,"BarnWall" if barn else "HouseWall",walls)
 c.box(p+Vector3(0.,.006,0.)*s,Vector3(.138,.019,.113)*s,"HouseFoundations",STONE)
 for side: float in [-1.,1.]:
  var frame := Basis(Vector3.RIGHT,-side*.54)
  _rotbox(c,p+Vector3(0.,.107,side*.028)*s,Vector3(.154,.018,.073)*s,frame,"RoofTiles",ROOF)
  for i in range(3):
   var j:=float(i)
   _rotbox(c,p+Vector3(0.,.093+j*.011,side*(.055-j*.017))*s,Vector3(.157,.010,.009)*s,frame,"TerracottaCourses",ROOF_LIGHT)
  c.box(p+Vector3(side*.057,.047,.051)*s,Vector3(.013,.090,.012)*s,"TimberFrames",WOOD)
  c.box(p+Vector3(side*.037,.064,.054)*s,Vector3(.025,.024,.008)*s,"WarmWindows",Color("ffca67"))
  c.box(p+Vector3(side*.037,.064,.059)*s,Vector3(.004,.024,.004)*s,"WindowBars",BARK)
 c.box(p+Vector3(0.,.029,.055)*s,Vector3(.034,.055,.013)*s,"VillageDoors",BARK)
 c.box(p+Vector3(-.034,.138,-.013)*s,Vector3(.026,.047,.024)*s,"StoneChimneys",STONE)
 c.box(p+Vector3(-.034,.162,-.013)*s,Vector3(.031,.009,.029)*s,"ChimneyCaps",STONE_LIGHT)

static func _mill(c: RefCounted,p: Vector3,s: float) -> void:
 c.rod(p,p+Vector3.UP*.139*s,.061*s,"MillPlaster",IVORY,.042*s,9)
 c.rod(p+Vector3.UP*.124*s,p+Vector3.UP*.208*s,.061*s,"MillCopper",ROOF,.005*s,9)
 c.box(p+Vector3(0.,.031,.057)*s,Vector3(.032,.062,.009)*s,"VillageDoors",BARK)
 var hub:=p+Vector3(0.,.128,.064)*s
 c.rod(hub-Vector3.FORWARD*.004*s,hub-Vector3.FORWARD*.031*s,.017*s,"MillAxles",WOOD,.014*s,10)
 for i in range(4):
  var a := float(i)*PI*.5+.58
  var axis:=Vector3(cos(a),sin(a),0.)
  var across:=Vector3(-axis.y,axis.x,0.)
  var basis:=Basis(Vector3.FORWARD,-a)
  var z:=Vector3.BACK*s*.026
  c.rod(hub+z,hub+z+axis*.127*s,.008*s,"SailSpines",WOOD,.006*s,6)
  _rotbox(c,hub+z+axis*.100*s,Vector3(.079,.028,.009)*s,basis,"LinenSails",IVORY)
  for k in range(3):
   var center:=hub+z+axis*(.067+float(k)*.027)*s
   c.rod(center-across*.014*s,center+across*.014*s,.0032*s,"SailRibs",WOOD_LIGHT,.0032*s,5)

static func _wheel(c: RefCounted,p: Vector3,s: float) -> void:
 for i in range(10):
  var a:=float(i)*TAU/10.
  var b:=float(i+1)*TAU/10.
  var outer:=Vector3(cos(a),sin(a),0.)*.062*s
  var next:=Vector3(cos(b),sin(b),0.)*.062*s
  c.rod(p+outer,p+next,.007*s,"WheelRims",WOOD_LIGHT,.007*s,6)
  c.rod(p,p+outer,.0045*s,"WheelSpokes",WOOD,.0045*s,5)
  _rotbox(c,p+outer-Vector3.BACK*.011*s,Vector3(.018,.012,.043)*s,Basis(Vector3.BACK,a),"WheelPaddles",WOOD)
 c.rod(p-Vector3.BACK*.022*s,p+Vector3.BACK*.016*s,.013*s,"WheelHubs",WOOD,.010*s,8)

static func _stream(c: RefCounted,points: Array[Vector3],width: float) -> void:
 for i in range(points.size()-1):
  var a:=points[i]
  var b:=points[i+1]
  if a.distance_to(b)<.001:
   continue
  var d:=b-a
  var side:=d.cross(Vector3.UP).normalized()
  if side.length_squared()<.1:
   side=Vector3.RIGHT
  var up:=side.cross(d).normalized()
  var basis:=Basis(side,up,-d.normalized())
  _rotbox(c,(a+b)*.5,Vector3(width,.008,d.length()+.028),basis,"WaterRibbons",WATER)
  for j in range(3):
   var offset:=side*((float(j)-1.)*width*.245)+up*.005
   c.rod(a+offset,b+offset,width*.037,"FlowHighlights",WHITEWATER,width*.026,5)
  if d.y<-.06:
   for j in range(3):
    c.egg(b+side*(float(j-1)*width*.18),Vector3(.020,.009,.016),"FallFoam",WHITEWATER,Basis.IDENTITY,7)

static func _arch(c: RefCounted,p: Vector3,s: float) -> void:
 for i in range(9):
  var a := PI*float(i)/8.
  var pos := p + Vector3(cos(a)*.073,sin(a)*.048,0.)*s
  _rotbox(c,pos,Vector3(.030,.029,.060)*s,Basis(Vector3.BACK,a-PI*.5),"BridgeMasonry",STONE_LIGHT)
  for z in [-.034,.034]:
   c.box(pos+Vector3(0.,.015,z)*s,Vector3(.021,.020,.012)*s,"BridgeParapet",STONE)

static func _rope_bridge(c: RefCounted,a: Vector3,b: Vector3) -> void:
 var across:=(b-a).cross(Vector3.UP).normalized()
 var deck_axis:=(b-a).normalized()
 var basis:=Basis(across,Vector3.UP,-deck_axis).orthonormalized()
 var previous:=Vector3.ZERO
 for i in range(14):
  var t:=float(i)/13.
  var p:=a.lerp(b,t)-Vector3.UP*sin(PI*t)*.061
  _rotbox(c,p,Vector3(.067,.013,.022),basis,"SkyBridgeBoards",WOOD_LIGHT)
  for side: float in [-1.,1.]:
   var side_delta:=across*side*.030
   if i>0:
    c.rod(previous+side_delta+Vector3.UP*.033,p+side_delta+Vector3.UP*.033,.0038,"BraidedSkyRope",WOOD,.0038,6)
   if i%3==0 or i==13:
    c.rod(p+side_delta,p+side_delta+Vector3.UP*.039,.006,"SkyBridgePosts",WOOD,.006,6)
  previous=p

static func _ridge_village(parent: Node3D, stage: int) -> void:
 var wide:=stage==5
 var c:=Craft.new()
 var g:=Node3D.new()
 g.name="ThreeLevelWindmillVillage" if wide else "WaterwheelForestFarm"
 parent.add_child(g)
 var low:=Vector3(-.063,.201,.128)
 var middle:=Vector3(.309,.299,.032) if wide else Vector3(.310,.251,-.026)
 var high:=Vector3(.665,.389,-.083) if wide else Vector3(.667,.329,-.067)
 _contour(c,low,.279 if wide else .228,.249 if wide else .175,.119,1.2)
 _contour(c,middle,.266 if wide else .219,.267 if wide else .217,.121,2.7)
 _contour(c,high,.204 if wide else .174,.172 if wide else .131,.106,4.6)
 _field(c,low+Vector3(-.010,.015,.044),.153 if wide else .127,.113 if wide else .082,-.23,6 if wide else 5)
 _field(c,middle+Vector3(-.044,.016,-.047),.108,.092,.24,5 if wide else 4)
 _field(c,high+Vector3(-.063,.016,-.016),.068,.057,.37,3)
 _fence(c,low+Vector3(-.006,.014,.086),.195 if wide else .160,.082,.16)
 _fence(c,high+Vector3(.007,.015,-.025),.109,.068,2.42)
 _stairs(c,low+Vector3(.146,.019,.007),middle+Vector3(-.160,.017,.067),7)
 _stairs(c,middle+Vector3(.150,.018,-.036),high+Vector3(-.132,.020,.038),8)
 _path(c,[high+Vector3(-.118,.025,.035),high+Vector3(-.007,.025,.068),high+Vector3(.089,.024,.038)])
 _grove(c,low+Vector3(-.127,.015,-.051),4,.72)
 _grove(c,middle+Vector3(.028,.018,-.094),3,.66)
 _grove(c,high+Vector3(-.028,.015,-.067),3 if wide else 5,.71)
 var farm:=high+Vector3(.031,.019,.040)
 _house(c,farm,.98,false)
 _smoke(g,farm+Vector3(-.033,.164,-.014))
 if wide:
  var tower:=high+Vector3(.106,.014,-.112)
  _tower(c,tower)
  _animate_rotor(g,tower+Vector3(0.,.180,.061),true)
  _house(c,middle+Vector3(.076,.017,-.012),.81,false)
  _house(c,low+Vector3(-.119,.021,-.063),.67,true)
  _arch(c,middle+Vector3(-.108,.022,.148),.84)
  _hanging_vines(c,middle,.266,.267,5)
  _hanging_vines(c,low,.279,.249,5)
  var courses:=PackedVector3Array([
   high+Vector3(.018,.023,.087),high+Vector3(-.027,.017,.138),Vector3(.622,.396,.113),
   Vector3(.583,.365,.123),Vector3(.557,.329,.145),middle+Vector3(.151,.019,.162),
   middle+Vector3(.075,.019,.188),middle+Vector3(-.015,.019,.179),middle+Vector3(-.110,.020,.176),
   Vector3(.126,.307,.249),Vector3(.088,.254,.295),low+Vector3(.137,.018,.181),
   low+Vector3(.046,.017,.211),low+Vector3(-.037,.010,.234),
   Vector3(-.105,.146,.409),Vector3(-.107,.074,.432),Vector3(-.104,.027,.441)])
  _moving_water(g,courses,.061)
  _splash(c,courses[5],.053)
  _splash(c,courses[11],.051)
  _splash(c,courses[-1],.049)
 else:
  var axle:=middle+Vector3(.102,.047,.196)
  _house(c,middle+Vector3(.105,.018,.019),.73,true)
  _animate_rotor(g,axle,false)
  _hanging_vines(c,low,.228,.175,3)
  var creek:=PackedVector3Array([
   high+Vector3(.054,.024,.063),high+Vector3(.031,.021,.103),Vector3(.633,.314,.104),
   Vector3(.592,.278,.108),middle+Vector3(.164,.024,.134),middle+Vector3(.130,.021,.190),
   axle+Vector3(.014,-.010,.012),axle+Vector3(.020,-.073,.048),
   Vector3(.455,.129,.260),Vector3(.470,.047,.273)])
  _moving_water(g,creek,.049)
  _splash(c,creek[-1],.049)
 c.mount(g)

static func _contour(c: RefCounted,p: Vector3,rx: float,rz: float,depth: float,seed: float) -> void:
 var count:=17
 var rings: Array[PackedVector3Array]=[]
 for layer in range(4):
  var ring:=PackedVector3Array()
  for i in range(count):
   var t:=float(i)*TAU/count
   var f:=1.+.094*sin(t*3.+seed)+.042*cos(t*7.+seed)
   var k: float=[.52,.83,1.,.982][layer]
   var y: float=[-1.,-.61,-.14,.02][layer]
   ring.append(p+Vector3(cos(t)*rx*f*k+.053*(1.-k),y*depth+sin(t*3.+seed)*.010,sin(t)*rz*f*k))
  rings.append(ring)
 for layer in range(4):
  var m:=SurfaceTool.new()
  m.begin(Mesh.PRIMITIVE_TRIANGLES)
  m.set_smooth_group(-1)
  for i in range(count):
   var j:=(i+1)%count
   var a:=rings[layer][i]
   var b:=rings[layer][j]
   if layer==3:
    _land_face(m,a,b,p+Vector3.UP*.012,Vector3.UP)
   else:
    var d:=rings[layer+1][i]
    var e:=rings[layer+1][j]
    var normal:=(a+b+d+e)*.25-p
    normal.y=0.
    _land_face(m,a,b,d,normal)
    _land_face(m,b,e,d,normal)
  m.generate_normals()
  m.index()
  var names: Array[String]=["CutCarrotSubsoil","OchreCliffFace","MossedLip","CultivatedPasture"]
  var colors: Array[Color]=[CLAY_DARK,CLAY,GRASS_EDGE,GRASS]
  c.add(m.commit(),Transform3D.IDENTITY,names[layer],colors[layer])
 for i in range(5):
  var t:=seed+float(i)*1.038
  c.egg(p+Vector3(cos(t)*rx*.88,-.011,sin(t)*rz*.88),Vector3(.049,.020,.041),"MossHem",GRASS_EDGE,Basis.IDENTITY,6)

static func _land_face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3) -> void:
 if (c-a).cross(b-a).dot(n)>0:
  for p in [a,b,c]:st.add_vertex(p)
 else:
  for p in [a,c,b]:st.add_vertex(p)

static func _grove(c: RefCounted,p: Vector3,count: int,s: float) -> void:
 for i in range(count):
  var a:=float(i)*2.399
  var r:=.028+.015*float(i%3)
  _tree(c,p+Vector3(cos(a)*r,0.,sin(a)*r),s*(.77+float(i%4)*.11))

static func _stairs(c: RefCounted,a: Vector3,b: Vector3,count: int) -> void:
 var d:=b-a
 var basis:=Basis(Vector3.UP,atan2(-d.z,d.x))
 for i in range(count):
  var t:=float(i)/(count-1)
  var p:=a.lerp(b,t)
  p.z+=sin(t*PI)*.043
  _rotbox(c,p-Vector3.UP*.005,Vector3(.026,.023,.068),basis,"CliffSteps",STONE_LIGHT)

static func _hanging_vines(c: RefCounted,p: Vector3,rx: float,rz: float,count: int) -> void:
 for i in range(count):
  var a:=.40+float(i)*.43
  var q:=p+Vector3(cos(a)*rx*.96,-.004,sin(a)*rz*.95)
  var h:=.065+.019*float(i%3)
  var mid:=q+Vector3(-.014,-h*.51,.011)
  var end:=q+Vector3(-.030,-h,.020)
  c.rod(q,mid,.0075,"LiveRoots",LOAM,.0055,5)
  c.rod(mid,end,.0055,"LiveRoots",LOAM,.002,5)
  c.rod(mid,mid+Vector3(.031,-.029,.010),.0038,"RootBranchFibers",LOAM_LIGHT,.0014,5)
  if i%2==0:
   c.leaf(mid,mid+Vector3(.012,-.011,.010),mid+Vector3(.022,-.025,.015),.009,"TrailingMossLeaves",GRASS_EDGE)

static func _tower(c: RefCounted,p: Vector3) -> void:
 c.rod(p,p+Vector3.UP*.040,.066,"TowerStoneFoot",STONE,.057,10)
 c.rod(p+Vector3.UP*.028,p+Vector3.UP*.198,.053,"TowerPlasteredWalls",IVORY,.040,10)
 c.rod(p+Vector3.UP*.185,p+Vector3.UP*.271,.062,"TowerTerracottaCap",ROOF,.004,10)
 for i in [1,2,3]:
  var h:=.185+float(i)*.018
  var radius:=.062*(1.-float(i)*.190)
  c.rod(p+Vector3.UP*h,p+Vector3.UP*(h+.006),radius,"TowerRedRidges",ROOF_LIGHT,radius*.95,10)
 c.box(p+Vector3(0.,.054,.053),Vector3(.029,.051,.009),"VillageDoors",BARK)
 c.box(p+Vector3(-.028,.109,.044),Vector3(.021,.026,.013),"WarmWindows",Color("ffca67"))
 c.box(p+Vector3(.022,.146,.043),Vector3(.018,.027,.009),"TowerTimberShutters",WOOD)

static func _animate_rotor(parent: Node3D,p: Vector3,windmill: bool) -> void:
 var rotor:=Node3D.new()
 rotor.name="TurningWindmillSails" if windmill else "TurningWaterwheel"
 parent.add_child(rotor)
 rotor.position=p
 var c:=Craft.new()
 if windmill:
  c.rod(Vector3.ZERO,Vector3.BACK*.025,.020,"Spindle",WOOD,.012,8)
  for i in range(4):
   var a:=float(i)*PI*.5+.66
   var axis:=Vector3(cos(a),sin(a),0.)
   var across:=Vector3(-axis.y,axis.x,0.)
   var z:=Vector3.BACK*.023
   c.rod(z,z+axis*.135,.008,"WindmillSpines",WOOD,.006,6)
   _rotbox(c,z+axis*.107,Vector3(.085,.032,.010),Basis(Vector3.BACK,a),"LinenWindmillSails",IVORY)
   for j in range(4):
    var q:=z+axis*(.067+float(j)*.023)+Vector3.BACK*.004
    c.rod(q-across*.016,q+across*.016,.003,"WindmillSailLattice",WOOD_LIGHT,.003,5)
 else:
  _wheel(c,Vector3.ZERO,1.13)
  for i in range(10):
   var a:=float(i)*TAU/10.
   var b:=float(i+1)*TAU/10.
   var z:=Vector3.FORWARD*.029
   c.rod(z+Vector3(cos(a),sin(a),0.)*.069,z+Vector3(cos(b),sin(b),0.)*.069,.006,"RearWheelRim",WOOD,.006,6)
 c.mount(rotor)
 if rotor.is_inside_tree():
  var t:=rotor.create_tween().set_loops()
  t.tween_property(rotor,"rotation:z",-TAU if windmill else TAU,8.6 if windmill else 5.3).from(0.)

static func _smoke(parent: Node3D,p: Vector3) -> void:
 for i in range(3):
  var n:=MeshInstance3D.new()
  n.name="ChimneySmoke"
  var m:=SphereMesh.new()
  m.radius=.020
  m.height=.040
  m.radial_segments=7
  m.rings=4
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color(.88,.89,.80,.58)
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  n.mesh=m
  n.material_override=mat
  n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(n)
  n.position=p+Vector3(-.013*float(i),.018*float(i),.009*float(i))
  if n.is_inside_tree():
   var t:=n.create_tween().set_loops()
   t.tween_property(n,"position",p+Vector3(-.063,.104,-.007),1.70).from(p+Vector3(-.008*float(i),.014*float(i),.004))
   t.parallel().tween_property(n,"scale",Vector3.ONE*1.35,1.70).from(Vector3.ONE*(.29+float(i)*.11))
   t.parallel().tween_property(mat,"albedo_color:a",0.,1.70).from(.61)
   t.tween_interval(float(i)*.51)

static func _moving_water(parent: Node3D,points: PackedVector3Array,width: float) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var length_m:=0.
 for i in range(points.size()-1):
  var a:=points[i]
  var b:=points[i+1]
  var left: Vector3=(b-points[maxi(0,i-1)]).cross(Vector3.UP).normalized()
  var right: Vector3=(points[mini(points.size()-1,i+2)]-a).cross(Vector3.UP).normalized()
  if left.length_squared()<.1:left=Vector3.RIGHT
  if right.length_squared()<.1:right=Vector3.RIGHT
  var next:=length_m+(b-a).length()
  var w:=width*.5
  var coords: Array[Vector3]=[a+left*w,b+right*w,b-right*w,a-left*w]
  var uv: Array[Vector2]=[Vector2(0.,length_m),Vector2(0.,next),Vector2(1.,next),Vector2(1.,length_m)]
  for j in [0,1,2,0,2,3]:
   st.set_uv(uv[j])
   st.add_vertex(coords[j])
  length_m=next
 st.generate_normals()
 st.index()
 var n:=MeshInstance3D.new()
 n.name="FlowingCreekAndFalls"
 n.mesh=st.commit()
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat:=ShaderMaterial.new()
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
 render_mode cull_disabled;
 void fragment() {
  float scroll=UV.y*38.0-TIME*5.4;
  float ripple=smoothstep(.63,1.,sin(scroll+sin(UV.x*19.)*.64));
  float filament=smoothstep(.63,1.,abs(sin(UV.x*21.+sin(scroll*.40))));
  float foam=1.-smoothstep(0.,.13,min(UV.x,1.-UV.x));
  vec3 sky=mix(vec3(.025,.28,.49),vec3(.19,.63,.88),.40+filament*.23);
  ALBEDO=mix(sky, vec3(.63,.94,1.),clamp(ripple*.51+foam*.71,0.,1.));
  EMISSION=vec3(.021,.051,.075)*(1.+ripple*.5);
  ROUGHNESS=.33;
 }"""
 mat.shader=shader
 n.material_override=mat
 parent.add_child(n)

static func _splash(c: RefCounted,p: Vector3,w: float) -> void:
 for i in range(5):
  var q:=p+Vector3(float(i-2)*w*.20,.004,sin(float(i)*1.89)*w*.12)
  c.egg(q,Vector3(.013,.007,.015),"CascadeFoam",WHITEWATER,Basis.IDENTITY,6)

