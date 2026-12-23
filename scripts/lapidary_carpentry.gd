extends RefCounted
# Original open-front farm carpentry. Fixed joinery is grouped by material;
# functional stone & one moving wheel are not baked into the station mesh.
const AtelierJ9:=preload("res://scripts/lapidary_joinery_j9.gd")
const DaylightBay=preload("res://scripts/lapidary_daylight_bay.gd")
const Optics=preload("res://scripts/lapidary_optics.gd")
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
static func build(root:Node3D,shell:bool=true,tools:bool=true,full_hall:bool=false)->void:
 var c=Craft.new()
 if shell:
  # Rubble foundation deliberately extends below gently rolling terrain.
  for i in 10:
   bb(c,Vector3(-1.76+i*.391,-.015,-.19),Vector3(.383,.37,1.23),"WarmLimestone" if i%3 else "StoneFoot",LIME if i%3 else SHALE)
 if tools:
  if full_hall:
   # A real recessed knee bay divides the two stations. The old monolithic
   # carcass actually projected beyond the counter lip on the room-facing side.
   for side:float in [-1.,1.]:
    var x:=side*1.235
    bb(c,Vector3(x,.111,-.12),Vector3(1.31,.16,.83),"CedarFrame",OAK)
    bb(c,Vector3(x,.476,-.12),Vector3(1.42,.58,1.015),"HoneyOak",PINE)
    for z:float in [-.637,.397]:
     for dx:float in [-.35,.35]:
      bb(c,Vector3(x+dx,.46,z),Vector3(.665,.475,.020),"HoneyOak",PINE)
     bb(c,Vector3(x,.708,z),Vector3(1.39,.035,.027),"CedarFrame",OAK)
   # A recessed centre stretcher joins the two load-bearing cabinets. Nothing
   # protrudes into player travel; the working surface, colliders and Y stay.
   bb(c,Vector3(0,.681,-.34),Vector3(1.22,.145,.17),"CedarFrame",OAK)
  else:
   bb(c,Vector3(0,.43,-.25),Vector3(3.90,.72,1.17),"HoneyOak",PINE)
   for k in 21:
    bb(c,Vector3(-1.86+k*.185,.45,.355),Vector3(.161,.60,.036),"HoneyOak" if k%4 else "CedarFrame",PINE if k%4 else OAK)
  shelf(c,0.,.815,-.12,4.,1.28)
 if shell:
  DaylightBay.rear_wall(c)
  for x in [-1.88,1.88]:
   post(c,x,-.76,2.11);post(c,x,.39,1.99)
   c.rod(Vector3(x,1.64,.39),Vector3(x,1.97,.05),.052,"CedarFrame",OAK,-1.,6)
   c.rod(Vector3(x,1.67,.39),Vector3(x*.80,2.02,.39),.052,"CedarFrame",OAK,-1.,6)
  # Pitched shingle roof with a visible eave, ridge cap and four overlapping courses.
  for back in [-1,1]:
   var pitch:float=.40*back
   if back==1:DaylightBay.front_deck(c,-.25+back*.51,pitch)
   else:DaylightBay.rear_deck(c,-.25+back*.51,pitch)
   for course in 4:
    var distance:=.15+course*.263
    for j in 11:
     if j in [6,7,8] and (back==1 or course>=2):continue # daylight bay throat and short rear window eave
     var x:float=-1.956+j*.391
     var col:Color=[TILE,TEAL,Color("547d77")][posmod(j*7+course*5+(1 if back==1 else 0),3)]
     bb(c,Vector3(x,2.503-distance*.425+course*.007,-.25+back*distance),Vector3(.388,.055,.348),"Shingle"+col.to_html(false),col,0.,pitch)
  c.rod(Vector3(-2.15,2.54,-.25),Vector3(2.15,2.54,-.25),.069,"RidgeTile",TEAL,-1.,8)
  for x in [-2.10,2.10]:
   for d in [-1.,1.]:
    c.rod(Vector3(x,2.44,-.25),Vector3(x,1.986,-.25+d*1.12),.060,"HoneyOak",PINE,-1.,6)
  DaylightBay.dormer(c)
  # Keep the walk-up opening completely free. The shop mark sits inside the
  # new pediment, high enough that a player examining stone cannot hit it.
  var q:=Vector3(DaylightBay.MID,2.913,.859)
  var corners:=[Vector2(-.190,.029),Vector2(-.10,.108),Vector2(.10,.108),Vector2(.190,.029),Vector2(0,-.138)]
  var heart:=q+Vector3(.021,.014,.031)
  for j in 5:
   var l:Vector2=corners[j];var r:Vector2=corners[(j+1)%5]
   var tone:Color=[Color("8dbbb0"),Color("b6d4bd"),Color("7ea595"),Color("668e82"),Color("648478")][j]
   tri(c,q+Vector3(l.x,l.y,0),q+Vector3(r.x,r.y,0),heart,"Emblem"+str(j),tone)
  for x in [-1.94,1.94]:
   bb(c,Vector3(x,.86,.28),Vector3(.32,.29,.47),"GlazedPot",TEAL)
   for i in range(5):
    var a:=i*2.41;var b:=Vector3(x,.99,.28);var tip:=b+Vector3(cos(a)*.19,.15+(i%2)*.07,sin(a)*.22)
    c.leaf(b,b.lerp(tip,.55)+Vector3.UP*.06,tip,.051,"Thyme",Color("749563"),a*.15)
    if i%2==0:c.egg(tip,Vector3(.052,.05,.052),"CreamFlowers",Color("f1c685"),Basis.IDENTITY,6)
 if tools:
  # Left bed: distinct wheel carriage with a rounded hood enclosing the upper semicircle.
  if not full_hall:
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
  # Give this single legacy pad its own batch so opening the saw can clear the overlap only.
  bb(c,Vector3(1.02,.879,.13),Vector3(1.15,.044,.70),"AppraisalBase",INK)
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
  # Full hall uses the intake sample / actual custody rack; a line of round
  # inert stones on this worktop implied alternative, unselectable offers.
  if not full_hall:
   for x in [-.57,-.27,0.]:
    c.egg(Vector3(x,1.00,-.49),Vector3(.23,.20+(x+.6)*.1,.2),"UncutStock",Color("a09378"),Basis(Vector3.UP,x*2.),7)
 var mats:={}
 for key in ["Brass","Iron","MintLens"]:
  var m:=StandardMaterial3D.new();m.albedo_color=BRASS if key=="Brass" else LENS if key=="MintLens" else INK;m.metallic=.42 if key!="MintLens" else .15;m.roughness=.32
  if key=="MintLens":
   # A thin inspection lens, not a solid mint puck obscuring the workbench.
   m.albedo_color=Color(LENS,.15);m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   m.roughness=.18;m.metallic=0.;m.cull_mode=BaseMaterial3D.CULL_BACK
  mats[key]=m
 if full_hall:
  mats["HoneyOak"]=AtelierJ9.board_material()
  bb(c,Vector3(0,.797,.520),Vector3(3.94,.030,.014),"BenchApron",OAK)
 mats["AppraisalBase"]=mats["Iron"]
 c.mount(root,mats)
 if tools:
  var wheel:=Node3D.new();wheel.name="Wheel";wheel.position=Vector3(-1.13,1.13,-.04);root.add_child(wheel)
  var spin=Craft.new()
  if full_hall:
   # Use the same casting, rotary bed, guide and coolant path that the player
   # will occupy. The compact K35 counter keeps its own original wheel.
   var mechanical=preload("res://scripts/lapidary_free_saw_rig.gd")
   var parked:Node3D=mechanical.mount(root,true)
   parked.name="IdleSawHousing";parked.position=Vector3(.22,.8525,.02)
   # At rest, park the carriage behind the travelling jig, blade facing +X.
   mechanical.set_pose(parked,Vector3.RIGHT,0.,0.,false)
   var head:=parked.get_node("BladeHead") as Node3D
   head.get_node("Blade").hide()
   wheel.position=parked.position+head.position
   wheel.basis=head.basis*Basis(Vector3.UP,-PI*.5)
   AtelierJ9.idle_disk(spin)
  else:
   spin.rod(Vector3(-.037,0,0),Vector3(.037,0,0),.257,"AbrasiveStone",Color("8d9c98"),-1.,24)
   for i in 5:
    var a:=TAU*i/5.;spin.rod(Vector3(-.04,sin(a)*.065,cos(a)*.065),Vector3(-.041,sin(a)*.197,cos(a)*.197),.011,"WheelMarks",Color("71827e"),-1.,5)
  spin.mount(wheel,{"AbrasiveStone":preload("res://scripts/art_direction.gd").family_material("iron",2)} if full_hall else {})
