extends RefCounted
# Original open-front farm carpentry. Fixed joinery is grouped by material;
# functional stone & one moving wheel are not baked into the station mesh.
const Craft=preload("res://scripts/mesh_craft.gd")
const OAK:=Color("7e543f")
const PINE:=Color("b7885b")
const LIME:=Color("e7d9ba")
const INK:=Color("324951")
const TILE:=Color("46736e")
const TEAL:=Color("62958b")
const BRASS:=Color("dca766")
const SHALE:=Color("77716a")
const VELVET:=Color("395e63")
const LENS:=Color("9cd6c9")
const NAMES:= ["dew","apricot","violet"]

static func bb(c,p:Vector3,s:Vector3,name:String,col:Color,roll:float=0.,pitch:float=0.)->void:
 var m:=BoxMesh.new();m.size=s
 c.add(m,Transform3D(Basis(Vector3.FORWARD,roll)*Basis(Vector3.RIGHT,pitch),p),name,col)
static func post(c,x:float,z:float,height:float)->void:
 bb(c,Vector3(x,height*.5+.02,z),Vector3(.12,height,.12),"CedarFrame",OAK)
 bb(c,Vector3(x,.18,z),Vector3(.17,.36,.17),"StoneFoot",SHALE)
static func shelf(c,x:float,y:float,z:float,w:float,d:float)->void:
 bb(c,Vector3(x,y,z),Vector3(w,.075,d),"HoneyOak",PINE)
 bb(c,Vector3(x,y-.042,z+d*.5-.02),Vector3(w,.035,.04),"CedarFrame",OAK)
