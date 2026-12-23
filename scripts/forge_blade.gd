extends Node3D

# These silhouettes are drawn in the local X/Z plane before adding the spine and grip.
const PROFILES := {
 "iron":[[Vector2(-.43,-.092),Vector2(-.12,-.134),Vector2(.63,-.106),Vector2(1.03,0),Vector2(.63,.108),Vector2(-.12,.132),Vector2(-.43,.092)],
  [Vector2(-.43,-.091),Vector2(-.17,-.186),Vector2(.18,-.141),Vector2(.64,-.132),Vector2(1.09,-.036),Vector2(.66,.133),Vector2(.10,.155),Vector2(-.19,.189),Vector2(-.43,.104)],
  [Vector2(-.43,-.094),Vector2(-.20,-.204),Vector2(.05,-.154),Vector2(.45,-.166),Vector2(.83,-.232),Vector2(1.14,-.024),Vector2(.80,.135),Vector2(.44,.164),Vector2(-.18,.203),Vector2(-.43,.093)]],
 "wheat":[[Vector2(-.43,-.09),Vector2(.23,-.16),Vector2(.85,-.07),Vector2(.98,0),Vector2(.33,.10),Vector2(-.43,.09)],
  [Vector2(-.43,-.09),Vector2(-.05,-.20),Vector2(.40,-.28),Vector2(.89,-.24),Vector2(.63,-.09),Vector2(.98,.01),Vector2(.64,.17),Vector2(.11,.14),Vector2(-.43,.09)],
  [Vector2(-.43,-.09),Vector2(-.07,-.13),Vector2(.63,-.42),Vector2(.38,-.20),Vector2(.97,-.30),Vector2(.67,-.03),Vector2(.99,.08),Vector2(.37,.29),Vector2(-.06,.22),Vector2(-.43,.09)]],
 "honey":[[Vector2(-.43,-.10),Vector2(.15,-.11),Vector2(.47,-.21),Vector2(.77,-.17),Vector2(.92,.01),Vector2(.76,.20),Vector2(.42,.23),Vector2(-.43,.10)],
  [Vector2(-.43,-.09),Vector2(.05,-.11),Vector2(.32,-.38),Vector2(.67,-.39),Vector2(.94,-.15),Vector2(.91,.18),Vector2(.60,.34),Vector2(.32,.27),Vector2(.05,.11),Vector2(-.43,.10)],
  [Vector2(-.43,-.11),Vector2(.03,-.13),Vector2(.25,-.38),Vector2(.51,-.46),Vector2(.82,-.38),Vector2(.99,-.09),Vector2(.90,.24),Vector2(.64,.43),Vector2(.30,.39),Vector2(.07,.17),Vector2(-.43,.11)]],
 "fish":[[Vector2(-.43,-.10),Vector2(.32,-.23),Vector2(.73,-.20),Vector2(.91,-.08),Vector2(.55,.11),Vector2(.02,.15),Vector2(-.43,.11)],
  [Vector2(-.43,-.08),Vector2(.08,-.18),Vector2(.55,-.34),Vector2(.96,-.24),Vector2(.89,-.04),Vector2(.66,-.12),Vector2(.56,.13),Vector2(.03,.20),Vector2(-.43,.08)],
  [Vector2(-.43,-.09),Vector2(-.03,-.12),Vector2(.26,-.32),Vector2(.58,-.45),Vector2(.95,-.31),Vector2(.71,-.09),Vector2(.98,.22),Vector2(.58,.31),Vector2(.38,.12),Vector2(.19,.28),Vector2(-.43,.09)]],
 "carrot_rapier":[[Vector2(-.43,-.072),Vector2(-.11,-.119),Vector2(.52,-.077),Vector2(1.18,0),Vector2(.51,.081),Vector2(-.10,.111),Vector2(-.43,.072)],
  [Vector2(-.43,-.068),Vector2(-.07,-.163),Vector2(.17,-.125),Vector2(.82,-.077),Vector2(1.29,.01),Vector2(.81,.070),Vector2(.19,.111),Vector2(-.09,.148),Vector2(-.43,.068)],
  [Vector2(-.43,-.069),Vector2(-.17,-.182),Vector2(.12,-.155),Vector2(.53,-.105),Vector2(.91,-.068),Vector2(1.38,.012),Vector2(.93,.059),Vector2(.37,.094),Vector2(-.13,.142),Vector2(-.43,.069)]],
 "cabbage_blade":[[Vector2(-.43,-.085),Vector2(-.12,-.215),Vector2(.28,-.29),Vector2(.63,-.202),Vector2(.98,0),Vector2(.63,.202),Vector2(.28,.29),Vector2(-.12,.215),Vector2(-.43,.085)],
  [Vector2(-.43,-.094),Vector2(-.18,-.255),Vector2(.06,-.302),Vector2(.17,-.259),Vector2(.32,-.364),Vector2(.58,-.28),Vector2(.69,-.29),Vector2(1.05,0),Vector2(.69,.27),Vector2(.48,.248),Vector2(.25,.34),Vector2(.07,.289),Vector2(-.16,.25),Vector2(-.43,.094)],
  [Vector2(-.43,-.104),Vector2(-.19,-.32),Vector2(.02,-.355),Vector2(.11,-.294),Vector2(.27,-.414),Vector2(.54,-.351),Vector2(.61,-.276),Vector2(.74,-.273),Vector2(1.12,0),Vector2(.76,.273),Vector2(.58,.277),Vector2(.42,.382),Vector2(.23,.32),Vector2(.04,.367),Vector2(-.21,.294),Vector2(-.43,.104)]],
 "starberry_saber":[[Vector2(-.43,-.083),Vector2(.02,-.127),Vector2(.46,-.226),Vector2(.80,-.363),Vector2(1.06,-.39),Vector2(.78,-.19),Vector2(.47,-.065),Vector2(.01,.099),Vector2(-.43,.083)],
  [Vector2(-.43,-.083),Vector2(-.05,-.174),Vector2(.36,-.245),Vector2(.74,-.413),Vector2(1.09,-.48),Vector2(.92,-.281),Vector2(.71,-.117),Vector2(.48,-.104),Vector2(.32,.063),Vector2(-.06,.141),Vector2(-.43,.083)],
  [Vector2(-.43,-.090),Vector2(-.07,-.194),Vector2(.31,-.254),Vector2(.71,-.46),Vector2(1.14,-.56),Vector2(1.01,-.317),Vector2(.80,-.20),Vector2(.65,-.071),Vector2(.52,-.105),Vector2(.30,.068),Vector2(-.08,.142),Vector2(-.43,.090)]],
 "mill_twin":[[Vector2(-.43,-.094),Vector2(.04,-.162),Vector2(.85,-.163),Vector2(1.02,-.10),Vector2(.66,0),Vector2(1.02,.10),Vector2(.85,.163),Vector2(.04,.162),Vector2(-.43,.094)],
  [Vector2(-.43,-.094),Vector2(-.06,-.218),Vector2(.70,-.228),Vector2(1.13,-.15),Vector2(.86,-.042),Vector2(.35,0),Vector2(.86,.042),Vector2(1.13,.15),Vector2(.70,.228),Vector2(-.06,.218),Vector2(-.43,.094)],
  [Vector2(-.43,-.095),Vector2(-.07,-.23),Vector2(.30,-.25),Vector2(.72,-.325),Vector2(1.21,-.23),Vector2(.94,-.086),Vector2(.21,0),Vector2(.94,.086),Vector2(1.21,.23),Vector2(.72,.325),Vector2(.30,.25),Vector2(-.07,.23),Vector2(-.43,.095)]],
}
const BLANK := [Vector2(-.43,-.09),Vector2(.43,-.10),Vector2(.59,0),Vector2(.43,.10),Vector2(-.43,.09)]
const FARM_SWORDS := ["carrot_rapier","cabbage_blade","starberry_saber","mill_twin"]
const FractureGeometry := preload("res://scripts/forge_shatter_geometry.gd")
const ShatterMotion := preload("res://scripts/forge_shatter_motion.gd")
const Progress := preload("res://scripts/forge_progress.gd")
const GUILD_TOOLS := Progress.GUILD_STOCK
const HARVEST_PROFILES := {
 "tomato":[Vector2(-.43,-.08),Vector2(.13,-.21),Vector2(.54,-.27),Vector2(.89,-.42),Vector2(.77,-.09),Vector2(.40,.15),Vector2(-.11,.22),Vector2(-.43,.10)],
 "strawberry":[Vector2(-.43,0),Vector2(-.24,-.28),Vector2(.10,-.41),Vector2(.40,-.33),Vector2(.73,-.15),Vector2(.92,0),Vector2(.71,.15),Vector2(.39,.34),Vector2(.07,.41),Vector2(-.25,.26)],
 "moonpumpkin":[Vector2(-.43,-.10),Vector2(.00,-.10),Vector2(.21,-.29),Vector2(.54,-.49),Vector2(.93,-.49),Vector2(1.08,-.39),Vector2(.76,-.32),Vector2(.51,-.15),Vector2(.39,.01),Vector2(.45,.17),Vector2(.73,.31),Vector2(.41,.37),Vector2(.18,.29),Vector2(-.43,.10)]
}
const GRIPS := {
 "iron":[.39,.057,"633f35","bf9460"], "wheat":[.48,.048,"627440","d3ac50"], "honey":[.45,.058,"874c37","ca813d"],
 "fish":[.48,.054,"244c55","66a3a7"],
 "carrot_rapier":[.47,.043,"516048","d99b68"], "cabbage_blade":[.42,.070,"3c5a44","b6ca7e"],
 "starberry_saber":[.53,.056,"493852","c0a5e0"], "mill_twin":[.48,.058,"6b6353","d9cd9f"],
 "reed_spear":[.96,.054,"62583b","c7b273"], "field_shield":[.35,.075,"6d5339","b3ae7d"], "mill_hammer":[.69,.075,"614b34","b6a382"],
 "pumpkin":[.52,.071,"594630","eb9d38"], "tomato":[.44,.052,"6e3c42","c0795c"],
 "corn":[.64,.045,"746345","dfb653"], "strawberry":[.38,.048,"6e454f","e09aab"], "moonpumpkin":[.57,.054,"594d77","b194cc"],
}
const MARKS := 16
const FOIL := ["ffe6a4","daefa2","cde8ff","ffcc78"]
const FACE_HEIGHT := .064
const EDGE_HEIGHT := .008
const Prism := preload("res://shaders/forge_prism.gdshader")
const HeatCoat := preload("res://shaders/forge_heat.gdshader")
const MeshCraft := preload("res://scripts/mesh_craft.gd")
const Contact := preload("res://scripts/model_contact.gd")
const PepperGrowth := preload("res://scripts/forge_pepper_growth.gd")
const MilkTeaGrowth := preload("res://scripts/forge_milk_tea_growth.gd")
const EggGrowth := preload("res://scripts/forge_egg_growth.gd")
const Streamfish := preload("res://scripts/forge_streamfish/streamfish.gd")
const WorldTree := preload("res://scripts/forge_world_tree/world_tree.gd")
const MilkGrowth := preload("res://scripts/forge_milk_growth.gd")
const WoolGrowth := preload("res://scripts/forge_wool_growth.gd")
const PumpkinGrowth := preload("res://scripts/forge_pumpkin_growth.gd")
const CarrotGrowth := preload("res://scripts/forge_carrot_growth.gd")
const CarrotSkin := preload("res://shaders/forge_carrot_skin.gdshader")
const BaseIron := preload("res://scripts/forge_base_iron.gd")

