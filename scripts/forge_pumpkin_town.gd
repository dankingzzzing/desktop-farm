
extends Node3D
const Craft=preload("res://scripts/mesh_craft.gd")
const Early=preload("res://scripts/forge_pumpkin_early.gd")
const ORANGE:=Color("ed7415")
const OCHRE:=Color("b84b0c")
const TAN:=Color("ffd87c")
const CREAM:=Color("ead9ae")
const BLUE_BLACK:=Color("321b43")
const PURPLE:=Color("532269")
const PLUM:=Color("703f80")
const STONE:=Color("674b68")
const BLACK:=Color("372940")
const WOOD:=Color("764325")
const PALE:=Color("ffd447")
const GOLD:=Color("dc9b40")
const SILK:=Color("d45980")
var _seconds:=0.
var _stage:=4
var _hour:Node3D
var _minute:Node3D
var _smoke:Array[MeshInstance3D]=[]
var _smoke_origin:=Vector3.ZERO
var _flags:Array[MeshInstance3D]=[]
var _ghosts:Array[Node3D]=[]
var _spook_origin:Array[Vector3]=[]
var _bats:Array[Node3D]=[]
var _bat_origins:Array[Vector3]=[]
var _leaves:Array[Node3D]=[]

static func build(root:Node3D,stage:int,broken:bool=false)->void:
 if stage<4 or stage>6:return
 var town:=new()
 town.name=["PumpkinCottage","PumpkinClocktower","PumpkinPortalGate"][stage-4]
 town._stage=stage
 town.basis=Basis(Vector3(0.,-.54,.842).normalized(),Vector3.RIGHT,Vector3(0.,.842,.54).normalized())
 root.add_child(town)
 town._make(broken)

func _make(broken:bool)->void:
 var g:=Craft.new()
 g.rod(Vector3(0.,-.422,0.),Vector3(0.,-.266,0.),.064,"GourdStem",Color("53682b"),.063,12)
 if _stage!=4:_gourd(g,Vector3(0.,-.275,-.005),Vector3(.317,.207,.296),0)
 for side:float in [-1.,1.]:
  g.leaf(Vector3(0.,-.299,0.),Vector3(side*.127,-.275,.021),Vector3(side*.171,-.278,.033),.038,"StemFoliage",Color("698741"))
 if _stage==4:_cottage(g)
 elif _stage==5:_clock_tower(g,broken)
 else:_arch_towers(g,broken)
 g.mount(self,{"GoldenWindow":_warm_material(),"PumpkinCandles":_warm_material()})
 _process(0.)

func _gourd(g:RefCounted,p:Vector3,size:Vector3,seed:int)->void:
 # Multi-ring pumpkin with grooves as actual silhouette recesses.
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var past:Array[Vector3]=[]
 for i in range(12):
  var t:=float(i)/11.
  var h:=sin((t-.50)*PI)
  var rr:=maxf(.004,sin(t*PI))
  var points:Array[Vector3]=[]
  for j in 40:
   var a:=TAU*float(j)/40.
   var ridges:=.823+.175*pow(.5+.5*cos(a*10.+seed*.75),.82)
   var r:=rr*ridges*(.97+.03*sin(a*3.+float(seed)))
   points.append(p+Vector3(cos(a)*r*size.x,h*size.y,sin(a)*r*size.z)*.50)
  if i>0:
   for j in 40:
    var k: int=(j+1)%40
    var a:=TAU*(float(j)+.50)/40.
    var n:=Vector3(cos(a),h*.68,sin(a))
    var w:=.43+.27*cos(a*10.+seed*.75)+.15*sin(t*7.)
    var c:=OCHRE.lerp(ORANGE,w).lerp(TAN,.23*maxf(0.,h))
    _tri(surface,past[j],points[j],points[k],n,c)
    _tri(surface,past[j],points[k],past[k],n,c.lightened(.02))
  past=points
 surface.index()
 var n:=MeshInstance3D.new()
 n.name="SculptedPumpkin%d"%seed
 n.mesh=surface.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.70
 n.material_override=mat
 add_child(n)

func _late_rind(label:String,center:Vector3,r:Vector3,lobes:int,phase:float)->void:
 # Uses the identical approved +12 meridian, including the two curled-in
 # pole basins. Convert its axial X profile to this architectural Y frame.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings:Array=[]
 var steps:=Early.SAMPLE_RIND.size()
 var slices:=lobes*10
 for row in range(steps):
  var t:float=Early.SAMPLE_RIND[row].x
  var profile:=Early._sample_profile(t)
  var ring:Array=[]
  for col in slices:
   var a:=TAU*float(col)/float(slices)
   var angular:=a*float(lobes)+phase+sin((t-.5)*PI)*.20
   var puff:=pow(.50+.50*cos(angular),.65)
   var actual:=_late_rind_point(profile,t,a,r,lobes,phase)+center
   var normal:=_late_rind_normal(row,t,a,r,lobes,phase)
   # Keep the existing warm artistic palette; darken the real troughs but
   # don't use a stripe texture as a substitute for their physical depth.
   var color:=OCHRE.lerp(ORANGE,.34+.54*puff).lerp(TAN,.18*maxf(.0,profile.x)*puff)
   ring.append([actual,normal,color])
  rings.append(ring)
 for row in range(steps-1):
  for col in slices:
   var next:int=(col+1)%slices
   _late_rind_face(st,rings[row][col],rings[row+1][col],rings[row+1][next])
   _late_rind_face(st,rings[row][col],rings[row+1][next],rings[row][next])
 for row in [0,steps-1]:
  var datum:=Vector3(0.,r.y*Early.SAMPLE_RIND[row].y,0.)+center
  var normal:=Vector3.DOWN if row==0 else Vector3.UP
  for col in slices:
   _late_rind_face(st,[datum,normal,OCHRE],rings[row][col],rings[row][(col+1)%slices])
 st.index()
 var fruit:=MeshInstance3D.new()
 fruit.name=label
 fruit.mesh=st.commit()
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.roughness=.70
 fruit.material_override=m
 fruit.set_meta("rind_lobes",lobes)
 add_child(fruit)

