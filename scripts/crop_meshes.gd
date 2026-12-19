extends RefCounted
const Craft=preload("res://scripts/mesh_craft.gd")
static var _cache: Dictionary={}
static func parts(key: String,detailed: bool=true,giant: bool=false,stage: int=3) -> Array:
 var form:=clampi(stage,1,3)
 # A giant has no visible adult geometry until stage 3. Share juvenile
 # meshes between both flags, including their persisted post-lock state.
 giant=giant and form==3 and key in ["corn","tomato","pumpkin","moonpumpkin","strawberry"]
 var cache_key=key+str(detailed)+str(giant)+str(form)
 if _cache.has(cache_key):return _cache[cache_key]
 if form<3 and key in ["pumpkin","moonpumpkin","strawberry","milk_tea_tree","bread_tree","starberry"]:
  _cache[cache_key]=_fruiting_stages(key,detailed,form)
  return _cache[cache_key]
 var craft=Craft.new()
 match key:
  "wheat":_wheat(craft,detailed,form)
  "tomato":_tomato(craft,detailed,giant,form)
  "corn":_corn(craft,detailed,giant,form)
  "pumpkin","moonpumpkin":preload("res://scripts/fruit_forms.gd").pumpkin(craft,detailed,giant,key=="moonpumpkin")
  "strawberry":preload("res://scripts/fruit_forms.gd").strawberry(craft,detailed,giant)
  "milk_tea_tree","bread_tree","starberry":preload("res://scripts/fruit_forms.gd").fantasy(craft,key,detailed)
  "ember_pepper","dew_mint","wind_bell":_elemental(craft,key,detailed,form)
 _cache[cache_key]=craft.surfaces();return _cache[cache_key]

# Keep the mature authored vines, leaf rosettes and branch silhouettes. The
# arrays share immutable foliage meshes; no adult fruit, seeds, straw or cork
# remains visible on a bud. New parts attach where the mature pedicels end.
static func _fruiting_stages(key: String,detailed: bool,stage: int) -> Array:
 var shell: Array=[]
 var craft=Craft.new()
 var climbing:=key in ["pumpkin","moonpumpkin"]
 var berry:=key=="strawberry"
 for part: Dictionary in parts(key,detailed,false,3):
  var label: String=part.key
  if (climbing and label in ["MAT_Pumpkin_vine","MAT_Pumpkin_heart_leaf"]) or (berry and label in ["MAT_Strawberry_petiole","MAT_Strawberry_trifoliate","MAT_Strawberry_leaf_veins","MAT_Strawberry_flower","MAT_Strawberry_flower_centre"]) or (not climbing and not berry and label.begins_with("MAT_Fantasy_")):
   shell.append(part)
 var lobes:=12 if detailed else 8
 if climbing:
  var foliage:=Color("75955b")
  var glow:=Color("e5b65e") if key=="pumpkin" else Color("cebadb")
  for i in (2 if stage==1 else 1):
   var a:=Vector3(cos(i*2.399),0,sin(i*2.399))*(.20 if i else .10)
   var at:=a+Vector3.UP*.115
   craft.rod(a+Vector3.UP*.048,at,.008,"MAT_Squash_"+key+"_peduncle",foliage,.006,7)
   _flower(craft,at,.071,"MAT_Squash_"+key+"_blossom",glow)
  if stage==2:
   # Still attached to the nearest runner, below but not inside its leaves.
   var at:=Vector3(.042,.089,.022)
   var ridgeline:=Vector3(.010,.133,.006)
   craft.rod(Vector3(.0,.046,0),ridgeline,.010,"MAT_Squash_"+key+"_peduncle",foliage,.006,7)
   if key=="pumpkin":
    craft.egg(at,Vector3(.164,.113,.146),"MAT_Produce_Pumpkin_set",Color("88a361"),Basis.IDENTITY,lobes)
   else:
    for lobe in 3:
     var t:=lobe-1
     var p:=at+Vector3(t*.041,-absf(float(t))*.018,0)
     craft.egg(p,Vector3(.081,.069,.067)*(1. if t==0 else .73),"MAT_Produce_MoonPumpkin_set",Color("aba9bd"),Basis(Vector3.FORWARD,.32*t),lobes)
 elif berry:
  for i in 3:
   var angle:=i*2.399+1.
   var at:=Vector3(cos(angle)*.12,.137,sin(angle)*.12)
   if stage==1:
    _flower(craft,at,.032,"MAT_Strawberry_flower",Color("fff4d9"))
   else:
    craft.egg(at-Vector3.UP*.027,Vector3(.061,.071,.061),"MAT_Produce_Strawberry_set",Color("b4bd79"),Basis.IDENTITY,lobes)
    for k in 4:
     var ray:=Vector3(cos(k*PI/2.),0,sin(k*PI/2.))*.035
     craft.leaf(at,at+ray*.58+Vector3.UP*.010,at+ray,.008,"MAT_Strawberry_calyx",Color("638a42"))
 else:
  var height:=.54 if key=="starberry" else 1.05
  for i in 5:
   var dir:=Vector3(cos(i*2.399),0,sin(i*2.399))
   var point:=dir*.30+Vector3.UP*(height*(.46+i*.075)+.06)
   if stage==1:
    var petal_color: Color={"milk_tea_tree":Color("f3e2ac"),"bread_tree":Color("e3b98a"),"starberry":Color("b4c0da")}[key]
    _flower(craft,point,.04 if key=="starberry" else .05,"MAT_Flower_"+key,petal_color)
   elif key=="milk_tea_tree":
    craft.rod(point-Vector3.UP*.056,point,.023,"MAT_Produce_MilkTea_set",Color("acbb89"),.032,10)
   elif key=="bread_tree":
    craft.egg(point-Vector3.UP*.031,Vector3(.095,.073,.063),"MAT_Produce_Bread_set",Color("cdb987"),Basis(Vector3.UP,i),lobes)
   else:
    var p:=point-Vector3.UP*.033
    craft.egg(p,Vector3(.054,.083,.053),"MAT_Produce_StarBerry_set",Color("a2b1cc"),Basis.IDENTITY,lobes)
 shell.append_array(craft.surfaces())
 return shell