const IRON_PARTS := "res://assets/homestead/iron_sword_cc0.glb"
const SHIELD_PARTS := "res://assets/homestead/heater_shield_cc0.glb"

var _key := ""
var _family := ""
var _grade := -1
var _form := -1
var _base_form := -1
var _carrot_form := -1
var _pepper_form := -1
var _pumpkin_form := -1
var _milk_tea_form := -1
var _egg_form := -1
var _streamfish_level := -1
var _world_tree_level := -1
var _milk_form := -1
var _wool_form := -1
var _apex := 0
var _level := -1
var _revisions := 0
var _cracked := false
var _blade: MeshInstance3D
var _fragment: MeshInstance3D
var _head: Node3D
var _grip: Node3D
var _etching: MultiMesh
var _steel: StandardMaterial3D
var _head_material: StandardMaterial3D
var _tint := Color.WHITE
var _prism: ShaderMaterial
var _prism_on := false
var _prism_heat_hint:=0.
var _heat_coat: ShaderMaterial
var _heat_visible:=false
var _hot_parts: Array[Node]=[]
var _finish_amount:=0.
var _finish_tint:=Color.WHITE

func display_record(record: Dictionary,heat: int=0,cracked: bool=false) -> void:
 var id: String=String(record.get("id",""))
 if not Progress.is_formal_series(id) and id not in GUILD_TOOLS:
  hide()
  return
 show()
 # A live collapse snapshots the pre-hit model, including at an evolution boundary.
 # A saved failure is already over: keep the original bench bounds, not a replay.
 if cracked and Progress.is_formal_series(id):
  var stamp:=id+":"+str(record.get("hits",0))
  if not is_instance_valid(_remnants) or (_shattered_stamp!="" and _shattered_stamp!=stamp):
   var prior:=record.duplicate()
   if String(record.get("last",""))=="shatter":
    prior["hits"]=maxi(0,int(record.get("hits",0))-1)
   _display_model(id,Farm.smithy.form(prior),heat,Color(Progress.STOCK[id]["tint"]),false,int(prior.get("hits",0)))
   _install_shatter(Vector3(.12,0.,0.),_break_plate,false)
  if is_instance_valid(_remnants):
   _shattered_stamp=stamp
   _cracked=true
   return
 if is_instance_valid(_remnants):_cancel_fracture()
 _display_model(id,Farm.smithy.form(record),heat,Color(Progress.STOCK[id]["tint"]),cracked,int(record.get("hits",0)))

func _display_model(family: String,shape: int,heat: int,tint: Color,cracked: bool,level: int) -> void:
 # Only the canonical milestone changes the approved look; raw save metadata cannot
 # select a retired mutation or infusion. Preserve the existing economic grade curve.
 if Progress.is_formal_series(family):
  level=Farm.smithy.visual_milestone({"id":family,"hits":level})
  if family=="iron" or (family not in Progress.INDEPENDENT and level<Progress.FORMAL_LEVELS[2]):
   family="iron"
   tint=Color(Progress.STOCK["iron"]["tint"])
  shape=Farm.smithy.form({"id":family,"hits":level})
 var carrot_form: int=Progress.carrot_stage(level) if family=="carrot_rapier" else -1
 var pepper_form: int=Progress.pepper_stage(level) if family=="ember_pepper_blade" else -1
 var pumpkin_form: int=Progress.pumpkin_stage(level) if family=="pumpkin_blade" else -1
 var milk_tea_form: int=Progress.milk_tea_stage(level) if family=="milk_tea_blade" else -1
 var egg_form: int=Progress.egg_stage(level) if family=="egg_blade" else -1
 var milk_form: int=Progress.milk_stage(level) if family=="milk_blade" else -1
 var streamfish_level: int=Progress.sword_evolution(level)*3 if family=="streamfish_blade" else -1
 var world_tree_level: int=Progress.sword_evolution(level)*3 if family=="world_tree_blade" else -1
 var wool_form: int=Progress.wool_stage(level) if family=="wool_blade" else -1
 var base_form: int=Progress.base_iron_stage(level) if family=="iron" else -1
 @warning_ignore("integer_division")
 var revision:=maxi(0,level-10)/5
 if _key!=family or _carrot_form!=carrot_form or _pepper_form!=pepper_form or _pumpkin_form!=pumpkin_form or _milk_tea_form!=milk_tea_form or _egg_form!=egg_form or _milk_form!=milk_form or _wool_form!=wool_form or _world_tree_level!=world_tree_level or _streamfish_level!=streamfish_level or _base_form!=base_form or _form!=shape or _cracked!=cracked or _revisions!=revision:
  _key=family
  _family=family
  _form=shape
  _base_form=base_form
  _carrot_form=carrot_form
  _pepper_form=pepper_form
  _pumpkin_form=pumpkin_form
  _milk_tea_form=milk_tea_form
  _egg_form=egg_form
  _milk_form=milk_form
  _wool_form=wool_form
  _world_tree_level=world_tree_level
  _streamfish_level=streamfish_level
  _grade=mini(3,shape)
  _apex=maxi(0,shape-3)
  _cracked=cracked
  _revisions=revision
  _tint=tint
  _level=-1
  _rebuild()
 if _level!=level:
  _level=level
  _reshape()
 set_heat(heat)

