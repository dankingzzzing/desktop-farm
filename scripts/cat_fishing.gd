extends Node3D

const Stream=preload("res://scripts/valley_stream.gd")
var actor: Node3D
var trip: RefCounted
var fish: Node3D
var tail: Node3D
var rings: Array[MeshInstance3D]=[]
var drops: Array[MeshInstance3D]=[]
var water_point=Vector3.ZERO
var caught=false
var airborne=false
var catches=0
var splash_count=0
var _strike=false
func setup(animal: Node3D,adventure: RefCounted):
 actor=animal;trip=adventure;name="VisibleFishing_"+str(actor.animal_id)
 fish=Node3D.new();fish.name="CaughtCreekFish";add_child(fish)
 var c=preload("res://scripts/mesh_craft.gd").new()
 c.egg(Vector3.ZERO,Vector3(.085,.105,.25),"CatchSilverBlue",Color("8fbdc7"),Basis.IDENTITY,16)
 c.egg(Vector3(0,-.023,.015),Vector3(.075,.055,.21),"CatchCreamBelly",Color("d8dec9"),Basis.IDENTITY,12)
 for side in [-1.,1.]:
  c.egg(Vector3(side*.038,.025,.080),Vector3(.022,.027,.025),"FishEyeWhite",Color("eee6c7"),Basis.IDENTITY,10)
  c.egg(Vector3(side*.048,.027,.083),Vector3(.008,.015,.014),"FishEyeBlack",Color("2f4242"),Basis.IDENTITY,8)
  c.leaf(Vector3(side*.025,-.006,0),Vector3(side*.085,-.023,-.017),Vector3(side*.075,-.035,-.06),.024,"FishFins",Color("a4b7a4"))
 c.mount(fish)
 tail=Node3D.new();tail.position.z=-.11;fish.add_child(tail)
 var fin=preload("res://scripts/mesh_craft.gd").new()
 for side in [-1.,1.]:fin.leaf(Vector3.ZERO,Vector3(side*.045,0,-.05),Vector3(side*.073,0,-.10),.032,"FishTail",Color("8ba7a7"))
 fin.mount(tail);fish.hide()
 var water=StandardMaterial3D.new();water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;water.albedo_color=Color(.82,.94,.92,.28);water.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for i in 3:
  var n=MeshInstance3D.new();var ring=TorusMesh.new();ring.inner_radius=.095;ring.outer_radius=.101;ring.rings=36;ring.ring_segments=6;n.mesh=ring;n.material_override=water;add_child(n);rings.append(n);n.hide()
 for i in 12:
  var n=MeshInstance3D.new();var shape=SphereMesh.new();shape.radius=.012;shape.height=.032;shape.radial_segments=8;shape.rings=4;n.mesh=shape;n.material_override=water;add_child(n);drops.append(n);n.hide()
func reset(point: Vector3):
 water_point=point;caught=false;airborne=false;_strike=false;fish.hide()
func paw_target() -> Vector3:
 var time: float=trip.work_elapsed;var forward=Vector3(sin(actor._facing),0,cos(actor._facing));var rest=actor.global_position+forward*.22+Vector3.UP*.09
 if time<2.2:return rest
 if time<4.4:return rest.lerp(water_point+Vector3.UP*.16,smoothstep(2.2,4.4,time)*.55)
 if time<4.85:return rest.lerp(water_point,inverse_lerp(4.4,4.85,time))
 if time<5.35:return water_point.lerp(rest+Vector3.UP*.15,smoothstep(4.85,5.35,time))
 return rest+Vector3.UP*.10
func tick(_delta: float):
 if trip.phase=="working":
  var t: float=trip.work_elapsed
  if t>=4.78 and not _strike:_strike=true;splash_count+=1
  var pulse=fposmod(t*.7,1.)
  for i in rings.size():
   var ring=rings[i];ring.visible=t<7.;var k=fposmod(pulse+i*.31,1.);ring.position=water_point+Vector3.UP*(.003+i*.001);ring.scale=Vector3.ONE*(.6+k*3.);ring.transparency=k
  for i in drops.size():
   var k=(t-4.78)-i*.018;var n=drops[i];n.visible=k>=0. and k<.7
   if n.visible:n.position=water_point+Vector3(cos(i*2.399)*k*.28,sin(k/.7*PI)*(.13+i%3*.025),sin(i*2.399)*k*.28)
  airborne=t>=5.0 and t<6.6;fish.visible=t>=5.
  if airborne:
   var k=clampf((t-5.)/1.6,0,1);var finish=actor.global_position+Vector3(sin(actor._facing),0,cos(actor._facing))*.19+Vector3.UP*.23
   fish.position=water_point.lerp(finish,k)+Vector3.UP*sin(k*PI)*.36;fish.rotation=Vector3(0,actor._facing+PI*.5,sin(k*TAU)*.35)
  if t>=6.6:
   if not caught:caught=true;catches+=1
   _hold()
  tail.rotation.y=sin(t*19.)*.30
 elif trip.phase in ["returning","waiting_return"] and caught:
  for n in rings+drops:n.hide()
  fish.show();_hold();tail.rotation.y=sin(trip.travelled*10.)*.06
 else:
  fish.hide();airborne=false
  for n in rings+drops:n.hide()
func _hold():
 var forward=Vector3(sin(actor._facing),0,cos(actor._facing));fish.position=actor.global_position+forward*.26+Vector3.UP*(actor.height*.51);fish.rotation=Vector3(0,actor._facing+PI*.5,-.15)
