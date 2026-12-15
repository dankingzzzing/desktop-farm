extends RefCounted

const Methods := preload("res://scripts/cooking_methods.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const Contact := preload("res://scripts/model_contact.gd")
const PAN := preload("res://assets/workbench/pan_a.glb")
const POT := preload("res://assets/workbench/pot_a.glb")
const BOWL := preload("res://assets/workbench/bowl.glb")
const PLATE := preload("res://assets/workbench/plate.glb")
const CENTER := Vector3(-.85,.30,.46)
const TRAY := Vector3(2.94,.26,.61)
const OVEN_FRONT := 1.07
const OVEN_BACK := -.23
const OVEN_TRAY_Y := .333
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
var oven_tray: Node3D
var spoon: Node3D
var coil: MeshInstance3D
var liquid: MeshInstance3D
var bubbles: Array[MeshInstance3D]=[]
var steam: Array[MeshInstance3D]=[]
var ingredients: Array[Node3D]=[]
var prep_spots: Array[Vector3]=[]
var meal_spots: Array[Vector3]=[]
var installed: Dictionary={}
var coatings: Array[Dictionary]=[]
var steaks: Node3D
var _action_motion: Tween
var _last_heat_mark := -1

func _init(worktop: Worktop,method: String,recipe: String,items: Array,showcase: bool=false) -> void:
 table=worktop
 mode=method
 tool=table.holder(CENTER)
 if mode not in ["mix","oven"]:_burner()
 match mode:
  "steam":_steamer()
  "pan":_griddle()
  "oven":_oven()
  "pot":_pot()
  "fry":_fryer()
  "wok":_wok()
  "mix":_bowl()
 if showcase:
  if mode=="steam":moving.rotation.x=0.
  if mode=="oven":
   moving.rotation.x=.81
   oven_tray.position.z=OVEN_BACK
  return
 if mode=="oven":table.camera.look_at_from_position(Vector3(0,3.52,6.48),Vector3(0,.32,.24))
 tray=table.board(TRAY,Vector2(2.54,2.04))
 food=table.holder(food_center())
 for i in items.size():
  var id: String=items[i]
  var piece: Node3D
  if id=="beef" and (recipe in ["pepper_steak","roast_beef"] or mode=="pan"):
   piece=steak_piece(table)
   steaks=piece
  elif id=="fish" and mode in ["steam","fry"]:piece=fish_piece(table,mode,false)
  else:piece=table.garnish(id,i)
  var size_factor:=.70 if items.size()<=3 else .57
  if mode=="steam":size_factor=minf(.64,size_factor)
  if mode=="mix" and items.size()>3:size_factor=.48
  var extents:=Contact.bounds(piece)
  piece.scale=Vector3.ONE*size_factor
  var prep:=_portion_slot(i,items.size(),1.25)
  prep.y=.078-extents.position.y*size_factor
  piece.reparent(tray,false)
  piece.position=prep
  prep_spots.append(prep)
  var meal:=_portion_slot(i,items.size(),.80 if mode in ["oven","fry","mix"] else 1.)
  if mode=="oven":meal.z*=.65
  meal.y=.006-extents.position.y*size_factor
  meal_spots.append(meal)
  ingredients.append(piece)
 for mesh: MeshInstance3D in tray.find_children("*","MeshInstance3D",true,false):
  if not _is_food_mesh(mesh):continue
  var paint:=mesh.material_override as StandardMaterial3D
  if paint==null:continue
  paint=paint.duplicate()
  mesh.material_override=paint
  coatings.append({"mesh":mesh,"paint":paint,"raw":paint.albedo_color})
 for i in 6:
  var puff:=table.orb(tool,Vector3.ZERO,Vector3(.14,.12,.14),Color("f1e9d6"))
  var vapor:=puff.material_override.duplicate() as StandardMaterial3D
  vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  puff.material_override=vapor
  puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  puff.hide()
  steam.append(puff)

func _is_food_mesh(mesh: MeshInstance3D) -> bool:
 for piece in ingredients:
  if piece.is_ancestor_of(mesh):return true
 return false

func _portion_slot(index: int,count: int,factor: float) -> Vector3:
 if count<=3:return portion_position(index,count,.58*factor)
 @warning_ignore("integer_division")
 var row:=index/2
 var rows:=ceili(count*.5)
 return Vector3((index%2-.5)*.82,0.,(row-(rows-1)*.5)*.55)*factor

static func portion_position(index: int,count: int,radius: float) -> Vector3:
 if count==1:return Vector3.ZERO
 var heading:=TAU*float(index)/count+PI*.35
 return Vector3(cos(heading)*radius,0,sin(heading)*radius*.81)

func _burner() -> void:
 table.box(tool,Vector3(0,-.045,0),Vector3(3.30,.19,2.48),Color("354845"),.46)
 table.box(tool,Vector3(0,.081,0),Vector3(3.16,.062,2.40),Color("65716a"),.40,.18)
 for x in [-1.37,1.37]:
  table.box(tool,Vector3(x,.125,0),Vector3(.072,.068,2.12),IRON)
 var ring:=TorusMesh.new()
 ring.inner_radius=.83;ring.outer_radius=.92;ring.rings=36;ring.ring_segments=7
 coil=table._mesh(tool,ring,Vector3(0,.13,0),Color("603c34"),.46,.21)
 coil.material_override=coil.material_override.duplicate()
 for i in 3:
  var angle:=TAU*i/3.
  var stand:=Vector3(cos(angle)*.68,.132,sin(angle)*.68)
  table.box(tool,stand,Vector3(.48,.025,.086),IRON).rotation.y=-angle
 table.orb(tool,Vector3(.94,.04,1.245),Vector3(.107,.084,.052),BRASS,.30)

func _griddle() -> void:
 table.asset(PAN,tool,Vector3.UP*.146,Vector3(2.61,1.03,2.61),PI*.5)
 _utensil(Vector3(1.36,-.07,1.37),false)

func _vessel(height: float,radius: float,rim: Color,deep: bool,liner: Color) -> Node3D:
 var vessel:=table.vessel(Vector3.ZERO,radius,rim,deep,liner)
 vessel.reparent(tool,false)
 vessel.position.y=height
 return vessel

func _wok() -> void:
 var wok:=_vessel(.124,1.41,Color("3c5350"),true,Color("3c4742"))
 wok.scale.y=1.40
 table.box(tool,Vector3(-1.59,.45,-.06),Vector3(.66,.12,.25),STEEL)
 table.box(tool,Vector3(1.54,.52,.38),Vector3(.64,.095,.16),STEEL).rotation.y=-.20
 table.box(tool,Vector3(1.94,.59,.46),Vector3(.65,.14,.21),WOOD,.49).rotation.y=-.20
 _utensil(Vector3(1.31,-.07,1.38),false)

func _pot() -> void:
 table.asset(POT,tool,Vector3.UP*.146,Vector3(2.53,1.34,2.53))
 liquid=table.cylinder(tool,Vector3(0,.436,0),.920,.920,.018,Color("a87845"),.23)
 _bubbles(.46)
 _utensil(Vector3(1.34,-.07,1.41),true)

func _bowl() -> void:
 table.asset(BOWL,tool,Vector3.DOWN*.139,Vector3(3.44,1.45,3.44))
 _utensil(Vector3(1.30,-.07,1.12),true)

func _steamer() -> void:
 _vessel(.124,1.20,IRON,true,Color("566c66"))
 table.cylinder(tool,Vector3(0,.459,0),1.16,1.19,.032,BAMBOO,.65)
 _vessel(.438,1.23,BAMBOO,true,Color("aa854d"))
 for i in 11:
  var x: float=(i-5)*.183
  var half:=sqrt(1.08*1.08-x*x)
  table.box(tool,Vector3(x,.511,0),Vector3(.121,.015,half*2.),Color("a78250"))
 _handles(tool,.53,1.32,WOOD)
 moving=table.holder(Vector3(0,.766,-1.06),tool)
 table.cylinder(moving,Vector3(0,.092,1.06),1.18,1.25,.172,BAMBOO,.60)
 for index in 3:
  table.cylinder(moving,Vector3(0,.183+index*.017,1.06),1.03-index*.16,1.03-index*.16,.021,BAMBOO.darkened(.12),.66)
 table.box(moving,Vector3(0,.245,1.06),Vector3(.49,.093,.16),WOOD)
 moving.rotation.x=-1.18

func _oven() -> void:
 var brick:=Color("98664e")
 table.box(tool,Vector3(0,-.02,-.21),Vector3(2.64,.24,1.89),brick.darkened(.27))
 for side in [-1,1]:
  table.box(tool,Vector3(side*1.18,.61,-.25),Vector3(.27,1.10,1.72),brick)
 table.box(tool,Vector3(0,.59,-1.05),Vector3(2.38,1.11,.20),brick.darkened(.20))
 table.box(tool,Vector3(0,1.18,-.23),Vector3(2.62,.168,1.81),brick.lightened(.17))
 for i in 8:
  var head:=Vector3((i-3.5)*.343,1.269,-.15)
  table.box(tool,head,Vector3(.331,.019,1.65),brick.lightened(.17+.055*sin(i*2.8)))
 table.box(tool,Vector3(0,.19,-.14),Vector3(2.20,.074,1.72),IRON)
 for i in 6:
  table.box(tool,Vector3((i-2.5)*.33,.267,-.21),Vector3(.053,.07,1.61),STEEL)
 oven_tray=table.holder(Vector3(0,OVEN_TRAY_Y,OVEN_FRONT),tool)
 table.box(oven_tray,Vector3.ZERO,Vector3(1.91,.048,1.29),Color("624e3f"))
 for sign_value in [-1,1]:
  table.box(oven_tray,Vector3(sign_value*.94,.033,0),Vector3(.043,.058,1.31),STEEL)
  table.box(oven_tray,Vector3(0,.033,sign_value*.625),Vector3(1.89,.058,.046),STEEL)
 var glow:=OmniLight3D.new()
 glow.light_color=Color("ffab63")
 glow.light_energy=.67
 glow.omni_range=1.62
 tool.add_child(glow)
 glow.position=Vector3(0,.79,.08)
 moving=table.holder(Vector3(0,.236,.67),tool)
 table.box(moving,Vector3(0,.421,0),Vector3(2.13,.85,.085),Color("434343"),.45)
 table.box(moving,Vector3(0,.445,.051),Vector3(1.72,.54,.026),Color("45403b"),.28)
 table.box(moving,Vector3(0,.73,.115),Vector3(1.68,.074,.136),BRASS,.36)
 moving.rotation.x=PI*.5

func _fryer() -> void:
 table.asset(POT,tool,Vector3.UP*.146,Vector3(2.52,1.02,2.52))
 _handles(tool,.47,1.30,STEEL)
 liquid=table.cylinder(tool,Vector3(0,.337,0),.927,.927,.019,Color("bf9346"),.26)
 _bubbles(.357)
 moving=table.holder(Vector3(0,.61,0),tool)
 for i in 9:
  var row: float=(i-4)*.184
  var length:=sqrt(.83*.83-row*row)*2.
  table.box(moving,Vector3(row,.016,0),Vector3(.027,.032,length),STEEL,.41,.28)
  table.box(moving,Vector3(0,.016,row),Vector3(length,.031,.026),STEEL,.41,.28)
 for i in 20:
  var angle:=TAU*i/20.
  var post:=table.box(moving,Vector3(cos(angle)*.87,.10,sin(angle)*.87),Vector3(.028,.19,.028),STEEL,.41,.28)
  post.rotation=Vector3(sin(angle)*.45,0.,-cos(angle)*.45)
 var edge:=TorusMesh.new()
 edge.inner_radius=.895
 edge.outer_radius=.934
 edge.rings=32
 edge.ring_segments=8
 table._mesh(moving,edge,Vector3.UP*.186,BRASS,.32,.36)
 table.box(moving,Vector3(.903,.318,0),Vector3(.075,.288,.11),STEEL)
 table.box(moving,Vector3(1.27,.449,0),Vector3(.72,.061,.104),STEEL)
 table.box(moving,Vector3(1.77,.45,0),Vector3(.56,.111,.197),WOOD)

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
 var at:=CENTER
 match mode:
  "pan":at.y+=.199
  "wok":at.y+=.209
  "steam":at.y+=.52
  "pot":at.y+=.444
  "oven":at+=Vector3(0,OVEN_TRAY_Y+.025,oven_tray.position.z)
  "fry":at.y+=moving.position.y+.033
  "mix":at.y-=.073
 return at

func place_ingredient(index: int) -> void:
 var piece:=ingredients[index]
 piece.reparent(food,false)
 piece.position=meal_spots[index]
 installed[index]=true

func ingredient_spot(index: int) -> Vector2:
 var piece:=ingredients[index]
 return table.screen(piece.global_position+Vector3.UP*.105)

func accepts_drop(point: Vector2) -> bool:
 var at:=table.surface(point,food.position.y)-food.position
 var zone:=Vector2(.92,.88)
 if mode=="oven":zone=Vector2(.92,.62)
 return Contact.footprint_fits(Vector2(at.x,at.z),Vector2.ZERO,zone,mode=="oven")

func is_moving() -> bool:
 return _action_motion!=null and _action_motion.is_running()

func active_spot() -> Vector3:
 if mode=="oven":return moving.to_global(Vector3(0,.64,.10))
 if mode=="steam":return moving.to_global(Vector3(0,.20,.99))
 if mode=="fry":return moving.to_global(Vector3(1.62,.45,0))
 return tool.to_global(Vector3(0,.45,.48))

func animate_action(current: Methods) -> Tween:
 _action_motion=table.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 match mode:
  "steam":_action_motion.tween_property(moving,"rotation:x",0. if current.covered else -1.18,.24)
  "oven":
   if not current.covered:_action_motion.tween_property(moving,"rotation:x",PI*.5,.27)
   var lane:=OVEN_BACK if current.covered else OVEN_FRONT
   _action_motion.tween_property(oven_tray,"position:z",lane,.26)
   _action_motion.parallel().tween_property(food,"position:z",CENTER.z+lane,.26)
   if current.covered:_action_motion.tween_property(moving,"rotation:x",0.,.27)
  "fry":
   var base:=.248 if current.dipped else .61
   _action_motion.tween_property(moving,"position:y",base,.27)
   _action_motion.parallel().tween_property(food,"position:y",CENTER.y+base+.033,.27)
  "pan":
   var flip:=steaks if steaks and food.is_ancestor_of(steaks) else food
   var base:=flip.position.y
   _action_motion.tween_property(flip,"position:y",base+.40,.13)
   _action_motion.parallel().tween_property(flip,"rotation:x",float(current.side)*PI if steaks else TAU,.26)
   if spoon:
    var rest:=spoon.position
    _action_motion.parallel().tween_property(spoon,"position",Vector3(.52,.58,.35),.19)
    _action_motion.parallel().tween_property(spoon,"rotation:z",.26,.19)
    _action_motion.tween_property(spoon,"position",rest+Vector3.UP*.52,.12)
    _action_motion.tween_property(spoon,"position",rest,.13)
    _action_motion.parallel().tween_property(spoon,"rotation:z",0.,.13)
   _action_motion.tween_property(flip,"position:y",base,.11)
   if flip==food:_action_motion.tween_callback(func():flip.rotation.x=0.)
  _:
   var rest:=spoon.position
   var rim:=.86 if mode=="pot" else .63
   _action_motion.tween_property(spoon,"position:y",rim,.11)
   _action_motion.tween_property(spoon,"position",Vector3(.27,rim,.34),.11)
   _action_motion.tween_property(spoon,"position",Vector3(-.11,rim-.065,-.27),.15)
   _action_motion.parallel().tween_property(spoon,"rotation:y",-1.09,.15)
   _action_motion.parallel().tween_property(food,"rotation:y",food.rotation.y+.44,.22)
   _action_motion.tween_property(spoon,"position",rest+Vector3.UP*(rim-rest.y),.13)
   _action_motion.tween_property(spoon,"position",rest,.12)
   _action_motion.parallel().tween_property(spoon,"rotation:y",-.36,.12)
 return _action_motion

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
  var origin:=.76 if mode in ["pot","steam"] else .54
  var z:=sin(i*1.7)*.51
  if current.covered and mode=="steam":z=.94+.10*sin(i)
  if mode=="oven":z=(.91 if current.covered else 1.14)+.15*sin(i)
  puff.position=Vector3(cos(i*2.2)*.58+passing*.14,origin+passing*.84,z)
  puff.scale=Vector3.ONE*(.041+passing*.142)
  var vapor:=puff.material_override as StandardMaterial3D
  vapor.albedo_color=Color(.98,.94,.86,sin(passing*PI)*.37)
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
  var mesh: MeshInstance3D=entry["mesh"]
  if not food.is_ancestor_of(mesh):continue
  entry["paint"].albedo_color=raw.lerp(Color("754731") if current.scorch<.5 else Color("473327"),toast)
 if steaks:
  steaks.get_node("FaceA").visible=current.cooked.x>.37
  steaks.get_node("FaceB").visible=current.cooked.y>.37

static func steak_piece(work_surface: Worktop) -> Node3D:
 var piece:=work_surface.holder(Vector3.ZERO)
 work_surface._mesh(piece,_steak_cut(),Vector3.ZERO,Color("a95042"),.50)
 for i in 7:
  var at:=Vector3(-.36+i*.111,.012,.246+sin(i*.57)*.043)
  work_surface.orb(piece,at,Vector3(.102,.083,.064),Color("e2b790"),.52)
 for i in 3:
  work_surface.orb(piece,Vector3(.27-i*.22,.115,-.128+sin(i*.8)*.077),Vector3(.087,.005,.011),Color("db9d84")).rotation.y=.43+i*.16
 for side in [-1,1]:
  var face:=work_surface.holder(Vector3.ZERO,piece)
  face.name="FaceA" if side==1 else "FaceB"
  for i in 5:
   var y: float=side*.118
   work_surface.box(face,Vector3((i-2)*.166,y,0),Vector3(.036,.012,.43-absf(i-2)*.023),Color("5d352b"),.61).rotation.y=-.31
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

static func fish_piece(work_surface: Worktop,method: String,ready: bool) -> Node3D:
 var piece:=work_surface.holder(Vector3.ZERO)
 if method=="steam":
  var skin:=Color("a6aaa0") if ready else Color("8aa0a1")
  work_surface.orb(piece,Vector3(.03,.112,0),Vector3(.48,.124,.222),skin,.43)
  work_surface.orb(piece,Vector3(.16,.115,0),Vector3(.39,.108,.196),skin.lightened(.14),.38)
  for side in [-1,1]:
   var tail:=work_surface.orb(piece,Vector3(-.465,.096,.076*side),Vector3(.184,.045,.068),skin.darkened(.16),.49)
   tail.rotation.y=side*.49
  work_surface.orb(piece,Vector3(.343,.205,.021),Vector3(.027,.012,.031),Color("363f37"))
  for i in 3:
   var dish_mark:=work_surface.box(piece,Vector3(-.17+i*.118,.227,0),Vector3(.025,.009,.169),skin.darkened(.19))
   dish_mark.rotation.y=-.43
   if ready:work_surface.herb(piece,Vector3(-.12+i*.13,.236,.033*(i-1)),i*.69,.37)
 else:
  var crust:=Color("c17b36") if ready else Color("e3bb80")
  for group in 2:
   var at:=Vector3(.09*group-.03,.106,(group-.5)*.28)
   work_surface.orb(piece,at,Vector3(.369,.11,.134),crust,.67).rotation.y=-.28+.43*group
   for grain in 10:
    var x: float=-.255+(grain%5)*.109
    var z: float=(grain/5.-.5)*.093
    var tone:=crust.lightened(.07+.11*sin(grain*1.52))
    work_surface.orb(piece,at+Vector3(x,.087,z),Vector3(.037,.019,.036),tone,.72)
 return piece

static func serve(work_surface: Worktop,at: Vector3,method: String) -> void:
 match method:
  "steam":
   work_surface.vessel(at,1.58,BAMBOO,false,Color("ba935e"))
   for i in 11:
    var x: float=(i-5)*.221
    work_surface.box(work_surface.world,at+Vector3(x,.069,0),Vector3(.187,.018,sqrt(1.27*1.27-x*x)*2.),BAMBOO.darkened(.12+(i%3)*.03))
  "oven","fry":
   var tint:=Color("718991") if method=="oven" else Color("ae8b5c")
   work_surface.box(work_surface.world,at+Vector3.UP*.029,Vector3(2.95,.067,2.35),tint)
   work_surface.box(work_surface.world,at+Vector3.UP*.071,Vector3(2.73,.029,2.14),Color("e8d9be"))
   for side in [-1,1]:
    work_surface.box(work_surface.world,at+Vector3(side*1.443,.148,0),Vector3(.094,.27,2.37),tint)
    work_surface.box(work_surface.world,at+Vector3(0,.148,side*1.147),Vector3(2.91,.27,.093),tint)
    if method=="fry":
     for i in 12:work_surface.box(work_surface.world,at+Vector3((i-5.5)*.229,.23,side*1.15),Vector3(.043,.143,.105),BRASS)
  "pan":work_surface.asset(PLATE,work_surface.world,at,Vector3(3.48,1.55,2.88))
  "pot":
   work_surface.vessel(at,1.52,Color("8b9e83"),true)
   work_surface.cylinder(work_surface.world,at+Vector3.UP*.097,1.05,1.05,.018,Color("cf9a57"),.30)
  "mix":work_surface.asset(BOWL,work_surface.world,at,Vector3(3.44,.99,3.44))
  _:work_surface.vessel(at,1.61,Color("72958a"),false)

static func serving_area(method: String) -> Vector2:
 match method:
  "steam":return Vector2(1.27,1.27)
  "pan":return Vector2(1.30,1.08)
  "oven","fry":return Vector2(1.33,1.04)
  "pot":return Vector2(1.17,1.17)
  "mix":return Vector2(1.22,1.22)
  _:return Vector2(1.33,1.33)

static func serving_floor(method: String) -> float:
 match method:
  "steam":return .078
  "oven","fry":return .086
  "pan":return .047
  "pot":return .106
  "mix":return .048
  _:return .061