var _impact_motion:Tween
var _impact_target:MeshInstance3D
var _impact_rest_y:=0.

func recoil(outcome: String,fast: bool) -> void:
 if outcome=="shatter" and is_instance_valid(_remnants):return
 if not is_instance_valid(_blade):return
 if _impact_motion and _impact_motion.is_valid():
  _impact_motion.kill()
  if is_instance_valid(_impact_target):_impact_target.position.y=_impact_rest_y
 _impact_target=_blade
 _impact_rest_y=_blade.position.y
 # A very shallow seat on the anvil, then an elastic spring back. Neither
 # the fitted grip nor any approved mesh is scaled or distorted.
 var dip:=.003 if fast else (.007 if outcome=="crit" else .004)
 var rise:=.005 if fast else (.018 if outcome=="crit" else (.007 if outcome=="chip" else .011))
 _impact_motion=_blade.create_tween()
 _impact_motion.tween_property(_blade,"position:y",_impact_rest_y-dip,.017).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 _impact_motion.tween_property(_blade,"position:y",_impact_rest_y+rise,.036).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
 _impact_motion.tween_property(_blade,"position:y",_impact_rest_y,.054).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 # The contact compositor owns chip heat/cracks; don't tint every surface
 # and race the live temperature controller.

# Active failure is entirely a presentation of the already-resolved real strike.
# No global RNG, no timers that gate input, and no edits to source mesh resources.
var _remnants:Node3D
var _shatter_sources:Array[Dictionary]=[]
var _shattered_stamp:=""
var _shatter_bounds:=AABB()
var _break_point:=Vector3.ZERO
var _break_plate:=-.093
var _break_serial:=0
signal shatter_land(index:int,speed:float)

func prime_fracture(world_hit:Vector3,world_plate:Vector3)->void:
 if not is_instance_valid(_blade) or is_instance_valid(_remnants) or _cracked or not is_visible_in_tree():return
 _install_shatter(to_local(world_hit),to_local(world_plate).y,true)

func _install_shatter(hit:Vector3,plate:float,animated:bool)->void:
 if not is_instance_valid(_blade) or not is_instance_valid(_head):return
 if is_instance_valid(_remnants):_cancel_fracture()
 _break_point=hit
 _break_plate=plate
 _break_serial+=1
 _shatter_bounds=model_bounds()
 var sh:=ShatterMotion.new()
 sh.name="ShatterRemnants"
 add_child(sh)
 var t0:=Time.get_ticks_usec()
 # Geometry needs the live poses and visibility of the real fittings as well as
 # the blade. Only remove the source from view after the snapshot is complete.
 var pieces:=FractureGeometry.build(self,_blade,_head,sh,hit) if animated else []
 sh.set_meta("build_us",Time.get_ticks_usec()-t0)
 sh.set_meta("source_family",_family)
 sh.set_meta("source_level",_level)
 sh.set_meta("piece_count",pieces.size())
 sh.set_meta("live_burst",animated)
 _remnants=sh
 for source in get_children():
  if not source is Node3D or source==sh:continue
  var model_part:=source as Node3D
  _shatter_sources.append({"node":model_part,"visible":model_part.visible,"mode":model_part.process_mode})
  model_part.hide()
  model_part.process_mode=Node.PROCESS_MODE_DISABLED
 if not animated or pieces.is_empty():
  sh.set_process(false)
  return
 sh.plate_contact.connect(_shatter_impact)
 var plate_rect:=Rect2()
 var floor_y:=-INF
 # Bounds of the existing steel top, transformed from the shop into workpiece
 # space. Other ordinary preview owners have no anvil or lower receiving plane.
 if get_parent() is Node3D and get_parent().has_method("zone_screen"):
  var shop:=get_parent() as Node3D
  var low:=to_local(shop.to_global(Vector3(-.93,.921,-.8485)))
  var high:=to_local(shop.to_global(Vector3(.93,.921,-.1915)))
  plate_rect=Rect2(Vector2(low.x,low.z),Vector2(high.x-low.x,high.z-low.z)).abs()
  floor_y=to_local(shop.to_global(Vector3(0.,.09,-.52))).y
 sh.launch(pieces,plate,hit,plate_rect,floor_y)


func _shatter_impact(index:int,speed:float)->void:
 shatter_land.emit(index,speed)

func _cancel_fracture()->void:
 _shattered_stamp=""
 if not is_instance_valid(_remnants):return
 var old:=_remnants
 _remnants=null
 old.hide()
 old.set_process(false)
 remove_child(old)
 old.queue_free()
 for state in _shatter_sources:
  var model_part:Node3D=state.node
  if is_instance_valid(model_part):
   model_part.visible=state.visible
   model_part.process_mode=state.mode
 _shatter_sources.clear()

# Work on fresh arrays of the fractured presentation meshes only. The intact
# source resource, its silhouette and the next blank's normals stay untouched.
# Both faces share a serration field across the width, tapering into the skin.
func _rough_break_rim(mesh:ArrayMesh,proximal:bool)->ArrayMesh:
 if mesh==null or mesh.get_surface_count()!=1:return mesh
 var attrs:=mesh.surface_get_arrays(0)
 var pts:PackedVector3Array=attrs[Mesh.ARRAY_VERTEX]
 var cols:PackedColorArray=PackedColorArray()
 if attrs[Mesh.ARRAY_COLOR]!=null:cols=attrs[Mesh.ARRAY_COLOR]
 var box:=mesh.get_aabb()
 var edge:=box.end.x if proximal else box.position.x
 var phase:=_break_point.z*19.+_break_point.x*4.+.8*float(_break_serial%7)
 for i in pts.size():
  var pt:=pts[i]
  var d:=absf(edge-pt.x)
  if d>.095:continue
  var z:=pt.z/maxf(.06,box.size.z)
  var tooth:=(absf(sin(z*14.+phase))*2.-1.)*.017+(absf(sin(z*24.-phase*.3))*2.-1.)*.008+pt.y*.13
  pt.x+=tooth*(1.-smoothstep(.002,.095,d))
  pts[i]=pt
  if not cols.is_empty() and d<.0025:
   var glint:float=clampf(.5+.45*sin(z*21.+phase)+pt.y*1.8,0.,1.)
   cols[i]=cols[i].lerp(Color("5c5652").lerp(Color("d5baa2"),glint),.55)
 attrs[Mesh.ARRAY_VERTEX]=pts
 if not cols.is_empty():attrs[Mesh.ARRAY_COLOR]=cols
 var out:=ArrayMesh.new()
 out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
 if mesh.surface_get_material(0):out.surface_set_material(0,mesh.surface_get_material(0))
 return out

func set_finish(tint: Color,strength: float) -> void:
 _finish_tint=tint
 _finish_amount=strength

