extends Node3D

const SURFACE := preload("res://shaders/moon_route_surface.gdshader")
const MOTIF := preload("res://assets/terrain/water_flow.png")
const PATH := Color("927a56")
const STONE := Color("758383")
const CYAN := Color("a5f3dc")
const AMBER := Color("ffcf83")
const VIOLET := Color("be9cf8")
const HULL := Rect2(-7.3,-7.2,14.6,14.4)

var lake_harbor: Node3D
var camera: Camera3D
var route: String
var spawn := Vector2(0.,5.1)
var foe_spawn := Vector2(0.,-3.3)
var landmarks: Dictionary = {}
var beacons: Dictionary = {}
var circles: Dictionary = {}
var tethers: Dictionary = {}
var forge_marks: Array[MeshInstance3D] = []
var foe: Node3D
var foe_eye: StandardMaterial3D
var freight: Node3D
var _materials: Dictionary = {}
var _surfaces: Dictionary = {}
var _camera_focus := Vector2.ZERO
var _camera_offset := Vector3(0,16.8,17.2)
var _outcrops: Array[Rect2] = []

func build(mode: String) -> void:
 route = mode
 _lighting()
 match route:
  "bridge":_bridge()
  "ruins":_ruins()
  "escort":_escort()
  "forge":_forge()
  "core":_core()
 if route in ["bridge","escort","core"]:_build_foe()

func walkable(point: Vector2) -> bool:
 if not HULL.has_point(point):return false
 if route=="bridge" and absf(point.y)<1.37:return absf(point.x)<2.40
 for footprint in _outcrops:
  if footprint.has_point(point):return false
 return true

func at(point: Vector2,y: float=0.0) -> Vector3:
 return Vector3(point.x,y,point.y)

func move_actor(point: Vector2,shift: Vector2) -> Vector2:
 var x := point+Vector2(shift.x,0.)
 if walkable(x):point=x
 var z := point+Vector2(0.,shift.y)
 if walkable(z):point=z
 return point

func _lighting() -> void:
 var world := Environment.new()
 world.background_mode=Environment.BG_COLOR
 world.background_color=Color("10182d") if route=="core" else Color("617180")
 world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 world.ambient_light_color=Color("bbc8e4")
 world.ambient_light_energy=.33 if route=="core" else .48
 world.tonemap_mode=Environment.TONE_MAPPER_ACES
 world.glow_enabled=true
 world.glow_intensity=.23
 world.fog_enabled=true
 world.fog_light_color=world.background_color
 world.fog_density=.0016
 var key := DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-58,-26,0)
 key.light_color=Color("c9d4ff") if route=="core" else Color("ffe6cb")
 key.light_energy=.84 if route=="core" else .92
 key.shadow_enabled=true
 key.directional_shadow_max_distance=34.
 add_child(key)
 var fill:=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-32,149,0)
 fill.light_color=Color("a1bfff")
 fill.light_energy=.29
 add_child(fill)
 camera=Camera3D.new()
 camera.environment=world
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=15.1 if route=="core" else 13.7
 camera.far=80.
 add_child(camera)
 _camera_focus=Vector2(0,1.28)
 camera.look_at_from_position(at(_camera_focus)+_camera_offset,at(_camera_focus,.25))

func frame(delta: float,focus: Vector2,at_anvil: bool,duel: bool) -> void:
 var follow := Vector2(clampf(focus.x,-4.4,4.4),clampf(focus.y,-4.3,4.1))
 var size := 8.2 if at_anvil else (11.8 if duel else (15.1 if route=="core" else 13.7))
 var smooth := 1.-exp(-delta*5.7)
 _camera_focus=_camera_focus.lerp(follow,smooth)
 camera.size=lerpf(camera.size,size,smooth)
 camera.look_at_from_position(at(_camera_focus)+_camera_offset,at(_camera_focus,.25))

func _material(tint: Color,lit: bool=false) -> StandardMaterial3D:
 var key := [tint,lit]
 if _materials.has(key):return _materials[key]
 var mat := StandardMaterial3D.new()
 mat.albedo_color=tint
 mat.roughness=.84
 if lit:
  mat.emission_enabled=true
  mat.emission=tint
  mat.emission_energy_multiplier=.8
 _materials[key]=mat
 return mat

func _mesh(parent: Node3D,shape: Mesh,position: Vector3,tint: Color,lit: bool=false) -> MeshInstance3D:
 var m := MeshInstance3D.new()
 m.mesh=shape
 m.material_override=_material(tint,lit)
 parent.add_child(m)
 m.position=position
 if lit:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return m