static func _flower(c,at: Vector3,radius: float,label: String,color: Color) -> void:
 # A single floral surface at both distances; fold five petals towards the
 # centre instead of adding a second highlight sphere/draw for each flower.
 for i in 5:
  var ray:=Vector3(cos(i*TAU/5.),0,sin(i*TAU/5.))*radius
  c.leaf(at,at+ray*.53+Vector3.UP*radius*.55,at+ray+Vector3.UP*radius*.29,radius*.26,label,color)

static func _bell(c,at: Vector3,key: String,color: Color,detail: int) -> void:
 # Outer contour turns at the flared scalloped lip and returns up inside.
 # Tip-away views therefore read a real opening, not a solid purple sphere.
 var ys:=[.011,.0,-.027,-.060,-.073,-.066,-.026,.0]
 var rs:=[.006,.023,.035,.050,.055,.048,.030,.005]
 var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for band in range(ys.size()-1):
  for j in detail:
   var corners: Array[Vector3]=[]
   for step in [Vector2i(j,band),Vector2i(j,band+1),Vector2i(j+1,band+1),Vector2i(j+1,band)]:
    var a:float=TAU*step.x/float(detail)
    var scallop:=.008*cos(5.*a) if step.y in [3,4,5] else 0.
    corners.append(at+Vector3(cos(a)*float(rs[step.y]),float(ys[step.y])+scallop,sin(a)*float(rs[step.y])))
   for face in [[0,1,2],[0,2,3]]:
    var normal:=(corners[face[2]]-corners[face[0]]).cross(corners[face[1]]-corners[face[0]]).normalized()
    for ix in face:
     tool.set_normal(normal);tool.set_uv(Vector2(corners[ix].x-at.x,corners[ix].y-at.y)*10.);tool.add_vertex(corners[ix])
 c.add(tool.commit(),Transform3D.IDENTITY,key,color)