func set_heat(heat: int,facing_heat: float=-1.) -> void:
 if not is_instance_valid(_steel):return
 var warmth:=smoothstep(42.,100.,float(heat))
 var tint_strength:=.06+_grade*.057 if _family=="iron" else .29+_grade*.135
 var cold:=Color("b8c5d2").lerp(_tint,tint_strength)
 _steel.albedo_color=cold.lerp(Color("fa6b39"),warmth*.77)
 _steel.emission=_tint.lerp(Color("ff4a1b"),warmth*.72)
 _steel.emission_energy_multiplier=.014+warmth*.48+_grade*.017
 if _head_material:
  _head_material.albedo_color=_tint.darkened(.16).lerp(Color("ff7b35"),warmth*.70)
  _head_material.emission=Color("f45022")
  _head_material.emission_energy_multiplier=warmth*.46
 var reading:=float(heat) if facing_heat<0. else facing_heat
 var glow:=smoothstep(37.,100.,reading)
 if not is_equal_approx(glow,_prism_heat_hint):
  _prism_heat_hint=glow
  if _prism and _prism_on:_prism.set_shader_parameter("heat_hint",glow)
 var active:=glow>.028 or _finish_amount>.01
 if active:
  if _heat_coat==null:
   _heat_coat=ShaderMaterial.new()
   _heat_coat.shader=HeatCoat
  _heat_coat.set_shader_parameter("temperature",glow)
  _heat_coat.set_shader_parameter("finish_strength",_finish_amount)
  _heat_coat.set_shader_parameter("finish_tint",_finish_tint)
 if active!=_heat_visible:
  _heat_visible=active
  _coat_parts(self)
 _blade.scale.y=1.+.14*glow

func prism(active: bool,phase: float=0.,strength: float=.90) -> void:
 var changed:=_prism_on!=active
 _prism_on=active
 if active:
  if _prism==null:
   _prism=ShaderMaterial.new()
   _prism.shader=Prism
  if changed:_prism.set_shader_parameter("heat_hint",_prism_heat_hint)
  _prism.set_shader_parameter("phase",phase)
  _prism.set_shader_parameter("strength",strength)
 if changed:_coat_parts(self)

func _coat_parts(root: Node3D) -> void:
 if root is GeometryInstance3D:
  if _prism_on and root in _hot_parts:root.set_instance_shader_parameter("forge_rush_hot",1.)
  root.material_overlay=_prism if _prism_on else (_heat_coat if _heat_visible and root in _hot_parts else null)
 for part in root.get_children():
  if part is Node3D:_coat_parts(part)

func _rebuild() -> void:
 _cancel_fracture()
 for child in get_children():
  remove_child(child)
  child.queue_free()
 _steel=_paint(_tint,.53-.046*_grade,.25+.044*_grade)
 _steel.vertex_color_use_as_albedo=true
 _steel.vertex_color_is_srgb=true
 _steel.cull_mode=BaseMaterial3D.CULL_BACK
 _steel.emission_enabled=true
 _head_material=null
 _fragment=null
 _blade=MeshInstance3D.new()
 _blade.material_override=_steel
 if _carrot_form>=0:
  var skin:=ShaderMaterial.new()
  skin.shader=CarrotSkin
  skin.set_shader_parameter("growth",float(_carrot_form))
  _blade.material_override=skin
 add_child(_blade)
 if _carrot_form>=0 and not _cracked:CarrotGrowth.embellish(_blade,_carrot_form)
 if _pepper_form>=0:PepperGrowth.dress(_blade,_pepper_form,_cracked)
 if _pumpkin_form>=0:PumpkinGrowth.dress(_blade,_pumpkin_form,_cracked)
 if _milk_tea_form>=0:MilkTeaGrowth.dress(_blade,_milk_tea_form,_cracked)
 if _egg_form>=0:EggGrowth.dress(_blade,_egg_form,_cracked)
 if _milk_form>=0:MilkGrowth.dress(_blade,_milk_form,_cracked)
 if _streamfish_level>=0:Streamfish.dress(_blade,_streamfish_level,_cracked)
 if _world_tree_level>=0:WorldTree.dress(_blade,_world_tree_level,_cracked)
 if _wool_form>=0:WoolGrowth.dress(_blade,_wool_form,_cracked)
 if _base_form==2 and not _cracked:BaseIron.inlay(_blade)
 if _cracked:
  _fragment=MeshInstance3D.new()
  _fragment.material_override=_blade.material_override if _carrot_form>=0 else _steel
  _fragment.position=Vector3(.11,.023,.13)
  _fragment.rotation.y=-.27
  add_child(_fragment)
  if _pepper_form>=0:PepperGrowth.fragment(_fragment)
  if _pumpkin_form>=0:PumpkinGrowth.fragment(_fragment)
  if _milk_tea_form>=0:MilkTeaGrowth.fragment(_fragment)
  if _egg_form>=0:EggGrowth.fragment(_fragment)
  if _milk_form>=0:MilkGrowth.fragment(_fragment)
  if _streamfish_level>=0:Streamfish.fragment(_fragment)
  if _world_tree_level>=0:WorldTree.fragment(_fragment)
  if _wool_form>=0:WoolGrowth.fragment(_fragment)
 _head=Node3D.new()
 _head.name="WeaponHead"
 add_child(_head)
 _grip=Node3D.new()
 _grip.name="WeaponGrip"
 add_child(_grip)
 if _streamfish_level>=0:Streamfish.workbench_fittings(_grip)
 elif _world_tree_level>=0:WorldTree.workbench_fittings(_grip,_world_tree_level)
 elif _pepper_form>=0:PepperGrowth.fittings(_grip,_pepper_form)
 elif _pumpkin_form>=0:PumpkinGrowth.fittings(_grip,_pumpkin_form)
 elif _milk_tea_form>=0:MilkTeaGrowth.fittings(_grip)
 elif _egg_form>=0:EggGrowth.fittings(_grip)
 elif _milk_form>=0:MilkGrowth.fittings(_grip,_milk_form)
 elif _wool_form>=0:WoolGrowth.fittings(_grip)
 elif _carrot_form>=0:CarrotGrowth.fittings(_grip,_carrot_form,_cracked)
 elif _base_form>=0:BaseIron.fittings(_grip,_base_form)
 else:_build_grip()
 _make_etching()
 if _streamfish_level<0 and _world_tree_level<0 and not _cracked and _base_form<0 and _carrot_form<0 and _pepper_form<0 and _pumpkin_form<0 and _milk_tea_form<0 and _egg_form<0 and _milk_form<0 and _wool_form<0:
  if _family=="pumpkin":_pumpkin_crown()
  elif _family=="corn":_corn_crown()
  elif _family=="field_shield":_shield_fittings()
  elif _family=="mill_hammer":_hammer_fittings()
  elif _family=="reed_spear":_spear_fittings()
  else:_edge_details()
  if _apex>0:_ascendant_parts()
 _hot_parts=_head.find_children("*","GeometryInstance3D",true,false)
 _hot_parts.append(_blade)
 if _fragment:_hot_parts.append(_fragment)
 _coat_parts(self)

func _ascendant_parts() -> void:
 if _family in GUILD_TOOLS:return
 var edge_tint:=_tint.lerp(Color("ead8a9"),.33)
 var span:=.73+_apex*.13
 if _family in FARM_SWORDS:
  # Start the additional leaves at the metal collar, where every blade profile meets the grip.
  for side in [-1,1]:
   _leaf(_head,Vector3(-.37,.032,side*.061),side*(.75+.23*_apex),span,edge_tint)
   if _apex>=2:_leaf(_head,Vector3(-.38,.035,side*.041),PI+side*.55,span*.87,edge_tint)
  return
 for side in [-1,1]:
  var side_edge:=Vector3(-.045 if _family=="iron" else .19,.037,side*(.13+.027*_apex))
  _leaf(_head,side_edge,-side*(1.02+.08*_apex),span,edge_tint)
  if _apex>=3:_leaf(_head,Vector3(-.83,.024,.06*side),PI+side*.48,span*.92,_tint.lightened(.18))
  if _apex>=4:_leaf(_head,Vector3(.55,.061,.25*side),-side*.69,1.03,edge_tint.lightened(.16))
 if _family=="pumpkin" and _apex>=3:
  var counterweight:=_paint(_tint.lightened(.12),.37,.38)
  for i in 6:
   var angle:=i*TAU/6.
   _orb(_head,Vector3(-1.00+cos(angle)*.108,.10,sin(angle)*.115),.17,Vector3(1.,.75,1.),counterweight)
 if _apex>=2:
  var hoop:=TorusMesh.new()
  hoop.inner_radius=.151
  hoop.outer_radius=.186
  hoop.rings=28
  hoop.ring_segments=7
  var collar:=_mesh(_head,hoop,Vector3(.038,.058,0.),_paint(edge_tint,.28,.49))
  collar.scale=Vector3(1.08,1.,1.29+.08*_apex)

