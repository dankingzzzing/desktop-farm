extends RefCounted

# Work from the surveyed GLB frames. These pieces live inside the original
# extents, not on the ground around them: no new survey, bed or approach slots.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const OAK:=Color("78482f")
const PINE:=Color("cc9256")
const LINEN:=Color("f1d49e")
const MOSS:=Color("457568")
const CLAY:=Color("b85d3b")
const BRASS:=Color("d49939")

static func apply(land: Node3D) -> void:
 for zone in ["cattle","sheep","pigs","rabbits","meadow","cat","dog","duck"]:
  var c:=Craft.new()
  var shell: Node3D=land.shelter_nodes.get(zone,land.pet_home_nodes.get(zone))
  match zone:
   "cattle":_hayloft(c)
   "sheep":_straw_eave(c)
   "pigs":_brick_arch(c)
   "rabbits":_reed_screen(c)
   "meadow":_king_post(c)
   "cat":_lookout(c)
   "dog":_leash(c)
   "duck":_windbreak(c)
  Trim._mount(shell,c,"Craft_"+zone)

static func _board(c: Craft,at: Vector3,size: Vector3,rot: Basis,tint: Color) -> void:
 var plank:=BoxMesh.new()
 plank.size=size
 c.add(plank,Transform3D(rot,at),tint.to_html(),tint)

# An open shutter on each side of the existing red loft door. Set the returns
# at different angles so the shadow line doesn't repeat across the whole front.
static func _hayloft(c: Craft) -> void:
 for s in [-1.,1.]:
  var rot:=Basis(Vector3.UP,-s*(.16 if s>0 else .29))
  var hinge:=Vector3(.37*s,2.389,4.652)
  for i in 3:
   var p: Vector3=hinge+rot*Vector3((.054+.108*i)*s,0,0)
   _board(c,p,Vector3(.103,.383,.036),rot,MOSS if i!=1 else MOSS.lightened(.085))
  for y in [-.118,.118]:
   _board(c,hinge+rot*Vector3(.16*s,y,.024),Vector3(.33,.041,.021),rot,LINEN)
  var knee:=Vector3(2.57*s,2.115,4.53)
  c.rod(knee-Vector3.UP*.34,knee-Vector3.RIGHT*.53*s,.064,"Braces",OAK,-1.,4)
 c.box(Vector3(0,2.18,4.696),Vector3(1.56,.075,.176),"Sill",OAK)

# Tie the uneven cut ends of the thatch in short bundles under the front fold.
static func _straw_eave(c: Craft) -> void:
 var previous:=Vector3.ZERO
 for i in 25:
  var x: float=(i-12)*.183
  var y:=2.122+.023*cos(.58*i)
  var length:=.128+.022*cos(1.34*i)+.023*sin(.74*i)
  var knot:=Vector3(x,y+.004,3.098)
  var end:=knot+Vector3(0,-length,-.029)
  var straw:=CylinderMesh.new()
  straw.rings=0
  straw.radial_segments=6
  straw.top_radius=.068
  straw.bottom_radius=.099
  straw.height=length+.06
  c.add(straw,Transform3D(Basis(Vector3.RIGHT,.12),end+Vector3(0,straw.height*.5,0)),"Wheat" if i%3 else "Straw",Color("b28c4c") if i%3 else Color("cfa45c"))
  var tie:=knot+Vector3(0,-.051,.058)
  if i>0:_board(c,(previous+tie)*.5,Vector3(.187,.027,.028),Basis(Vector3.BACK,atan2(tie.y-previous.y,tie.x-previous.x)),OAK)
  if i in [2,8,13,21]:
   c.rod(tie+Vector3(0,.061,-.012),tie+Vector3(0,-.075,-.014),.025,"Binding",LINEN,-1.,6)
  previous=tie

# Radial masonry follows the existing elliptical wooden reveal. Leave the
# lintel inside the arch exposed instead of masking it with a rectangular beam.
static func _brick_arch(c: Craft) -> void:
 for i in 17:
  var a:=PI*((i+.5)/17.)
  var rise:=.208 if i==8 else .132
  var at:=Vector3((1.70+rise*.5)*cos(a),.50+(.90+rise*.5)*sin(a),3.481)
  var tangent:=Vector2(-1.77*sin(a),.966*cos(a))
  var tint:=LINEN if i==8 else CLAY.lightened(.07*sin(1.3*i)+.08)
  _board(c,at,Vector3(tangent.length()*.17,rise,.123),Basis(Vector3.BACK,tangent.angle()),tint)
 for s in [-1.,1.]:
  for i in 3:
   c.box(Vector3(1.801*s,.089+.165*i,3.473),Vector3(.345 if i==0 else .249,.149,.153),"Plinth",Color("ae7050"))