func box(parent: Node3D,position: Vector3,size: Vector3,tint: Color,lit: bool=false) -> MeshInstance3D:
 var shape := BoxMesh.new()
 shape.size=size
 return _mesh(parent,shape,position,tint,lit)

func _finish(mesh: MeshInstance3D,pigment: Color,edge: Color,kind: int) -> void:
 var key := [pigment,edge,kind]
 if not _surfaces.has(key):
  var mat := ShaderMaterial.new()
  mat.shader=SURFACE
  mat.set_shader_parameter("pigment",pigment)
  mat.set_shader_parameter("second_pigment",edge)
  mat.set_shader_parameter("motif",MOTIF)
  mat.set_shader_parameter("surface",kind)
  _surfaces[key]=mat
 mesh.material_override=_surfaces[key]


func sphere(parent: Node3D,position: Vector3,radius: float,tint: Color,lit: bool=false) -> MeshInstance3D:
 var shape := SphereMesh.new()
 shape.radius=radius
 shape.height=radius*2.
 shape.radial_segments=16
 shape.rings=8
 return _mesh(parent,shape,position,tint,lit)

func ring(position: Vector3,radius: float,tint: Color) -> MeshInstance3D:
 var shape := TorusMesh.new()
 shape.inner_radius=radius-.043
 shape.outer_radius=radius+.043
 shape.rings=48
 shape.ring_segments=8
 return _mesh(self,shape,position,tint,true)

func _cylinder(parent: Node3D,position: Vector3,radius: float,height: float,tint: Color) -> MeshInstance3D:
 var shape := CylinderMesh.new()
 shape.top_radius=radius
 shape.bottom_radius=radius
 shape.height=height
 shape.radial_segments=24
 return _mesh(parent,shape,position,tint)

func _prop(id: String,position: Vector3,scale_value: float=1.0,yaw: float=0.0) -> Node3D:
 var model: Node3D=load("res://assets/environment/"+id+".glb").instantiate()
 add_child(model)
 model.position=position
 model.scale=Vector3.ONE*scale_value
 model.rotation.y=yaw
 return model

func _ground(tint: Color) -> void:
 var valley:=box(self,Vector3(0,-.381,-7.2),Vector3(46,.76,47),tint)
 _finish(valley,tint,tint.darkened(.48),0)
 if route=="core":
  var dais:=_cylinder(self,Vector3(0,-.12,0),8.65,.24,Color("423d55"))
  _finish(dais,Color("534963"),Color("38354d"),4)

func _forest_edges() -> void:
 var rng:=RandomNumberGenerator.new()
 rng.seed={"bridge":83,"ruins":89,"escort":97,"forge":101}.get(route,67)
 for side in [-1,1]:
  for i in 7:
   var x: float=side*rng.randf_range(6.10,9.75)
   var z:=float(i)*2.43-7.+rng.randf_range(-.66,.60)
   _prop("oak_%d"%(i%3),Vector3(x,-.09,z),rng.randf_range(.58,1.02),rng.randf()*TAU)
   _prop("rock_%d"%(i%3),Vector3(x-side*.59,.03,z+.65),rng.randf_range(.47,1.01),rng.randf()*TAU)
   if route=="bridge" and absf(z)<1.6:continue
   _prop("bush",Vector3(x-side*1.13,0,z+.7),rng.randf_range(.61,1.03),rng.randf()*TAU)
   if i%2==0:_prop("woodland_flowers",Vector3(x-side*1.61,0,z-.33),.82,rng.randf()*TAU)
 for i in 8:
  _prop("oak_%d"%(i%3),Vector3(-16.2+i*4.5,-.11,-9.8-rng.randf()*4.),rng.randf_range(.83,1.23),rng.randf()*TAU)

func _trail(center: Vector2,width: float,length: float) -> void:
 var road:=box(self,at(center,.004),Vector3(width,.012,length),PATH)
 _finish(road,PATH,Color("ad956d"),1)
 for side in [-1,1]:
  for i in 9:
   var x: float=center.x+side*(width*.51+sin(i*1.7+side)*.22)
   var z: float=center.y+length*(-.44+i*.109)
   _prop("rock_%d"%(i%3),Vector3(x,.008,z),.23+.07*cos(i*1.5),i*.87)