func _late_rind_point(profile:Vector2,t:float,a:float,r:Vector3,lobes:int,phase:float)->Vector3:
 var angular:=a*float(lobes)+phase+.20*sin((t-.5)*PI)
 var puff:=pow(.50+.50*cos(angular),.65)
 var radial:=profile.y*(.878+.174*puff+.012*cos(a*2.+.66)+.008*cos(a*3.-.51))
 var shoulder:=pow(absf(profile.x),4.)*puff*.006*signf(profile.x)
 return Vector3(cos(a)*r.x*radial,profile.x*r.y+shoulder,sin(a)*r.z*radial)

func _late_rind_normal(row:int,t:float,a:float,r:Vector3,lobes:int,phase:float)->Vector3:
 var lo:float=Early.SAMPLE_RIND[maxi(row-1,0)].x
 var hi:float=Early.SAMPLE_RIND[mini(row+1,Early.SAMPLE_RIND.size()-1)].x
 var sweep:=_late_rind_point(Early._sample_profile(hi),hi,a,r,lobes,phase)-_late_rind_point(Early._sample_profile(lo),lo,a,r,lobes,phase)
 var p:=Early._sample_profile(t)
 var tangent:=_late_rind_point(p,t,a+.006,r,lobes,phase)-_late_rind_point(p,t,a-.006,r,lobes,phase)
 # Sweep starts at the lower recessed pit, goes out toward the largest
 # shoulder, and then curls back into the upper pit. Cross order therefore
 # keeps the same outward winding even on the backs of both recesses.
 return sweep.cross(tangent).normalized()

func _late_rind_face(st:SurfaceTool,a:Array,b:Array,c:Array)->void:
 var ca:Vector3=c[0]-a[0]
 var ba:Vector3=b[0]-a[0]
 var n:=ca.cross(ba)
 if n.length_squared()<.00000000001:return
 var normals:Vector3=a[1]+b[1]+c[1]
 var seq:Array=[a,b,c]
 if n.dot(normals)<0.:seq=[a,c,b]
 for v in seq:
  st.set_normal(v[1])
  st.set_color(v[2])
  st.add_vertex(v[0])

func _cottage(g:RefCounted)->void:
 # Broad curved eaves and a front gabled dormer, not a reduced tower spire.
 _late_rind("LateHarvestShell21",Vector3(.008,-.043,-.003),Vector3(.369,.276,.228),10,.30)
 _small_arch_door(g,Vector3(.012,-.232,.215),.117,.252)
 _arched_lancet(g,Vector3(-.218,.012,.172),.093,.132)
 _arched_lancet(g,Vector3(.216,.006,.173),.093,.134)
 _swept_eaves(g,Vector3(.010,.232,-.006),.372,.292,.229,-.087)
 _gable(g,Vector3(-.037,.371,.315),.116,.227,.237,true)
 _chimney(g,Vector3(.235,.334,-.101),.181)
 _road(g,Vector3(.010,-.224,.218),Vector3(.013,-.296,.319),3)
 _candle(g,Vector3(.166,-.163,.242),.050)
 _candle(g,Vector3(-.146,-.182,.235),.041)

func _clock_tower(g:RefCounted,_broken:bool)->void:
 # A strong central shaft with two attached lower wings, rather than a
 # grandfather clock plaque stuck to a house with a full-span cone hat.
 _late_rind("LateHarvestDrum24",Vector3(0.,.046,-.026),Vector3(.370,.277,.207),10,-.19)
 _late_rind("LateHarvestClockShoulder24",Vector3(0.,.330,-.019),Vector3(.282,.211,.213),10,.38)
 _tower_column(g,Vector3(0.,.414,-.060),.165,.398)
 _arched_lancet(g,Vector3(0.,.643,.094),.102,.162)
 g.rod(Vector3(0.,.789,-.060),Vector3(0.,.822,-.060),.157,"ClockCrownEaves",STONE,.182,14)
 _crooked_roof(g,Vector3(0.,.819,-.060),.181,.164,.310,-.012,3)
 _arched_lancet(g,Vector3(-.142,-.027,.164),.078,.135)
 _arched_lancet(g,Vector3(0.,-.074,.185),.095,.170)
 _arched_lancet(g,Vector3(.142,-.027,.164),.078,.135)
 _clock(g,Vector3(0.,.328,.270),.194)
 for side:float in [-1.,1.]:
  var offset:=Vector3(side*.253,-.042,-.034)
  _turret(g,offset,.160,.562,.228,side*.034,true)
  _shared_ghost(Vector3(side*.447,.241+side*.042,.151),.65 if side<0. else 2.52)

