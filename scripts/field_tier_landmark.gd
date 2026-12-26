extends Node3D
## Upright field furniture on the old reservoir corner, never a pipe source.
## Readable geometry changes are earned by the actual section level.
## Six ceramic gauges indicate ready reserves on growing beds (0–6),
## not pump capacity or an additional pool of water.
const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const OAK:=Color("79573e")
const LIGHT:=Color("bc936a")
const SAND:=Color("d8b88c")
const IRON:=Color("64766c")
const COPPER:=Color("b9935c")
const BRICK:=Color("ad7759")
const ROCK:=Color("9a9a86")
const TILE:=Color("668a7e")
const DARK:=Color("454e45")
const JADE:=Color("92b9a5")
const SOIL:=Color("544231")
const EARTH:=Color("79604a")
const LOAM:=Color("a68a62")
const MAX_WIDTH:=.42
const MAX_DEPTH:=.44
var _shape: Node3D
var _reservoir: Node3D
var _gauges: Array[MeshInstance3D]=[]
var _stamp: String=""
var _actual_reserve: int=-1
var _cistern_owned:=false
var _active_mat: StandardMaterial3D
var _empty_mat: StandardMaterial3D
var _level:=0

func _ready()->void:
 set_meta("batchable",false)
 _reservoir=Node3D.new()
 _reservoir.name="ReserveVessel"
 _reservoir.set_meta("batchable",false)
 add_child(_reservoir)
 _reservoir.hide()
 _active_mat=StandardMaterial3D.new()
 _active_mat.albedo_color=Color("73b7cc")
 _active_mat.roughness=.42
 _empty_mat=StandardMaterial3D.new()
 _empty_mat.albedo_color=Color("574b3f")
 _empty_mat.roughness=.94

func sync(level: int,choice: String,ready: int,gem: Color)->void:
 var stamp:=str([level,choice,gem.to_html()])
 if _stamp!=stamp:
  _stamp=stamp
  _level=level
  if is_instance_valid(_shape):
   remove_child(_shape);_shape.queue_free();_shape=null
  _gauges.clear()
  for part in _reservoir.get_children():
   _reservoir.remove_child(part);part.queue_free()
  _actual_reserve=-1
  if level<2:
   _reservoir.hide()
   visible=false
   return
  visible=true
  _shape=Node3D.new()
  _shape.name="CraftedFixture"
  add_child(_shape)
  _build(level,choice,gem)
  set_custom_cistern(_cistern_owned)
 if level<2:return
 if _actual_reserve==ready:return
 _actual_reserve=clampi(ready,0,6)
 for i in _gauges.size():
  _gauges[i].material_override=_active_mat if i<_actual_reserve else _empty_mat
 set_meta("ready_reserves",_actual_reserve)

func set_custom_cistern(value: bool)->void:
 _cistern_owned=value
 # Custom supply already has a working tank. Do not place a duplicate
 # tank model beside it; the crop-specific reserve ledger remains valid.
 if is_instance_valid(_reservoir):_reservoir.visible=_level>=2 and not value

func _build(level:int,choice:String,gem:Color)->void:
 var c:=Craft.new()
 # A stone plinth eventually replaces the plain timber foot. No inflated
 # foundation: the surveyed corner remains no larger than its old barrel.
 c.box(Vector3(0,.033,0),Vector3(.37,.066,.33),"Foundation",ROCK if level>=4 else OAK)
 if level>=4:
  for x in [-.115,.115]:
   c.box(Vector3(x,.086,0),Vector3(.115,.054,.27),"MortaredBlock",ROCK)
  c.box(Vector3(0,.117,0),Vector3(.34,.018,.28),"Capstone",SAND)
  # A specimen of the bought enriched soil: inset layers, not a raised
  # surface colliding with mature plant roots.
  var samples:=[SOIL,EARTH,LOAM]
  for i in 3:
   c.box(Vector3(.035,.151+i*.033,.145),Vector3(.22,.030,.030),"SoilLayer%d"%i,samples[i])
 # Two closely spaced uprights, a joined crosspiece and ceramic ledger
 # face clearly separated from the actual reservoir.
 for x in [-.16,.16]:
  c.box(Vector3(x,.293,-.126),Vector3(.04,.47,.05),"Posts",OAK)
  c.box(Vector3(x,.117,-.126),Vector3(.05,.08,.058),"MetalFeet",IRON)
 c.box(Vector3(0,.470,-.126),Vector3(.35,.045,.05),"Crossbar",LIGHT)
 c.box(Vector3(0,.356,-.104),Vector3(.302,.198,.028),"GaugeFrame",TILE if level>=4 else OAK)
 c.box(Vector3(0,.356,-.086),Vector3(.264,.16,.010),"GaugePottery",SAND)
 for i in 6:
  var x:float=(float(i%3)-1.)*.086
  var y:float=.318+floori(float(i)/3.)*.075
  # A two-row, three-column status grid: unused and spent stay unglazed.
  c.rod(Vector3(x,y,-.078),Vector3(x,y,-.068),.034,"LedgerRim",COPPER,.034,12)
  var pip:=MeshInstance3D.new()
  var mesh:=CylinderMesh.new()
  mesh.top_radius=.026;mesh.bottom_radius=.026;mesh.height=.007;mesh.radial_segments=12
  pip.mesh=mesh
  pip.name="Ready%d"%i
  _shape.add_child(pip)
  pip.position=Vector3(x,y,-.064)
  pip.rotation.x=PI*.5
  _gauges.append(pip)
 var tank=Craft.new()
 tank.rod(Vector3(0,.132,.025),Vector3(0,.279,.025),.117,"StaveVessel",LIGHT,.126,14)
 tank.rod(Vector3(0,.265,.025),Vector3(0,.289,.025),.134,"Hoop",IRON,.134,14)
 tank.rod(Vector3(0,.141,.025),Vector3(0,.155,.025),.12,"LowerHoop",IRON,.12,14)
 tank.rod(Vector3(0,.284,.025),Vector3(0,.294,.025),.111,"Lid",OAK,.111,14)
 # Stepped lid, handle and wood joinery; intentionally no false tap.
 tank.rod(Vector3(-.045,.310,.025),Vector3(.045,.310,.025),.013,"LidHandle",COPPER,.013,8)
 for x in [-.045,.045]:tank.rod(Vector3(x,.287,.025),Vector3(x,.309,.025),.009,"HandlePost",COPPER)
 Trim._mount(_reservoir,tank,"CooperedTank")
 if level>=3:
  if choice=="quality":_grading_roof(c,level)
  else:_breeding_roof(c,level)
 else:
  # Lv2 is visibly a water pot with a plain rack; there is no roof or
  # processing station until the player chooses a specialty.
  c.box(Vector3(0,.512,-.08),Vector3(.36,.033,.195),"PlainShelf",LIGHT)
 if level>=5:
  # Inlaid faceted mineral badge marks the real elemental yield upgrade.
  # It is neither a nozzle nor a lamp: color and geometry, no emission.
  _crested_gem(c,gem)
 Trim._mount(_shape,c,"LevelCraft")