func _pedestal(id: String,point: Vector2,tint: Color) -> void:
 landmarks[id]=point
 _cylinder(self,at(point,.14),.52,.28,Color("49636a"))
 box(self,at(point,.38),Vector3(.54,.33,.54),STONE).rotation.y=PI*.25
 var gem := box(self,at(point,.79),Vector3(.31,.31,.31),tint,true)
 gem.rotation=Vector3(.55,.78,.31)
 beacons[id]=gem
 circles[id]=ring(at(point,.017),.72,tint)

func turn_off(id: String) -> void:
 if beacons.has(id):beacons[id].hide()
 if circles.has(id):circles[id].hide()
 if tethers.has(id):tethers[id].hide()

func _tablet(id: String,point: Vector2) -> void:
 _pedestal(id,point,AMBER)
 box(self,at(point+Vector2(0,-.28),.54),Vector3(.63,1.07,.24),Color("627879"))
 for line in 3:
  box(self,at(point+Vector2(-.09+line*.052,-.151),.80-line*.12),Vector3(.32-line*.052,.022,.012),Color("b5bb9a"))

func _runoff(destination: Vector2,id: String) -> void:
 var origin:=Vector2(0,-2.64)
 var gap:=destination-origin
 var trail:=box(self,at(origin+gap*.5,.027),Vector3(.084,.019,gap.length()),VIOLET,true)
 trail.rotation.y=atan2(gap.x,gap.y)
 tethers[id]=trail

func _bridge() -> void:
 for side in [-1,1]:
  var meadow:=box(self,Vector3(0,-.39,side*12.49),Vector3(50,.78,22.25),Color("687a52"))
  _finish(meadow,Color("556944"),Color("8c9b63"),0)
  _trail(Vector2(0,side*5.52),4.67,7.93)
 var water:=box(self,Vector3(0,-.20,0),Vector3(50,.13,2.78),Color("3a8c94"))
 _finish(water,Color("28596c"),Color("81ada4"),2)
 for i in 30:
  var brown:=Color("896641").lerp(Color("ad885a"),.5+.5*sin(i*3.17))
  var board:=box(self,Vector3(0,-.084,-1.59+i*.11),Vector3(5.04,.17,.101),brown)
  _finish(board,brown,brown.darkened(.28),3)
 for side in [-1,1]:
  for i in 5:box(self,Vector3(side*2.52,.32,-1.59+i*.79),Vector3(.14,.78,.14),Color("715746"))
  box(self,Vector3(side*2.52,.61,0),Vector3(.10,.11,3.28),Color("947353"))
 _forest_edges()
 _prop("farm_pickup",Vector3(-4.6,0,5.38),.85,1.48)
 _prop("farm_crate",Vector3(-4.02,0,4.42),.80,-.32)
 _outcrops.append(Rect2(-5.3,4.86,1.51,1.09))
 for side in [-1,1]:
  _prop("night_lantern",Vector3(side*2.83,0,side*2.53),.8)
  for i in 8:
   _prop("bank_reeds",Vector3(side*(3.12+i*.59),-.03,-side*(1.57+i%2*.25)),.72+i%2*.24,i*.51)

func _ruins() -> void:
 _ground(Color("586e61"))
 var courtyard:=box(self,Vector3(0,.008,-1.27),Vector3(9.4,.016,10.7),STONE)
 _finish(courtyard,STONE,Color("68796b"),4)
 for row in 7:
  for column in 5:
   var point:=Vector3((column-2)*1.65+(row%2)*.24,.024,row*1.44-5.57)
   var tint:=Color("88958b").lerp(Color("5c7069"),fposmod(row*.223+column*.371,1.))
   var flag:=box(self,point,Vector3(1.56,.035,1.36),tint)
   _finish(flag,tint,tint.darkened(.31),0)
 for x in [-5.,5.]:
  for i in 4:
   var z: float=-6.27+i*3.75
   var height:=1.28+i%3*.44
   box(self,Vector3(x,height*.5,z),Vector3(.73,height,.73),STONE).rotation.y=i*.37
   box(self,Vector3(x,height,z),Vector3(.86,.15,.86),Color("83978b"))
   _prop("rock_1",Vector3(x*1.15,0.,z+.4),.71)
   _outcrops.append(Rect2(x-.41,z-.41,.82,.82))
 _forest_edges()
 _tablet("tablet_0",Vector2(-2.65,2.))
 _tablet("tablet_1",Vector2(2.70,-.7))
 _tablet("tablet_2",Vector2(-2.25,-3.4))
 _pedestal("guardian",Vector2(.55,-5.75),CYAN)
 var guardian:=sphere(self,Vector3(.55,1.46,-5.75),.47,Color("497b80"),true)
 guardian.scale=Vector3(.87,1.32,.81)
 sphere(self,Vector3(.55,2.06,-5.69),.32,Color("90caad"),true)