# One sunward bay is shaded, with the rest open to tend the rabbits.
static func _reed_screen(c: Craft) -> void:
 for i in 4:
  c.box(Vector3(-1.514,1.629-i*.042,2.647),Vector3(2.22,.036,.049),"Reed" if i%2==0 else "Gold",PINE if i%2==0 else Color("dba75e"))
 c.rod(Vector3(-2.689,1.481,2.679),Vector3(-.349,1.481,2.679),.071,"Roll",Color("bc8143"),.071,10)
 for x in [-2.398,-.695]:
  c.box(Vector3(x,1.561,2.684),Vector3(.062,.167,.029),"Tape",MOSS)
  c.rod(Vector3(x-.036,1.481,2.679),Vector3(x+.036,1.481,2.679),.079,"Tape",MOSS,-1.,10)

static func _king_post(c: Craft) -> void:
 c.box(Vector3(0,2.655,2.581),Vector3(.135,.561,.123),"Post",OAK)
 for s in [-1.,1.]:
  c.rod(Vector3(.054*s,2.448,2.587),Vector3(.748*s,2.717,2.587),.064,"FannedStrut",PINE,-1.,4)
 c.rod(Vector3(0,2.49,2.642),Vector3(0,2.49,2.699),.065,"Peg",BRASS)

# A short rain hood and a second climbing step serve the cat's existing side shelf.
static func _lookout(c: Craft) -> void:
 _cat_perch(c)
 for i in 6:
  var z:=.107+i*.139
  _board(c,Vector3(-1.132,1.128,z),Vector3(.405,.038,.138),Basis(Vector3.BACK,.27),MOSS if i in [0,1,3,4] else LINEN)
 c.rod(Vector3(-1.301,1.069,.045),Vector3(-1.301,1.069,.88),.024,"Hem",OAK)
 # A shallow planted strip over the shelf, with only one face of the roof tufted.
 var slope:=Basis(Vector3.BACK,.318)
 _board(c,Vector3(-.827,1.316,.679),Vector3(.294,.069,1.157),slope,OAK)
 _board(c,Vector3(-.835,1.351,.679),Vector3(.251,.024,1.094),slope,Color("708047"))
 for i in 8:
  var p:=Vector3(-.827+.055*cos(1.34*i),1.362+.018*cos(1.34*i),.198+.133*i)
  c.egg(p,Vector3(.211,.145+.037*sin(i),.174),"Herbs" if i%3 else "Moss",Color("729447") if i%3 else Color("9da74c"),slope,6)
  if i in [1,5,6]:c.egg(p+Vector3(0,.08,.025),Vector3(.065,.051,.065),"Blooms",LINEN,Basis.IDENTITY,6)
 c.box(Vector3(-1.079,.345,1.11),Vector3(.333,.061,.427),"Step",PINE)
 c.rod(Vector3(-.937,.132,1.12),Vector3(-1.18,.324,1.12),.041,"Hem",OAK,-1.,5)
 var peg:=Vector3(-.837,1.185,1.942)
 c.rod(peg-Vector3.BACK*.124,peg,.033,"Peg",PINE)
 var cord:=peg+Vector3(.017,-.275,0)
 c.rod(peg,cord,.009,"String",LINEN,-1.,5)
 c.egg(cord,Vector3(.136,.134,.133),"Toy",CLAY,Basis.IDENTITY,8)
 c.rod(cord-Vector3.UP*.015,cord+Vector3.UP*.013,.069,"String",LINEN,-1.,10)

static func _leash(c: Craft) -> void:
 _dog_towel(c)
 _rain_chain(c)
 # Elongated loop and a snap hook kept to one side of the clear arch.
 var peg:=Vector3(-.924,1.073,1.994)
 c.rod(peg-Vector3.BACK*.169,peg,.037,"Hook",BRASS,.043)
 var strap:=TorusMesh.new()
 strap.inner_radius=.073
 strap.outer_radius=.113
 strap.ring_segments=6
 strap.rings=24
 var loop:=Basis(Vector3.RIGHT,PI*.5).scaled(Vector3(1.,2.25,1.))
 c.add(strap,Transform3D(loop,peg+Vector3(0,-.184,-.018)),"Leather",MOSS)
 c.box(peg+Vector3(.017,-.442,-.005),Vector3(.048,.138,.051),"Leather",MOSS)
 c.rod(peg+Vector3(.018,-.505,0),peg+Vector3(.018,-.56,0),.034,"Hook",BRASS,.018)
 for s in [-1.,1.]:
  _board(c,Vector3(.561*s,1.51,1.972),Vector3(1.197,.073,.065),Basis(Vector3.BACK,-.392*s),OAK)
  for z in [.276,1.498]:
   _board(c,Vector3(.602*s,1.625,z),Vector3(1.063,.055,.087),Basis(Vector3.BACK,-.36*s),Color("873e2d"))
  var p:=Vector3(.828*s,1.397,1.996)
  c.rod(p,p+Vector3.BACK*.025,.036,"Hook",BRASS)