func _shared_ghost(p:Vector3,phase:float)->void:
 var carrier:=Node3D.new()
 carrier.name="MintGhostSwordSpace"
 carrier.basis=basis.inverse()
 add_child(carrier)
 Early.ghost(carrier,basis*p,.459 if phase<1. else .478,phase,true)

func _arch_towers(g:RefCounted,broken:bool)->void:
 _gourd(g,Vector3(0.,-.144,-.058),Vector3(.738,.322,.531),7)
 for side:float in [-1.,1.]:
  var px:=side*.272
  var center:=Vector3(px,.152,-.040)
  _late_rind("LateHarvestGateLeft27" if side<0. else "LateHarvestGateRight27",center,Vector3(.250,.194,.216),10,.21*side)
  _box(g,Vector3(px+side*.064,.208,.175),Vector3(.139,.169,.084),Basis.IDENTITY,"FittedTowerWindowSeat",OCHRE)
  _arched_lancet(g,Vector3(px+side*.064,.210,.217),.122,.215)
  g.rod(Vector3(px,.346,-.039),Vector3(px,.390,-.039),.166,"BulbTowerCollar",STONE,.202,13)
  _crooked_roof(g,Vector3(px,.388,-.039),.205,.181,.319,side*.049,3)
  _flag(Vector3(px+side*.048,.680,-.039),side)
 # Deep purple-grey masonry arch stones run all the way to the rear of each
 # pumpkin body. Neither jamb is a featureless slab.
 var front:=Vector3(0.,-.210,.229)
 var r:=.260
 var h:=.582
 for side:float in [-1.,1.]:
  for i in range(5):
   var shift:=side*(.010 if i%2==0 else -.019)
   var pos:=front+Vector3(r*side+shift,h*(.064+.133*i),-.041)
   _box(g,pos,Vector3(.091+.016*(i%2),.085,.198+.014*float(i%3)),Basis(Vector3.BACK,sin(float(i)*2.1)*.023),"JambStones%d"%(i%3),STONE.lightened(.058*float(i%3)))
 for i in range(11):
  var a:=PI*float(i)/10.
  var pos:=front+Vector3(r*cos(a),h*(.591+.410*sin(a)),-.031)
  var size:=Vector3(.098 if i==5 else .088,.085,.194)
  _box(g,pos,size,Basis(Vector3.BACK,a-PI*.5),"VaultVoussoirs%d"%(i%4),STONE.lightened(.051*float(i%4)))
 _gable(g,Vector3(0.,.387,.199),.146,.163,.148,true)
 _box(g,Vector3(0.,-.205,.248),Vector3(.572,.041,.133),Basis.IDENTITY,"VaultThreshold",BLACK)
 var portal:=MeshInstance3D.new()
 portal.name="BreathingMintPortal"
 var q:=QuadMesh.new()
 q.size=Vector2(.470,.574)
 portal.mesh=q
 portal.position=Vector3(0.,.078,.232)
 portal.material_override=_portal_material(broken)
 portal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 portal.set_meta("forge_decoration",true)
 add_child(portal)
 _road(g,Vector3(0.,-.208,.282),Vector3(.010,-.258,.347),3)
 for side:float in [-1.,1.]:_candle(g,Vector3(side*.221,-.166,.290),.042)
 _bat(Vector3(-.390,.475,.342),-1.)
 _bat(Vector3(.402,.546,.237),1.)
 _bat(Vector3(-.215,.720,.254),-1.)
 _bat(Vector3(.173,.635,.380),1.)