func _escort() -> void:
 _ground(Color("566f73"))
 _trail(Vector2.ZERO,5.65,16.7)
 _forest_edges()
 freight=_prop("farm_pickup",Vector3(-.75,0,4.18),.80,PI)
 var parcel: Node3D=load("res://assets/environment/farm_crate.glb").instantiate()
 freight.add_child(parcel)
 parcel.position=Vector3(0,.8,-.62)
 _pedestal("receiver",Vector2(0,-5.70),CYAN)
 for side in [-1,1]:
  box(self,Vector3(side*1.14,1.18,-5.70),Vector3(.34,2.36,.49),Color("537280"))
  box(self,Vector3(side*1.14,2.40,-5.70),Vector3(.34,.18,.49),CYAN,true)
 box(self,Vector3(0,2.48,-5.70),Vector3(2.59,.19,.48),Color("537280"))
 ring(Vector3(0,.04,-5.7),1.27,CYAN)

func _forge() -> void:
 _ground(Color("687056"))
 var foundation:=box(self,Vector3(0,.012,-2.7),Vector3(9.5,.037,6.8),Color("6b6a69"))
 _finish(foundation,Color("797471"),Color("514b4a"),0)
 for i in 12:
  var board:=box(self,Vector3(0,.027,-5.58+i*.52),Vector3(8.87,.016,.49),Color("66514c"))
  _finish(board,Color("876755"),Color("583b34"),3)
 _forest_edges()
 for x in [-4.06,4.06]:
  box(self,Vector3(x,1.26,-5.58),Vector3(.34,2.55,.34),Color("6c5444"))
  box(self,Vector3(x,1.30,-4.46),Vector3(.27,2.0,.26),Color("785b46"))
  box(self,Vector3(x,2.49,-4.74),Vector3(.31,.20,1.96),Color("785b46")).rotation.x=.17
  _prop("night_lantern",Vector3(x*.92,0,-3.27),1.06)
 box(self,Vector3(0,2.63,-5.56),Vector3(8.52,.28,.42),Color("6b5349"))
 box(self,Vector3(0,2.45,-4.47),Vector3(8.52,.26,.32),Color("6f5348"))
 for i in 13:
  box(self,Vector3(-3.9+i*.65,2.63,-5.11),Vector3(.21,.13,1.86),Color("8a674e")).rotation.x=.17
 _pedestal("anvil",Vector2(0,-2.45),AMBER)
 var top:=box(self,Vector3(0,.57,-2.45),Vector3(1.24,.27,.53),Color("464351"))
 top.rotation.y=-.18
 box(self,Vector3(2.17,.59,-3.72),Vector3(1.66,1.18,1.18),Color("5d5552"))
 box(self,Vector3(2.51,1.34,-3.92),Vector3(.57,.76,.66),Color("665957"))
 box(self,Vector3(2.17,.55,-3.115),Vector3(.92,.46,.033),Color("311f26"))
 for x in [-.24,0.,.24]:
  var ember:=sphere(self,Vector3(2.17+x,.49,-3.09),.17,Color("eb8b53"),true)
  ember.scale=Vector3(.62,1.18,.34)
 var flame:=OmniLight3D.new()
 flame.position=Vector3(2.17,.73,-2.92)
 flame.light_color=Color("ffab56")
 flame.light_energy=1.35
 flame.omni_range=3.25
 add_child(flame)
 _prop("firewood_stack",Vector3(3.48,.04,-2.47),.99,-.23)
 _prop("farm_tools",Vector3(-2.55,.03,-4.24),.73)
 _prop("farm_crate",Vector3(-2.90,.03,-3.19),.98,.18)
 _outcrops.append(Rect2(1.28,-4.34,1.72,1.29))
 for i in 3:
  var mark:=box(self,Vector3(-.34+.34*i,.744,-2.45),Vector3(.12,.017,.12),Color("898185"))
  mark.rotation.y=PI*.25
  forge_marks.append(mark)

func light_forge_mark(index: int) -> void:
 forge_marks[index].material_override=_material(CYAN,true)