static func stock(parent:Node3D,at:Vector3,col:Color,cut:bool,lot:String,face:String="")->void:
 var c=Craft.new();var seed:=maxi(0,NAMES.find(lot))
 var rough:Color=[Color("858777"),Color("a18468"),Color("857b82")][seed]
 if cut:
  split_stone(c,at,col,seed,face=="along")
 else:
  c.egg(Vector3.ZERO,Vector3(.40,.26,.29),"Rind",rough,Basis(Vector3.UP,.41*seed),7)
  exterior_marks(c,Vector3.ZERO,seed)
  for part:MeshInstance3D in c.mount(parent,Optics.raw(seed)):part.position+=at
  return
 c.mount(parent)

# Describe only the outside of the lot. The three marks remain on their own
# piece of the rind after cutting; none of them shows the hidden engraving.
static var rough_paths:Dictionary={}
static func _rind_paths(seed:int)->Array:
 if rough_paths.has(seed):return rough_paths[seed]
 var paths:Array
 if seed==0:
  paths=[[Vector2(-.155,.025),Vector2(-.090,.044),Vector2(-.035,.019),Vector2(.018,.035),Vector2(.074,.025),Vector2(.151,-.018)]]
 elif seed==1:
  paths=[]
  for j in 3:
   var d:=.034*j-.037
   paths.append([Vector2(-.140,.028+d),Vector2(-.077,.012+d),Vector2(-.010,.019+d),Vector2(.064,.004+d),Vector2(.137,-.005+d)])
 else:
  paths=[[Vector2(-.145,.010),Vector2(-.089,.032),Vector2(-.027,.068),Vector2(.046,.047),Vector2(.120,.016)],
    [Vector2(-.089,.032),Vector2(-.035,-.012),Vector2(.035,-.023),Vector2(.083,-.002),Vector2(.120,.016)]]
 var shell:=SphereMesh.new();shell.radius=.5;shell.height=1.;shell.radial_segments=7;shell.rings=4
 var arr:=shell.get_faces()
 var tr:=Basis(Vector3.UP,.41*seed).scaled_local(Vector3(.40,.26,.29))
 for i in arr.size():arr[i]=tr*arr[i]
 var lines:Array=[]
 for path:Array in paths:
  var points:Array[Vector3]=[]
  # Sampling on the actual low-poly surface avoids rods hovering outside
  # the stone at grazing angles.
  for j in range(path.size()-1):
   for f in [0.,.5,1.]:
    if j>0 and f==0.:continue
    var xy:Vector2=path[j].lerp(path[j+1],f)
    var start:=Vector3(xy.x,.3,xy.y);var finish:=start-Vector3.UP*.6
    var top:Variant=null
    for i in range(0,arr.size(),3):
     var hit:Variant=Geometry3D.segment_intersects_triangle(start,finish,arr[i],arr[i+1],arr[i+2])
     if hit!=null and (top==null or hit.y>top.y):top=hit
    if top!=null:points.append(top+Vector3.UP*.0012)
  lines.append(points)
 rough_paths[seed]=lines
 return lines

