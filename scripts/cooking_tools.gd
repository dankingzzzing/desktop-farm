extends RefCounted

const Methods := preload("res://scripts/cooking_methods.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const CENTER := Vector3(-.85,.30,.46)
const TRAY := Vector3(2.72,.26,.68)
const IRON := Color("394a4a")
const STEEL := Color("66726d")
const WOOD := Color("946442")
const BRASS := Color("d3ae71")
const BAMBOO := Color("dbb575")

var table: Worktop
var mode: String
var tool: Node3D
var moving: Node3D
var food: Node3D
var tray: Node3D
var spoon: Node3D
var coil: MeshInstance3D
var liquid: MeshInstance3D
var bubbles: Array[MeshInstance3D]=[]
var steam: Array[MeshInstance3D]=[]
var ingredients: Array[Node3D]=[]
var coatings: Array[Dictionary]=[]
var steaks: Node3D
var _action_motion: Tween
var _last_heat_mark := -1

func _init(worktop: Worktop,method: String,recipe: String,items: Array) -> void:
 table=worktop
 mode=method
 tool=table.holder(CENTER)
 tray=table.board(TRAY,Vector2(2.28,1.59))
 food=table.holder(TRAY+Vector3.UP*.09)
 for i in items.size():
  var id: String=items[i]
  var piece: Node3D
  if id=="beef" and (recipe in ["pepper_steak","roast_beef"] or mode=="pan"):
   piece=steak_piece(table)
   steaks=piece
  elif id=="fish" and mode in ["steam","fry"]:piece=fish_piece(table,mode,false)
  else:piece=table.garnish(id,i)
  piece.reparent(food,false)
  piece.position=portion_position(i,items.size(),.63)
  if piece==steaks:piece.position.y=.112
  ingredients.append(piece)
 for mesh: MeshInstance3D in food.find_children("*","MeshInstance3D",true,false):
  var paint:=mesh.material_override as StandardMaterial3D
  if paint==null:continue
  paint=paint.duplicate()
  mesh.material_override=paint
  coatings.append({"paint":paint,"raw":paint.albedo_color})
 if mode!="mix":_burner()
 match mode:
  "steam":_steamer()
  "pan":_griddle()
  "oven":_oven()
  "pot":_pot()
  "fry":_fryer()
  "wok":_wok()
  "mix":_bowl()
 for i in 6:
  var puff:=table.orb(tool,Vector3.ZERO,Vector3(.14,.12,.14),Color("f1e9d6"))
  puff.hide()
  steam.append(puff)

static func portion_position(index: int,count: int,radius: float) -> Vector3:
 if count==1:return Vector3.ZERO
 var heading:=TAU*float(index)/count+PI*.35
 return Vector3(cos(heading)*radius,0,sin(heading)*radius*.81)

func _burner() -> void:
 table.box(tool,Vector3(0,-.052,0),Vector3(3.30,.27,2.48),Color("354845"),.46)
 table.box(tool,Vector3(0,.085,0),Vector3(3.16,.063,2.40),Color("65716a"),.40,.18)
 for x in [-1.37,1.37]:
  table.box(tool,Vector3(x,.125,0),Vector3(.072,.068,2.12),IRON)
 var ring:=TorusMesh.new()
 ring.inner_radius=.83;ring.outer_radius=.92;ring.rings=36;ring.ring_segments=7
 coil=table._mesh(tool,ring,Vector3(0,.13,0),Color("603c34"),.46,.21)
 coil.material_override=coil.material_override.duplicate()
 table.orb(tool,Vector3(.94,.04,1.245),Vector3(.107,.084,.052),BRASS,.30)

func _griddle() -> void:
 table.vessel(CENTER+Vector3.UP*.145,1.31,Color("344240"),false,Color("444943"))
 for i in 7:
  table.box(tool,Vector3((i-3)*.15,.215,0),Vector3(.025,.021,1.83-absf(i-3)*.152),Color("5b6056"))
 table.box(tool,Vector3(1.27,.265,.12),Vector3(.76,.105,.20),STEEL)
 table.box(tool,Vector3(1.75,.28,.12),Vector3(.79,.147,.247),WOOD,.47)
 _utensil(Vector3(1.63,.29,1.05),false)

func _wok() -> void:
 var wok:=table.vessel(CENTER+Vector3.UP*.14,1.41,Color("3c5350"),true,Color("3c4742"))
 wok.scale.y=1.40
 table.box(tool,Vector3(-1.59,.45,-.06),Vector3(.66,.12,.25),STEEL)
 table.box(tool,Vector3(1.54,.52,.38),Vector3(.64,.095,.16),STEEL).rotation.y=-.20
 table.box(tool,Vector3(1.94,.59,.46),Vector3(.65,.14,.21),WOOD,.49).rotation.y=-.20
 _utensil(Vector3(1.27,.49,1.10),false)

func _pot() -> void:
 var pot:=table.vessel(CENTER+Vector3.UP*.145,1.20,Color("b57e57"),true,IRON)
 pot.scale.y=2.0
 _handles(tool,.48,1.28,BRASS)
 liquid=table.cylinder(tool,Vector3(0,.40,0),.995,.995,.021,Color("a87845"),.23)
 _bubbles(.43)
 _utensil(Vector3(1.17,.61,.89),true)

func _bowl() -> void:
 var bowl:=table.vessel(CENTER,1.41,Color("688b81"),true)
 bowl.scale.y=1.32
 _utensil(Vector3(1.14,.41,1.09),true)

func _steamer() -> void:
 var vat:=table.vessel(CENTER+Vector3.UP*.12,1.19,IRON,true,Color("566c66"))
 vat.scale.y=1.32
 table.cylinder(tool,Vector3(0,.46,0),1.23,1.19,.182,BAMBOO,.65)
 for i in 11:
  var x: float=(i-5)*.183
  var half:=sqrt(1.08*1.08-x*x)
  table.box(tool,Vector3(x,.555,0),Vector3(.121,.015,half*2.),Color("a78250"))
 _handles(tool,.53,1.32,WOOD)
 moving=table.holder(Vector3(0,.58,-1.06),tool)
 table.cylinder(moving,Vector3(0,.092,1.06),1.18,1.25,.172,BAMBOO,.60)
 for index in 3:
  table.cylinder(moving,Vector3(0,.183+index*.017,1.06),1.03-index*.16,1.03-index*.16,.021,BAMBOO.darkened(.12),.66)
 table.box(moving,Vector3(0,.245,1.06),Vector3(.49,.093,.16),WOOD)
 moving.rotation.x=-1.18

func _oven() -> void:
 var brick:=Color("98664e")
 table.camera.look_at_from_position(Vector3(0,3.52,6.48),Vector3(0,.30,.12))
 for side in [-1,1]:
  table.box(tool,Vector3(side*1.18,.61,-.25),Vector3(.27,1.10,1.72),brick)
 table.box(tool,Vector3(0,.59,-1.05),Vector3(2.38,1.11,.20),brick.darkened(.20))
 table.box(tool,Vector3(0,1.14,-.23),Vector3(2.62,.168,1.81),brick.lightened(.17))
 for i in 8:
  var head:=Vector3((i-3.5)*.343,1.228,-.15)
  table.box(tool,head,Vector3(.331,.019,1.65),brick.lightened(.17+.055*sin(i*2.8)))
 table.box(tool,Vector3(0,.19,-.14),Vector3(2.20,.074,1.72),IRON)
 for i in 6:
  table.box(tool,Vector3((i-2.5)*.33,.249,-.22),Vector3(.053,.026,1.39),STEEL)
 table.box(tool,Vector3(0,.309,-.18),Vector3(1.92,.043,1.45),Color("624e3f"))
 var glow:=OmniLight3D.new()
 glow.light_color=Color("ffab63")
 glow.light_energy=.67
 glow.omni_range=1.62
 tool.add_child(glow)
 glow.position=Vector3(0,.79,.08)
 moving=table.holder(Vector3(0,.27,.67),tool)
 table.box(moving,Vector3(0,.421,0),Vector3(2.13,.85,.085),Color("434343"),.45)
 table.box(moving,Vector3(0,.445,.051),Vector3(1.72,.54,.026),Color("45403b"),.28)
 table.box(moving,Vector3(0,.73,.115),Vector3(1.68,.074,.136),BRASS,.36)
 moving.rotation.x=1.39

func _fryer() -> void:
 var pot:=table.vessel(CENTER+Vector3.UP*.14,1.26,Color("697977"),true,IRON)
 pot.scale.y=1.55
 _handles(tool,.47,1.30,STEEL)
 liquid=table.cylinder(tool,Vector3(0,.329,0),1.00,1.00,.019,Color("bf9346"),.26)
 _bubbles(.36)
 moving=table.holder(Vector3(0,.58,0),tool)
 for i in 9:
  var row: float=(i-4)*.206
  table.box(moving,Vector3(row,.016,0),Vector3(.027,.032,1.53),STEEL,.41,.28)
  table.box(moving,Vector3(0,.016,row*.83),Vector3(1.76,.031,.026),STEEL,.41,.28)
 for side in [-1,1]:
  table.box(moving,Vector3(side*.95,.17,0),Vector3(.045,.055,1.62),BRASS)
  table.box(moving,Vector3(0,.17,side*.81),Vector3(1.94,.055,.045),BRASS)
  for i in 7:
   table.box(moving,Vector3((i-3)*.29,.08,side*.81),Vector3(.023,.18,.026),STEEL)
 table.box(moving,Vector3(1.30,.17,0),Vector3(.66,.059,.11),STEEL)
 table.box(moving,Vector3(1.67,.19,0),Vector3(.58,.12,.21),WOOD)

func _handles(parent: Node3D,height: float,span: float,tint: Color) -> void:
 for side in [-1,1]:
  for z in [-.18,.18]:table.box(parent,Vector3(side*span,height,z),Vector3(.28,.081,.078),tint)
  table.box(parent,Vector3(side*(span+.137),height,0),Vector3(.068,.080,.41),tint)

func _utensil(at: Vector3,round_head: bool) -> void:
 spoon=table.holder(at,tool)
 spoon.rotation.y=-.36
 table.box(spoon,Vector3(.562,.035,0),Vector3(.85,.075,.098),WOOD)
 if round_head:table.orb(spoon,Vector3(0,.023,0),Vector3(.275,.059,.208),STEEL,.39)
 else:
  table.box(spoon,Vector3(0,.025,0),Vector3(.44,.062,.21),STEEL,.37,.25)
  for i in 3:table.box(spoon,Vector3(-.11+i*.10,.058,0),Vector3(.033,.010,.126),IRON)

func _bubbles(height: float) -> void:
 for i in 12:
  var point:=portion_position(i,12,.58+(i%3)*.11)+Vector3.UP*height
  var mote:=table.orb(tool,point,Vector3(.09,.025,.09),Color("e5bc77"),.28)
  bubbles.append(mote)

func food_center() -> Vector3:
 var at:=CENTER+Vector3.UP*.23
 match mode:
  "wok":at.y+=.07
  "steam":at.y+=.34
  "pot":at.y+=.16
  "oven":at+=Vector3(0,.10,-.50)
  "fry":at.y=CENTER.y+moving.position.y+.04
  "mix":at.y-=.15
 return at

func home_food() -> void:
 food.position=food_center()
 var spread:=.49 if steaks else .56
 for i in ingredients.size():
  var where:=portion_position(i,ingredients.size(),spread)
  if ingredients[i]==steaks:where=Vector3(-.22,.112,-.06)
  elif steaks:where=Vector3(.74,0,.23)
  ingredients[i].position=where

func active_spot() -> Vector3:
 return tool.to_global(Vector3(0,.45,.48))

func animate_action(current: Methods) -> void:
 if _action_motion and _action_motion.is_running():_action_motion.kill()
 _action_motion=table.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 match mode:
  "steam":_action_motion.tween_property(moving,"rotation:x",0. if current.covered else -1.18,.24)
  "oven":_action_motion.tween_property(moving,"rotation:x",0. if current.covered else 1.39,.29)
  "fry":
   var base:=.28 if current.dipped else .58
   _action_motion.tween_property(moving,"position:y",base,.27)
   _action_motion.parallel().tween_property(food,"position:y",CENTER.y+base+.04,.27)
  "pan":
   var flip:=steaks if steaks else food
   var base:=flip.position.y
   _action_motion.tween_property(flip,"position:y",base+.40,.13)
   _action_motion.parallel().tween_property(flip,"rotation:x",float(current.side)*PI if steaks else TAU,.26)
   if spoon:
    var rest:=spoon.position
    _action_motion.parallel().tween_property(spoon,"position",Vector3(.54,.47,.35),.14)
    _action_motion.tween_property(spoon,"position",rest,.13)
   _action_motion.tween_property(flip,"position:y",base,.11)
   if not steaks:_action_motion.tween_callback(func():flip.rotation.x=0.)
  _:
   var rest:=spoon.position
   _action_motion.tween_property(spoon,"position",Vector3(.37,.57,.45),.13)
   _action_motion.parallel().tween_property(food,"rotation:y",food.rotation.y+.60,.31)
   if mode=="wok":
    var base:=food_center().y
    _action_motion.parallel().tween_property(food,"position:y",base+.38,.12)
    _action_motion.tween_property(food,"position:y",base,.15)
   _action_motion.parallel().tween_property(spoon,"position",rest,.16)

func update(current: Methods) -> void:
 if coil:
  var embers:=coil.material_override as StandardMaterial3D
  embers.emission_enabled=current.power>.02
  embers.emission=Color("e88944")
  embers.emission_energy_multiplier=current.power*.72
 var time:=current.clock
 for i in steam.size():
  var puff:=steam[i]
  puff.visible=current.loaded and mode!="mix" and current.temperature>current.band.x and (mode!="fry" or current.dipped)
  if not puff.visible:continue
  var passing:=fposmod(time*.90+i*.24,1.)
  puff.position=Vector3(cos(i*2.2)*.58+passing*.14,.54+passing*.84,sin(i*1.7)*.51)
  puff.scale=Vector3.ONE*(.067+sin(passing*PI)*.082)
 for i in bubbles.size():
  var mote:=bubbles[i]
  mote.visible=current.loaded and current.temperature>current.band.x-7. and (mode!="fry" or current.dipped) and current.water>.05
  mote.scale=Vector3(.09,.031,.09)*(.63+.39*sin(time*(4.8+(i%4)*.7)+i*1.7))
 if liquid and mode=="pot":
  liquid.visible=current.water>.05
  liquid.scale.x=lerpf(.74,1.02,current.water)
  liquid.scale.z=liquid.scale.x
 var browning:=maxf(current.cooked.x,current.cooked.y)
 var mark:=roundi((browning+current.scorch)*22.)
 if mark==_last_heat_mark:return
 _last_heat_mark=mark
 var toast:=clampf(browning*.55+current.scorch*.47,0.,.88)
 for entry in coatings:
  var raw: Color=entry["raw"]
  entry["paint"].albedo_color=raw.lerp(Color("754731") if current.scorch<.5 else Color("473327"),toast)
 if steaks:
  steaks.get_node("FaceA").visible=current.cooked.x>.37
  steaks.get_node("FaceB").visible=current.cooked.y>.37

static func steak_piece(table: Worktop) -> Node3D:
 var piece:=table.holder(Vector3.ZERO)
 table._mesh(piece,_steak_cut(),Vector3.ZERO,Color("a95042"),.50)
 for i in 7:
  var at:=Vector3(-.36+i*.111,.012,.246+sin(i*.57)*.043)
  table.orb(piece,at,Vector3(.102,.083,.064),Color("e2b790"),.52)
 for i in 3:
  table.orb(piece,Vector3(.27-i*.22,.115,-.128+sin(i*.8)*.077),Vector3(.087,.005,.011),Color("db9d84")).rotation.y=.43+i*.16
 for side in [-1,1]:
  var face:=table.holder(Vector3.ZERO,piece)
  face.name="FaceA" if side==1 else "FaceB"
  for i in 5:
   var y: float=side*.118
   table.box(face,Vector3((i-2)*.166,y,0),Vector3(.036,.012,.43-absf(i-2)*.023),Color("5d352b"),.61).rotation.y=-.31
  face.hide()
 return piece

static func _steak_cut() -> ArrayMesh:
 var skin:=SurfaceTool.new()
 skin.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 26:
  var first:=TAU*i/26.
  var second:=TAU*(i+1)/26.
  var a:=_steak_edge(first)
  var b:=_steak_edge(second)
  var upper_a:=a*.90+Vector3.UP*.112
  var upper_b:=b*.90+Vector3.UP*.112
  var lower_a:=a*.91-Vector3.UP*.104
  var lower_b:=b*.91-Vector3.UP*.104
  for vertex in [Vector3.UP*.112,upper_a,upper_b,lower_a,Vector3.DOWN*.104,lower_b,upper_a,lower_a,upper_b,upper_b,lower_a,lower_b]:
   skin.add_vertex(vertex)
 skin.generate_normals()
 return skin.commit()

static func _steak_edge(angle: float) -> Vector3:
 var curve:=1.+.14*sin(angle*3.+.42)+.055*sin(angle*5.)
 return Vector3(.58*cos(angle)*curve,0.,.34*sin(angle)*curve)

static func fish_piece(table: Worktop,method: String,ready: bool) -> Node3D:
 var piece:=table.holder(Vector3.ZERO)
 if method=="steam":
  var skin:=Color("a6aaa0") if ready else Color("8aa0a1")
  table.orb(piece,Vector3(.03,.112,0),Vector3(.48,.124,.222),skin,.43)
  table.orb(piece,Vector3(.16,.115,0),Vector3(.39,.108,.196),skin.lightened(.14),.38)
  for side in [-1,1]:
   var tail:=table.orb(piece,Vector3(-.465,.096,.076*side),Vector3(.184,.045,.068),skin.darkened(.16),.49)
   tail.rotation.y=side*.49
  table.orb(piece,Vector3(.343,.205,.021),Vector3(.027,.012,.031),Color("363f37"))
  for i in 3:
   var dish_mark:=table.box(piece,Vector3(-.17+i*.118,.227,0),Vector3(.025,.009,.169),skin.darkened(.19))
   dish_mark.rotation.y=-.43
   if ready:table.herb(piece,Vector3(-.12+i*.13,.236,.033*(i-1)),i*.69,.37)
 else:
  var crust:=Color("c17b36") if ready else Color("e3bb80")
  for group in 2:
   var at:=Vector3(.09*group-.03,.106,(group-.5)*.28)
   table.orb(piece,at,Vector3(.369,.11,.134),crust,.67).rotation.y=-.28+.43*group
   for grain in 10:
    var x: float=-.255+(grain%5)*.109
    var z: float=(grain/5.-.5)*.093
    var tone:=crust.lightened(.07+.11*sin(grain*1.52))
    table.orb(piece,at+Vector3(x,.087,z),Vector3(.037,.019,.036),tone,.72)
 return piece

static func serve(table: Worktop,at: Vector3,method: String) -> void:
 match method:
  "steam":
   table.vessel(at,1.58,BAMBOO,false,Color("ba935e"))
   for i in 11:
    var x: float=(i-5)*.221
    table.box(table.world,at+Vector3(x,.069,0),Vector3(.187,.018,sqrt(1.27*1.27-x*x)*2.),BAMBOO.darkened(.12+(i%3)*.03))
  "oven","fry":
   var tint:=Color("718991") if method=="oven" else Color("ae8b5c")
   table.box(table.world,at+Vector3.UP*.029,Vector3(2.95,.067,2.35),tint)
   table.box(table.world,at+Vector3.UP*.071,Vector3(2.73,.029,2.14),Color("e8d9be"))
   for side in [-1,1]:
    table.box(table.world,at+Vector3(side*1.443,.148,0),Vector3(.094,.27,2.37),tint)
    table.box(table.world,at+Vector3(0,.148,side*1.147),Vector3(2.91,.27,.093),tint)
    if method=="fry":
     for i in 12:table.box(table.world,at+Vector3((i-5.5)*.229,.23,side*1.15),Vector3(.043,.143,.105),BRASS)
  "pan":table.vessel(at,1.66,Color("7f8f84")).scale.z=.77
  "pot":
   table.vessel(at,1.52,Color("8b9e83"),true)
   table.cylinder(table.world,at+Vector3.UP*.097,1.05,1.05,.018,Color("cf9a57"),.30)
  _:table.vessel(at,1.61,Color("72958a"),method=="mix")