func _core() -> void:
 _ground(Color("242743"))
 for radius in [2.2,4.45,6.8]:
  ring(Vector3(0,.018,-.3),radius,Color("8473b7"))
 for i in 22:
  var angle:=i*TAU/22.
  var pos:=Vector2.from_angle(angle)*(7.38+.57*sin(i*5.1))
  var cut:=box(self,at(pos,.18),Vector3(.82,.53,.63),Color("47415b"))
  cut.rotation.y=angle
  if i%3!=0:
   var shard:=box(self,at(pos,.49),Vector3(.26,.78,.26),VIOLET,true)
   shard.rotation=Vector3(.24*cos(angle),angle,.32*sin(angle))
 for i in 8:
  var angle:=i*TAU/8.
  var pos:=Vector2.from_angle(angle)*10.4
  var spire:=_prop("rock_%d"%(i%3),at(pos,-.23),1.68+.52*sin(i*1.2),angle)
  spire.scale.y*=1.7
 _pedestal("stabilizer",Vector2(0,3.90),CYAN)
 _pedestal("link_0",Vector2(-4.2,-.60),VIOLET)
 _pedestal("link_1",Vector2(4.2,-.60),VIOLET)
 _pedestal("link_2",Vector2(0,-5.55),VIOLET)
 var pivot:=Vector3(0,-.05,-2.64)
 _cylinder(self,pivot,1.42,.12,Color("574766"))
 ring(pivot+Vector3.UP*.08,1.25,CYAN)
 for id in ["link_0","link_1","link_2"]:_runoff(landmarks[id],id)

func _build_foe() -> void:
 foe=Node3D.new()
 foe.name="MoonGuardian" if route=="bridge" else "MoonShade"
 add_child(foe)
 foe.position=at(foe_spawn)
 var puppet:=route=="bridge"
 var body_color:=Color("936f53") if puppet else Color("463255")
 var edge:=Color("b79e74") if puppet else Color("78649e")
 var glow:=AMBER if puppet else VIOLET
 if puppet:
  box(foe,Vector3(0,.63,0),Vector3(.94,1.04,.63),body_color)
  box(foe,Vector3(0,1.29,.10),Vector3(.71,.43,.57),edge)
 else:
  var body:=sphere(foe,Vector3(0,.94,0),.77,body_color)
  body.scale=Vector3(.91,1.24,.86)
  var mask:=sphere(foe,Vector3(0,1.53,.29),.51,edge)
  mask.scale=Vector3(.95,.74,.73)
  for i in 3:
   var wisp:=sphere(foe,Vector3(0,.61-i*.071,-.59-i*.29),.44-i*.082,body_color)
   wisp.scale=Vector3(.81,.56,1.42)
 for side in [-1,1]:
  var arm := box(foe,Vector3(side*.65,.68,.04),Vector3(.25,.75,.33),edge)
  arm.rotation.z=side*.31
  box(foe,Vector3(side*.27,.21,.07),Vector3(.27,.39,.34),body_color)
  if not puppet:
   var horn:=box(foe,Vector3(side*.32,1.92,-.04),Vector3(.23,.64,.28),body_color)
   horn.rotation.z=side*-.50
 foe_eye=_material(glow,true).duplicate() as StandardMaterial3D
 for x in [-.18,.18]:
  var eye := box(foe,Vector3(x,1.34 if puppet else 1.56,.392 if puppet else .673),Vector3(.14,.102,.06),glow,true)
  eye.material_override=foe_eye
 if route=="core":foe.scale=Vector3.ONE*1.45

func equip(hand: Node3D,forged: bool) -> void:
 var hilt:=box(hand,Vector3(.00,-.072,.018),Vector3(.069,.19,.059),Color("594638"))
 hilt.rotation.z=-.15
 var blade:=box(hand,Vector3(-.053,-.295,.02),Vector3(.093,.36,.035),CYAN if forged else Color("a08c64"),forged)
 blade.rotation.z=-.18
 if forged:box(hand,Vector3(-.025,-.125,.021),Vector3(.22,.048,.06),AMBER)


func equip_hammer(hand: Node3D) -> void:
 box(hand,Vector3(0,-.14,.008),Vector3(.06,.31,.067),Color("8e6541"))
 box(hand,Vector3(0,-.301,.008),Vector3(.125,.07,.088),Color("ac8859"))
 box(hand,Vector3(0,-.345,.008),Vector3(.232,.13,.128),Color("586779"))