static func exterior_marks(c,at:Vector3,seed:int,side:int=0,normal:Vector3=Vector3.UP,plane:float=0.)->void:
 var color:Color=[Color("a6c9b7"),Color("d6b184"),Color("b99bb4")][seed]
 for line:Array in _rind_paths(seed):
  for i in range(1,line.size()):
   var a:Vector3=line[i-1];var b:Vector3=line[i]
   if side!=0:
    var da:float=(normal.dot(a)-plane)*side;var db:float=(normal.dot(b)-plane)*side
    if da<0. and db<0.:continue
    if da<0.:a=a.lerp(b,da/(da-db))
    elif db<0.:b=b.lerp(a,db/(db-da))
   c.rod(at+a,at+b,.0038 if seed==0 else .0030,"OuterVein",color,-1.,6)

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
 engrave(c,origin,u,v,col,seed,long)

# A texture in the cut plane, not pieces of wire glued to its surface.
static func inlay(c,org:Vector3,u:Vector3,v:Vector3,line:Array,thickness:float,label:String,tint:Color,closed:bool=false)->void:
 var left:Array[Vector3]=[];var right:Array[Vector3]=[];var count:=line.size()
 if count<2:return
 for j in count:
  var i0:=posmod(j-1,count) if closed else maxi(0,j-1)
  var i1:=posmod(j+1,count) if closed else mini(count-1,j+1)
  var dir:Vector2=(line[i1]-line[i0]).normalized();var ortho:=Vector2(-dir.y,dir.x)
  var k:=float(j)/maxf(1.,count-1.)
  var weight:=1.+.19*sin(j*1.9+.6)
  if not closed:weight*=maxf(.025,pow(maxf(0.,sin(PI*k)),.62))
  var ij:Vector2=line[j]
  var a:=ij+ortho*thickness*weight;var b:=ij-ortho*thickness*weight
  left.append(org+u*a.x+v*a.y);right.append(org+u*b.x+v*b.y)
 for j in (count if closed else count-1):
  var k:=(j+1)%count
  tri(c,left[j],right[j],right[k],label,tint);tri(c,left[j],right[k],left[k],label,tint)