func _paint(tint: Color,roughness: float=.62,metallic: float=.13) -> StandardMaterial3D:
 var paint:=StandardMaterial3D.new()
 paint.albedo_color=tint
 paint.roughness=roughness
 paint.metallic=metallic
 return paint

func _mesh(parent: Node3D,shape: Mesh,at: Vector3,paint: Material) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.mesh=shape
 part.material_override=paint
 part.position=at
 parent.add_child(part)
 return part

func _cylinder(parent: Node3D,at: Vector3,length: float,radius: float,tint: Color,sides: int=12,metallic: float=.12) -> MeshInstance3D:
 var ring:=CylinderMesh.new()
 ring.height=length
 ring.top_radius=radius
 ring.bottom_radius=radius*.93
 ring.radial_segments=sides
 ring.rings=0
 var part:=_mesh(parent,ring,at,_paint(tint,.55,metallic))
 part.rotation.z=PI*.5
 return part

func _orb(parent: Node3D,at: Vector3,radius: float,squash: Vector3,paint: Material) -> MeshInstance3D:
 var shape:=SphereMesh.new()
 shape.radius=radius
 shape.height=radius*2.
 shape.radial_segments=12
 shape.rings=6
 var part:=_mesh(parent,shape,at,paint)
 part.scale=squash
 return part

func _leaf(parent: Node3D,at: Vector3,facing: float,length: float,tint: Color) -> void:
 var leaf:=_beveled(PackedVector2Array([Vector2(-.08,0),Vector2(0,-.068),Vector2(.22,-.050),Vector2(.34,0),Vector2(.19,.062),Vector2(0,.051)]))
 var paint:=_paint(tint,.56,.21)
 paint.vertex_color_use_as_albedo=true
 var part:=_mesh(parent,leaf,at,paint)
 part.rotation.y=facing
 part.scale=Vector3(length,.84,length)

func _build_grip() -> void:
 var recipe: Array=GRIPS[_family]
 var length: float=recipe[0]
 var grip_tone:=Color(recipe[2])
 var metal:=Color(recipe[3])
 var radius: float=recipe[1]
 if _family=="iron" and _form<=2 and _mount_iron_grip(length):return
 if _family=="field_shield":
  for side in [-1,1]:
   var brace:=BoxMesh.new()
   brace.size=Vector3(.105,.057,.47+_grade*.043)
   _mesh(_grip,brace,Vector3(side*.19,-.100,0.),_paint(grip_tone,.75,.07))
   for end in [-1,1]:
    _orb(_grip,Vector3(side*.19,-.081,end*(.201+_grade*.022)),.062,Vector3(.91,.54,1.),_paint(metal,.49,.31))
  return
 var left:=-.39-length
 _cylinder(_grip,Vector3(-.39-length*.48,0,0),length,radius,grip_tone,12,.12)
 for i in 4+_grade:
  var t:=float(i+1)/float(5+_grade)
  var grip_wrap:=_cylinder(_grip,Vector3(lerpf(left,-.405,t),0,0),.025+(i%2)*.008,radius*1.07,grip_tone.lightened(.10+i%2*.12),11)
  grip_wrap.rotation.y=sin(i*1.16)*.11
 _cylinder(_grip,Vector3(left,0,0),.09,radius*1.25,metal,6 if _family=="honey" else 12,.42)
 _cylinder(_grip,Vector3(-.38,0,0),.09,radius*1.42,metal.lightened(.10),12,.37)
 if _family in GUILD_TOOLS:return
 if _family in FARM_SWORDS:
  _farm_guard(left,radius,metal)
  return
 if _family in ["honey","iron","fish"]:
  var guard:=BoxMesh.new()
  guard.size=Vector3(.094,.073,.31+_grade*.071)
  var bend:=_mesh(_grip,guard,Vector3(-.36,.005,0),_paint(metal,.44,.53))
  bend.rotation.y=.17 if _family=="iron" else -.24
  if _family=="fish":_leaf(_grip,Vector3(-.36,.044,.04),-1.3,1.11,metal)
 else:
  for side in [-1,1]:
   _leaf(_grip,Vector3(-.395,.037,.028*side),side*(.88+_grade*.14),.81+_grade*.12,Color("5d9054").lerp(_tint,.17))
 _orb(_grip,Vector3(left-.042,.008,0),radius*1.03,Vector3(1.13,.90,1.02),_paint(_tint,.39,.31))

func _mount_iron_grip(length: float) -> bool:
 var packed: PackedScene=load(IRON_PARTS)
 var handle:=packed.instantiate() as Node3D
 var part:=handle.find_child("Sword",true,false) as MeshInstance3D
 if not part or not part.mesh:
  handle.free()
  return false
 var retained:=ArrayMesh.new()
 for index in part.mesh.get_surface_count():
  var material:=part.mesh.surface_get_material(index)
  if material and (material.resource_name.contains("Wood") or material.resource_name=="DarkSteel"):
   var arrays:=part.mesh.surface_get_arrays(index)
   retained.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   retained.surface_set_material(retained.get_surface_count()-1,material)
 if retained.get_surface_count()==0:
  handle.free()
  return false
 handle.name="LicensedWrappedGrip"
 part.mesh=retained
 _grip.add_child(handle)
 handle.rotation.z=-PI*.5
 var box:=Contact.bounds(_grip)
 var fit:=(length+.08)/maxf(.1,box.size.x)
 handle.scale=Vector3.ONE*fit
 handle.position=Vector3(-.32-(length+.08)*.5,0.,0.)-box.get_center()*fit
 return true

func _farm_guard(left: float,radius: float,metal: Color) -> void:
 var fittings:=_paint(metal,.41,.47)
 match _family:
  "carrot_rapier":
   var loop:=TorusMesh.new()
   loop.inner_radius=.121
   loop.outer_radius=.153
   loop.rings=20
   loop.ring_segments=7
   var bow:=_mesh(_grip,loop,Vector3(-.57,.017,.072),fittings)
   bow.scale=Vector3(1.47,1.,.58+_grade*.14)
   _leaf(_grip,Vector3(-.387,.009,0),1.27,.71+_grade*.13,Color("78a46c"))
  "cabbage_blade":
   for side in [-1,1]:
    _leaf(_grip,Vector3(-.398,.018,.032*side),side*1.67,1.12+_grade*.19,metal)
    _leaf(_grip,Vector3(-.43,.04,.027*side),side*.95,.69+_grade*.06,Color("6f9b58"))
  "starberry_saber":
   var guard:=BoxMesh.new()
   guard.size=Vector3(.089,.079,.32+_grade*.063)
   _mesh(_grip,guard,Vector3(-.40,0,0),fittings).rotation.y=-.44
   _leaf(_grip,Vector3(-.43,.036,.063),-1.9,.93+_grade*.10,metal)
   for i in 3:
    var angle:=i*TAU/3.
    _orb(_grip,Vector3(left-.031,.044*cos(angle),.041*sin(angle)),.053,Vector3(1.03,.90,1.04),_paint(Color("8662b4"),.34,.31))
  "mill_twin":
   _cylinder(_grip,Vector3(-.391,0,0),.062,.123+.014*_grade,metal,8,.52)
   for side in [-1,1]:
    _leaf(_grip,Vector3(-.387,0,.07*side),side*1.39,.73+_grade*.16,metal)
   var counterweight:=TorusMesh.new()
   counterweight.inner_radius=.042
   counterweight.outer_radius=.074
   counterweight.rings=16
   counterweight.ring_segments=7
   _mesh(_grip,counterweight,Vector3(left-.075,0,0),fittings)
 _orb(_grip,Vector3(left-.038,0,0),radius*.88,Vector3(1.11,.88,1.04),fittings)

