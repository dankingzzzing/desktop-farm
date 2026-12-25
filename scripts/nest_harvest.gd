extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
var world: Node3D
var groups: Dictionary={}
var slots: Array[Dictionary]=[]

func setup(land: Node3D) -> void:
 world=land;name="HarvestableNestEggs"
 var shell:=StandardMaterial3D.new();shell.albedo_color=Color("f5ead0");shell.roughness=.88
 for type in ["chicken","duck"]:
  groups[type]=[]
  var anchor: Vector2=Layout.DUCK_HOME["position"] if type=="duck" else Layout.SHELTERS["poultry"]["position"]
  for nest in 3:
   var x: float=(-.78+nest*.78) if type=="duck" else (-.70+nest*.70)
   var base: Vector3=world.ground_position(anchor)+Vector3(x,.25 if type=="duck" else .49,.62 if type=="duck" else .27)
   if type=="duck":base=world.ground_position(anchor)+Vector3(.62,.25,-x)
   slots.append({"type":type,"position":base})
   for i in 3:
    var egg:=MeshInstance3D.new();egg.name="%s_Nest%d_Egg%d"%[type,nest,i]
    var mesh:=SphereMesh.new();mesh.radius=.058;mesh.height=.15;mesh.radial_segments=12;mesh.rings=8
    egg.mesh=mesh;egg.material_override=shell
    egg.position=base+Vector3((i-1)*.087,.011 if i==1 else .0,(i%2)*.055)
    egg.rotation.z=(i-1)*.16;add_child(egg);groups[type].append(egg)
    if type=="chicken":world.buildings.track("poultry",egg)
 Farm.changed.connect(refresh);refresh()

func count(type: String) -> int:
 var total:=0
 for a in Farm.animals:
  if a["type"]==type and not Farm.is_baby(a):total+=int(a["ready"])
 return total

func refresh() -> void:
 for type in groups:
  var number:=count(type)
  # Fill all nests before stacking eggs, matching the authored three baskets.
  for i in groups[type].size():groups[type][i].visible=(i/3+i%3*3)<number

func hit(origin: Vector3,direction: Vector3) -> Dictionary:
 var nearest:=INF;var found: Dictionary={}
 for slot in slots:
  if count(slot["type"])<=0:continue
  var point: Vector3=slot.position
  if slot.type=="chicken":point+=world.buildings.displacement("poultry")
  var offset:=origin-point;var b:=offset.dot(direction)
  var disc:=b*b-offset.length_squared()+.26*.26
  if disc<0:continue
  var distance: float=-b-sqrt(disc)
  if distance>0 and distance<nearest:nearest=distance;found={"type":slot["type"],"distance":distance}
 return found
