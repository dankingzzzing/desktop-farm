extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
var world: Node3D
var drops: GPUParticles3D
var edges: Array[Dictionary]=[]
var workshop_runoff:=preload("res://scripts/j8_workshop_runoff.gd").new()
var wet_roofs:=0.0
var emitted_count:=0
var _rng:=RandomNumberGenerator.new()
var _carry:=0.0
var _rate:=0.0
var _layout_clock:=0.
var _anchors:Dictionary={}
var _wing_id:=0

func setup(land: Node3D,splashes: GPUParticles3D) -> void:
 world=land;workshop_runoff.land=world;name="IndividualEaveDrips";_rng.seed=62841
 drops=GPUParticles3D.new();drops.name="RoofRunoffDroplets";drops.amount=384;drops.lifetime=1.65;drops.emitting=false;drops.fixed_fps=60
 drops.visibility_aabb=AABB(Vector3(-17,-2,-14),Vector3(37,12,28))
 var process:=ParticleProcessMaterial.new();process.direction=Vector3.DOWN;process.spread=0
 process.gravity=Vector3(0,-8.0,0);process.initial_velocity_min=0;process.initial_velocity_max=0
 process.scale_min=.75;process.scale_max=1.35
 process.collision_mode=ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
 process.sub_emitter_mode=ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION;process.sub_emitter_amount_at_collision=2
 process.sub_emitter_keep_velocity=false;drops.process_material=process
 var bead:=SphereMesh.new();bead.radius=.012;bead.height=.058;bead.radial_segments=8;bead.rings=4
 var mat:=StandardMaterial3D.new();mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color=Color(.65,.82,.88,.78);mat.roughness=.15;mat.metallic_specular=.7
 mat.emission_enabled=true;mat.emission=Color(.06,.10,.13);mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
 bead.material=mat;drops.draw_pass_1=bead;drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(drops);drops.sub_emitter=drops.get_path_to(splashes)
 # Width/depth are measured outer roof edges (including the tiled overhang).
 var roofs:={"cattle":Vector3(5.664,4.388,2.101),"sheep":Vector3(4.644,2.58,2.050),"pigs":Vector3(4.486,2.79,1.363),"poultry":Vector3(2.910,2.278,1.600),"meadow":Vector3(3.882,2.776,2.421)}
 var centres:={"cattle":2.136,"sheep":1.290,"pigs":1.390,"poultry":1.111,"meadow":1.352}
 for zone in roofs:_roof(world.shelter_nodes[zone],roofs[zone],centres[zone],zone)
 for type in ["cat","dog","duck"]:
  var sizes: Vector3={"cat":Vector3(2.070,1.943,1.153),"dog":Vector3(2.270,1.994,1.344),"duck":Vector3(2.820,1.812,1.321)}[type]
  var centre: float={"cat":.949,"dog":.973,"duck":.884}[type]
  _roof(world.pet_home_nodes[type],sizes,centre,type)
 _roof(world.get_node("Farmhouse"),Vector3(3.879,3.637,2.898),-.013,"farmhouse")
 _roof(world.get_node("FarmWarehouse"),Vector3(4.93,3.63,2.28),1.65,"warehouse")
 drops.visibility_aabb=AABB(Vector3(-72,-6,-69),Vector3(132,30,118))
 var mill: Node3D=world.get_node("Windmill")
 for i in 8:
  var a:=i*TAU/8;var b:=(i+1)*TAU/8
  _edge(mill.global_transform*Vector3(cos(a),5.975,sin(a)),mill.global_transform*Vector3(cos(b),5.975,sin(b)),"windmill")

func _roof(node: Node3D,size: Vector3,centre_z: float,role: String) -> void:
 if not is_instance_valid(node) or not node.is_inside_tree():
  push_error("Rain shelter anchor missing: "+role)
  return
 var start:=edges.size()
 for side_sign in [-1,1]:
  var x: float=side_sign*(size.x*.5+.035)
  _edge(node.global_transform*Vector3(x,size.z,centre_z-size.y*.5+.04),node.global_transform*Vector3(x,size.z,centre_z+size.y*.5-.04),role)

 for i in range(start,edges.size()):
  edges[i].anchor=node
  edges[i].local_a=node.to_local(edges[i].a)
  edges[i].local_b=node.to_local(edges[i].b)

func _sync_wing()->void:
 if world.homestead==null or not world.homestead.sites.has("house"):return
 var wing:=world.homestead.sites.house.variants.get_node_or_null("LivingWing") as Node3D
 var id:=wing.get_instance_id() if is_instance_valid(wing) else 0
 if _wing_id==id:return
 _wing_id=id
 for i in range(edges.size()-1,-1,-1):
  if edges[i].role=="living_wing":
   _rate-=float(edges[i].rate);edges.remove_at(i)
 if id!=0:
  var a:Vector3=wing.get_meta("drip_a")
  var b:Vector3=wing.get_meta("drip_b")
  _edge(wing.to_global(a),wing.to_global(b),"living_wing")
  edges.back().anchor=wing;edges.back().local_a=a;edges.back().local_b=b
 get_parent().refresh_collision()

func _edge(a: Vector3,b: Vector3,role: String) -> void:
 var rate:=a.distance_to(b)*1.7
 edges.append({"a":a,"b":b,"rate":rate,"role":role});_rate+=rate

func tick(delta: float,daylight: float) -> void:
 drops.speed_scale=0 if Farm.paused else 1
 if Farm.paused:return
 wet_roofs=move_toward(wet_roofs,1.0 if Farm.weather=="rain" else 0.0,delta*(.75 if Farm.weather=="rain" else .22))
 workshop_runoff.sync(self,get_parent().wetness)
 _sync_wing()
 # Moving or turning a building in F9 must relocate both runoff and shelter,
 # without redrawing the whole heightfield each frame.
 _layout_clock-=delta
 if _layout_clock<=0. and Farm.weather=="rain":
  _layout_clock=.70
  var moved:=false
  var latest:Dictionary={}
  for edge in edges:
   var anchor:Node3D=edge.get("anchor")
   if not is_instance_valid(anchor):continue
   var id:=anchor.get_instance_id()
   if latest.has(id):continue
   latest[id]=anchor.global_transform
   if _anchors.has(id) and not _anchors[id].is_equal_approx(anchor.global_transform):moved=true
  _anchors=latest
  if moved:get_parent().refresh_collision()
 _carry+=delta*_rate*wet_roofs
 var angle:=deg_to_rad(clampf(Farm.rain_direction,-55,55))
 while _carry>=1:
  _carry-=1
  var choice:=_rng.randf()*_rate;var edge: Dictionary=edges.back()
  for e in edges:
   choice-=e["rate"]
   if choice<=0:edge=e;break
  var part:=_rng.randf()
  var point:Vector3=edge.a.lerp(edge.b,part)
  if edge.has("anchor"):
   if not is_instance_valid(edge.anchor) or not edge.anchor.is_visible_in_tree():continue
   point=edge.anchor.to_global(edge.local_a.lerp(edge.local_b,part))
  var velocity:=Vector3(sin(angle)*.32,-_rng.randf_range(.06,.22),_rng.randf_range(-.025,.045))
  drops.emit_particle(Transform3D(Basis.IDENTITY,point),velocity,Color.WHITE,Color(0,0,0,1),GPUParticles3D.EMIT_FLAG_POSITION|GPUParticles3D.EMIT_FLAG_VELOCITY)
  emitted_count+=1
 var mat: StandardMaterial3D=drops.draw_pass_1.material
 mat.emission_energy_multiplier=lerpf(.10,.65,daylight)