func _pumpkin_crown() -> void:
 _head_material=_paint(_tint,.44,.34)
 _head_material.emission_enabled=true
 var radius:=.39+_grade*.039+_apex*.014
 for i in 9:
  var angle:=float(i)*TAU/9.
  var at:=Vector3(.51+cos(angle)*radius*.41,.116,sin(angle)*radius*.46)
  _orb(_head,at,radius*.70,Vector3(.93,.72,.93),_head_material)
 var crown_y:=.116+radius*.50
 var stem:=_cylinder(_head,Vector3(.48,crown_y+.067,0),.24,.069,Color("616b39"),7)
 stem.rotation=Vector3(.13,0.,-.24)
 for i in 2+_grade:
  var azimuth:=float(i)*TAU/float(2+_grade)
  _leaf(_head,Vector3(.48+.036*cos(azimuth),crown_y,.036*sin(azimuth)),-azimuth,.71+_grade*.066,Color("4e865c").lightened((i%2)*.18))
 if _grade>=2:
  var metal:=_paint(Color("f6bb64"),.36,.50)
  for i in 7:
   var angle:=float(i)*TAU/7.
   _orb(_head,Vector3(.51+cos(angle)*radius*.66,crown_y-.018+.009*cos(angle*3.),sin(angle)*radius*.73),.047,Vector3(.65,1.08,.65),metal)

func _corn_crown() -> void:
 _head_material=_paint(Color("e7af43"),.43,.22)
 _head_material.emission_enabled=true
 _cylinder(_head,Vector3(.21,.035,0),1.13,.068,Color("69744b"),9)
 var grain:=SphereMesh.new()
 grain.radius=.081
 grain.height=.162
 grain.radial_segments=8
 grain.rings=4
 grain.material=_head_material
 var seeds:=MultiMesh.new()
 seeds.transform_format=MultiMesh.TRANSFORM_3D
 seeds.mesh=grain
 seeds.use_colors=true
 _head_material.vertex_color_use_as_albedo=true
 seeds.instance_count=(7+_grade+_apex)*6
 for i in seeds.instance_count:
  var column:=i%6
  @warning_ignore("integer_division")
  var row:=i/6
  var angle:=TAU*(float(column)/6.+.035*row)
  var spread:=sin(PI*(.20+.65*float(row)/float(6+_grade+_apex)))*.096
  var center:=Vector3(.15+.081*row,.125+cos(angle)*spread,sin(angle)*spread)
  seeds.set_instance_color(i,Color("ffe6ac") if (row+column)%3==0 else Color.WHITE)
  seeds.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(.66,.68,.73)),center))
 var kernels:=MultiMeshInstance3D.new()
 kernels.multimesh=seeds
 _head.add_child(kernels)
 for side in [-1,1]:
  _leaf(_head,Vector3(.039,.064,side*.08),side*.61,1.43+_grade*.12,Color("85995a"))
 if _grade>0:_leaf(_head,Vector3(.70+_grade*.059,.091,0),-.13,.99,Color("e3c37c"))

func _edge_details() -> void:
 if _family=="strawberry":
  var seed_paint:=_paint(Color("f4d095"),.45,.27)
  for side in [-1,1]:
   for i in 5+_grade:
    var spread: float=sin(.50+i*.31)*.204*side
    _orb(_head,Vector3(-.22+.098*i,.071,spread),.019,Vector3(1.37,.38,.74),seed_paint)
 if _grade>=2 and _family=="honey":
  for anchor in [Vector2(.37,-.10),Vector2(.55,0),Vector2(.72,-.10),Vector2(.42,.15),Vector2(.67,.13)]:
   var crystal:=_cylinder(_head,Vector3(anchor.x,.067,anchor.y),.042,.068,Color("dfa565"),6,.37)
   crystal.rotation=Vector3(0.,.49,0.)

func _spear_fittings() -> void:
 var collar:=Color("c7b078")
 _cylinder(_head,Vector3(-.37,0.,0.),.207,.083,collar,10,.42)
 for side in [-1,1]:
  _leaf(_head,Vector3(-.36,.016,side*.031),side*(.96+_grade*.26),.68+_grade*.18+_apex*.17,Color("88935e"))

func _shield_fittings() -> void:
 if _form==0:
  var packed: PackedScene=load(SHIELD_PARTS)
  var trim:=packed.instantiate() as Node3D
  trim.name="LicensedShieldFace"
  _head.add_child(trim)
  trim.rotation.z=-PI*.5
  var box:=Contact.bounds(_head)
  var fit:=.53/maxf(.1,maxf(box.size.x,box.size.z))
  trim.scale=Vector3.ONE*fit
  trim.position=Vector3(.05,.107,0.)-box.get_center()*fit
  return
 var rim:=_paint(_foil_color().lerp(_tint,.38),.41,.47)
 _orb(_head,Vector3(.07,.071,0.),.18+_grade*.023,Vector3(1.,.40,1.),rim)
 var hoop:=TorusMesh.new()
 hoop.inner_radius=.208+_grade*.024
 hoop.outer_radius=hoop.inner_radius+.027
 hoop.rings=32
 hoop.ring_segments=6
 _mesh(_head,hoop,Vector3(.07,.063,0.),rim)
 var studs:=_shield_spokes()
 for i in studs:
  var angle:=TAU*i/studs
  var at:=_shield_orbit(angle)
  _orb(_head,at,.029+_apex*.003,Vector3(1.,.61,1.),rim)

func _shield_spokes() -> int:
 return 8+_grade*2

func _shield_orbit(angle: float) -> Vector3:
 var spread:=.46+_grade*.045+_apex*.012
 return Vector3(.07+cos(angle)*spread*1.14,.066,sin(angle)*spread*.89)

func _hammer_fittings() -> void:
 _head_material=_paint(_tint,.49,.53)
 _head_material.emission_enabled=true
 var width:=.53+_grade*.077+_apex*.028
 var craft:=MeshCraft.new()
 var height:=.26+_grade*.040
 var crown:=Vector3(.20,.01+height*.5,0.)
 var gilt:=Color("dca358")
 var slate:=Color("53616a")
 craft.rounded_box(Vector3(.20,.01,0.),Vector3(.31+_apex*.035,height,width),.044,"MillStone",_tint)
 for side in [-1,1]:
  var plate:=Vector3(.33+_grade*.03,.33+_grade*.035,.091+_apex*.020)
  var center:=Vector3(.20,.015,side*width*.478)
  craft.rounded_box(center,plate,.03,"Slate",slate)
  for i in 2+_grade:
   var rivet:=center+Vector3(lerpf(-.106,.106,float(i)/(1+_grade)),plate.y*.5,0.)
   craft.rod(rivet-Vector3.UP*.005,rivet+Vector3.UP*.015,.019,"WheatGold",gilt,.014,6)
 # The mill badge is readable from the fixed bench camera.
 craft.rod(crown-Vector3.UP*.006,crown+Vector3.UP*.012,.127,"WheatGold",gilt,.123,12)
 craft.rod(crown+Vector3.UP*.010,crown+Vector3.UP*.018,.101,"Slate",slate,.098,12)
 for i in 4:
  var spoke:=Vector3(.061,.021,0.).rotated(Vector3.UP,i*PI*.5+.34)
  craft.rod(crown+spoke*.40,crown+spoke*1.45,.012,"WheatGold",gilt,.023,5)
 craft.rod(crown+Vector3.UP*.016,crown+Vector3.UP*.045,.038,"WheatGold",gilt,.027,8)
 craft.mount(_head,{"MillStone":_head_material,"Slate":_paint(slate,.48,.32),"WheatGold":_paint(gilt,.43,.39)})

func _guild_outline() -> Array:
 match _key:
  "reed_spear":
   var tip:=.67+_grade*.155
   var width:=.105+_grade*.030
   return [Vector2(-.43,-.058),Vector2(-.02,-width),Vector2(.28,-width*1.23),Vector2(tip,0.),
    Vector2(.28,width*1.23),Vector2(-.02,width),Vector2(-.43,.058)]
  "mill_hammer":
   return [Vector2(-.43,-.082),Vector2(.14,-.08),Vector2(.14,.08),Vector2(-.43,.082)]
 var shield: Array=[]
 var span:=.55+_grade*.071+_apex*.026
 for i in 22:
  var angle:=i*TAU/22.
  var scallop:=1.+cos(angle*6.)*(.018+.006*_grade+.005*_apex)
  shield.append(Vector2(.07+cos(angle)*span*1.15,sin(angle)*span)*scallop)
 return shield

