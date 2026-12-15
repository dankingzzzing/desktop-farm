extends RefCounted

const Methods := preload("res://scripts/cooking_methods.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const Egg := preload("res://scripts/cooking_egg.gd")
const Contact := preload("res://scripts/model_contact.gd")
const Oil := preload("res://shaders/kitchen_oil.gdshader")
const PAN := preload("res://assets/workbench/pan_a.glb")
const POT := preload("res://assets/workbench/pot_a.glb")
const CLAYPOT := preload("res://assets/workbench/pot_b_clay_cc0.glb")
const GRIDDLE := preload("res://assets/workbench/griddle_top_cc0.glb")
const MORTAR := preload("res://assets/workbench/stone_mortar_cc0.glb")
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
var profile: String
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
var eggs: Dictionary={}
var prep_spots: Array[Vector3]=[]
var meal_spots: Array[Vector3]=[]
var installed: Dictionary={}
var coatings: Array[Dictionary]=[]
var ingredient_ids: Array=[]
var entered_at: Dictionary={}
var film: MeshInstance3D
var film_paint: ShaderMaterial
var oil_drops: Array[MeshInstance3D]=[]
var _oil_size := 0.
var _oil_ripple := 0.
var _surface_clock := 0.
var steaks: Node3D
var cooking_surface: MeshInstance3D
var puree: MeshInstance3D
var pestle_contact:=Vector3.ZERO
var _action_motion: Tween
var _last_heat_mark := -1

func _init(worktop: Worktop,method: String,recipe: String,items: Array,showcase: bool=false) -> void:
 table=worktop
 profile=method
 mode=Methods.family(method)
 tool=table.holder(CENTER)
 if mode not in ["mix","oven"]:_burner()
 match profile:
  "steam":_steamer()
  "pan":_pan()
  "griddle":_griddle()
  "oven":_oven()
  "pot":_pot()
  "claypot":_claypot()
  "fry":_fryer()
  "wok":_wok()
  "mix":_bowl()
  "mortar":_mortar()
 if showcase:
  if mode=="steam":moving.rotation.x=0.
  if mode=="oven":
   moving.rotation.x=.81
   oven_tray.position.z=OVEN_BACK
  return
 if mode=="oven":table.camera.look_at_from_position(Vector3(0,3.52,6.48),Vector3(0,.32,.24))
 tray=table.board(TRAY,Vector2(2.54,2.04))
 food=table.holder(food_center())
 ingredient_ids=items.duplicate()
 if mode in ["pan","wok"]:_build_oil()
 for i in items.size():
  var id: String=items[i]
  var piece: Node3D
  if id=="beef" and (recipe in ["pepper_steak","roast_beef"] or mode=="pan"):
   piece=steak_piece(table)
   steaks=piece
  elif id in ["egg","duck_egg"]:
   var egg:=Egg.new(table,id)
   eggs[i]=egg
   piece=egg.root
  elif id=="fish" and mode in ["steam","fry"]:piece=fish_piece(table,mode,false)
  else:piece=table.garnish(id,i)
  var size_factor:=.70 if items.size()<=3 else .57
  if mode=="steam":size_factor=minf(.64,size_factor)
  if mode=="mix" and (items.size()>3 or profile=="mortar"):size_factor=.48
  var extents:=Egg.WHOLE_BOUNDS if eggs.has(i) else Contact.bounds(piece)
  piece.scale=Vector3.ONE*size_factor
  var prep:=_portion_slot(i,items.size(),1.25)
  prep.y=.078-extents.position.y*size_factor
  piece.reparent(tray,false)
  piece.position=prep
  prep_spots.append(prep)
  var meal:=_portion_slot(i,items.size(),.80 if mode in ["oven","fry","mix"] else 1.)
  if mode=="oven":meal.z*=.65
  elif profile=="griddle":
   meal.x*=1.40
   meal.z*=.77
  meal.y=.006-extents.position.y*size_factor
  meal_spots.append(meal)
  ingredients.append(piece)
  if eggs.has(i):continue
  for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
   var paint:=mesh.material_override as StandardMaterial3D
   if paint==null:continue
   paint=paint.duplicate()
   mesh.material_override=paint
   coatings.append({"slot":i,"paint":paint,"raw":paint.albedo_color,"roughness":paint.roughness})
 for i in 6:
  var puff:=table.orb(tool,Vector3.ZERO,Vector3(.14,.12,.14),Color("f1e9d6"))
  var vapor:=puff.material_override.duplicate() as StandardMaterial3D
  vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  puff.material_override=vapor
  puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  puff.hide()
  steam.append(puff)

func _build_oil() -> void:
 var at:=food.position-tool.position
 var surface:=PlaneMesh.new()
 surface.size=Vector2(2.30,1.46) if profile=="griddle" else Vector2(1.32,1.22)
 film=table._mesh(tool,surface,at+Vector3.UP*.011,Color.WHITE)
 film_paint=ShaderMaterial.new()
 film_paint.shader=Oil
 film.material_override=film_paint
 film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 film.scale=Vector3(.08,1.,.08)
 film.hide()
 for i in 9:
  var drop:=table.orb(tool,at,Vector3(.037,.021,.037),Color("ffe7a1"),.29)
  drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  drop.hide()
  oil_drops.append(drop)

func pour_oil(doses: int) -> void:
 if not film:return
 _oil_size=minf(1.,.40+doses*.16)
 _oil_ripple=1.
 film.show()

func sizzle_strength(current: Methods) -> float:
 if not current.loaded or mode not in ["pan","wok","fry"] or (mode=="fry" and not current.dipped):return 0.
 return smoothstep(current.band.x-14.,current.band.y,current.temperature)*(.98 if _oil_size>0. or mode=="fry" else .36)

func _update_oil(current: Methods,delta: float) -> void:
 if not film or not film.visible:return
 _surface_clock+=delta
 _oil_ripple=move_toward(_oil_ripple,0.,delta*1.80)
 var spread:=lerpf(film.scale.x,_oil_size,1.-exp(-delta*5.))
 film.scale=Vector3(spread,1.,spread)
 var heat:=smoothstep(40.,92.,current.temperature)
 film_paint.set_shader_parameter("heat",heat)
 film_paint.set_shader_parameter("pour",_oil_ripple)
 var active:=sizzle_strength(current)
 for i in oil_drops.size():
  var globule:=oil_drops[i]
  var phase:=fposmod(_surface_clock*(1.6+i%3*.32)+i*.387,1.)
  globule.visible=active>.23 and phase<.62
  if not globule.visible:continue
  var at:=portion_position(i,9,.29+phase*.31)*spread
  globule.position=film.position+at+Vector3.UP*(.02+sin(phase*TAU)*.11*active)
  globule.scale=Vector3.ONE*(.024+.032*sin(phase*PI))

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

func _pan() -> void:
 table.asset(PAN,tool,Vector3.UP*.146,Vector3(2.61,1.03,2.61),PI*.5)
 _utensil(Vector3(1.36,-.07,1.37),false)

func _griddle() -> void:
 var housing:=table.asset(GRIDDLE,tool,Vector3.ZERO,Vector3.ONE)
 var extent:=Contact.bounds(housing)
 housing.scale=Vector3(2.78,.27,1.88)/extent.size
 housing.position=-extent.get_center()*housing.scale+Vector3.UP*.27
 cooking_surface=table.box(tool,Vector3(0,.404,-.05),Vector3(2.52,.067,1.63),Color("353b3b"),.47,.42)
 cooking_surface.material_override=cooking_surface.material_override.duplicate()
 for side in [-1,1]:
  table.box(tool,Vector3(side*1.268,.455,-.05),Vector3(.085,.10,1.65),IRON,.46,.43)
 table.box(tool,Vector3(0,.458,-.857),Vector3(2.60,.12,.084),IRON,.45,.42)
 _utensil(Vector3(1.32,-.07,1.37),false)

func _vessel(height: float,radius: float,rim: Color,deep: bool,liner: Color) -> Node3D:
 var vessel:=table.vessel(Vector3.ZERO,radius,rim,deep,liner)
 vessel.reparent(tool,false)
 vessel.position.y=height
 return vessel

func _wok() -> void:
 var wok:=_vessel(.124,1.41,Color("324a46"),true,Color("34413c"))
 wok.scale.y=1.40
 var rim:=TorusMesh.new()
 rim.inner_radius=1.372
 rim.outer_radius=1.444
 rim.rings=40
 rim.ring_segments=8
 table._mesh(tool,rim,Vector3.UP*.570,Color("51635e"),.40,.35)
 table.box(tool,Vector3(-1.57,.49,-.06),Vector3(.56,.083,.28),STEEL,.46,.35)
 var handle:=table.holder(Vector3(1.53,.52,.30),tool)
 handle.rotation.y=-.18
 table.cylinder(handle,Vector3(.074,0.,0.),.096,.106,.37,STEEL,.45).rotation.z=PI*.5
 table.cylinder(handle,Vector3(.44,.02,0.),.105,.129,.61,WOOD,.55).rotation.z=PI*.5
 table.orb(handle,Vector3(.744,.02,0.),Vector3(.052,.105,.105),WOOD.darkened(.12),.59)
 for pin in [-1,1]:
  table.orb(tool,Vector3(1.26,.545,.29+pin*.091),Vector3(.035,.029,.038),BRASS,.37)
 _utensil(Vector3(1.31,-.07,1.38),false)

func _pot() -> void:
 table.asset(POT,tool,Vector3.UP*.146,Vector3(2.53,1.34,2.53))
 liquid=table.cylinder(tool,Vector3(0,.436,0),.920,.920,.018,Color("a87845"),.23)
 _bubbles(.46)
 _utensil(Vector3(1.34,-.07,1.41),true)

func _claypot() -> void:
 var crock:=table.asset(CLAYPOT,tool,Vector3.UP*.141,Vector3(2.52,1.59,2.52))
 for part: MeshInstance3D in crock.find_children("*","MeshInstance3D",true,false):
  var base:=part.get_active_material(0) as StandardMaterial3D
  if base==null:continue
  var glaze:=base.duplicate() as StandardMaterial3D
  glaze.albedo_color=Color("bf8c73")
  glaze.roughness=.74
  part.material_override=glaze
 liquid=table.cylinder(tool,Vector3(0,.614,0),.96,.96,.022,Color("ac5c39"),.29)
 _bubbles(.636)
 _utensil(Vector3(1.28,-.07,1.37),true)

func _bowl() -> void:
 table.asset(BOWL,tool,Vector3.DOWN*.139,Vector3(3.44,1.45,3.44))
 _utensil(Vector3(1.30,-.07,1.12),true)

func _mortar() -> void:
 var stone:=table.asset(MORTAR,tool,Vector3.DOWN*.12,Vector3.ONE*8.64)
 for part: MeshInstance3D in stone.find_children("*","MeshInstance3D",true,false):
  if part.name.begins_with("Mortar"):continue
  if part.name.begins_with("Pestle"):
   spoon=table.holder(Vector3(1.16,-.097,.91),tool)
   part.reparent(spoon,false)
   part.scale=Vector3.ONE*5.35
   part.position=Vector3(-.18,.078,0)
   part.rotation=Vector3(.18,-.34,-.85)
   pestle_contact=Contact.bounds(spoon).get_center()
  else:
   part.get_parent().remove_child(part)
   part.queue_free()
 puree=table.orb(tool,Vector3(0,.211,0),Vector3(.64,.066,.53),Color("bf5071"),.42)
 puree.hide()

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
  mote.hide()
  bubbles.append(mote)

func food_center() -> Vector3:
 var at:=CENTER
 if profile=="griddle":return at+Vector3(0,.438,-.05)
 if profile=="claypot":return at+Vector3.UP*.628
 if profile=="mortar":return at+Vector3.UP*.195
 match mode:
  "pan":at.y+=.199
  "wok":at.y+=.209
  "steam":at.y+=.52
  "pot":at.y+=.444
  "oven":at+=Vector3(0,OVEN_TRAY_Y+.025,oven_tray.position.z)
  "fry":at.y+=moving.position.y+.033
  "mix":at.y-=.073
 return at

func place_ingredient(index: int,progress: Vector2=Vector2.ZERO,moves: int=0) -> void:
 var piece:=ingredients[index]
 piece.reparent(food,false)
 piece.position=meal_spots[index]
 installed[index]=true
 entered_at[index]=progress
 if eggs.has(index):eggs[index].seat(moves)

func egg_results() -> Dictionary:
 var result: Dictionary={}
 for slot in eggs:
  if not installed.has(slot):continue
  var egg: Egg=eggs[slot]
  result[ingredient_ids[slot]]={"readiness":egg.readiness,"charred":egg.charred,"mixed":not egg.separated}
 return result

func ingredient_spot(index: int) -> Vector2:
 var piece:=ingredients[index]
 return table.screen(piece.global_position+Vector3.UP*.105)

func accepts_drop(point: Vector2) -> bool:
 var at:=table.surface(point,food.position.y)-food.position
 var zone:=Vector2(.92,.88)
 if mode=="oven":zone=Vector2(.92,.62)
 if profile=="griddle":zone=Vector2(1.18,.77)
 return Contact.footprint_fits(Vector2(at.x,at.z),Vector2.ZERO,zone,mode=="oven" or profile=="griddle")

func is_moving() -> bool:
 return _action_motion!=null and _action_motion.is_running()

func active_spot() -> Vector3:
 if mode=="oven":return moving.to_global(Vector3(0,.64,.10))
 if mode=="steam":return moving.to_global(Vector3(0,.20,.99))
 if mode=="fry":return moving.to_global(Vector3(1.62,.45,0))
 if profile=="mortar":return spoon.to_global(pestle_contact)
 return tool.to_global(Vector3(0,.45,.48))

func animate_action(current: Methods) -> Tween:
 _action_motion=table.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 if profile=="mortar":
  var rest:=spoon.position
  _action_motion.tween_property(spoon,"position",Vector3(0,.89,.03),.13)
  _action_motion.tween_property(spoon,"position:y",.14,.09)
  _action_motion.tween_property(spoon,"position:y",.87,.14)
  _action_motion.tween_property(spoon,"position",rest,.13)
  return _action_motion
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
  "wok":
   var rest:=spoon.position
   _action_motion.tween_property(spoon,"position",Vector3(.57,.56,.43),.13)
   _action_motion.tween_property(spoon,"position",Vector3(-.52,.73,-.31),.43)
   _action_motion.parallel().tween_property(spoon,"rotation:y",-1.20,.43)
   var seats: Array=[]
   var pieces: Array=[]
   for id in installed:
    pieces.append(ingredients[id])
    seats.append(ingredients[id].position)
   for i in pieces.size():
    var piece: Node3D=pieces[i]
    var destination: Vector3=seats[(i+1)%pieces.size()]
    destination.y=piece.position.y
    var carry:=_toss_piece.bind(piece,piece.position,destination,piece.rotation,.42+i%3*.075)
    _action_motion.parallel().tween_method(carry,0.,1.,.43)
   _action_motion.tween_property(spoon,"position",rest,.16)
   _action_motion.parallel().tween_property(spoon,"rotation:y",-.36,.16)
  _:
   var rest:=spoon.position
   var rim:=1.05 if profile=="claypot" else (.86 if mode=="pot" else .63)
   _action_motion.tween_property(spoon,"position:y",rim,.11)
   _action_motion.tween_property(spoon,"position",Vector3(.27,rim,.34),.11)
   _action_motion.tween_property(spoon,"position",Vector3(-.11,rim-.065,-.27),.15)
   _action_motion.parallel().tween_property(spoon,"rotation:y",-1.09,.15)
   _action_motion.parallel().tween_property(food,"rotation:y",food.rotation.y+.44,.22)
   _action_motion.tween_property(spoon,"position",rest+Vector3.UP*(rim-rest.y),.13)
   _action_motion.tween_property(spoon,"position",rest,.12)
   _action_motion.parallel().tween_property(spoon,"rotation:y",-.36,.12)
 return _action_motion

func _toss_piece(weight: float,piece: Node3D,from: Vector3,to: Vector3,tilt: Vector3,height: float) -> void:
 piece.position=from.lerp(to,weight)+Vector3.UP*sin(PI*weight)*height
 piece.rotation=tilt+Vector3(TAU*weight,.4*weight,sin(PI*weight)*.46)

func update(current: Methods,delta: float=.016) -> void:
 _update_oil(current,delta)
 if cooking_surface:
  var plate:=cooking_surface.material_override as StandardMaterial3D
  plate.albedo_color=Color("353b3b").lerp(Color("724a37"),smoothstep(44.,98.,current.temperature)*.57)
 if puree:
  var mashed:=current.completion()
  puree.visible=mashed>.34
  puree.scale=Vector3(.64,.066,.53)*lerpf(.49,1.10,mashed)
  for i in installed:
   var chunk:=ingredients[int(i)]
   chunk.visible=mashed<.88
   chunk.scale.y=chunk.scale.x*lerpf(1.,.26,mashed)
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
  var origin:=.93 if profile=="claypot" else (.76 if mode in ["pot","steam"] else .54)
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
 for slot in eggs:
  if not installed.has(slot):continue
  var egg: Egg=eggs[slot]
  var elapsed: Vector2=current.cooked-entered_at[slot]
  var cooked_for:=maxf(elapsed.x,elapsed.y)
  if mode=="pan":cooked_for+=minf(elapsed.x,elapsed.y)*.28
  var stirred:=mode in ["wok","mix","pot"] and current.moves>egg.mixed_at
  egg.cook(cooked_for,current.scorch,stirred,mode in ["pan","wok","fry","oven"])
 var browning:=maxf(current.cooked.x,current.cooked.y)
 var mark:=roundi((browning+current.scorch)*45.)+installed.size()*400+int(_oil_size*100.)*4000
 if mark==_last_heat_mark:return
 _last_heat_mark=mark
 for entry in coatings:
  var slot: int=entry["slot"]
  if not installed.has(slot):continue
  var baseline: Vector2=entered_at[slot]
  var elapsed:=current.cooked-baseline
  var toast:=clampf(maxf(elapsed.x,elapsed.y)*.86+current.scorch*.48,0.,1.)
  var raw: Color=entry["raw"]
  var color:=raw.lerp(_cooked_color(ingredient_ids[slot],raw),toast)
  var burnt:=smoothstep(.45,1.0,current.scorch)
  entry["paint"].albedo_color=color.lerp(Color("352922"),burnt)
  entry["paint"].roughness=clampf(float(entry["roughness"])+toast*.13-_oil_size*.35,.21,.92)
 for slot in installed:
  if ingredient_ids[slot] not in ["tomato","cabbage","carrot","strawberry"] or mode=="mix":continue
  var piece:=ingredients[slot]
  var baseline: Vector2=entered_at[slot]
  piece.scale.y=piece.scale.x*(1.-clampf((browning-maxf(baseline.x,baseline.y))*.32,0.,.35))
 if steaks:
  steaks.get_node("FaceA").visible=current.cooked.x>.37
  steaks.get_node("FaceB").visible=current.cooked.y>.37

func _cooked_color(item: String,raw: Color) -> Color:
 match item:
  "cabbage":return raw.lerp(Color("637247"),.68)
  "tomato","strawberry":return raw.darkened(.30).lerp(Color("af4833"),.42)
  "egg","duck_egg","flour","wheat","corn","bread_tree":return raw.lerp(Color("c48344"),.64)
  _:return raw.lerp(Color("934c36"),.78)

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
  "oven","fry","griddle":
   var tint:=Color("718991") if method=="oven" else (IRON if method=="griddle" else Color("ae8b5c"))
   var mat_color:=Color("535c57") if method=="griddle" else Color("e8d9be")
   var rim:=.11 if method=="griddle" else .27
   table.box(table.world,at+Vector3.UP*.029,Vector3(2.95,.067,2.35),tint)
   table.box(table.world,at+Vector3.UP*.071,Vector3(2.73,.029,2.14),mat_color)
   for side in [-1,1]:
    table.box(table.world,at+Vector3(side*1.443,.07+rim*.5,0),Vector3(.094,rim,2.37),tint)
    table.box(table.world,at+Vector3(0,.07+rim*.5,side*1.147),Vector3(2.91,rim,.093),tint)
    if method=="griddle":
     table.box(table.world,at+Vector3(side*1.56,.114,0),Vector3(.29,.112,.62),WOOD)
    if method=="fry":
     for i in 12:table.box(table.world,at+Vector3((i-5.5)*.229,.23,side*1.15),Vector3(.043,.143,.105),BRASS)
  "pan":table.asset(PLATE,table.world,at,Vector3(3.48,1.55,2.88))
  "pot":
   table.vessel(at,1.52,Color("8b9e83"),true)
   table.cylinder(table.world,at+Vector3.UP*.097,1.05,1.05,.018,Color("cf9a57"),.30)
  "claypot":
   table.vessel(at,1.58,Color("ad6e53"),true,Color("daa381"))
   table.cylinder(table.world,at+Vector3.UP*.097,1.09,1.09,.018,Color("b66d42"),.30)
  "mortar":table.vessel(at,1.58,Color("8d977e"),false,Color("bbbba2"))
  "mix":table.asset(BOWL,table.world,at,Vector3(3.44,.99,3.44))
  _:table.vessel(at,1.61,Color("72958a"),false)

static func rectangular_dish(method: String) -> bool:
 return method in ["oven","fry","griddle"]

static func serving_area(method: String) -> Vector2:
 match method:
  "steam":return Vector2(1.27,1.27)
  "pan":return Vector2(1.30,1.08)
  "oven","fry","griddle":return Vector2(1.33,1.04)
  "pot","claypot":return Vector2(1.17,1.17)
  "mix":return Vector2(1.22,1.22)
  _:return Vector2(1.33,1.33)

static func serving_floor(method: String) -> float:
 match method:
  "steam":return .078
  "oven","fry","griddle":return .086
  "pan":return .047
  "pot","claypot":return .106
  "mix":return .048
  _:return .061
