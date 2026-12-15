extends Node3D

const Craft=preload("res://scripts/mesh_craft.gd")
const CREAM:=Color("f5dfa6")
const HONEY:=Color("e59c36")
const SAGE:=Color("51775c")
const JAR_BASE:=.10

var world: Node3D
var hives: Array[Node3D]=[]
var jars: Array[Node3D]=[]
var bees: MultiMeshInstance3D
var wings: MultiMeshInstance3D
var _clock=0.

# Keep the orchard_beehive.glb openings and landing board. The two supers
# meet at y=.415; their faces are at z=±.265, not at the board's outer edge.
# Stack reference: https://extension.msstate.edu/publications/beginning-beekeeping-mississippi (fig. 7).
func _hive_trim() -> ArrayMesh:
 var c=Craft.new()
 c.box(Vector3(0,.415,0),Vector3(.690,.032,.550),"Binding",CREAM)
 c.box(Vector3(0,.654,0),Vector3(.747,.036,.592),"Binding",CREAM)
 for side in [-1.,1.]:
  # Two standoffs carry the lift handle clear of the timber.
  for z in [-.090,.090]:
   c.box(Vector3(.351*side,.54,z),Vector3(.047,.058,.035),"Brass",HONEY)
  c.box(Vector3(.373*side,.54,0),Vector3(.031,.048,.226),"Handle",SAGE)
  c.box(Vector3(.275*side,.317,.263),Vector3(.052,.198,.020),"Binding",CREAM)
  c.box(Vector3(.275*side,.530,.263),Vector3(.052,.224,.020),"Binding",CREAM)
 # Stamped combs keep the hive legible in the overhead view. The lid seats
 # 16 mm lower to fit the relief inside the original .79 m height.
 for point in [Vector2(-.099,-.055),Vector2(.099,-.055),Vector2(0,.116)]:
  _stamp(c,Vector3(point.x,.778,point.y),.105,CREAM)
  _stamp(c,Vector3(point.x,.785,point.y),.079,HONEY)
 return _paint(c,.84)

func _honey_shelf() -> ArrayMesh:
 # The shelf top is the jar datum. Tie it to the underside of the flight
 # board, keeping the entire tray inside the original full-rack envelope.
 var c=Craft.new()
 c.box(Vector3(0,JAR_BASE-.016,.552),Vector3(.376,.032,.208),"Tray",Color("c99c64"))
 for side in [-1.,1.]:
  c.box(Vector3(side*.150,.085,.467),Vector3(.043,.17,.05),"Support",Color("946a41"))
  c.box(Vector3(side*.150,.034,.616),Vector3(.043,.068,.048),"Support",Color("946a41"))
 return _paint(c,.88)

func _honey_jar() -> ArrayMesh:
 # A continuous turned profile: foot, amber glass, paper, shoulder and lid.
 # One ring per change of slope or paint; only the two ends need caps.
 var c=Craft.new()
 var profile:=[
  [0.,.045,Color("a95c27")],[.013,.054,HONEY],[.048,.054,CREAM],
  [.112,.054,HONEY],[.132,.054,Color("efb251")],[.152,.041,Color("ae6b2d")],
  [.163,.041,SAGE],[.167,.058,SAGE],[.190,.058,Color("779572")],[.198,.050,SAGE]]
 for i in range(profile.size()-1):
  var lower: Array=profile[i]
  var upper: Array=profile[i+1]
  var ring:=CylinderMesh.new()
  ring.radial_segments=8;ring.rings=0
  ring.bottom_radius=lower[1];ring.top_radius=upper[1];ring.height=upper[0]-lower[0]
  ring.cap_bottom=i==0;ring.cap_top=i==profile.size()-2
  c.add(ring,Transform3D(Basis.IDENTITY,Vector3.UP*(lower[0]+upper[0])*.5),str(i),lower[2])
 _stamp(c,Vector3(0,.080,.051),.023,Color("ba6a2d"),Basis(Vector3.RIGHT,PI*.5))
 return _paint(c,.52)

# Hexagonal relief shared by the roof and jar labels. The underside is buried.
func _stamp(c: Craft,center: Vector3,radius: float,tone: Color,axis:=Basis.IDENTITY):
 var seal:=CylinderMesh.new()
 seal.radial_segments=6;seal.rings=0;seal.cap_bottom=false
 seal.bottom_radius=radius;seal.top_radius=radius*.97;seal.height=.010
 c.add(seal,Transform3D(axis,center),tone.to_html(),tone)