static func _elemental(c,key: String,detailed: bool,stage: int) -> void:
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
  if stage==1:
   # A leaf tuft, not a plant already laden with produce at quarter growth.
   if key=="ember_pepper":_flower(c,top,.032,"MAT_Pepper_flower",Color("eee1bf"))
   continue
  if stage==2:
   if key=="ember_pepper":
    var hook:=top+direction*.045-Vector3.UP*.025
    c.rod(top,hook,.005,material,stem,.003,7)
    c.egg(hook-Vector3.UP*.038,Vector3(.048,.089,.049),"MAT_Produce_Pepper_set",Color("8fa759"),Basis(Vector3.FORWARD,.18),segments)
   elif key=="dew_mint":
    c.egg(top-Vector3.UP*.012,Vector3(.045,.060,.043),"MAT_Produce_Mint_set",Color("9ec2a8"),Basis.IDENTITY,segments)
   else:
    var hook:=top+direction*.055-Vector3.UP*.017
    c.rod(top,hook,.006,material,stem,.004,7)
    c.egg(hook-Vector3.UP*.022,Vector3(.043,.062,.040),"MAT_WindBell_closed_bud",Color("a5a7c5"),Basis.IDENTITY,segments)
   continue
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
    _bell(c,bloom,fruit,Color("b19bd4"),20 if detailed else 10)
    c.rod(bloom,bloom-Vector3.UP*.081,.0035,fruit+"_rim",Color("e9d4a2"),.003,6)
    c.egg(bloom-Vector3.UP*.081,Vector3(.016,.022,.016),fruit+"_rim",Color("e9d4a2"),Basis.IDENTITY,8)

static func _wheat(c,detailed: bool,stage: int):
 var stem=Color("a4a45d");var leaf=Color("91a064");var gold=Color("d7b861");var light=Color("ead08a")
 for stalk in 4:
  var p=Vector3(sin(stalk*2.399)*.045,0,cos(stalk*2.399)*.045);var h=.70+.09*sin(stalk*1.7);var lean=Vector3(.035*sin(stalk*2.1),0,.03*cos(stalk*1.5))
  if stage==1:h*=.78
  c.rod(p,p+Vector3(0,h,0)+lean,.007,"MAT_Wheat_stems",stem,.004)
  for j in 2:
   var a=p+Vector3(0,.16+j*.19,0);var direction=Vector3(cos(stalk*2.1+j*PI),0,sin(stalk*2.1+j*PI))
   c.leaf(a,a+direction*.10+Vector3.UP*.18,a+direction*.19+Vector3.UP*.12,.017,"MAT_Wheat_flag_leaf",leaf)
  if stage==1:
   var flag:Vector3=p+Vector3.UP*(h-.13)
   var curl:=Vector3(cos(stalk*2.4)*.08,.19,sin(stalk*2.4)*.08)
   c.leaf(flag,flag+Vector3.UP*.14,flag+curl,.018,"MAT_Wheat_flag_leaf",leaf)
   continue
  if stage==2:
   # Closed green ear has a blunt taper; no ripe awns or grain mass yet.
   var start:Vector3=p+lean+Vector3.UP*(h-.041)
   c.rod(start,start+Vector3.UP*.128,.016,"MAT_Wheat_green_head",Color("94a16b"),.007,8 if detailed else 6)
   continue
  if not detailed:
   c.rod(p+lean+Vector3.UP*(h-.035),p+lean+Vector3.UP*(h+.145),.020,"MAT_Produce_Wheat_grain",gold,.012,6)
   c.rod(p+lean+Vector3.UP*(h+.12),p+lean+Vector3(.012,h+.205,0),.001,"MAT_Produce_Wheat_awns",light,.0005,5)
   continue
  for row in 8:
   for side in [-1.,1.]:
    var q=p+lean+Vector3(side*(.014+.004*sin(row*.8)),h-.025+row*.019,0)
    c.egg(q,Vector3(.025,.041,.027),"MAT_Produce_Wheat_grain",gold if row%3 else light,Basis(Vector3.FORWARD,-side*.4),8)
    if row%2==0:c.rod(q+Vector3(side*.006,.014,0),q+Vector3(side*.023,.085,.01),.0009,"MAT_Produce_Wheat_awns",light,.0003,5)