func _grading_roof(c:RefCounted,level:int)->void:
 # Three shallow sample dishes visible on a shelf under a sloped slate
 # canopy. This low, wide silhouette differs from the upright seed rack.
 c.box(Vector3(0,.542,-.018),Vector3(.37,.038,.26),"SortShelf",LIGHT)
 for i in 3:
  var x:float=(i-1)*.111
  c.rod(Vector3(x,.57,.016),Vector3(x,.595,.016),.047,"SampleCeramics",SAND,.050,12)
  c.rod(Vector3(x,.596,.016),Vector3(x,.601,.016),.037,"Grade%d"%i,[Color("a8b690"),Color("e0c08a"),Color("c98d6d")][i],.036,10)
 for x in [-.154,.154]:
  c.box(Vector3(x,.623,-.096),Vector3(.032,.18,.035),"GradeSupports",OAK)
  c.rod(Vector3(x,.57,-.081),Vector3(x,.694,.03),.015,"GradeBraces",LIGHT,.012,6)
 var roof:=BoxMesh.new()
 roof.size=Vector3(.408,.031,.28)
 var slope:=Basis(Vector3.RIGHT,-.21)
 c.add(roof,Transform3D(slope,Vector3(0,.713,-.032)),"SlateAwning",TILE if level>=4 else ROCK)

func _breeding_roof(c:RefCounted,level:int)->void:
 # Taller open triangular seed-DNA selection rack. Its individual seed
 # drawers and arch create a distinctly upright profile.
 for x in [-.156,.156]:
  c.box(Vector3(x,.640,-.076),Vector3(.032,.29,.039),"SeedUprights",OAK)
  c.rod(Vector3(x,.765,-.076),Vector3(0,.889,-.076),.024,"Truss",LIGHT,.024,7)
  c.rod(Vector3(x,.515,.075),Vector3(x,.745,-.076),.014,"SeedBrace",IRON,.014,6)
 for y in [.553,.662]:
  c.box(Vector3(0,y,-.039),Vector3(.31,.024,.182),"SeedShelf",LIGHT)
  for i in 2:
   var x:float=(i-.5)*.14
   c.box(Vector3(x,y+.04,-.035),Vector3(.125,.065,.14),"SeedDrawers",JADE if level>=4 else LIGHT)
   c.rod(Vector3(x-.023,y+.045,.043),Vector3(x+.023,y+.045,.043),.007,"DrawerHandles",COPPER,.007,7)
 c.box(Vector3(0,.773,-.076),Vector3(.31,.03,.055),"SeedTie",OAK)

func _crested_gem(c:RefCounted,gem:Color)->void:
 var y:=.842 if "SlateAwning" in c.groups else .968
 var p:=Vector3(0,y,-.076)
 c.rod(p-Vector3.UP*.069,p-Vector3.UP*.037,.093,"StoneFinial",ROCK,.064,8)
 for side in [-1.,0.,1.]:
  var base:=p+Vector3(side*.067,-.031,0)
  var top:=base+Vector3(side*.026,.091 if side==0. else .056,0)
  c.rod(base,lerp(base,top,.68),.031,"MineralInlays",gem,.038,6)
  c.rod(lerp(base,top,.68),top,.038,"MineralInlays",gem,.002,6)