func _foil_color() -> Color:
 return Color(FOIL[0])

# One faceted harvest motif per family. Outline, foil and enamel share a
# single surface; even the mirrored face needs no extra material or draw call.
func _enamel_mark() -> ArrayMesh:
 var outline: Array=[Vector2(-1,0),Vector2(0,-1),Vector2(1,0),Vector2(0,1)]
 match _family:
  "starberry_saber","moonpumpkin":
   outline=[Vector2(-1,0),Vector2(-.26,-.32),Vector2(0,-1),Vector2(.26,-.32),
    Vector2(1,0),Vector2(.26,.32),Vector2(0,1),Vector2(-.26,.32)]
  "honey","mill_hammer","mill_twin":
   outline=[Vector2(-1,0),Vector2(-.50,-.86),Vector2(.50,-.86),Vector2(1,0),Vector2(.50,.86),Vector2(-.50,.86)]
  "wheat","reed_spear","cabbage_blade","field_shield","carrot_rapier","corn":
   outline=[Vector2(-1,0),Vector2(-.27,-.87),Vector2(.36,-.73),Vector2(1,0),Vector2(.36,.73),Vector2(-.27,.87)]
  "fish":
   outline=[Vector2(-1,-.88),Vector2(.26,-.66),Vector2(1,0),Vector2(.26,.66),Vector2(-1,.88),Vector2(-.56,0)]
 var gem:=_tint.darkened(.24)
 if _family=="iron":gem=Color("d65735")
 if _family =="mill_twin":gem=Color("5687ac")
 var foil:=_foil_color()
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in outline.size():
  var a: Vector2=outline[i]
  var b: Vector2=outline[(i+1)%outline.size()]
  var outer_a:=Vector3(a.x,0.,a.y)
  var outer_b:=Vector3(b.x,0.,b.y)
  var rim_a:=Vector3(a.x*.78,.003,a.y*.78)
  var rim_b:=Vector3(b.x*.78,.003,b.y*.78)
  var core_a:=Vector3(a.x*.53,.005,a.y*.53)
  var core_b:=Vector3(b.x*.53,.005,b.y*.53)
  _face(surface,outer_a,outer_b,rim_a,Color("51383b"),Vector3.UP)
  _face(surface,outer_b,rim_b,rim_a,Color("51383b"),Vector3.UP)
  _face(surface,rim_a,rim_b,core_a,foil,Vector3.UP)
  _face(surface,rim_b,core_b,core_a,foil,Vector3.UP)
  _face(surface,core_a,core_b,Vector3.UP*.012,gem.lightened(.45 if a.y<0. else 0.),Vector3.UP)
 var gilding:=_paint(Color.WHITE,.43,.25)
 gilding.vertex_color_use_as_albedo=true
 gilding.vertex_color_is_srgb=true
 surface.set_material(gilding)
 return surface.commit()

func _make_etching() -> void:
 _etching=MultiMesh.new()
 _etching.transform_format=MultiMesh.TRANSFORM_3D
 _etching.mesh=_enamel_mark()
 _etching.instance_count=MARKS*2
 var display_marks:=MultiMeshInstance3D.new()
 display_marks.multimesh=_etching
 display_marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Keep marks flush as the warm material expands and as the player flips it.
 _blade.add_child(display_marks)

func _reshape() -> void:
 if _streamfish_level>=0 or _world_tree_level>=0:
  _etching.visible_instance_count=0
  return
 if _pepper_form>=0 or _pumpkin_form>=0 or _milk_tea_form>=0 or _egg_form>=0 or _milk_form>=0 or _wool_form>=0:
  _etching.visible_instance_count=0
  return
 if _carrot_form>=0:
  _blade.mesh=null if not _cracked and CarrotGrowth.has_custom_body(_carrot_form) else CarrotGrowth.body(_carrot_form,1 if _cracked else 0)
  if _cracked:
   _blade.mesh=_rough_break_rim(_blade.mesh,true)
   _fragment.mesh=_rough_break_rim(CarrotGrowth.body(_carrot_form,2),false)
  _etching.visible_instance_count=0
  return
 if _base_form>=0:
  _blade.mesh=BaseIron.blade(_base_form,1 if _cracked else 0)
  if _cracked:
   _blade.mesh=_rough_break_rim(_blade.mesh,true)
   _fragment.mesh=_rough_break_rim(BaseIron.blade(_base_form,2),false)
  _etching.visible_instance_count=0
  return
 var old_profile: Array=BLANK
 if _key in GUILD_TOOLS:old_profile=_guild_outline()
 elif _grade>0:old_profile=PROFILES.get(_key,PROFILES.iron)[_grade-1]
 var rough_farm_blade:=_grade==0 and _key in FARM_SWORDS
 if rough_farm_blade:old_profile=PROFILES[_key][0]
 var vertices: Array=HARVEST_PROFILES.get(_family,old_profile)
 if _family in ["pumpkin","corn"]:vertices=BLANK
 var gain:=.006*minf(128.,float(_level))+.085*sin(float(_level%5)*.61)
 var canopy:=.79+_grade*.080+_apex*.079
 var points:=PackedVector2Array()
 for vertex_copy in vertices:
  var vertex: Vector2=vertex_copy
  if rough_farm_blade:vertex.x=lerpf(-.43,vertex.x,.66)
  var edge:=smoothstep(-.40,.72,vertex.x)
  var arc:=sin(clampf((vertex.x+.40)/1.40,0.,1.)*PI)
  vertex.x+=edge*(gain*.36+_grade*.042+_apex*.032)
  vertex.y=vertex.y*(1.+arc*gain)*canopy+edge*sin(vertex.x*3.)*_apex*.027
  # The mill badge already grows with its family, so the inset stays tucked away.
  points.append(vertex_copy if _family=="mill_hammer" else vertex)
 _head.scale=Vector3(1.+gain*.11,1.+gain*.095,1.+gain*.17)
 _head.rotation.y=.06*sin(float(_level)*.44)
 _grip.scale=Vector3(1.+gain*.06,1.+.021*_grade,1.+.021*_grade)
 _shape_marks(points)
 if _cracked:
  var cut:=PackedVector2Array([Vector2(.08,-2.),Vector2(.14,-2.),Vector2(.22,2.),Vector2(.17,2.)])
  var shards:=Geometry2D.clip_polygons(points,cut)
  if shards.size()>=2:
   _blade.mesh=_beveled(shards[0])
   _fragment.mesh=_beveled(shards[1])
   return
 _blade.mesh=_beveled(points)

# Follow the curved or split silhouette, not a generic row down the middle.
# A vertical slice can yield several disjoint spans; do not bridge the gaps.
func _shape_marks(points: PackedVector2Array) -> void:
 _etching.visible_instance_count=0
 if _cracked or _level<=0:return
 var extent:=Rect2(points[0],Vector2.ZERO)
 for point in points:extent=extent.expand(point)
 if _family=="field_shield":
  if _grade==0:return
  var spokes:=_shield_spokes()
  for i in spokes:
   var angle:=TAU*(i+.5)/spokes
   var spot:=_head.transform*_shield_orbit(angle)
   _stamp(points,Vector2(spot.x,spot.z),angle-_head.rotation.y,Vector2(.098+.009*_apex,.052))
  return
 var count:=mini(5,1+ceili(sqrt(float(_level))))
 var stop:=extent.end.x-extent.size.x*.20
 if _family in ["pumpkin","mill_hammer","corn"]:
  stop=-.076
  count=mini(count,2)
 if _family=="honey" and _grade>=2:
  stop=.20
  count=mini(count,3)
 var spacing:=(stop+.203)/float(count-1)
 for i in count:
  var x:=-.203+spacing*i
  var crossings:=PackedFloat32Array()
  for j in points.size():
   var a:=points[j]
   var b:=points[(j+1)%points.size()]
   if (a.x>x)==(b.x>x):continue
   crossings.append(lerpf(a.y,b.y,(x-a.x)/(b.x-a.x)))
  crossings.sort()
  for j in range(0,crossings.size()-1,2):
   var center:=Vector2(x,(crossings[j]+crossings[j+1])*.5)
   var size:=minf(spacing*.41,.136 if i==1 else (.046 if i%2==0 else .074))
   var width:=minf(size*.88,(crossings[j+1]-crossings[j])*.28)
   if _family in ["wheat","reed_spear","cabbage_blade"] and _grade>0:
    size=minf(spacing*.43,lerpf(.118,.072,float(i)/count))
    for side: float in [-1.,1.]:
     var offset:=minf(size*.87,(crossings[j+1]-crossings[j])*.215)
     _stamp(points,center+Vector2(0.,offset*side),side*.53,Vector2(size,offset*.63))
   else:
    _stamp(points,center,0.,Vector2(size,width))