static func _tomato(c,detailed: bool,giant: bool=false,stage: int=3):
 var green:=Color("4f7e45")
 var leaf:=Color("608b49")
 var stem:=Color("74874e")
 c.rod(Vector3.ZERO,Vector3(.015,.70,.015),.014,"MAT_Tomato_stems",stem,.008,10)
 c.rod(Vector3(-.04,0,.035),Vector3(-.04,.75,.035),.012,"MAT_Tomato_stake",Color("b69567"),.011)
 # Growth changes silhouette, not merely the produce shader: pointed star
 # blossoms, a light set of small fruits, then full clusters on sagging stems.
 for j in 5:
  var angle:=j*2.399
  var direction:=Vector3(cos(angle),0,sin(angle))
  var a:=Vector3(.01,.19+j*.095,0)
  var b:=a+direction*.13+Vector3.UP*.06
  c.rod(a,b,.007,"MAT_Tomato_stems",stem,.004)
  for side in [-1.,1.]:
   var wing:=direction.rotated(Vector3.UP,side*.65)
   c.leaf(b-direction*.04,b+wing*.09+Vector3.UP*.035,b+wing*.18-Vector3.UP*.025,.047,"MAT_Tomato_compound_leaves",leaf)
  if stage==1:
   if j not in [1,3,4]:continue
   var star:=b+direction*.062+Vector3.UP*.015
   c.rod(b,star,.004,"MAT_Tomato_stems",stem,.003,7)
   for petal in (5 if detailed else 3):
    var theta:=TAU*petal/(5. if detailed else 3.)
    var ray:=Vector3(cos(theta),0,sin(theta))*.037
    c.leaf(star,star+ray*.52+Vector3.UP*.018,star+ray,.0105,"MAT_Tomato_blossom",Color("e6bb58"))
   c.egg(star+Vector3.UP*.011,Vector3(.021,.025,.021),"MAT_Tomato_blossom_heart",Color("c09143"),Basis.IDENTITY,7)
   continue
  if stage==2:
   if j<1 or j==4:continue
   var p:=b+direction*.044-Vector3.UP*.043
   c.rod(b,p,.004,"MAT_Tomato_stems",stem,.003,7)
   c.egg(p,Vector3(.086,.091,.085),"MAT_Produce_Tomato_set",Color("7c9b51"),Basis.IDENTITY,12 if detailed else 7)
   c.leaf(p+Vector3.UP*.034,p+direction*.027+Vector3.UP*.052,p+direction*.045+Vector3.UP*.034,.010,"MAT_Tomato_calyx",green)
   continue
  var q:=b+direction*.04-Vector3.UP*.078
  c.rod(b,q,.004,"MAT_Tomato_stems",stem,.003)
  c.egg(q,Vector3(.205,.185,.20)*(1.45 if giant else 1.),"MAT_Produce_Tomato_"+str(j%2),Color("d75e47") if j%2 else Color("c94b3e"),Basis.IDENTITY,20 if detailed else 10)
  c.egg(q+Vector3(-.035,.056,-.025),Vector3(.065,.024,.062),"MAT_Produce_Tomato_shoulder",Color("e37b58"),Basis.IDENTITY,12)
  for k in 5:
   var tip:=Vector3(cos(k*TAU/5.),.1,sin(k*TAU/5.))*.072
   var top:=q+Vector3.UP*.076
   c.leaf(top,top+tip*.5+Vector3.UP*.018,top+tip,.011,"MAT_Tomato_calyx",green)

# Each row reuses a rounded outward-facing cap. Its rim sits inside the
# tapered cob; the buried back of a sphere would never be visible.
static func _corn_kernel(row: int) -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var height:=.012+row*.0196
 var radius:=lerpf(.054,.042,height/.24)
 for band in 2:
  var width:=1.0 if band==0 else .72
  for corner in 8:
   var angle:=corner*TAU/8.
   var uv:=Vector2(cos(angle),sin(angle))
   var point:=uv*width
   var arc:=point.x*.272
   var radial:=radius+(-.0045 if band==0 else .006)
   st.set_normal(Vector3(uv.x*.85,uv.y+.05,.20 if band==0 else .96).normalized())
   st.set_uv(point*.5+Vector2(.5,.5))
   st.add_vertex(Vector3(sin(arc)*radial,height+point.y*.0105,cos(arc)*radial))
 st.set_normal(Vector3(0,.05,1).normalized())
 st.set_uv(Vector2(.5,.5))
 st.add_vertex(Vector3(0,height,radius+.009))
 for corner in 8:
  var next:=(corner+1)%8
  for index in [corner,8+corner,next,next,8+corner,8+next,16,8+next,8+corner]:
   st.add_index(index)
 return st.commit()

