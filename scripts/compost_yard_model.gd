extends Node3D
## Passive farm model: only durable Farm stage selects the visual. No collision,
## timer, shopping prompt, or separate copy of the flower-bed state.
const Craft := preload("res://scripts/mesh_craft.gd")
const SOURCE := "res://assets/farm_compost/slatted_timber_compost_bin_cc0.glb"
const FOOT := Vector2(9.64,8.39)
const DRESSING_HALF := Vector2(.72,.72)
const WOOD := Color("936e4d")
const LIGHT := Color("ab8359")
const IRON := Color("5c675d")
const STONE := Color("a7977d")
const SOIL := Color("4a392c")
const CRUMBS := Color("72583c")
const STRAW := Color("b79a64")

var visual_stage := ""
var _lid: Node3D
var _raw: Node3D
var _curing: Node3D
var _finished: Node3D
var _empty: Node3D

func setup(land: Node3D) -> void:
 name="CompostYard"
 position=land.ground_position(FOOT)
 rotation.y=deg_to_rad(-52.)
 _raw=_part("RawLayers")
 _curing=_part("CuringMix")
 _finished=_part("FinishedCrumbs")
 _empty=_part("EmptyBinFloor")
 var shell:=_import_shell()
 if is_instance_valid(shell):
  add_child(shell)
  shell.scale*=.88
  var pivot:=shell.find_child("lid",true,false) as Node3D
  var soil:=shell.find_child("*slatted-soil",true,false) as Node3D
  var scraps:=shell.find_child("*slatted-leaf",true,false) as Node3D
  if is_instance_valid(pivot) and is_instance_valid(soil) and is_instance_valid(scraps):
   pivot.reparent(self,true)
   pivot.name="Lid"
   _lid=pivot
   soil.reparent(_raw,true)
   scraps.reparent(_raw,true)
   set_meta("uses_cc0_shell",true)
   # Sampling original open/close animation would add a playhead unrelated to
   # actual deadlines; pose the existing pivot from the durable stage instead.
   for player:Node in shell.find_children("*","AnimationPlayer",true,false):
    player.get_parent().remove_child(player)
    player.queue_free()
  else:
   remove_child(shell)
   shell.queue_free()
 if not is_instance_valid(_lid):
  _build_fallback()
  set_meta("uses_cc0_shell",false)
 _details()
 update_from_farm()

func _import_shell() -> Node3D:
 if ResourceLoader.exists(SOURCE,"PackedScene"):
  return (load(SOURCE) as PackedScene).instantiate() as Node3D
 # The checked-in GLB also works in a fresh script-only checkout.
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 if doc.append_from_file(SOURCE,state)!=OK:return null
 return doc.generate_scene(state) as Node3D

func _part(label: String) -> Node3D:
 var n:=Node3D.new()
 n.name=label
 add_child(n)
 return n

func _build_fallback() -> void:
 var timber:=Craft.new()
 for sx:float in [-1.,1.]:
  for sz:float in [-1.,1.]:
   timber.box(Vector3(sx*.447,.372,sz*.447),Vector3(.067,.744,.067),"BinPosts",LIGHT)
 for i in 6:
  var y:=.065+float(i)*.12
  for side:float in [-1.,1.]:
   timber.box(Vector3(0,y,side*.431),Vector3(.906,.085,.040),"Slats",WOOD)
   timber.box(Vector3(side*.431,y,0),Vector3(.040,.085,.906),"Slats",WOOD)
 timber.mount(self)
 _lid=_part("Lid")
 _lid.position=Vector3(0,.751,-.438)
 timber=Craft.new()
 for i in 6:
  timber.box(Vector3(-.405+i*.162,.025,.444),Vector3(.152,.050,.949),"LidBoards",LIGHT)
 timber.mount(_lid)

func _details() -> void:
 # Small pins and lever follow the original lid, outside the service opening.
 var kit:=Craft.new()
 for x:float in [-.340,.338]:
  kit.box(Vector3(x,.020,.412),Vector3(.17,.055,.94),"WeatheredSkids",STONE)
  kit.rod(Vector3(x-.053,.729,-.454),Vector3(x+.053,.729,-.454),.022,"HingePins",IRON,.022,8)
 for x:float in [-.371,.368]:
  kit.box(Vector3(x,.235,.458),Vector3(.052,.34,.026),"FrontSlatRail",IRON)
 var cloth:=Vector3(.54,.083,.070)
 kit.egg(cloth,Vector3(.25,.130,.32),"SpareCanvas",Color("c7ac83"),Basis(Vector3.UP,.16),10)
 kit.mount(self)
 var handle:=Craft.new()
 for x:float in [-.070,.070]:
  handle.rod(Vector3(x,.029,.764),Vector3(x,.072,.764),.012,"HandleFeet",IRON,.011,6)
 handle.rod(Vector3(-.070,.072,.764),Vector3(.070,.072,.764),.022,"OakGrip",LIGHT,.022,8)
 handle.mount(_lid)
 var floor:=Craft.new()
 for x:float in [-.23,0.,.23]:
  floor.box(Vector3(x,.089,0),Vector3(.208,.046,.715),"SweptBase",WOOD)
 floor.mount(_empty)
 var ferment:=Craft.new()
 ferment.egg(Vector3(0,.479,.022),Vector3(.75,.28,.73),"SettlingLoam",Color("675137"),Basis.IDENTITY,12)
 var crumbs:=Craft.new()
 crumbs.egg(Vector3(-.037,.436,.035),Vector3(.72,.47,.76),"FineLoam",SOIL,Basis(Vector3.UP,.11),14)
 crumbs.egg(Vector3(.154,.469,-.109),Vector3(.43,.32,.41),"FineLoam",SOIL,Basis.IDENTITY,12)
 for i in 11:
  var a:=i*2.39996
  var spread:=.09+.022*i
  var p:=Vector3(cos(a)*spread,.638-.13*spread,sin(a)*spread)
  var radius:=.028+.005*(i%3)
  crumbs.egg(p,Vector3(radius*1.55,radius*.68,radius),"DryCrumbs",CRUMBS,Basis(Vector3.UP,a),7)
 ferment.mount(_curing)
 crumbs.mount(_finished)

func update_from_farm() -> void:
 if not Farm.has_method("compost_status"):return
 var state:Dictionary=Farm.compost_status()
 var stage:=str(state.get("stage","idle"))
 if stage not in ["idle","processing","ready"]:stage="idle"
 if stage==visual_stage:return
 visual_stage=stage
 _empty.visible=stage=="idle"
 _raw.visible=stage=="processing"
 _curing.visible=stage=="processing"
 _finished.visible=stage=="ready"
 _lid.rotation.x={"idle":-.88,"processing":-.09,"ready":-1.21}[stage]
