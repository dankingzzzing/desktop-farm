extends RefCounted
const Craft=preload("res://scripts/mesh_craft.gd")
const Botany=preload("res://scripts/flower_house_botany_art.gd")

static func _base(court:Node3D,p:Vector2,lift:float=0.)->Vector3:
 return Vector3(p.x,court.land.height_at(p.x,p.y)+lift,p.y)

# All sockets stay inside their original flower beds and clear the public lane.
static func slot_position(i:int)->Vector2:
 return Vector2(2.63 if i%2==0 else 5.61,2.79+floorf(float(i)*.5)*.52)
static func display_position(i:int)->Vector2:
 return Vector2(2.04 if i==0 else 6.17,3.87)
static func station_position(i:int)->Vector2:
 return Vector2(2.04 if i==0 else 6.17,2.78)

static func _frame(c:Craft,court:Node3D,rect:Rect2,material:String)->void:
 var q:=rect.grow(-.065);var rim:=[q.position,Vector2(q.end.x,q.position.y),q.end,Vector2(q.position.x,q.end.y)]
 var palette: Array[Color]=[Color("9d7950"),Color("b18a5c"),Color("755337")]
 if material=="stone":palette=[Color("9ba09a"),Color("b8bbb0"),Color("8a948d")]
 if material=="terracotta":palette=[Color("b87858"),Color("d09978"),Color("ab6d53")]
 for side in 4:
  var a:Vector2=rim[side];var b:Vector2=rim[(side+1)%4]
  var n:=ceili(a.distance_to(b)/(.42 if material=="cedar" else .25))
  var step:=a.distance_to(b)/n
  var direction:=(b-a).normalized()
  var angle:=atan2(-direction.y,direction.x)
  for j in n:
   var p:=a.lerp(b,(j+.5)/n)
   var at:=_base(court,p,.035)
   var part:=BoxMesh.new();part.size=Vector3(step-.007,.11,.12)
   c.add(part,Transform3D(Basis(Vector3.UP,angle),at),"Trim%d"%posmod(side+j,3),palette[posmod(side+j,3)])
   if material=="cedar":
    var peg:=_base(court,p,.097)
    c.rod(peg-Vector3.UP*.04,peg,.019,"CedarPeg",Color("64482e"),.015,6)
   elif material=="terracotta":
    c.rod(at+Vector3.UP*.047-Vector3(direction.x,0,direction.y)*step*.43,at+Vector3.UP*.047+Vector3(direction.x,0,direction.y)*step*.43,.036,"ClayCoping",Color("d9a181"),.036,8)

static func _specimen(c:Craft,p:Vector3,id:String,phase:int,i:int)->void:
 # One living clump per seed transaction: distinct height and leaf silhouettes.
 var rng:=RandomNumberGenerator.new();rng.seed=71721+i*919
 for n in 3:
  var a:float=TAU*n/3.+rng.randf_range(-.15,.15)
  var offset:=Vector3(cos(a),0.,sin(a))*.072
  Botany.build(c,p+offset,id,phase,i*11+n*7+23)

# A modest evergreen border keeps an unplanted court from becoming a blank
# slab. It only occupies the outer rim, never a purchasable planting socket.
static func _herb_border(c:Craft,court:Node3D,rect:Rect2,bed:int)->void:
 var side:=1. if bed==0 else -1.
 var x:=rect.position.x+.23 if bed==0 else rect.end.x-.23
 for sprig in 5:
  var p:=Vector2(x+side*(.036 if sprig%2==0 else -.012),rect.get_center().y+(sprig-2)*.22)
  var base:=_base(court,p,.026)
  for blade in 5:
   var turn:=1.17*sprig+TAU*blade/5.+.32*bed
   var dir:=Vector3(cos(turn),0.,sin(turn))
   var ht:=.09+.035*sin(turn+float(sprig))
   c.leaf(base,base+dir*.056+Vector3.UP*(ht*.77),base+dir*.096+Vector3.UP*ht,.019,"RimSage",Color("70936d") if blade%2==0 else Color("547663"),.16*side)
  if sprig%2==0:
   var tip:=base+Vector3(.026*side,.176,-.014)
   c.rod(base,tip,.005,"RimSageStems",Color("667c59"),.0035,5)
   for stage in 3:c.egg(tip+Vector3.UP*(stage*.014-.01),Vector3(.033-stage*.004,.026,.027-stage*.003),"RimHeather",Color("a9889b"),Basis.IDENTITY,6)