static func build(root:Node3D)->void:
 var c=Craft.new()
 # Rubble foundation deliberately extends below gently rolling terrain.
 for i in 10:
  bb(c,Vector3(-1.76+i*.391,-.015,-.19),Vector3(.383,.37,1.23),"WarmLimestone" if i%3 else "StoneFoot",LIME if i%3 else SHALE)
 bb(c,Vector3(0,.43,-.25),Vector3(3.90,.72,1.17),"HoneyOak",PINE)
 for k in 21:
  bb(c,Vector3(-1.86+k*.185,.45,.355),Vector3(.161,.60,.036),"HoneyOak" if k%4 else "CedarFrame",PINE if k%4 else OAK)
 shelf(c,0.,.815,-.12,4.,1.28)
 bb(c,Vector3(0,1.23,-.77),Vector3(3.84,1.43,.12),"WarmLimestone",LIME)
 for x in [-1.88,1.88]:
  post(c,x,-.76,2.11);post(c,x,.39,1.99)
  c.rod(Vector3(x,1.64,.39),Vector3(x,1.97,.05),.052,"CedarFrame",OAK,-1.,6)
  c.rod(Vector3(x,1.67,.39),Vector3(x*.80,2.02,.39),.052,"CedarFrame",OAK,-1.,6)
 # Pitched shingle roof with a visible eave, ridge cap and four overlapping courses.
 for back in [-1,1]:
  var pitch:float=.40*back
  bb(c,Vector3(0,2.19,-.25+back*.51),Vector3(4.31,.125,1.16),"CedarFrame",OAK,0.,pitch)
  for course in 4:
   var distance:=.15+course*.263
   for j in 11:
    var x:float=-1.956+j*.391
    var col:Color=[TILE,TEAL,Color("547d77")][posmod(j*7+course*5+(1 if back==1 else 0),3)]
    bb(c,Vector3(x,2.503-distance*.425+course*.007,-.25+back*distance),Vector3(.388,.055,.348),"Shingle"+col.to_html(false),col,0.,pitch)
 c.rod(Vector3(-2.15,2.54,-.25),Vector3(2.15,2.54,-.25),.069,"RidgeTile",TEAL,-1.,8)
 for x in [-2.10,2.10]:
  for d in [-1.,1.]:
   c.rod(Vector3(x,2.44,-.25),Vector3(x,1.986,-.25+d*1.12),.060,"HoneyOak",PINE,-1.,6)
 # Faceted hanging medallion and two flower-filled eave boxes, no floating text.
 for x in [-.24,.24]: c.rod(Vector3(x,2.10,.85),Vector3(x,1.96,.85),.012,"Iron",INK,-1.,6)
 bb(c,Vector3(0,1.82,.85),Vector3(.63,.38,.074),"HoneyOak",PINE)
 # A recognizable split geode emblem, not a rectangular placard icon.
 var q:=Vector3(0,1.815,.897)
 var corners:=[Vector2(-.20,.030),Vector2(-.115,.105),Vector2(.115,.105),Vector2(.20,.030),Vector2(0,-.139)]
 var heart:=q+Vector3(.024,.016,.032)
 for j in 5:
  var l:Vector2=corners[j];var r:Vector2=corners[(j+1)%5]
  var tone:Color=[Color("83bdac"),Color("c4e1c9"),Color("67ab9c"),Color("4e887b"),Color("47756b")][j]
  tri(c,q+Vector3(l.x,l.y,0),q+Vector3(r.x,r.y,0),heart,"Emblem"+str(j),tone)
 for x in [-1.94,1.94]:
  bb(c,Vector3(x,.86,.28),Vector3(.32,.29,.47),"GlazedPot",TEAL)
  for i in range(5):
   var a:=i*2.41;var b:=Vector3(x,.99,.28);var tip:=b+Vector3(cos(a)*.19,.15+(i%2)*.07,sin(a)*.22)
   c.leaf(b,b.lerp(tip,.55)+Vector3.UP*.06,tip,.051,"Thyme",Color("749563"),a*.15)
   if i%2==0:c.egg(tip,Vector3(.052,.05,.052),"CreamFlowers",Color("f1c685"),Basis.IDENTITY,6)
 # Left bed: distinct wheel carriage with a rounded hood enclosing the upper semicircle.
 bb(c,Vector3(-.98,.885,-.04),Vector3(1.06,.10,.73),"Iron",INK)
 bb(c,Vector3(-.72,.96,-.02),Vector3(.28,.19,.49),"MachineEnamel",TILE)
 for x in [-1.20,-1.06]:
  for i in range(10):
   var a:=i*PI/10.;var b:float=(i+1)*PI/10.
   c.rod(Vector3(x,1.13+sin(a)*.32,-.04+cos(a)*.32),Vector3(x,1.13+sin(b)*.32,-.04+cos(b)*.32),.038,"MachineEnamel",TILE,-1.,6)
 for i in 10:
  var a:=i*PI/10.;var b:float=(i+1)*PI/10.
  bb(c,Vector3(-1.13,1.13+sin((a+b)*.5)*.325,-.04+cos((a+b)*.5)*.325),Vector3(.17,.06,.115),"MachineEnamel",TILE,0.,-((a+b)*.5))
 c.rod(Vector3(-1.32,1.13,-.04),Vector3(-.73,1.13,-.04),.037,"Brass",BRASS,-1.,8)
 # Right: inspection felt, brass tilting loupe and a shadowed display ledge.
 bb(c,Vector3(1.02,.879,.13),Vector3(1.15,.044,.70),"Iron",INK)
 bb(c,Vector3(1.02,.917,.13),Vector3(1.04,.045,.59),"Velvet",VELVET)
 c.rod(Vector3(1.51,.943,.06),Vector3(1.51,1.34,-.03),.026,"Brass",BRASS)
 c.rod(Vector3(1.51,1.34,-.03),Vector3(1.24,1.34,.16),.026,"Brass",BRASS)
 var lens:=Vector3(1.10,1.33,.18)
 for i in 16:
  var a:=i*TAU/16.;var b:float=(i+1)*TAU/16.
  c.rod(lens+Vector3(cos(a)*.156,sin(a)*.104,sin(a)*.096),lens+Vector3(cos(b)*.156,sin(b)*.104,sin(b)*.096),.013,"Brass",BRASS,-1.,6)
 c.egg(lens,Vector3(.293,.017,.294),"MintLens",LENS,Basis(Vector3.RIGHT,-.80),12)
 shelf(c,1.17,1.47,-.59,.97,.31)
 for x in [.81,1.53]:
  c.rod(Vector3(x,1.30,-.69),Vector3(x,1.45,-.47),.025,"Brass",BRASS)
 for x in [-.57,-.27,0.]:
  c.egg(Vector3(x,1.00,-.49),Vector3(.23,.20+(x+.6)*.1,.2),"UncutStock",Color("a09378"),Basis(Vector3.UP,x*2.),7)
 var mats:={}
 for key in ["Brass","Iron","MintLens"]:
  var m:=StandardMaterial3D.new();m.albedo_color=BRASS if key=="Brass" else LENS if key=="MintLens" else INK;m.metallic=.42 if key!="MintLens" else .15;m.roughness=.32;mats[key]=m
 c.mount(root,mats)
 var wheel:=Node3D.new();wheel.name="Wheel";wheel.position=Vector3(-1.13,1.13,-.04);root.add_child(wheel)
 var spin=Craft.new()
 spin.rod(Vector3(-.037,0,0),Vector3(.037,0,0),.257,"AbrasiveStone",Color("8d9c98"),-1.,24)
 for i in 5:
  var a:=TAU*i/5.;spin.rod(Vector3(-.04,sin(a)*.065,cos(a)*.065),Vector3(-.041,sin(a)*.197,cos(a)*.197),.011,"WheelMarks",Color("71827e"),-1.,5)
 spin.mount(wheel)
