extends RefCounted
const Craft=preload("res://scripts/mesh_craft.gd")
static var _cache: Dictionary={}
static func parts(key: String,detailed: bool=true,giant: bool=false) -> Array:
 var cache_key=key+str(detailed)+str(giant)
 if _cache.has(cache_key):return _cache[cache_key]
 var craft=Craft.new()
 match key:
  "wheat":_wheat(craft,detailed)
  "tomato":_tomato(craft,detailed,giant)
  "corn":_corn(craft,detailed,giant)
  "pumpkin","moonpumpkin":preload("res://scripts/fruit_forms.gd").pumpkin(craft,detailed,giant,key=="moonpumpkin")
  "strawberry":preload("res://scripts/fruit_forms.gd").strawberry(craft,detailed,giant)
  "milk_tea_tree","bread_tree","starberry":preload("res://scripts/fruit_forms.gd").fantasy(craft,key,detailed)
  "ember_pepper","dew_mint","wind_bell":_elemental(craft,key,detailed)
 _cache[cache_key]=craft.surfaces();return _cache[cache_key]

static func _elemental(c,key: String,detailed: bool) -> void:
 var stem:=Color("638c56")
 var foliage:=Color("73a468") if key!="dew_mint" else Color("63ac90")
 var material:="MAT_Element_"+key
 var fruit:="MAT_Produce_"+key
 var segments:=12 if detailed else 7
 var stems:=3 if key=="dew_mint" else 2
 for index in stems:
  var direction:=Vector3(cos(index*2.399),0.,sin(index*2.399))
  var height: float={"ember_pepper":.58,"dew_mint":.41,"wind_bell":.66}[key]-.048*index
  var top:=direction*.16+Vector3.UP*height
  c.rod(direction*.028,top,.012,material,stem,.006,segments)
  for ring in (4 if key=="dew_mint" else 3):
   for side in [-1.0,1.0]:
    var edge:=direction.rotated(Vector3.UP,side*(1.1+.24*ring))
    var centre:=top*(.28+ring*.18)
    c.leaf(centre,centre+edge*.105+Vector3.UP*.06,centre+edge*.20+Vector3.UP*.025,.055 if key=="dew_mint" else .039,material+"_leaf",foliage)
  match key:
   "ember_pepper":
    for side in [-1.0,1.0]:
     var b:=top+direction.rotated(Vector3.UP,side*1.35)*.12-Vector3.UP*.075
     c.rod(top,b,.006,material,stem,.004)
     c.egg(b-Vector3.UP*.059,Vector3(.083,.183,.088),fruit,Color("ee793c"),Basis(Vector3.FORWARD,side*.31),segments)
     c.egg(b-Vector3.UP*.13+Vector3(side*.031,0,0),Vector3(.054,.085,.054),fruit+"_tip",Color("e35b35"),Basis(Vector3.FORWARD,side*.52),segments)
   "dew_mint":
    c.egg(top,Vector3(.065,.112,.061),fruit,Color("a4d8c5"),Basis.IDENTITY,segments)
    c.egg(top+direction*.053-Vector3.UP*.082,Vector3(.049,.103,.051),fruit+"_dew",Color("74c9cf"),Basis.IDENTITY,segments)
   "wind_bell":
    var bloom:=top+direction*.081-Vector3.UP*.049
    c.rod(top,bloom,.008,material,stem,.005)
    c.egg(bloom-Vector3.UP*.028,Vector3(.102,.136,.101),fruit,Color("a996d6"),Basis.IDENTITY,segments)
    for petal in (5 if detailed else 3):
     var rim:=Vector3(cos(petal*TAU/5.),0.,sin(petal*TAU/5.))*.043
     c.egg(bloom+rim-Vector3.UP*.075,Vector3(.057,.053,.057),fruit+"_rim",Color("c7b4e3"),Basis.IDENTITY,segments)

static func _wheat(c,detailed: bool):
 var stem=Color("a4a45d");var leaf=Color("91a064");var gold=Color("d7b861");var light=Color("ead08a")
 for stalk in 4:
  var p=Vector3(sin(stalk*2.399)*.045,0,cos(stalk*2.399)*.045);var h=.70+.09*sin(stalk*1.7);var lean=Vector3(.035*sin(stalk*2.1),0,.03*cos(stalk*1.5))
  c.rod(p,p+Vector3(0,h,0)+lean,.007,"MAT_Wheat_stems",stem,.004)
  for j in 2:
   var a=p+Vector3(0,.16+j*.19,0);var direction=Vector3(cos(stalk*2.1+j*PI),0,sin(stalk*2.1+j*PI))
   c.leaf(a,a+direction*.10+Vector3.UP*.18,a+direction*.19+Vector3.UP*.12,.017,"MAT_Wheat_flag_leaf",leaf)
  if not detailed:
   c.rod(p+lean+Vector3.UP*(h-.035),p+lean+Vector3.UP*(h+.145),.020,"MAT_Produce_Wheat_grain",gold,.012,6)
   c.rod(p+lean+Vector3.UP*(h+.12),p+lean+Vector3(.012,h+.205,0),.001,"MAT_Produce_Wheat_awns",light,.0005,5)
   continue
  for row in 8:
   for side in [-1.,1.]:
    var q=p+lean+Vector3(side*(.014+.004*sin(row*.8)),h-.025+row*.019,0)
    c.egg(q,Vector3(.025,.041,.027),"MAT_Produce_Wheat_grain",gold if row%3 else light,Basis(Vector3.FORWARD,-side*.4),8)
    if row%2==0:c.rod(q+Vector3(side*.006,.014,0),q+Vector3(side*.023,.085,.01),.0009,"MAT_Produce_Wheat_awns",light,.0003,5)