func _swept_eaves(g:RefCounted,p:Vector3,rx:float,rz:float,height:float,bend:float)->void:
 # Loft a two-sided roof along a bent ridgeline and bring the kick up at each
 # eave, using continuous longitudinal rows rather than repeated cone rings.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rails:Array=[]
 for side:float in [-1.,1.]:
  var grid:Array=[]
  for i in range(10):
   var z:=lerpf(-1.,1.,float(i)/9.)
   var row:Array[Vector3]=[]
   for j in range(8):
    var a:=float(j)/7.
    var r:=rx*(.89+.11*cos(z*PI*.5))
    var rise:=height*pow(1.-a,.85)+pow(a,5.)*(.038+.029*side*side)
    var center:=bend*(1.-a)*(.63+.37*cos(z*PI*.71))
    var arc:=.041*sin(z*2.8)+.020*z*z
    row.append(p+Vector3(center+side*r*a,rise+arc,rz*(z*(.90+.12*a))+.031*a*a))
   grid.append(row)
  rails.append(grid)
  for i in range(9):
   for j in range(7):
    var c:=PURPLE.lerp(PLUM,.14+.24*sin(float(i)*1.9+.31*float(j))*.5)
    _tri(st,grid[i][j],grid[i+1][j],grid[i+1][j+1],Vector3.UP,c)
    _tri(st,grid[i][j],grid[i+1][j+1],grid[i][j+1],Vector3.UP,c.lightened(.048))
    _tri(st,grid[i][j],grid[i+1][j],grid[i+1][j+1],Vector3.DOWN,BLUE_BLACK)
    _tri(st,grid[i][j],grid[i+1][j+1],grid[i][j+1],Vector3.DOWN,BLUE_BLACK)
   g.rod(grid[i][7],grid[i+1][7],.018,"ContinuousWitchEave",BLUE_BLACK,.019,7)
  for i in [0,9]:
   for j in range(7):
    g.rod(grid[i][j],grid[i][j+1],.013,"ContinuousWitchEave",BLUE_BLACK,.013,7)
 for i in range(9):g.rod(rails[0][i][0],rails[0][i+1][0],.015,"CurledWitchRidge",PLUM,.013,7)
 st.index()
 _roof_node(st,"SweptWitchHouseEaves")
 # The dark timber gable closes the front wall beneath the wide roof while
 # allowing the pumpkin underneath to remain the dominant silhouette.
 var front:Vector3=rails[0][-1][0]
 var filler:=SurfaceTool.new()
 filler.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side:int in [0,1]:
  for j in range(7):
   var a:Vector3=rails[side][-1][j]
   var b:Vector3=rails[side][-1][j+1]
   var c:=Vector3(a.x,p.y-.016,a.z)
   var e:=Vector3(b.x,p.y-.016,b.z)
   _tri(filler,a,b,c,Vector3.BACK,BLACK)
   _tri(filler,b,e,c,Vector3.BACK,BLUE_BLACK)
 filler.index()
 _roof_node(filler,"WitchAtticTimber")

func _gable(g:RefCounted,p:Vector3,r:float,h:float,depth:float,lit:bool)->void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var apex:=p+Vector3(-.013,h,0.)
 var back:=apex-Vector3.BACK*depth
 var a:=p+Vector3(-r,.033,.015)
 var b:=p+Vector3(r,.031,.015)
 var c:=a-Vector3.BACK*(depth+.020)
 var d:=b-Vector3.BACK*(depth+.020)
 _tri(st,apex,a,c,Vector3.UP,PURPLE)
 _tri(st,apex,c,back,Vector3.UP,PURPLE.lightened(.06))
 _tri(st,apex,b,d,Vector3.UP,PLUM.darkened(.13))
 _tri(st,apex,d,back,Vector3.UP,PURPLE)
 _tri(st,apex,p+Vector3(-r*.79,.014,.003),p+Vector3(r*.79,.014,.003),Vector3.BACK,BLACK)
 _tri(st,back,c,d,Vector3.FORWARD,BLACK)
 st.index()
 _roof_node(st,"InsetGableRoof")
 g.rod(a,apex,.013,"GabledEdgeTrim",BLUE_BLACK,.012,7)
 g.rod(apex,b,.013,"GabledEdgeTrim",BLUE_BLACK,.012,7)
 g.rod(back,apex,.013,"GabledEdgeTrim",BLUE_BLACK,.012,7)
 if lit:_arched_lancet(g,p+Vector3(-.006,h*.327,.018),r*.60,h*.63)

func _roof_node(surface:SurfaceTool,label:String)->void:
 var part:=MeshInstance3D.new()
 part.name=label
 part.mesh=surface.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.75
 part.material_override=mat
 add_child(part)

func _arched_lancet(g:RefCounted,p:Vector3,width:float,height:float)->void:
 # Rounded arch in actual geometry; all warm panes share shape and crossbars.
 var h:=height*.61
 var shoulder:=p+Vector3(0.,h*.32,.006)
 g.box(p,Vector3(width*1.16,h*1.14,.032),"LancetFrame",BLUE_BLACK)
 g.rod(shoulder-Vector3.BACK*.018,shoulder+Vector3.BACK*.018,width*.58,"LancetFrame",BLUE_BLACK,width*.58,13)
 g.box(p+Vector3.BACK*.021,Vector3(width*.84,h,.015),"GoldenWindow",PALE)
 g.rod(shoulder+Vector3.BACK*.014,shoulder+Vector3.BACK*.031,width*.42,"GoldenWindow",PALE,width*.42,13)
 g.box(p+Vector3(0.,height*.038,.037),Vector3(width*.10,height*.78,.012),"LancetCrossbar",WOOD)
 g.box(p+Vector3(0.,height*.042,.037),Vector3(width*.94,height*.081,.012),"LancetCrossbar",WOOD)
 g.box(p+Vector3(0.,-h*.57,.027),Vector3(width*1.29,height*.105,.042),"LancetSill",STONE)

