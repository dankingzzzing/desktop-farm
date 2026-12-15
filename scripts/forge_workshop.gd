extends Node3D

const Blade := preload("res://scripts/forge_blade.gd")
const Impact := preload("res://scripts/forge_impact_fx.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
const ROOF := Color("526660")
const FRAME := Color("684731")
const CEDAR := Color("a87954")
const STONE := Color("777975")
const DECK := Rect2(-2.36,-1.86,4.72,4.05)
const BENCH := Vector3(0,.92,-.50)
const ANVIL_SURFACE := .921
const HEARTH_SURFACE := .705
const FURNACE_AXIS := -1.59
const FURNACE_TIP := -1.345
const FURNACE_APPROACH := .55
const SIGHT := Vector3(.0,.94,-.65)
const CLOSE_VIEW := Vector3(.0,2.83,2.70)
const FIRE_VIEW := Vector3(-1.41,2.33,2.17)
const FIRE_SIGHT := Vector3(-1.25,.78,-.71)
const QUENCH_VIEW := Vector3(1.32,2.38,2.14)
const QUENCH_SIGHT := Vector3(1.38,.82,-.89)
const HAMMER_REST := Vector3(.96,.82,.09)
const OVEN := Vector3(-1.59,.64,-1.02)
const TRANSFER_HEIGHT := 1.54
const HAMMER_FACE := Vector3(-.22,.49,0)
const SWING_PERIOD := .40
const FRENZY_PERIOD := .25
const WATER := Vector3(1.59,.67,-1.17)
const PICK_AREA := AABB(Vector3(-2.62,.04,-2.21),Vector3(5.24,3.61,4.39))
const Picker := preload("res://scripts/prop_picker.gd")
const WALLS := [
 Rect2(-2.33,-1.99,4.66,.17),Rect2(-2.36,-1.78,.17,3.80),Rect2(2.19,-1.78,.17,3.80),
 Rect2(-2.19,1.91,1.16,.19),Rect2(1.03,1.91,1.16,.19),
 Rect2(-.91,-.83,1.82,.68),Rect2(-2.12,-1.70,1.04,1.25),Rect2(1.19,-1.61,.85,.88),
 Rect2(.65,-.05,.44,.27),Rect2(-1.61,-.34,.69,.43)
]

var camera: Camera3D
var _roof: Node3D
var _emblem: Node3D
var _entry_beam: MeshInstance3D
var _blade: Node3D
var _hammer: Node3D
var _rim: Node3D
var _work_light: OmniLight3D
var feedback: Node3D
var _materials: Dictionary = {}
var _camera_tween: Tween
var _camera_aim := SIGHT
var _jolt: Tween
var _transfer: Tween
var _flames: Array[MeshInstance3D]=[]
var _embers_light: OmniLight3D
var _steam: CPUParticles3D
var _steam_sound: AudioStreamPlayer3D
var _water_ring: MeshInstance3D
var _bellows: Node3D
var _turn: Tween
var _shape_bounds := AABB()
var _workpiece_mode := ""
var _carrying := false
var _last_contact := BENCH

func build(land: Node3D) -> void:
 name="ForgeWorkshop"
 position=land.ground_position(Layout.FORGE_CENTER)
 rotation.y=-PI*.5
 _carpentry()
 _hearth()
 _anvil()
 _path(land)
 _landmark()
 camera=Camera3D.new()
 camera.name="AnvilCamera"
 camera.near=.09
 camera.far=29.
 camera.fov=49.
 add_child(camera)
 _look_from(CLOSE_VIEW)

func floor_at(point: Vector2,terrain: float) -> float:
 var local:=to_local(Vector3(point.x,global_position.y,point.y))
 var floor_y:=global_position.y+.09
 if DECK.has_point(Vector2(local.x,local.z)):return maxf(terrain,floor_y)
 if absf(local.x)<1.03 and local.z>=DECK.end.y and local.z<2.57:
  return maxf(terrain,lerpf(floor_y,terrain,smoothstep(DECK.end.y,2.57,local.z)))
 return terrain

func can_use_from(at: Vector3) -> bool:
 var point:=to_local(at)
 return absf(point.x)<1.06 and point.z>.08 and point.z<1.27 and point.y>-.22 and point.y<.53

func interaction_point() -> Vector3:
 return to_global(BENCH+Vector3.UP*.33)

func selection_distance(origin: Vector3,direction: Vector3,nearest: float) -> float:
 var inverse:=global_transform.affine_inverse()
 if PICK_AREA.intersects_ray(inverse*origin,inverse.basis*direction)==null:return nearest
 var distance:=Picker.distance(_roof,origin,direction,nearest)
 distance=Picker.distance(_emblem,origin,direction,distance)
 if distance<nearest:return distance
 var body: Variant=AABB(Vector3(-2.30,.10,-1.93),Vector3(4.60,2.13,3.96)).intersects_ray(inverse*origin,inverse.basis*direction)
 return minf(nearest,origin.distance_to(to_global(body))) if body!=null else nearest

func solid_rects(radius: float) -> Array[Rect2]:
 var blocks: Array[Rect2] = []
 for rect in WALLS:
  var center: Vector2=rect.get_center()
  var place:=to_global(Vector3(center.x,0,center.y))
  var extent:=Vector2(rect.size.y,rect.size.x)
  blocks.append(Rect2(Vector2(place.x,place.z)-extent*.5,extent).grow(radius))
 return blocks

func _mat(color: Color,glow: float=0.0,metallic: float=0.) -> StandardMaterial3D:
 var key := [color,glow,metallic]
 if _materials.has(key):return _materials[key]
 var paint:=StandardMaterial3D.new()
 paint.albedo_color=color
 paint.roughness=.89-metallic*.63
 paint.metallic=metallic
 paint.emission_enabled=glow>0.
 if glow>0.:
  paint.emission=color
  paint.emission_energy_multiplier=glow
 _materials[key]=paint
 return paint

func _mesh(parent: Node3D,shape: Mesh,at: Vector3,tint: Color,glow: float=0.,metallic: float=0.) -> MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.mesh=shape
 node.position=at
 node.material_override=_mat(tint,glow,metallic)
 parent.add_child(node)
 return node

func _box(parent: Node3D,at: Vector3,size: Vector3,tint: Color,glow: float=0.,metallic: float=0.) -> MeshInstance3D:
 var shape:=BoxMesh.new()
 shape.size=size
 return _mesh(parent,shape,at,tint,glow,metallic)

func _round(parent: Node3D,at: Vector3,radius: float,height: float,tint: Color,glow: float=0.,metallic: float=0.) -> MeshInstance3D:
 var shape:=CylinderMesh.new()
 shape.top_radius=radius
 shape.bottom_radius=radius*.90
 shape.height=height
 shape.radial_segments=14
 return _mesh(parent,shape,at,tint,glow,metallic)

func _carpentry() -> void:
 _box(self,Vector3(0,-.11,.10),Vector3(4.73,.29,4.08),Color("74716a"))
 for row in 9:
  for column in 6:
   var tint:=Color("b5a183").lerp(Color("817d70"),.5+.39*sin(row*1.7+column*2.3))
   _box(self,Vector3(-1.95+column*.78,.067,-1.61+row*.43),Vector3(.77,.046,.42),tint)
 for x in [-2.29,2.29]:
  for z in [-1.86,1.89]:
   _box(self,Vector3(x,1.20,z),Vector3(.20,2.40,.24),FRAME)
   _box(self,Vector3(x,.17,z),Vector3(.31,.28,.32),STONE)
  _box(self,Vector3(x,.36,.01),Vector3(.17,.60,3.70),STONE)
  for z in [-1.37,-.76,-.15,.46,1.06]:
   _box(self,Vector3(x,.94,z),Vector3(.12,.71,.11),CEDAR)
  _box(self,Vector3(x,1.31,.02),Vector3(.16,.085,3.86),FRAME)
  _box(self,Vector3(x,2.26,.02),Vector3(.22,.21,4.12),FRAME)
 for row in 4:
  for i in 8:
   var tone:=STONE.lerp(Color("a19a86"),.24+.22*cos(i*1.1+row*2.))
   _box(self,Vector3(-1.99+i*.568,.19+row*.257,-1.88),Vector3(.556,.249,.18),tone)
 for i in 10:
  var board_tint:=CEDAR.lerp(FRAME,.22+.13*cos(i*1.1))
  _box(self,Vector3(-2.02+i*.445,1.55,-1.86),Vector3(.436,.78,.12),board_tint)
 _box(self,Vector3(0,1.92,-1.77),Vector3(4.50,.075,.16),FRAME)
 _box(self,Vector3(.20,1.65,-1.69),Vector3(1.67,.075,.19),FRAME)
 for i in 4:
  var tool:=_round(self,Vector3(-.35+i*.37,1.44,-1.59),.027,.36,Color("5a4234"))
  tool.rotation.z=.11*sin(i*2.3)
  _box(self,Vector3(-.35+i*.37,1.31,-1.59),Vector3(.132,.078,.055),Color("54615b"),0.,.36)
 _box(self,Vector3(0,2.27,-1.86),Vector3(4.63,.20,.21),FRAME)
 _entry_beam=_box(self,Vector3(0,2.29,1.92),Vector3(4.81,.20,.23),FRAME)
 for x in [-1.67,1.67]:
  _box(self,Vector3(x,.30,1.93),Vector3(1.17,.49,.15),STONE)
 _box(self,Vector3(0,.049,2.31),Vector3(1.98,.13,.51),Color("b2a187")).rotation.x=.14
 _roof=Node3D.new()
 _roof.name="WorkshopRoof"
 add_child(_roof)
 for side in [-1,1]:
  var sheet:=_box(_roof,Vector3(side*1.28,2.58,.02),Vector3(2.68,.145,4.50),ROOF)
  sheet.rotation.z=-side*.235
  for j in 9:
   var trim:=_box(_roof,Vector3(side*1.28,2.67,-2.13+j*.53),Vector3(2.70,.035,.031),Color("7e8471"))
   trim.rotation.z=sheet.rotation.z
 _box(_roof,Vector3(0,2.93,.02),Vector3(.17,.13,4.57),FRAME)
 for sign_value in [-1,1]:
  _box(_roof,Vector3(-1.50+sign_value*.24,2.90,-1.39),Vector3(.12,1.04,.58),Color("6f5445"))
  _box(_roof,Vector3(-1.50,2.90,-1.39+sign_value*.23),Vector3(.367,1.04,.12),Color("80604e"))
  _box(_roof,Vector3(-1.50+sign_value*.295,3.47,-1.39),Vector3(.18,.14,.74),Color("45433e"))
  _box(_roof,Vector3(-1.50,3.47,-1.39+sign_value*.295),Vector3(.413,.14,.15),Color("45433e"))

func _hearth() -> void:
 for level in 5:
  var tint:=Color("726655").lerp(Color("a18769"),.37+.23*sin(level*1.8))
  _box(self,Vector3(-1.59,.22+.25*level,-1.68),Vector3(1.08,.244,.41),tint)
  for x in [-1.99,-1.19]:
   _box(self,Vector3(x,.22+.25*level,-1.23),Vector3(.27,.244,.50),tint)
 _box(self,Vector3(-1.59,1.13,-1.085),Vector3(1.13,.16,.36),Color("7e6e60"))
 _box(self,Vector3(-1.59,.20,-1.00),Vector3(1.13,.22,.53),Color("968069"))
 _box(self,Vector3(-1.59,.61,-1.46),Vector3(.72,.63,.05),Color("3d2823"))
 for i in 6:
  var at:=Vector3(-1.86+.10*i,.35,-1.13-.08*sin(i*1.8))
  _box(self,at,Vector3(.14,.115,.18),Color("d7733c"),.32+.15*(i%3)).rotation.y=i*.57
 var iron:=Color("53615a")
 for z in [-1.03,-.73,-.37]:
  _box(self,Vector3(FURNACE_AXIS,.673,z),Vector3(.52,.064,.061),iron,0.,.48)
 for x in [FURNACE_AXIS-.137,FURNACE_AXIS+.137]:
  _box(self,Vector3(x,.677,-.713),Vector3(.058,.056,.88),iron,0.,.52)
  _box(self,Vector3(x,.384,-.37),Vector3(.074,.533,.079),iron)
 _build_bellows()
 _embers_light=_light(Vector3(-1.50,.66,-.89),Color("ffc385"),.81,2.36)
 for i in 3:
  var tongue:=PrismMesh.new()
  tongue.size=Vector3(.13,.28,.09)
  var fire:=_mesh(self,tongue,Vector3(-1.77+.16*i,.49,-1.12),Color("f89545").lerp(Color("ffce63"),i*.25),.8+i*.22)
  fire.rotation.y=.19+i*.13
  _flames.append(fire)
 var barrel:=CylinderMesh.new()
 barrel.top_radius=.426
 barrel.bottom_radius=.344
 barrel.height=.61
 barrel.radial_segments=18
 barrel.rings=0
 barrel.cap_top=false
 barrel.cap_bottom=false
 var tub:=_mesh(self,barrel,Vector3(1.59,.39,-1.17),CEDAR)
 tub.rotation.y=.16
 var wood:=tub.material_override.duplicate() as StandardMaterial3D
 wood.cull_mode=BaseMaterial3D.CULL_DISABLED
 tub.material_override=wood
 var liner:=barrel.duplicate() as CylinderMesh
 liner.top_radius=.399
 liner.bottom_radius=.317
 _mesh(self,liner,tub.position,Color("847656")).rotation.y=tub.rotation.y
 var footing:=_round(self,Vector3(WATER.x,.098,WATER.z),.342,.035,FRAME)
 footing.name="QuenchTubBase"
 for height in [.279,.685]:
  var hoop:=TorusMesh.new()
  hoop.inner_radius=.318 if height<.5 else .385
  hoop.outer_radius=.381 if height<.5 else .442
  hoop.rings=30
  hoop.ring_segments=6
  _mesh(self,hoop,Vector3(1.59,height,-1.17),Color("495e53"),0.,.32)
 var surface:=_round(self,Vector3(1.59,.647,-1.17),.394,.019,Color("599f9b"),.16,.14)
 var water_paint:=surface.material_override.duplicate() as StandardMaterial3D
 water_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 water_paint.albedo_color=Color(.32,.60,.57,.70)
 surface.material_override=water_paint
 for i in 5:
  var x:=1.52+.14*(i%2)
  var z:=-1.61+.19*i
  _round(self,Vector3(x,.17,z),.066,.43,FRAME).rotation.z=.68
 _work_light=_light(Vector3(.14,2.31,.39),Color("ffe8c3"),1.15,3.6)
 _work_light.hide()
 _build_steam()

func _build_bellows() -> void:
 var at:=Vector3(-1.27,.17,-.10)
 _box(self,at,Vector3(.63,.12,.36),Color("754637"))
 _bellows=Node3D.new()
 _bellows.name="FurnaceBellows"
 _bellows.position=at+Vector3(-.28,.09,0.)
 add_child(_bellows)
 _box(_bellows,Vector3(.28,.020,0.),Vector3(.59,.071,.34),Color("a77751"))
 for i in 3:
  _box(_bellows,Vector3(.23+.074*i,-.055,0.),Vector3(.059,.094,.316),Color("654541"))
 _box(_bellows,Vector3(.58,.052,0.),Vector3(.21,.044,.096),Color("805445"))
 _box(self,Vector3(-1.58,.26,-.40),Vector3(.093,.092,.60),Color("5a5b4d"),0.,.3).rotation.x=.12
 _bellows.rotation.z=.27

func _build_steam() -> void:
 var mist:=SphereMesh.new()
 mist.radius=.076
 mist.height=.117
 mist.radial_segments=6
 mist.rings=3
 var vapor:=StandardMaterial3D.new()
 vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 vapor.vertex_color_use_as_albedo=true
 mist.material=vapor
 _steam=CPUParticles3D.new()
 _steam.position=WATER+Vector3.UP*.020
 _steam.amount=32
 _steam.lifetime=.87
 _steam.emitting=false
 _steam.direction=Vector3.UP
 _steam.gravity=Vector3(0,.46,0)
 _steam.spread=29.
 _steam.initial_velocity_min=.37
 _steam.initial_velocity_max=.90
 _steam.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
 _steam.emission_sphere_radius=.19
 _steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var fade:=Gradient.new()
 fade.colors=PackedColorArray([Color(.89,.97,.92,.64),Color(.95,1.,.97,0.)])
 _steam.color_ramp=fade
 _steam.mesh=mist
 add_child(_steam)
 var ripple:=TorusMesh.new()
 ripple.inner_radius=.15
 ripple.outer_radius=.17
 ripple.rings=24
 ripple.ring_segments=5
 _water_ring=_mesh(self,ripple,WATER+Vector3.UP*.006,Color("7ac5ba"),.52)
 _water_ring.hide()
 _steam_sound=AudioStreamPlayer3D.new()
 _steam_sound.position=WATER
 _steam_sound.stream=preload("res://assets/audio/water_soft.wav")
 _steam_sound.volume_db=-5.
 add_child(_steam_sound)

func _light(at: Vector3,tint: Color,energy: float,radius: float) -> OmniLight3D:
 var node:=OmniLight3D.new()
 node.position=at
 node.light_color=tint
 node.light_energy=energy
 node.omni_range=radius
 add_child(node)
 return node

func _anvil() -> void:
 _box(self,Vector3(0,.65,-.59),Vector3(1.78,.17,.66),Color("40494d"),0.,.35)
 _box(self,Vector3(0,.50,-.56),Vector3(1.28,.24,.47),Color("4d5959"),0.,.40)
 _box(self,Vector3(0,.80,-.52),Vector3(1.89,.22,.68),Color("5e7275"),0.,.46)
 _box(self,Vector3(0,.904,-.52),Vector3(1.84,.033,.63),Color("8d9993"),0.,.51)
 for x in [-.66,.66]:
  _box(self,Vector3(x,.30,-.52),Vector3(.27,.51,.62),FRAME)
  _box(self,Vector3(x,.11,-.52),Vector3(.41,.11,.78),STONE)
 _box(self,Vector3(.941,.377,.085),Vector3(.133,.57,.18),FRAME)
 _box(self,Vector3(.941,.704,.085),Vector3(.295,.141,.26),CEDAR)
 _box(self,Vector3(.77,.646,.085),Vector3(.23,.081,.18),Color("566566"),0.,.48)
 _blade=Blade.new()
 _blade.name="WorkingBlade"
 _blade.position=BENCH
 _blade.scale=Vector3.ONE*.94
 add_child(_blade)
 _blade.hide()
 _hammer=Node3D.new()
 _hammer.position=HAMMER_REST
 _hammer.rotation.z=-.47
 add_child(_hammer)
 _round(_hammer,Vector3(0,.19,0),.049,.48,CEDAR)
 _round(_hammer,Vector3(0,.37,0),.068,.14,Color("b88757"),0.,.18)
 _box(_hammer,Vector3(0,.49,0),Vector3(.38,.18,.21),Color("526571"),0.,.57)
 _box(_hammer,Vector3(-.16,.49,0),Vector3(.12,.20,.23),Color("8fa6a9"),0.,.45)
 _rim=Node3D.new()
 _rim.position=Vector3(0,.916,-.50)
 add_child(_rim)
 for x: float in [-.92,.92]:
  _box(_rim,Vector3(x,0,0),Vector3(.025,.012,.60),Color("f6dc95"),.22)
 _rim.hide()
 feedback=Impact.new()
 feedback.name="ForgeImpact"
 feedback.position=BENCH+Vector3(.095,.13,0)
 add_child(feedback)

func _landmark() -> void:
 _emblem=Node3D.new()
 _emblem.name="CopperHammerLandmark"
 add_child(_emblem)
 var disk:=_round(_emblem,Vector3(0,2.24,2.078),.294,.12,Color("345954"),0.,.28)
 disk.rotation.x=PI*.50
 var bronze:=Color("f3b970")
 var handle:=_box(_emblem,Vector3(-.023,2.19,2.158),Vector3(.064,.31,.041),bronze,.17,.27)
 handle.rotation.z=-.38
 var head:=_box(_emblem,Vector3(.043,2.32,2.158),Vector3(.264,.084,.048),bronze,.27,.38)
 head.rotation.z=-.38
 for side in [-1,1]:
  var twig:=_box(_emblem,Vector3(side*.131,2.134,2.151),Vector3(.075,.086,.032),Color("84af76"),.10)
  twig.rotation.z=side*.52
 for side in [-1,1]:
  _mount_lantern(side*2.29)

func _mount_lantern(x: float) -> void:
 var metal:=Color("42463b")
 var bracket:=_box(self,Vector3(x,1.69,1.986),Vector3(.147,.22,.084),metal,0.,.32)
 bracket.name="ForgeLanternBracketLeft" if x<0. else "ForgeLanternBracketRight"
 _box(self,Vector3(x,1.73,2.12),Vector3(.062,.058,.33),metal,0.,.40)
 _box(self,Vector3(x,1.65,2.109),Vector3(.043,.24,.044),metal).rotation.x=-.58
 _round(self,Vector3(x,1.645,2.255),.026,.16,metal,0.,.49)
 _box(self,Vector3(x,1.43,2.255),Vector3(.154,.197,.154),Color("f2bf76"),.50)
 for dx in [-.084,.084]:
  for dz in [-.084,.084]:
   _box(self,Vector3(x+dx,1.427,2.255+dz),Vector3(.027,.22,.027),metal)
 _box(self,Vector3(x,1.314,2.255),Vector3(.187,.043,.186),metal)
 _box(self,Vector3(x,1.554,2.255),Vector3(.215,.055,.205),metal)

func _path(land: Node3D) -> void:
 var places: Array=Layout.FORGE_TRAIL
 for i in places.size():
  var point: Vector2=places[i]
  var at:=to_local(land.ground_position(point))
  var slab:=_box(self,at+Vector3.UP*.044,Vector3(.88,.14,.57),STONE.lerp(Color("b1a893"),.65+.21*cos(i*1.2)))
  if i<places.size()-1:
   var heading: Vector2=places[i+1]-point
   slab.rotation.y=atan2(heading.x,heading.y)-rotation.y
  else:slab.rotation.y=.5*PI-rotation.y

func focus(enabled: bool) -> void:
 if _camera_tween:_camera_tween.kill()
 _roof.visible=not enabled
 _emblem.visible=not enabled
 _entry_beam.visible=not enabled
 _work_light.visible=enabled
 _hammer.visible=enabled
 if not enabled:
  if _transfer:_transfer.kill()
  if _turn:_turn.kill()
  _blade.hide()
  _rim.hide()
  feedback.stop()
  stop_treatment(false)
  _blade.prism(false)
  if _jolt and _jolt.is_valid():_jolt.kill()
  camera.v_offset=0.
  return
 camera.make_current()
 _look_from(CLOSE_VIEW+Vector3(0,.12,.12),SIGHT)
 _frame_view(CLOSE_VIEW,SIGHT)

func _look_from(at: Vector3,aim: Vector3=SIGHT) -> void:
 _camera_aim=aim
 camera.look_at_from_position(to_global(at),to_global(aim))

func _frame_view(at: Vector3,aim: Vector3) -> void:
 if _camera_tween:_camera_tween.kill()
 var before:=camera.position
 var old_aim:=_camera_aim
 _camera_tween=create_tween()
 _camera_tween.tween_method(func(ratio: float):_look_from(before.lerp(at,ratio),old_aim.lerp(aim,ratio)),0.,1.,.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func show_blade(job: Dictionary,form: int,tint: Color) -> void:
 _blade.visible=not job.is_empty()
 _rim.visible=_blade.visible
 if _blade.visible:
  _blade.display(job["id"],form,int(job["heat"]),tint,int(job["strain"])>=100,int(job["hits"]),job.get("giant",""),int(job.get("mutation",0)))
  _shape_bounds=_blade.model_bounds()
  if _workpiece_mode.is_empty() and not _carrying and (not _transfer or not _transfer.is_running()):
   var fit:=_bench_scale()
   _blade.scale=Vector3.ONE*fit
   _blade.position=_bench_position(fit)

func workpiece_prism(active: bool,phase: float=0.) -> void:
 _blade.prism(active,phase)

func device_screen(mode: String) -> Vector2:
 var pin:=OVEN if mode=="heat" else WATER
 return camera.unproject_position(to_global(pin))

func device_at(screen: Vector2) -> String:
 var radius:=get_viewport().get_visible_rect().size.y*.094
 if screen.distance_to(device_screen("heat"))<=radius:return "heat"
 return "quench" if screen.distance_to(device_screen("quench"))<=radius else ""

func drag_workpiece(screen: Vector2) -> void:
 if _transfer and _transfer.is_valid():_transfer.kill()
 var origin:=camera.project_ray_origin(screen)
 var ray:=camera.project_ray_normal(screen)
 if absf(ray.y)<.0001:return
 var height:=TRANSFER_HEIGHT
 var point:=to_local(origin+ray*((to_global(Vector3(0,height,0)).y-origin.y)/ray.y))
 _carrying=true
 _blade.position=Vector3(clampf(point.x,-1.96,1.96),height,clampf(point.z,-1.31,.66))
 _blade.rotation=Vector3(.07,0.,-.13)
 _blade.scale=Vector3.ONE*.82
 _rim.hide()

func _bench_scale() -> float:
 return minf(.94,minf(1.80/maxf(.1,_shape_bounds.size.x),.68/maxf(.1,_shape_bounds.size.z)))

func _bench_position(fit: float) -> Vector3:
 var middle:=_shape_bounds.get_center()
 return Vector3(BENCH.x-middle.x*fit,ANVIL_SURFACE-_shape_bounds.position.y*fit+.003,BENCH.z-middle.z*fit)

func _oriented_bounds(tilt: Vector3,fit: float) -> AABB:
 return Transform3D(Basis.from_euler(tilt).scaled(Vector3.ONE*fit),Vector3.ZERO)*_shape_bounds

func place_workpiece(mode: String="") -> void:
 if _transfer and _transfer.is_valid():_transfer.kill()
 if _turn and _turn.is_valid():_turn.kill()
 _carrying=false
 var prior:=_workpiece_mode
 _workpiece_mode=mode
 var tilt:=Vector3.ZERO
 var shrink:=_bench_scale()
 var destination:=_bench_position(shrink)
 if mode=="heat":
  tilt=Vector3(0.,PI*.5,0.)
  shrink=minf(.73,minf(1.53/maxf(.10,_shape_bounds.size.x),.219/maxf(.1,_cross_radius())))
  var extent:=_oriented_bounds(tilt,shrink)
  destination=Vector3(FURNACE_AXIS-extent.get_center().x,HEARTH_SURFACE-extent.position.y+.004,FURNACE_TIP-extent.position.z)
 elif mode=="quench":
  tilt=Vector3(0.,0.,-.61)
  shrink=minf(.60,.33/maxf(.1,_shape_bounds.size.z))
  var tip:=Vector3(_shape_bounds.end.x,0.,_shape_bounds.get_center().z)
  destination=WATER+Vector3(.095,-.109,0.)-Basis.from_euler(tilt)*(tip*shrink)
 if prior=="" and mode=="" and _blade.position.is_equal_approx(destination) and _blade.rotation.is_equal_approx(tilt):
  _rim.show()
  _hammer.show()
  return
 _transfer=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 if prior=="heat":
  _transfer.tween_property(_blade,"position:z",_blade.position.z+FURNACE_APPROACH,.11)
 var reach:=destination+(Vector3.BACK*FURNACE_APPROACH if mode=="heat" else Vector3.ZERO)
 _transfer.tween_property(_blade,"position:y",TRANSFER_HEIGHT,.12)
 _transfer.tween_property(_blade,"position",Vector3(reach.x,TRANSFER_HEIGHT,reach.z),.18)
 _transfer.parallel().tween_property(_blade,"rotation",tilt,.18)
 _transfer.parallel().tween_property(_blade,"scale",Vector3.ONE*shrink,.18)
 _transfer.tween_property(_blade,"position",reach,.13)
 if mode=="heat":_transfer.tween_property(_blade,"position",destination,.12)
 _rim.visible=mode==""
 _hammer.visible=mode==""

func start_treatment(mode: String) -> void:
 place_workpiece(mode)
 if mode=="heat":_frame_view(FIRE_VIEW,FIRE_SIGHT)
 else:
  _frame_view(QUENCH_VIEW,QUENCH_SIGHT)
  if _transfer:
   _transfer.tween_callback(func():
    _steam.emitting=true
    _water_ring.show()
    if not Farm.muted:_steam_sound.play())

func workpiece_moving() -> bool:
 return (_transfer and _transfer.is_running()) or (_turn and _turn.is_running())

func _cross_radius() -> float:
 return Vector2(maxf(absf(_shape_bounds.position.y),absf(_shape_bounds.end.y)),
  maxf(absf(_shape_bounds.position.z),absf(_shape_bounds.end.z))).length()

func turn_workpiece() -> bool:
 if workpiece_moving():return false
 var step:=0. if _blade.rotation.x>1.5 else PI
 var tilt: Vector3=_blade.rotation
 tilt.x=step
 var fit: float=_blade.scale.x
 var extent:=_oriented_bounds(tilt,fit)
 var destination:=Vector3(FURNACE_AXIS-extent.get_center().x,HEARTH_SURFACE-extent.position.y+.004,FURNACE_TIP-extent.position.z)
 var lifted:=maxf(_blade.position.y,HEARTH_SURFACE+_cross_radius()*fit)+.075
 _turn=create_tween()
 _turn.tween_property(_blade,"position:z",_blade.position.z+FURNACE_APPROACH,.10)
 _turn.tween_property(_blade,"position:y",lifted,.10)
 _turn.tween_property(_blade,"rotation:x",step,.17).set_trans(Tween.TRANS_CUBIC)
 _turn.tween_property(_blade,"position",destination+Vector3.BACK*FURNACE_APPROACH,.10)
 _turn.tween_property(_blade,"position",destination,.10)
 return true

func treatment_frame(mode: String,elapsed: float,heat: int,pressure: float=0.,surface: float=-1.) -> void:
 _blade.set_heat(heat,surface)
 if mode=="quench":
  var radius:=.79+.96*fposmod(elapsed*2.4,1.)
  _water_ring.scale=Vector3(radius,1.,radius)
 else:
  _bellows.rotation.z=.27-pressure*(.14+.12*sin(elapsed*16.))
  _embers_light.light_energy=.68+pressure*(1.05+.20*sin(elapsed*31.))
  for i in _flames.size():
   _flames[i].scale.y=.78+pressure*(1.08+.28*sin(elapsed*18.+i*1.9))

func stop_treatment(return_to_bench: bool=true) -> void:
 if return_to_bench:_frame_view(CLOSE_VIEW,SIGHT)
 _steam.emitting=false
 _water_ring.hide()
 _steam_sound.stop()
 _embers_light.light_energy=.81
 _bellows.rotation.z=.27
 for flame in _flames:flame.scale.y=1.

func hit_test(screen: Vector2) -> bool:
 var origin:=camera.project_ray_origin(screen)
 var normal:=camera.project_ray_normal(screen)
 if absf(normal.y)<.0001:return false
 var depth:=(to_global(BENCH).y-origin.y)/normal.y
 if depth<=0.:return false
 var point:=to_local(origin+normal*depth)-BENCH
 return absf(point.x)<1.08 and absf(point.z)<.61

func play_swing(landed: Callable,recovered: Callable,fast: bool) -> void:
 var hit:=create_tween()
 var period:=FRENZY_PERIOD if fast else SWING_PERIOD
 var lift:=period*.19
 var fall:=period*.31
 _last_contact=_strike_point()
 var angle:=PI*.5
 var contact:=_last_contact-Basis(Vector3.BACK,angle)*HAMMER_FACE
 hit.tween_property(_hammer,"position",Vector3(contact.x+.12,_last_contact.y+.49,contact.z+.16),lift)
 hit.parallel().tween_property(_hammer,"rotation:z",.93,lift)
 hit.tween_property(_hammer,"position",contact,fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 hit.parallel().tween_property(_hammer,"rotation:z",angle,fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 hit.tween_callback(func():
  var outcome: String=await landed.call()
  var recovery:=create_tween()
  var rebound:=period-lift-fall
  if outcome=="crit" and not fast:recovery.tween_interval(.060)
  recovery.tween_property(_hammer,"position",HAMMER_REST,rebound).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
  recovery.parallel().tween_property(_hammer,"rotation:z",-.47,rebound)
  recovery.finished.connect(recovered)
 )

func _strike_point() -> Vector3:
 var extent: AABB=_blade.transform*_shape_bounds
 var inverse:=global_transform.affine_inverse()
 var middle:=extent.get_center()
 for fraction in [.69,.62,.79,.53,.41,.85,.34]:
  var x:=clampf(lerpf(extent.position.x,extent.end.x,fraction),-.86,.86)
  for z_offset in [0.,.12,-.12,.22,-.22]:
   var z:=clampf(middle.z+extent.size.z*z_offset,-.81,-.23)
   var front:=Vector3(x,extent.end.y+.03,z)
   var back:=Vector3(x,ANVIL_SURFACE-.015,z)
   var top:=-INF
   for part: MeshInstance3D in _blade.find_children("*","MeshInstance3D",true,false):
    if not part.mesh or not part.is_visible_in_tree():continue
    var local:=inverse*part.global_transform
    var to_mesh:=local.affine_inverse()
    var start:=to_mesh*front
    var end:=to_mesh*back
    if part.get_aabb().grow(.002).intersects_segment(start,end)==null:continue
    var triangles:=part.mesh.get_faces()
    for i in range(0,triangles.size(),3):
     var hit: Variant=Geometry3D.segment_intersects_triangle(start,end,triangles[i],triangles[i+1],triangles[i+2])
     if hit!=null:top=maxf(top,(local*hit).y)
   if is_finite(top):return Vector3(x,top,z)
 return Vector3(0,ANVIL_SURFACE,BENCH.z)

func impact(outcome: String,fast: bool) -> void:
 feedback.position=_last_contact+Vector3.UP*.012
 feedback.play(outcome,Engine.max_fps)
 if _jolt and _jolt.is_valid():_jolt.kill()
 camera.v_offset=.0 if fast else (.013 if outcome=="crit" else .006)
 _jolt=create_tween()
 _jolt.tween_property(camera,"v_offset",0.,.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