static func _tomato(c,detailed: bool,giant: bool=false):
 var green=Color("4f7e45");var leaf=Color("608b49");var stem=Color("74874e")
 c.rod(Vector3.ZERO,Vector3(.015,.70,.015),.014,"MAT_Tomato_stems",stem,.008,10)
 c.rod(Vector3(-.04,0,.035),Vector3(-.04,.75,.035),.012,"MAT_Tomato_stake",Color("b69567"),.011)
 for j in 5:
  var angle=j*2.399;var direction=Vector3(cos(angle),0,sin(angle));var a=Vector3(.01,.19+j*.095,0);var b=a+direction*.13+Vector3.UP*.06
  c.rod(a,b,.007,"MAT_Tomato_stems",stem,.004)
  for side in [-1.,1.]:
   var wing=direction.rotated(Vector3.UP,side*.65);c.leaf(b-direction*.04,b+wing*.09+Vector3.UP*.035,b+wing*.18-Vector3.UP*.025,.047,"MAT_Tomato_compound_leaves",leaf)
  var q=b+direction*.04-Vector3.UP*.078
  c.rod(b,q,.004,"MAT_Tomato_stems",stem,.003)
  c.egg(q,Vector3(.205,.185,.20)*(1.45 if giant else 1.),"MAT_Produce_Tomato_"+str(j%2),Color("d75e47") if j%2 else Color("c94b3e"),Basis.IDENTITY,20 if detailed else 10)
  c.egg(q+Vector3(-.035,.056,-.025),Vector3(.065,.024,.062),"MAT_Produce_Tomato_shoulder",Color("e37b58"),Basis.IDENTITY,12)
  for k in 5:
   var tip=Vector3(cos(k*TAU/5.),.1,sin(k*TAU/5.))*.072;var top=q+Vector3.UP*.076
   c.leaf(top,top+tip*.5+Vector3.UP*.018,top+tip,.011,"MAT_Tomato_calyx",green)

static func _corn(c,detailed: bool,giant: bool=false):
 var ear_size=1.40 if giant else 1.
 var stem=Color("688848");var green=Color("56834a");var husk=Color("91a750")
 c.rod(Vector3.ZERO,Vector3(0,1.0,0),.019,"MAT_Corn_stem",stem,.009,12)
 for j in 7:
  var direction=Vector3(-1. if j%2 else 1.,0,sin(j*1.7)*.36).normalized();var a=Vector3(0,.14+j*.12,0)
  c.leaf(a,a+direction*.20+Vector3.UP*.21,a+direction*.37+Vector3.UP*.07,.055 if j<4 else .038,"MAT_Corn_blade",green)
 for index in 2:
  var origin=Vector3(-.065 if index else .065,.42+index*.24,0);var lean=Basis(Vector3.FORWARD,.30 if index else -.30)
  c.rod(Vector3(0,origin.y-.08,0),origin,.010,"MAT_Corn_stem",stem,.007)
  var axis=lean*Vector3.UP
  c.rod(origin,origin+axis*(.24*ear_size),.052*ear_size,"MAT_Produce_Corn_cob",Color("d7b24b"),.032*ear_size,12)
  if detailed:
   for row in 12:
    for column in 12:
     var angle=column*TAU/12.;var taper=.98-.20*pow(float(row)/12.,3.)
     var q=origin+lean*Vector3(cos(angle)*.050*taper*ear_size,(.018+row*.019)*ear_size,sin(angle)*.050*taper*ear_size)
     c.egg(q,Vector3(.029,.027,.026)*ear_size,"MAT_Produce_Corn_kernels_"+str((column+row)%3),[Color("e9c554"),Color("f0cf64"),Color("dab34a")][(column+row)%3],lean,8)
  for side in [-1.,1.]:
   var a=origin-axis*.04;var d=Vector3(side*.10,0,.02)
   c.leaf(a,origin+d+axis*.11,origin+d*.8+axis*.19,.033,"MAT_Corn_husk",husk)
  for k in 4:c.rod(origin+axis*.23,origin+axis*(.30+k*.009)+Vector3(sin(k*2.4)*.035,0,cos(k*2.4)*.025),.0015,"MAT_Corn_silk",Color("b29861"),.0006,5)
 for k in 5:
  var a=Vector3(0,.96,0);var d=Vector3(cos(k*2.4)*.052,.13+sin(k)*.02,sin(k*2.4)*.052)
  c.rod(a,a+d,.003,"MAT_Corn_tassel",Color("c0ad70"),.001)
  for j in 4:c.egg(a+d*(.3+j*.15),Vector3(.012,.027,.012),"MAT_Corn_tassel",Color("c0ad70"),Basis.IDENTITY,8)