func _turret(g:RefCounted,p:Vector3,r:float,height:float,roof:float,bend:float,column:bool=false)->void:
 var center:=p+Vector3.UP*height*.43
 if column:_tower_column(g,p,r,height)
 else:_gourd(g,center,Vector3(r*1.94,height*1.02,r*1.72),8 if p.x<0. else 9)
 var top:=p+Vector3.UP*(height-.005 if column else height*.92)
 g.rod(top-Vector3.UP*.017,top+Vector3.UP*.035,r*.91,"GothicCornice",STONE,r*1.08,10)
 for i in 7:
  var a:=TAU*float(i)/7.
  var q:=top+Vector3(cos(a)*r*.90,.017,sin(a)*r*.90)
  _box(g,q,Vector3(.048,.067,.049),Basis(Vector3.UP,-a),"TurretBattlement",STONE)
 _arched_lancet(g,p+Vector3(0.,height*.43,r*.91),r*.57,height*.267)
 _crooked_roof(g,top+Vector3.UP*.031,r*1.02,r*.91,roof,bend,3)

func _tower_column(g:RefCounted,p:Vector3,r:float,h:float)->void:
 var model:=SurfaceTool.new()
 model.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings:Array=[]
 for i in 7:
  var t:=float(i)/6.
  var row:Array[Vector3]=[]
  for j in 36:
   var a:=TAU*float(j)/36.
   var ribs:=.891+.109*pow(.5+.5*cos(a*9.),.84)
   var v:=r*(.84+.16*sin(PI*t))*ribs
   row.append(p+Vector3(cos(a)*v,h*t,sin(a)*v*.89))
  rings.append(row)
 for i in 6:
  for j in 36:
   var k:int=(j+1)%36
   var a:=TAU*(float(j)+.50)/36.
   var n:=Vector3(cos(a),0.,sin(a))
   var color:=OCHRE.lerp(ORANGE,.42+.23*cos(a*9.)+.18*float(i)/6.)
   _tri(model,rings[i][j],rings[i+1][j],rings[i+1][k],n,color)
   _tri(model,rings[i][j],rings[i+1][k],rings[i][k],n,color)
 model.index()
 var part:=MeshInstance3D.new()
 part.name="PumpkinBarrelTower"
 part.mesh=model.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.69
 part.material_override=mat
 add_child(part)
 for tier:float in [.08,.91]:
  g.rod(p+Vector3.UP*h*tier,p+Vector3.UP*(h*tier+.033),r*.89,"WeatheredTowerBelt",STONE,r*.88,15)

func _base_stones(g:RefCounted,p:Vector3,rx:float,rz:float)->void:
 for i in 20:
  var a:=TAU*float(i)/20.
  var pos:=p+Vector3(cos(a)*rx,cos(a*4.)*.011,sin(a)*rz)
  _box(g,pos,Vector3(.125,.062,.067),Basis(Vector3.UP,-a+PI*.5),"StoneFooting%d"%(i%3),STONE.lightened(.078*(i%3)))

func _crooked_roof(g:RefCounted,p:Vector3,rx:float,rz:float,height:float,bend:float,rows:int)->void:
 var roof:=SurfaceTool.new()
 roof.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings:Array=[]
 var segments:=18
 for i in range(rows+2):
  var t:=float(i)/(rows+1)
  var radius:float=pow(maxf(.007,1.-t),1.39)
  var ring:Array[Vector3]=[]
  for j in segments:
   var a:=TAU*float(j)/segments
   ring.append(p+Vector3(cos(a)*rx*radius+bend*t*t,t*height+.023*(1.-t)*cos(a*3.+t*4.1),sin(a)*rz*radius-.045*t*t))
  rings.append(ring)
 for i in range(rows+1):
  for j in segments:
   var k: int=(j+1)%segments
   var a:float=TAU*(float(j)+.5)/segments
   var n:=Vector3(cos(a),.43,sin(a))
   var color:=PURPLE.lerp(PLUM,.14+.16*float((i+j)%4))
   _tri(roof,rings[i][j],rings[i+1][j],rings[i+1][k],n,color)
   _tri(roof,rings[i][j],rings[i+1][k],rings[i][k],n,color.darkened(.086))
   if i<rows:
    var at:Vector3=rings[i][j]
    var end:Vector3=rings[i][k]
    g.rod(at,end,.009 if rx>.25 else .006,"RaisedSlateCourse",BLUE_BLACK,.008 if rx>.25 else .005,5)
 roof.index()
 var part:=MeshInstance3D.new()
 part.name="CrookedPurpleRoof"
 part.mesh=roof.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.79
 part.material_override=mat
 add_child(part)

func _door_arch(g:RefCounted,p:Vector3,rx:float,high:float,wide:float)->void:
 for side:float in [-1.,1.]:
  for i in 5:
   var y:=high*.105+float(i)*high*.126
   _box(g,p+Vector3(rx*side,y,0.),Vector3(wide,high*.134,.077),Basis(Vector3.BACK,sin(float(i)*2.3)*.04),"DoorStone%d"%(i%3),STONE.lightened(float(i%3)*.062))
 for i in 11:
  var a:=PI*float(i)/10.
  var q:=p+Vector3(cos(a)*rx,high*.598+sin(a)*high*.394,0.)
  var reg:=Vector3(wide*1.18,wide*.84,.091)
  _box(g,q,reg,Basis(Vector3.BACK,a-PI*.50),"ArchStone%d"%(i%4),STONE.lightened(float(i%4)*.058))
 g.box(p+Vector3(0.,.009,.015),Vector3(rx*2.+wide,.035,.098),"StoneThreshold",BLACK)