static func build(court:Node3D,parent:Node3D,bed:int,rect:Rect2,book:RefCounted)->void:
 var c:=Craft.new()
 var level:int=book.state().level
 _frame(c,court,rect,str(book.state().frame))
 _herb_border(c,court,rect,bed)
 var wood:=Color("af875f");var trim:=Color("806347")
 var pot:=Color("c7825e");var soil:=Color("624834")
 # Real selectable positions. Nothing growing in locked/empty pots.
 for i in range(bed,6,2):
  if not book.unlocked(i):continue
  var p:=slot_position(i);var base:=_base(court,p,.04)
  if level==1:
   c.box(base+Vector3.UP*.032,Vector3(.36,.065,.37),"Seedbed",wood)
   c.box(base+Vector3.UP*.071,Vector3(.30,.026,.31),"PlantEarth",soil)
   base.y+=.084
  else:
   c.rod(base,base+Vector3.UP*.126,.149,"Terracotta",pot,.192,12)
   c.rod(base+Vector3.UP*.10,base+Vector3.UP*.153,.200,"RolledPotLip",Color("d59b77"),.201,12)
   c.rod(base+Vector3.UP*.154,base+Vector3.UP*.160,.176,"PlantEarth",soil,.176,12)
   base.y+=.16
  var phase:int=book.phase(i)
  if phase>0:_specimen(c,base,book.species(i),phase,i)
  # Small timber tag provides real physical aiming cue without floating labels.
  c.box(base+Vector3(.11,.052,.13),Vector3(.065,.105,.021),"SeedMarker",trim)
  c.box(base+Vector3(.11,.109,.13),Vector3(.095,.054,.027),"SeedTag",Color("e4d0ae"))
 # One arrangement vase on a progressively more refined real bench.
 var b:=_base(court,display_position(bed),.038)
 var h:=.23 if level==1 else (.34 if level==2 else .42)
 var table:=b+Vector3.UP*h
 for off in [Vector2(-.13,-.12),Vector2(.13,-.12),Vector2(-.13,.12),Vector2(.13,.12)]:
  c.box(b+Vector3(off.x,h*.48,off.y),Vector3(.05,h*.96,.05),"StandLegs",trim)
 c.box(table,Vector3(.36,.055,.36),"StandTop",wood)
 if level>=2:
  c.box(b+Vector3.UP*(h*.36),Vector3(.31,.036,.31),"StandShelf",wood)
  c.rod(table+Vector3.UP*.037,table+Vector3.UP*.062,.141,"PorcelainSaucer",Color("d8d5be"),.145,12)
 var foot:=table+Vector3.UP*.063
 c.rod(foot,foot+Vector3.UP*.12,.095,"GlazedVase",Color("a0b6a1"),.079,12)
 c.rod(foot+Vector3.UP*.105,foot+Vector3.UP*.162,.077,"GlazedVase",Color("a0b6a1"),.053,12)
 c.rod(foot+Vector3.UP*.163,foot+Vector3.UP*.168,.039,"VaseOpening",Color("425f50"),.039,12)
 var id:String=book.state().displays[bed]
 if id!="":_specimen(c,foot+Vector3.UP*.152,id,3,8+bed)
 # The actual garden manager's little seed shelf is its own interactive object.
 var seedbench:=_base(court,station_position(bed),.035)
 var sh:=.26 if level==1 else (.39 if level==2 else .56)
 for off in [Vector2(-.13,-.10),Vector2(.13,-.10),Vector2(-.13,.10),Vector2(.13,.10)]:c.box(seedbench+Vector3(off.x,sh*.5,off.y),Vector3(.048,sh,.048),"SeedShelfLeg",trim)
 c.box(seedbench+Vector3.UP*sh,Vector3(.34,.065,.30),"SeedShelfTop",wood)
 for j in 2:c.box(seedbench+Vector3(-.075+j*.15,sh+.06,.025),Vector3(.103,.080,.116),"SeedPaper",Color("dbc09a"))
 if level>=2:
  c.box(seedbench+Vector3.UP*sh*.46,Vector3(.29,.040,.265),"SeedShelfBoard",wood)
  c.rod(seedbench+Vector3(-.066,sh*.48,0.),seedbench+Vector3(-.066,sh*.48+.080,0.),.06,"SpareClay",pot,.08,8)
 if level==3:
  for sign_ in [-1.,1.]:
   c.box(seedbench+Vector3(sign_*.158,sh+.135,-.12),Vector3(.033,.28,.043),"ShelfBack",trim)
  c.box(seedbench+Vector3(0.,sh+.263,-.12),Vector3(.33,.035,.075),"ShelfLattice",wood)
  c.rod(seedbench+Vector3(.10,sh+.047,-.02),seedbench+Vector3(.10,sh+.109,-.02),.049,"CopperCup",Color("be9257"),.06,10)
 c.mount(parent)
