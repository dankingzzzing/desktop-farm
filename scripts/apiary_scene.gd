extends Node3D

var world: Node3D
var hives: Array[Node3D]=[]
var jars: Array[Node3D]=[]
var bees: MultiMeshInstance3D
var wings: MultiMeshInstance3D
var _clock=0.
func setup(land: Node3D):
 world=land;name="WorkingApiary"
 for prop in world.get_children():
  if not prop is Node3D or prop.get_meta("source_asset","")!="orchard_beehive":continue
  var index=hives.size();prop.name="WorkingBeehive_%d"%index;prop.set_meta("apiary_index",index);prop.set_meta("batchable",false);hives.append(prop)
  var c=preload("res://scripts/mesh_craft.gd").new()
  # A real slit and landing board distinguish a hive from a storage crate.
  c.box(Vector3(0,.21,.36),Vector3(.29,.035,.028),"HiveEntrance",Color("473f31"))
  c.box(Vector3(0,.18,.43),Vector3(.39,.035,.19),"HiveLandingBoard",Color("b89b62"))
  for y in [.27,.43,.59]:c.box(Vector3(0,y,.367),Vector3(.51,.012,.01),"HiveSeam",Color("8d7955"))
  for side in [-1.,1.]:c.box(Vector3(side*.28,.48,.04),Vector3(.035,.10,.13),"HiveHandle",Color("6f7865"))
  c.mount(prop)
  var rack=Node3D.new();rack.name="SealedHoneyJars";prop.add_child(rack);jars.append(rack)
  for j in 3:
   var jar=Node3D.new();rack.add_child(jar);jar.position=Vector3((j-1)*.13,.10,.60)
   var craft=preload("res://scripts/mesh_craft.gd").new();craft.rod(Vector3.ZERO,Vector3.UP*.17,.055,"HoneyGlass",Color("d7ad53"),.05,12);craft.rod(Vector3.UP*.17,Vector3.UP*.198,.058,"JarLid",Color("a28752"),.058,12);craft.box(Vector3(0,.10,.052),Vector3(.072,.07,.009),"JarLabel",Color("f0e6bb"));craft.mount(jar)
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