func _small_arch_door(g:RefCounted,p:Vector3,rx:float,high:float)->void:
 _door_arch(g,p,rx,high,rx*.34)
 g.box(p+Vector3(0.,high*.334,.010),Vector3(rx*1.81,high*.666,.041),"AmberBacking",BLACK)
 var c:=p+Vector3(0.,high*.513,.031)
 g.rod(c-Vector3.BACK*.015,c+Vector3.BACK*.016,rx*.84,"DoorHalfRound",WOOD,rx*.84,12)
 for j in 6:
  var x:float=lerpf(-.80,.8,float(j)/5.)
  var h:=high*.512+sqrt(1.-x*x)*rx*.62
  g.box(p+Vector3(x*rx,h*.51,.037),Vector3(rx*.29,h,.021),"OakDoorPlank%d"%(j%2),WOOD.lightened(.11*(j%2)))
 g.egg(p+Vector3(rx*.38,high*.374,.060),Vector3(.024,.024,.014),"BrassKnob",GOLD,Basis.IDENTITY,7)

func _window(g:RefCounted,p:Vector3,span:float,arched:bool)->void:
 g.box(p,Vector3(span*1.15,span*1.29,.027),"WindowTrim",BLUE_BLACK)
 g.box(p+Vector3.BACK*.017,Vector3(span*.88,span*1.07,.014),"GoldenWindow",PALE)
 if arched:
  g.rod(p+Vector3(0.,span*.46,.013),p+Vector3(0.,span*.46,.027),span*.45,"GoldenWindow",PALE,span*.45,12)
 g.box(p+Vector3.BACK*.031,Vector3(span*.13,span*1.10,.012),"WindowCrossbar",WOOD)
 g.box(p+Vector3.BACK*.031,Vector3(span*.94,span*.12,.012),"WindowCrossbar",WOOD)
 g.box(p+Vector3(0.,-.613*span,.016),Vector3(span*1.42,span*.16,.053),"WindowSill",STONE)

func _clock(g:RefCounted,p:Vector3,r:float)->void:
 g.rod(p-Vector3.BACK*.084,p-Vector3.BACK*.022,r*.79,"RecessedClockMount",WOOD,r*.89,26)
 g.rod(p-Vector3.BACK*.027,p+Vector3.BACK*.007,r*1.10,"ClockBronzeRim",Color("b46a22"),r*1.10,34)
 g.rod(p+Vector3.BACK*.008,p+Vector3.BACK*.021,r*.93,"SunGoldClockFace",Color("eeb150"),r*.93,32)
 var dial:=p+Vector3.BACK*.029
 for j in 12:
  var a:=TAU*float(j)/12.
  var n:=Vector3(sin(a),cos(a),0.)
  g.rod(dial+n*r*.78,dial+n*r*(.64 if j%3==0 else .715),.0053 if j%3==0 else .0031,"DarkHourTicks",Color("65361f"),-1.,6)
 for j in 4:
  var a:=TAU*float(j)/4.
  var pos:=dial+Vector3(sin(a),cos(a),0.)*r*.51
  _roman(g,pos,["XII","III","VI","IX"][j],.020)
 _hour=_hand(dial+Vector3.BACK*.012,r*.51,.018,Color("573226"),"PivotingHourHand")
 _minute=_hand(dial+Vector3.BACK*.020,r*.71,.014,Color("724128"),"PivotingMinuteHand")
 g.egg(dial+Vector3.BACK*.037,Vector3(.038,.038,.019),"ClockCenterHub",Color("864820"),Basis.IDENTITY,9)

func _roman(g:RefCounted,p:Vector3,word:String,h:float)->void:
 for i in word.length():
  var at:=p+Vector3((float(i)-float(word.length()-1)*.5)*h*.48,-h*.43,0.)
  var c:=word.substr(i,1)
  if c=="I":g.rod(at,at+Vector3.UP*h,.0025,"RaisedRomanNumerals",Color("52321f"),.0025,5)
  elif c=="X":
   g.rod(at+Vector3(-h*.19,0.,0.),at+Vector3(h*.19,h,0.),.0025,"RaisedRomanNumerals",Color("52321f"),.0025,5)
   g.rod(at+Vector3(h*.19,0.,0.),at+Vector3(-h*.19,h,0.),.0025,"RaisedRomanNumerals",Color("52321f"),.0025,5)
  else:
   g.rod(at,at+Vector3(-h*.22,h,0.),.0025,"RaisedRomanNumerals",Color("52321f"),.0025,5)
   g.rod(at,at+Vector3(h*.22,h,0.),.0025,"RaisedRomanNumerals",Color("52321f"),.0025,5)