static func engrave(c,origin:Vector3,u:Vector3,v:Vector3,col:Color,seed:int,long:bool)->void:
 var dark:=col.darkened(.41);var pale:=col.lerp(Color("e0d6b5"),.48)
 if long and seed==0:
  var thread:=[Vector2(-.71,-.30),Vector2(-.57,-.25),Vector2(-.43,-.13),Vector2(-.27,-.125),Vector2(-.17,-.09),Vector2(-.05,-.13),Vector2(.08,-.08),Vector2(.14,-.045),Vector2(.27,-.03),Vector2(.42,.12),Vector2(.60,.13),Vector2(.70,.21)]
  inlay(c,origin,u,v,thread,.036,"MossVein",dark)
  inlay(c,origin,u,v,[Vector2(-.51,-.20),Vector2(-.4,-.02),Vector2(-.37,.095),Vector2(-.24,.15),Vector2(-.18,.29),Vector2(-.10,.35)],.013,"MossBranch",dark)
  inlay(c,origin,u,v,[Vector2(.08,-.08),Vector2(.20,-.19),Vector2(.29,-.19),Vector2(.42,-.31),Vector2(.5,-.33)],.017,"MossBranch",dark)
  inlay(c,origin,u,v,[Vector2(-.56,.17),Vector2(-.39,.20),Vector2(-.26,.26),Vector2(-.09,.24),Vector2(.04,.29),Vector2(.26,.25),Vector2(.45,.31)],.019,"Chalcedony",pale)
 elif not long and seed==0:
  for j in 3:
   var ring:Array[Vector2]=[];var scale:float=[.50,.37,.24][j]
   for i in 32:
    var a:=TAU*i/32.
    var ripple:=1.+.115*sin(a*2.+.4+j*.1)+.054*cos(a*3.+1.1)
    ring.append(Vector2(-.08+.03*j+.98*cos(a)*scale*ripple,-.045+.03*j+.79*sin(a)*scale*ripple))
   inlay(c,origin,u,v,ring,.023 if j==0 else .014,"TidalBand"+str(j),[dark,col.darkened(.20),pale][j],true)
  inlay(c,origin,u,v,[Vector2(-.125,.025),Vector2(-.074,.064),Vector2(-.012,.05),Vector2(.08,.062)],.041,"WaterEye",dark)
 elif long and seed==1:
  for j in 4:
   var line:Array[Vector2]=[]
   for i in 15:
    var x:=-.72+1.44*i/14.
    line.append(Vector2(x,(j-1.5)*.125+.14*x+.075*sin(3.8*x+.25*j)+.017*sin(13.*x+.9*j)))
   inlay(c,origin,u,v,line,.031 if j in [0,2] else .014,"SandBed"+str(j),[dark,pale,col.darkened(.21),pale][j])
 elif seed==1:
  # Groups of minerals are irregular fragments, not four identically scaled icons.
  var fragments:=[Vector2(-.45,.22),Vector2(-.33,.18),Vector2(-.39,.08),Vector2(.07,-.22),Vector2(.19,-.16),Vector2(.38,.19),Vector2(.49,.27),Vector2(-.26,-.35),Vector2(.03,.36)]
  for j in fragments.size():
   var p:Vector2=fragments[j];var k:=origin+p.x*u+p.y*v;var size:=.048+.024*sin(j*2.24+.2)
   var a:=k-u*size*1.25-v*size*.20;var b:=k+v*size*1.3+u*size*.47
   var d:=k+u*size+v*size*.10;var e:=k-v*size*.66
   tri(c,a,b,e,"AmberInclusion",dark);tri(c,e,b,d,"HoneyFacet",pale)
 elif long and seed==2:
  inlay(c,origin,u,v,[Vector2(-.7,-.31),Vector2(-.50,-.22),Vector2(-.22,-.1),Vector2(.03,-.06),Vector2(.28,.08),Vector2(.52,.15),Vector2(.69,.24)],.029,"VioletSpine",dark)
  for j in 6:
   var x:=-.48+.17*j;var y:=.38*x-.035
   for side:float in [-1.,1.]:
    var len:=(.22+.09*sin((j+1)*PI/7.))*(.90 if side<0 else 1.)
    var pts:=[Vector2(x,y),Vector2(x+.055,y+side*.045),Vector2(x+.10,y+side*len*.60),Vector2(x+.14,y+side*len*.80),Vector2(x+.23,y+side*len)]
    inlay(c,origin,u,v,pts,.015 if j%2 else .021,"VioletBarbs",col.darkened(.24) if side<0. else pale)
 else:
  # Paired zoning surrounds a narrow crystal seam. Nested arcs are
  # complementary, not a literal stamped butterfly silhouette.
  for sign_:float in [-1.,1.]:
   for j in 3:
    var s:=.98-.2*j;var h:=.94 if sign_<0 else 1.
    var outline:Array[Vector2]=[]
    for p:Vector2 in [Vector2(.01,.01),Vector2(.15,.22),Vector2(.29,.38),Vector2(.46,.41),Vector2(.52,.31),Vector2(.47,.16),Vector2(.30,.06),Vector2(.38,-.13),Vector2(.33,-.26),Vector2(.19,-.27),Vector2(.08,-.11),Vector2(.01,.01)]:
     outline.append(Vector2(sign_*p.x*s,p.y*s*h+.10*p.x))
    inlay(c,origin,u,v,outline,.021 if j==0 else .013,"TwinZone"+str(j),[dark,pale,col.darkened(.25)][j])