static func _corn(c,detailed: bool,giant: bool=false,stage: int=3):
 var ear_size:=1.40 if giant and stage==3 else 1.
 var stem=Color("688848");var green=Color("56834a");var husk=Color("91a750")
 var kernels: Array[ArrayMesh]=[]
 var gold:=[Color("e9c554"),Color("f0cf64"),Color("dab34a")]
 if detailed and stage==3:
  for row in 12:kernels.append(_corn_kernel(row))
 var stalk_height:=.80 if stage==1 else 1.0
 c.rod(Vector3.ZERO,Vector3(0,stalk_height,0),.019,"MAT_Corn_stem",stem,.009,12)
 for j in (5 if stage==1 else 7):
  # Fan the middle blades away from the ears instead of cutting through them.
  var sweep:=.84 if j in [2,3] else -.82 if j in [4,5] else .18*sin(j*1.7)
  var direction:=Vector3(-1. if j%2 else 1.,0,0).rotated(Vector3.UP,sweep)
  var a:=Vector3(0,.14+j*.12,0)
  c.leaf(a,a+direction*.20+Vector3.UP*.21,a+direction*.37+Vector3.UP*.07,.055 if j<4 else .038,"MAT_Corn_blade",green)
 # Vegetative plants have leaf silhouettes only. The game still owns its original growth thresholds.
 if stage==1:return
 for index in 2:
  var side:=-1. if index else 1.
  var origin:=Vector3(side*.077*ear_size,.42+index*.24,0)
  var lean:=Basis(Vector3.FORWARD,side*.30)
  var ear:=lean.scaled_local(Vector3.ONE*ear_size)
  c.rod(Vector3(0,origin.y-.08,0),origin,.010,"MAT_Corn_stem",stem,.007)
  if stage==2:
   # Silking: a narrow closed green ear, rather than a miniature ripe cob painted green.
   c.rod(origin,origin+ear*Vector3.UP*.20,.040,"MAT_Corn_closed_ear",Color("719452"),.013,10)
   for face in [-1.,1.]:
    var center:=origin+ear*Vector3(side*.018,.098,face*.045)
    var point:=origin+ear*Vector3(0,.219,face*.013)
    c.leaf(origin+ear*Vector3(0,.013,face*.019),center,point,.024,"MAT_Corn_young_husk",Color("98ad65"))
   for k in 3:
    var crown:=origin+ear*Vector3(sin(2.4*k)*.019,.235+.008*k,cos(k*2.4)*.019)
    c.rod(origin+ear*Vector3.UP*.191,crown,.0014,"MAT_Corn_fresh_silk",Color("dbc381"),.0007,5)
   continue
  # The distant silhouette includes the raised grains, but no individual caps.
  var shell:=0. if detailed else .007
  c.rod(origin,origin+ear*Vector3.UP*.24,(.054+shell)*ear_size,"MAT_Produce_Corn_cob",Color("d7b24b"),(.042+shell)*ear_size,12)
  for row in kernels.size():
   for column in 12:
    var angle:=column*TAU/12.
    var shade:=(column+row)%3
    c.add(kernels[row],Transform3D(ear*Basis(Vector3.UP,angle),origin),"MAT_Produce_Corn_kernels_"+str(shade),gold[shade])
  for face in [-1.,1.]:
   var mid:=origin+ear*Vector3(side*.015,.092,face*.098)
   var tip:=origin+ear*Vector3(side*.018,.165,face*.084)
   c.leaf(origin,mid,tip,.034*ear_size,"MAT_Corn_husk",husk)
  for k in 4:
   var tip:=origin+ear*Vector3(sin(k*2.4)*.035,.281+k*.008,cos(k*2.4)*.025)
   c.rod(origin+ear*Vector3.UP*.23,tip,.0015*ear_size,"MAT_Corn_silk",Color("b29861"),.0006*ear_size,5)
 for k in 5:
  var a=Vector3(0,.96,0);var d=Vector3(cos(k*2.4)*.052,.13+sin(k)*.02,sin(k*2.4)*.052)
  c.rod(a,a+d,.003 if detailed else .005,"MAT_Corn_tassel",Color("c0ad70"),.001)
  if detailed:
   for j in 4:c.egg(a+d*(.3+j*.15),Vector3(.012,.027,.012),"MAT_Corn_tassel",Color("c0ad70"),Basis.IDENTITY,8)