func _hand(pos:Vector3,length:float,width:float,color:Color,label:String)->Node3D:
 var pivot:=Node3D.new()
 pivot.name=label
 pivot.position=pos
 add_child(pivot)
 var g:=Craft.new()
 g.rod(Vector3.DOWN*.024,Vector3.UP*(length-.019),width*.35,"ClockHandArm",color,width*.16,6)
 g.rod(Vector3.UP*(length-.032),Vector3.UP*(length+.004),width*.58,"ClockHandPoint",color,.0007,6)
 g.mount(pivot)
 return pivot

func _chimney(g:RefCounted,p:Vector3,height:float)->void:
 _box(g,p+Vector3.UP*height*.49,Vector3(.093,height,.092),Basis(Vector3.BACK,-.15),"StoneChimney",STONE)
 for j in 4:
  _box(g,p+Vector3(-height*.11*float(j)/3.,height*.18+height*.18*j,.005),Vector3(.099,.008,.100),Basis(Vector3.BACK,-.15),"ChimneyMasonry",BLACK)
 g.box(p+Vector3(height*.116,height+.008,0.),Vector3(.117,.028,.113),"ChimneyCrown",BLACK)
 _smoke_origin=p+Vector3(height*.116,height+.025,.004)
 var sphere:=SphereMesh.new()
 sphere.radial_segments=9
 sphere.rings=5
 for i in 6:
  var m:=MeshInstance3D.new()
  m.name="DriftingChimneySmoke"
  m.mesh=sphere
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat:=StandardMaterial3D.new()
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.albedo_color=Color(.49,.35,.62,.32)
  m.material_override=mat
  m.set_meta("forge_decoration",true)
  m.set_meta("forge_fit_ignore",true)
  add_child(m)
  _smoke.append(m)

func _candle(g:RefCounted,p:Vector3,h:float)->void:
 g.rod(p,p+Vector3.UP*h,.014,"BalconyCandles",CREAM,.013,8)
 g.egg(p+Vector3.UP*(h+.015),Vector3(.014,.035,.013),"PumpkinCandles",PALE,Basis.IDENTITY,8)

func _road(g:RefCounted,a:Vector3,b:Vector3,count:int)->void:
 for i in count:
  var p:=a.lerp(b,float(i)/(count-1))
  _box(g,p,Vector3(.121+.014*float(i),.037,.037),Basis(Vector3.UP,.08*sin(float(i))),"EntryStoneSteps",STONE.lightened(.04*(i%3)))

func _flag(p:Vector3,side:float)->void:
 var g:=Craft.new()
 g.rod(p-Vector3.UP*.066,p+Vector3.UP*.164,.007,"FlagPoles",GOLD,.004,8)
 g.egg(p+Vector3.UP*.167,Vector3(.019,.022,.019),"FlagPoleFinial",TAN,Basis.IDENTITY,6)
 g.mount(self)
 var f:=MeshInstance3D.new()
 f.name="WindClothStandard"
 var q:=PlaneMesh.new()
 q.size=Vector2(.133,.085)
 q.subdivide_width=11
 q.subdivide_depth=7
 q.orientation=PlaneMesh.FACE_Z
 f.mesh=q
 f.position=p+Vector3(side*.064,.105,.006)
 f.rotation.y=0. if side>0. else PI
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
render_mode cull_disabled;
void vertex(){VERTEX.z+=sin(TIME*4.6+UV.x*10.0)*UV.x*.021;}
void fragment(){if(UV.x>.58&&abs(UV.y-.5)<(UV.x-.58)*.67)discard;
float e=smoothstep(.023,.055,min(UV.y,1.0-UV.y)); ALBEDO=mix(vec3(.100,.046,.151),vec3(.063,.017,.110),e);}
"""
 var mat:=ShaderMaterial.new()
 mat.shader=shader
 f.material_override=mat
 add_child(f)
 _flags.append(f)

func _ghost(p:Vector3,side:float)->void:
 var spirit:=Node3D.new()
 spirit.name="FloatingLanternGhost"
 spirit.position=p
 add_child(spirit)
 var g:=Craft.new()
 var mint:=Color(.69,.76,.94,.77)
 g.egg(Vector3(0.,.023,0.),Vector3(.117,.151,.099),"SpookyGlow",mint,Basis(Vector3.BACK,side*.16),9)
 for i in 3:
  g.rod(Vector3(-.039+float(i)*.039,-.008,0.),Vector3(-.032+float(i)*.042,-.103-.018*(i%2),-.014),.032,"SpookyGlow",mint,.004,6)
 for s:float in [-1.,1.]:
  g.egg(Vector3(s*.021,.040,.046),Vector3(.015,.024,.009),"GhostEyes",BLUE_BLACK,Basis.IDENTITY,8)
 g.egg(Vector3(0.,.013,.050),Vector3(.013,.015,.008),"GhostMouth",BLUE_BLACK,Basis.IDENTITY,7)
 var mat:=StandardMaterial3D.new()
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color=mint
 mat.emission_enabled=true
 mat.emission=Color("7d8ccd")
 mat.emission_energy_multiplier=.19
 g.mount(spirit,{"SpookyGlow":mat})
 _ghosts.append(spirit)
 _spook_origin.append(p)

func _bat(p:Vector3,side:float)->void:
 var body:=Node3D.new()
 body.name="PortalBat"
 body.position=p
 add_child(body)
 var g:=Craft.new()
 g.egg(Vector3.ZERO,Vector3(.029,.048,.019),"BatBody",BLUE_BLACK,Basis.IDENTITY,7)
 for s:float in [-1.,1.]:
  var wing:=Node3D.new()
  wing.name="MembraneWing"
  body.add_child(wing)
  var mesh:=SurfaceTool.new()
  mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
  var pts:Array[Vector3]=[Vector3.ZERO,Vector3(.034*s,.019,0.),Vector3(.088*s,.034,.002),Vector3(.066*s,.007,.004),Vector3(.067*s,-.027,0.),Vector3(.041*s,-.014,0.),Vector3(.024*s,-.029,.001)]
  for i in range(1,pts.size()-1):
   _tri(mesh,pts[0],pts[i],pts[i+1],Vector3.BACK,BLUE_BLACK)
   _tri(mesh,pts[0],pts[i],pts[i+1],Vector3.FORWARD,BLACK)
  mesh.index()
  var view:=MeshInstance3D.new()
  view.mesh=mesh.commit()
  var mat:=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  view.material_override=mat
  view.set_meta("forge_decoration",true)
  view.set_meta("forge_fit_ignore",true)
  wing.add_child(view)
  _leaves.append(wing)
 g.mount(body)
 _bats.append(body)
 _bat_origins.append(p)

func _portal_material(broken:bool)->Material:
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_opaque;
uniform float broken=0.0;
void fragment(){
 vec2 p=UV*2.0-1.0; p.y=-p.y;
 float cap=p.y>.14?length(vec2(p.x,(p.y-.14)*1.19)):abs(p.x);
 float alpha=(1.0-smoothstep(.86,.985,cap))*smoothstep(-1.0,-.89,p.y);
 float a=atan(p.y,p.x);
 float r=length(p);
 float threads=sin(a*3.0+r*18.0-TIME*3.2+sin(a*6.0-r*4.0)*.14);
 float pearls=pow(max(.0,sin(a*21.0+r*38.0-TIME*2.9)),17.0)*pow(max(.0,sin(r*45.0+TIME*5.0)),7.0);
 vec3 col=mix(vec3(.025,.23,.235),vec3(.41,1.0,.75),smoothstep(-.24,.8,threads)*(.85-.28*r));
 col+=vec3(.48,.79,.75)*pearls+vec3(.21,.52,.42)*smoothstep(.69,.908,cap);
 ALBEDO=col*(1.0-.49*broken);
 ALPHA=alpha*.92;
}"""
 var m:=ShaderMaterial.new()
 m.shader=shader
 m.set_shader_parameter("broken",1. if broken else 0.)
 return m