static func stock(parent:Node3D,at:Vector3,col:Color,cut:bool,lot:String,face:String="")->void:
 var c=Craft.new();var seed:=maxi(0,NAMES.find(lot))
 var rough:Color=[Color("858777"),Color("a18468"),Color("857b82")][seed]
 if cut:
  split_stone(c,at,col,seed,face=="along")
 else:
  c.egg(at,Vector3(.40,.26,.29),"Rind",rough,Basis(Vector3.UP,.41*seed),7)
  var vein:Color=[Color("83b7ab"),Color("dbad68"),Color("b695be")][seed]
  for i in 2:
   c.rod(at+Vector3(-.12,.06,.057-i*.066),at+Vector3(.011,.12,.064-i*.067),.010,"Vein",vein,-1.,5)
   c.rod(at+Vector3(.011,.12,.064-i*.067),at+Vector3(.13,.062,.036-i*.07),.009,"Vein",vein,-1.,5)
 c.mount(parent)

# Specimens show a tilted exposed face with a visible rind around the cut,
# not a generic glass sphere. Engravings depict the six actual ledger entries.
static func tri(c,a:Vector3,b:Vector3,d:Vector3,label:String,col:Color)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var n:=(d-a).cross(b-a).normalized()
 for v:Vector3 in [a,b,d]:st.set_normal(n);st.add_vertex(v)
 for v:Vector3 in [d,b,a]:st.set_normal(-n);st.add_vertex(v)
 c.add(st.commit(),Transform3D.IDENTITY,label,col)
static func split_stone(c,at:Vector3,col:Color,seed:int,long:bool)->void:
 var u:=Vector3.RIGHT*(.23 if long else .168)
 var v:=Vector3(0,.79,-.61)*(.116 if long else .138)
 var norm:=Vector3(0,.61,.79)
 var core:=at+Vector3.UP*.045
 var count:int=[9,8,7][seed]
 var dark:Color=[Color("607c72"),Color("957357"),Color("76647e")][seed]
 var edge:Array[Vector3]=[];var crown:Array[Vector3]=[];var base:Array[Vector3]=[]
 for i in count:
  var a:=TAU*i/count+.13*seed
  var p:=u*cos(a)+v*sin(a)
  crown.append(core+p*.79+norm*.054)
  edge.append(core+p)
  base.append(core+p*.70-norm*.094)
 for i in count:
  var j:=(i+1)%count
  var ct:=col.darkened(.22+(i%3)*.07)
  var rind:=dark.lightened((i%3)*.055)
  tri(c,base[i],base[j],edge[i],"Rind"+str(i%3),rind)
  tri(c,edge[i],base[j],edge[j],"Rind"+str(i%3),rind)
  tri(c,edge[i],edge[j],crown[i],"Bevel"+str(i%3),ct)
  tri(c,crown[i],edge[j],crown[j],"Bevel"+str(i%3),ct)
  tri(c,crown[i],crown[j],core+norm*.054,"PolishedFace",col)
 var origin:=core+norm*.059
 var vein:=col.darkened(.43)
 var bright:=col.lightened(.63)
 if long and seed in [0,1]: # parallel moss veins / three sandstone strata
  for i in (3 if seed==1 else 2):
   var y:float=(i-1)*.28
   var p1:=origin-u*.58+v*y
   var p2:=origin-u*.14+v*(y+.14)
   var p3:=origin+u*.19+v*(y-.02)
   var p4:=origin+u*.52+v*(y+.07)
   for seg in [[p1,p2],[p2,p3],[p3,p4]]:c.rod(seg[0],seg[1],.0055,"Vein"+str(i%2),vein if i%2==0 else bright,-1.,6)
 elif not long and seed==0: # concentric water eye
  for size:float in [.44,.20]:
   var color:=vein if size>.3 else bright
   for i in 12:
    var a:=i*TAU/12.;var b:float=(i+1)*TAU/12.
    c.rod(origin+(u*cos(a)*.68+v*sin(a))*size,origin+(u*cos(b)*.68+v*sin(b))*size,.006,"Ring"+str(size),color,-1.,6)
 elif not long and seed==1: # golden star inclusions
  for p:Vector2 in [Vector2(-.32,.20),Vector2(.19,-.13),Vector2(.39,.26),Vector2(-.36,-.26)]:
   var k:=origin+p.x*u+p.y*v
   tri(c,k-u*.062,k+v*.093,k+u*.062,"AmberStars",bright)
   tri(c,k-u*.062,k-v*.093,k+u*.062,"AmberStars",bright)
 elif long: # violet feather
  c.rod(origin-u*.49,origin+u*.54,.006,"VioletVein",vein,-1.,6)
  for x:float in [-.32,-.11,.11,.33]:
   for side:float in [-1.,1.]:c.rod(origin+u*x,origin+u*(x+.17)+v*side*.32,.0048,"VioletFeather",bright,-1.,6)
 else: # violet butterfly
  for side:float in [-1.,1.]:
   var origin2:=origin+u*.04*side
   tri(c,origin2,origin+u*.48*side+v*.30,origin+u*.32*side-v*.11,"ButterflyWing",vein)
   tri(c,origin2,origin+u*.30*side-v*.20,origin+u*.20*side-v*.40,"ButterflyTip",bright)