# The rear board is 4 cm inside the origin. Leave the entire cushion (z >= .214)
# and the surveyed entrances clear; neither the vent nor towel claims a bed.
static func _cat_perch(c: Craft) -> void:
 var vent:=Vector3(.177,.754,.063)
 c.box(vent,Vector3(.85,.47,.069),"Recess",Color("354545"))
 for i in 5:
  var centre:=vent+Vector3(0,.16-i*.082,.047)
  _board(c,centre,Vector3(.77,.082,.026),Basis(Vector3.RIGHT,-.48),Color("7a9b78") if i%2 else Color("8aa780"))
 for x in [-.403,.403]:
  c.box(vent+Vector3(x,0,.023),Vector3(.059,.48,.115),"Rim",PINE)
 c.box(vent+Vector3(0,.242,.032),Vector3(.92,.061,.133),"Rim",PINE)
 c.box(vent+Vector3(0,-.24,.05),Vector3(.97,.054,.162),"Sill",LINEN)
 # A bound scratch pad on the outer jamb, just below the hanging lamp.
 var pad:=Vector3(.848,.575,1.873)
 c.box(pad,Vector3(.189,.584,.083),"Pad",OAK)
 for i in 11:
  var at:=pad+Vector3(0,.211-i*.043,.045)
  _board(c,at,Vector3(.175,.040,.029),Basis(Vector3.BACK,.015*sin(i)),LINEN if i%3 else PINE)
 for end in [-.242,.242]:
  c.box(pad+Vector3(0,end,.061),Vector3(.198,.056,.025),"Tape",MOSS)
  c.rod(pad+Vector3(0,end,.064),pad+Vector3(0,end,.085),.017,"Peg",BRASS,-1.,6)

static func _dog_towel(c: Craft) -> void:
 for x in [-.64,.46]:
  c.box(Vector3(x,1.026,.087),Vector3(.058,.122,.113),"RailMount",PINE)
 c.rod(Vector3(-.71,1.038,.115),Vector3(.53,1.038,.115),.026,"Rail",OAK)
 # The hem drops lower on one side. Follow the folds with real woven bands.
 var levels:=[0.,.09,.69,.73,.81,.94,1.]
 var weave:=[Color("be7250"),Color("cb8359"),LINEN,CLAY,LINEN,Color("d69763")]
 for i in 7:
  var left:=Vector3(-.531+i*.112,1.065,.172+.023*sin(2.34*i))
  var right:=Vector3(-.531+(i+1)*.112,1.065,.172+.023*sin(2.34*(i+1)))
  var hem_a:=left+Vector3(.029,-.562-.012*i+.009*sin(i),-.027)
  var hem_b:=right+Vector3(.029,-.562-.012*(i+1)+.009*sin(i+1),-.027)
  for j in weave.size():
   var tint: Color=weave[j]
   Trim._quad(c,left.lerp(hem_a,levels[j]),right.lerp(hem_b,levels[j]),
    right.lerp(hem_b,levels[j+1]),left.lerp(hem_a,levels[j+1]),tint.darkened(.036*(i%3)))
  Trim._quad(c,left,right,Vector3(right.x,1.065,.084),Vector3(left.x,1.065,.084),CLAY)

static func _rain_chain(c: Craft) -> void:
 # Tucked below the long terracotta eave, within the old overhang (x <= 1.165).
 var front:=Vector3(1.103,1.292,1.811)
 var drain:=Vector3(1.103,1.243,.232)
 var metal:=Color("4a7369")
 c.rod(front,drain,.048,"Copper",metal,.053,8)
 for t in [.12,.73,.97]:
  var bracket:=front.lerp(drain,t)
  c.box(bracket-Vector3(.041,.005,0),Vector3(.153,.116,.048),"Brackets",OAK)
 var base:=Vector3(1.101,.165,.232)
 c.rod(drain,base,.036,"Copper",metal,-1.,8)
 c.rod(base,base+Vector3(0,-.066,-.128),.036,"Copper",metal,.047,8)
 for y in [.296,.949,1.192]:
  c.box(Vector3(1.055,y,.232),Vector3(.076,.048,.074),"Brackets",OAK)
  c.rod(Vector3(1.101,y-.024,.232),Vector3(1.101,y+.024,.232),.045,"Clips",BRASS,-1.,8)
 # Side ventilation: crossed hatch lifted above the bedding.
 c.box(Vector3(1.054,.793,1.094),Vector3(.03,.463,.686),"Recess",Color("355759"))
 for i in 5:
  var z:=.864+i*.115
  c.box(Vector3(1.073,.787,z),Vector3(.04,.39,.092),"Vent",Color("688c79"))
 for z in [.761,1.428]:
  c.box(Vector3(1.087,.784,z),Vector3(.072,.488,.057),"Jamb",PINE)
 for y in [.563,1.016]:
  c.box(Vector3(1.087,y,1.09),Vector3(.093,.061,.785),"Cap",LINEN)
 _board(c,Vector3(1.101,.785,1.094),Vector3(.023,.05,.698),Basis(Vector3.RIGHT,.558),PINE)

static func _windbreak(c: Craft) -> void:
 # Split reed laths stand on the front tie; avoid the ramp and the duck nests.
 for i in 13:
  var x: float=-1.247+i*.157
  var height:=.314-absf(x)*.215
  c.box(Vector3(x,1.353+height*.5,2.121),Vector3(.077,height,.05),"Reeds",PINE)
 c.box(Vector3(-.301,1.357,2.13),Vector3(2.041,.065,.086),"Rail",MOSS)