func _warm_material()->Material:
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=PALE
 mat.emission_enabled=true
 mat.emission=Color("f59b47")
 mat.emission_energy_multiplier=.39
 mat.roughness=.59
 return mat

func _box(g:RefCounted,p:Vector3,size:Vector3,ori:Basis,label:String,color:Color)->void:
 var b:=BoxMesh.new()
 b.size=size
 g.add(b,Transform3D(ori,p),label,color)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3,color:Color)->void:
 var normal:=(c-a).cross(b-a).normalized()
 if normal.length_squared()<.5:return
 var order:Array[Vector3]=[a,b,c]
 if normal.dot(out)<0.:
  order=[a,c,b]
  normal=-normal
 for p in order:
  st.set_color(color)
  st.set_normal(normal)
  st.add_vertex(p)

func _process(dt:float)->void:
 _seconds+=dt
 if is_instance_valid(_hour):
  _hour.rotation.z=-.74-_seconds*.063
  _minute.rotation.z=1.19-_seconds*.38
 for i in _smoke.size():
  var t:=fposmod(_seconds*.49+float(i)*.179,1.)
  var m:=_smoke[i]
  m.position=_smoke_origin+Vector3(t*.077+.014*sin(_seconds*3.0+i*.71),t*.197,.014*cos(_seconds*1.7+i))
  m.scale=Vector3(1.16,.89,1.0)*lerpf(.033,.125,t)
  var mat:=m.material_override as StandardMaterial3D
  mat.albedo_color.a=.34*sin(PI*t)*(.68+.31*sin(float(i)*3.8))
 for i in _ghosts.size():
  _ghosts[i].position=_spook_origin[i]+Vector3(.019*sin(_seconds*1.78+i),.025*sin(_seconds*1.61+i*2.07),.013*cos(_seconds*1.99+i*1.33))
  _ghosts[i].rotation.z=.12*cos(_seconds*1.49+i)
 for i in _bats.size():
  _bats[i].position=_bat_origins[i]+Vector3(.043*sin(_seconds*1.81+i*1.8),.028*sin(_seconds*2.46+i*.91),.016*cos(_seconds*1.44+i))
  _bats[i].rotation.z=.165*sin(_seconds*1.94+i)
 for i in _leaves.size():
  _leaves[i].rotation.y=(-1. if i%2==0 else 1.)*.83*sin(_seconds*12.4+float(i/2)*1.43)