# One opaque surface per rigid piece. All six jars share this one mesh;
# hiding a jar still removes just its own faces from the prop picker.
func _paint(c: Craft,roughness: float) -> ArrayMesh:
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var offset:=0
 for part in c.surfaces():
  var arrays: Array=part.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  tool.set_color(part.color)
  for i in vertices.size():
   tool.set_normal(normals[i])
   tool.add_vertex(vertices[i])
  for index in arrays[Mesh.ARRAY_INDEX]:tool.add_index(offset+index)
  offset+=vertices.size()
 var paint:=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.roughness=roughness
 tool.set_material(paint)
 return tool.commit()

func _mount(parent: Node3D,mesh: Mesh,label: String) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.name=label
 part.mesh=mesh
 parent.add_child(part)
 return part

func setup(land: Node3D):
 world=land;name="WorkingApiary"
 var trim:=_hive_trim()
 var shelf:=_honey_shelf()
 var jar_mesh:=_honey_jar()
 for prop in world.get_children():
  if not prop is Node3D or prop.get_meta("source_asset","")!="orchard_beehive":continue
  var index=hives.size();prop.name="WorkingBeehive_%d"%index;prop.set_meta("apiary_index",index);prop.set_meta("batchable",false);hives.append(prop)
  var lid=prop.find_child("SM_orchard_beehive_Sage_roof",true,false) as MeshInstance3D
  if lid:
   lid.position.y-=.016
   _mount(prop,trim,"HiveBindings")
  _mount(prop,shelf,"HoneyShelf")
  var rack=Node3D.new();rack.name="SealedHoneyJars";prop.add_child(rack);jars.append(rack)
  for j in 3:
   var jar:=_mount(rack,jar_mesh,"SealedJar_%d"%j)
   jar.position=Vector3((j-1)*.13,JAR_BASE,.60)
  var p=Vector2(prop.position.x,prop.position.z);world.dressing_clearance.append(Rect2(p-Vector2(.5,.5),Vector2(1.,1.)))
 var mesh=SphereMesh.new();mesh.radius=.5;mesh.height=1.;mesh.radial_segments=8;mesh.rings=4
 bees=MultiMeshInstance3D.new();bees.name="ForagingBees";bees.multimesh=MultiMesh.new();bees.multimesh.transform_format=MultiMesh.TRANSFORM_3D;bees.multimesh.mesh=mesh;bees.multimesh.instance_count=hives.size()*6
 var material=StandardMaterial3D.new();material.albedo_color=Color("d8b365");material.roughness=.8;bees.material_override=material;bees.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(bees)
 wings=MultiMeshInstance3D.new();wings.name="BeatingBeeWings";wings.multimesh=MultiMesh.new();wings.multimesh.transform_format=MultiMesh.TRANSFORM_3D;wings.multimesh.mesh=mesh;wings.multimesh.instance_count=hives.size()*12
 var wing=StandardMaterial3D.new();wing.albedo_color=Color("dedfc9");wing.roughness=.8;wings.material_override=wing;wings.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(wings);tick(0.)
func tick(delta: float):
 if not Farm.paused:_clock+=delta
 var active=Farm.minute>=360. and Farm.minute<1200. and Farm.weather!="rain";bees.visible=active;wings.visible=active
 for i in hives.size():
  var state=Farm.apiary.state(Farm,i)
  for j in 3:jars[i].get_child(j).visible=j<int(state["ready"])
  if not active:continue
  for j in 6:
   var t=_clock*(.7+j*.06)+j*2.399+i;var p=hives[i].position+Vector3(sin(t)*(.22+j*.035),.48+sin(t*1.7)*.13,cos(t*.91)*(.23+j*.025)+.31)
   var bee_basis=Basis(Vector3.UP,t).scaled_local(Vector3(.043,.035,.073));bees.multimesh.set_instance_transform(i*6+j,Transform3D(bee_basis,p))
   for side in [-1.,1.]:
    var wing_basis=Basis(Vector3.FORWARD,side*(.6+sin(_clock*42.+j)*.65)).scaled_local(Vector3(.052,.008,.035))
    wings.multimesh.set_instance_transform(i*12+j*2+(1 if side>0 else 0),Transform3D(wing_basis,p+Vector3(side*.025,.019,0)))