func _stamp(points: PackedVector2Array,center: Vector2,angle: float,size: Vector2) -> void:
 var slot:=_etching.visible_instance_count
 if slot+2>_etching.instance_count or not Geometry2D.is_point_in_polygon(center,points):return
 var radius:=maxf(size.x,size.y)
 for i in points.size():
  var edge:=Geometry2D.get_closest_point_to_segment(center,points[i-1],points[i])
  radius=minf(radius,center.distance_to(edge)*.96)
 size*=radius/maxf(size.x,size.y)
 if minf(size.x,size.y)<.012:return
 for side in [1.,-1.]:
  var basis:=Basis(Vector3.UP,-angle).scaled_local(Vector3(size.x,1.,size.y))
  if side<0.:basis=basis*Basis(Vector3.RIGHT,PI)
  var origin:=Vector3(center.x,side*(FACE_HEIGHT+.001),center.y)
  _etching.set_instance_transform(slot,Transform3D(basis,origin))
  slot+=1
 _etching.visible_instance_count=slot

func workbench_depth_limit() -> float:
 if _streamfish_level>=30:return .88
 if _streamfish_level>=27:return 1.02
 if _streamfish_level>=0:return .94
 if _world_tree_level>=30:return .78
 if _world_tree_level>=27:return .94
 if _world_tree_level>=18:return 1.10
 if _world_tree_level>=0:return .94
 # The supernatural islands hover over the anvil rather than resting on it.
 if _milk_form>=3:return 1.19
 if _milk_form>=0:return .94
 if _wool_form>=2:return 1.19
 if _wool_form>=0:return .94
 if _egg_form>=4:return 1.19
 if _egg_form>=0:return .94
 if _milk_tea_form>=4:return 1.15
 if _milk_tea_form>=0:return .90
 if _pumpkin_form>=6:return 1.14
 if _pumpkin_form>=3:return .98
 if _pumpkin_form>=0:return .88
 if _pepper_form==7:return 1.10
 if _pepper_form==6:return .94
 if _pepper_form in [4,5]:return .83
 return .88 if _carrot_form==6 else (.79 if _carrot_form==7 else .68)

func model_bounds() -> AABB:
 if is_instance_valid(_remnants):return _shatter_bounds
 var box:=AABB()
 var inverse:=global_transform.affine_inverse()
 for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
  if not part.mesh or part.has_meta("forge_fit_ignore"):continue
  var piece: AABB=(inverse*part.global_transform)*part.mesh.get_aabb()
  box=box.merge(piece)
 return box

func _beveled(points: PackedVector2Array) -> ArrayMesh:
 if Geometry2D.triangulate_polygon(points).is_empty():
  points=Geometry2D.convex_hull(points)
  points.remove_at(points.size()-1)
 # The sheet is the cap. Keep the existing outer footprint, but put its
 # wider ring at the rim rather than on top, where it used to hide the bevel.
 var inset:=points
 var orientation: float=-1. if Geometry2D.is_polygon_clockwise(points) else 1.
 for width in [.023,.010]:
  var candidate:=_rim_outline(points,orientation,width)
  if Geometry2D.triangulate_polygon(candidate).size()!=(points.size()-2)*3:continue
  points=candidate
  break
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var field:=inset
 if _grade>0 and not _cracked and inset.size()>=6:
  var lining:=_rim_outline(inset,-orientation,.014)
  if Geometry2D.triangulate_polygon(lining).size()==(inset.size()-2)*3:
   field=lining
 var indices := Geometry2D.triangulate_polygon(field)
 for side in [-1.,1.]:
  for t in range(0,indices.size(),3):
   var cap:=PackedVector3Array()
   for i in 3:
    var point:=field[indices[t+i]]
    cap.append(Vector3(point.x,side*FACE_HEIGHT,point.y))
   var pigment:=Color("8797aa") if _grade==0 else Color("a4b5c6")
   _face(surface,cap[0],cap[1],cap[2],pigment,Vector3.UP*side)
 for i in points.size():
  var after := (i+1)%points.size()
  var a:=points[i]
  var b:=points[after]
  var aa:=inset[i]
  var bb:=inset[after]
  var outward: Vector2=(b-a).normalized().orthogonal()*orientation
  var rim_normal:=Vector3(outward.x,0.,outward.y)
  var edge_a:=Vector3(a.x,EDGE_HEIGHT,a.y)
  var edge_b:=Vector3(b.x,EDGE_HEIGHT,b.y)
  var back_a:=edge_a-Vector3.UP*EDGE_HEIGHT*2.
  var back_b:=edge_b-Vector3.UP*EDGE_HEIGHT*2.
  _face(surface,edge_a,edge_b,back_a,Color("798895"),rim_normal)
  _face(surface,edge_b,back_b,back_a,Color("798895"),rim_normal)
  for side in [-1.,1.]:
   var outer_a:=Vector3(a.x,side*EDGE_HEIGHT,a.y)
   var outer_b:=Vector3(b.x,side*EDGE_HEIGHT,b.y)
   var ridge_a:=Vector3(aa.x,side*FACE_HEIGHT,aa.y)
   var ridge_b:=Vector3(bb.x,side*FACE_HEIGHT,bb.y)
   var normal: Vector3=rim_normal+Vector3.UP*side
   var glint:=Color("ffefc4") if _apex>=2 else Color("f2fafb")
   _face(surface,outer_a,outer_b,ridge_a,glint,normal)
   _face(surface,outer_b,ridge_b,ridge_a,glint,normal)
   if field[i]!=aa or field[after]!=bb:
    var inner_a:=Vector3(field[i].x,side*FACE_HEIGHT,field[i].y)
    var inner_b:=Vector3(field[after].x,side*FACE_HEIGHT,field[after].y)
    var thread:=Color("f4db99") if _apex>0 else Color("738999")
    _face(surface,ridge_a,ridge_b,inner_a,thread,Vector3.UP*side)
    _face(surface,ridge_b,inner_b,inner_a,thread,Vector3.UP*side)
 return surface.commit()

func _rim_outline(points: PackedVector2Array,orientation: float,width: float) -> PackedVector2Array:
 var rim:=PackedVector2Array()
 for i in points.size():
  var incoming:=points[i]-points[posmod(i-1,points.size())]
  var outgoing:=points[(i+1)%points.size()]-points[i]
  var outward_a:=incoming.normalized().orthogonal()*orientation
  var outward_b:=outgoing.normalized().orthogonal()*orientation
  var direction:=(outward_a+outward_b).normalized()
  var distance:=minf(width/maxf(.32,direction.dot(outward_b)),minf(incoming.length(),outgoing.length())*.29)
  rim.append(points[i]+direction*distance)
 return rim

func _face(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color,outward: Vector3) -> void:
 var normal: Vector3=(b-a).cross(c-a).normalized()
 if normal.is_zero_approx():return
 var reverse:=normal.dot(outward)>0.
 if not reverse:normal=-normal
 _vertex(surface,a,tint,normal)
 _vertex(surface,c if reverse else b,tint,normal)
 _vertex(surface,b if reverse else c,tint,normal)

func _vertex(surface: SurfaceTool,point: Vector3,tint: Color,normal: Vector3) -> void:
 surface.set_color(tint)
 surface.set_normal(normal)
 surface.add_vertex(point)
