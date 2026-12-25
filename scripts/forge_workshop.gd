extends Node3D

const Blade := preload("res://scripts/forge_blade.gd")
const FusionFish := preload("res://scripts/fishing_fish_model.gd")
const FishCatalog := preload("res://scripts/fish_catalog.gd")
const Smithing := preload("res://scripts/forge_progress.gd")
const Impact := preload("res://scripts/forge_impact_fx.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
const MeshCraft := preload("res://scripts/mesh_craft.gd")
const INSCRIPTION_FONT := preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const ROOF := Color("526660")
const FRAME := Color("684731")
const CEDAR := Color("a87954")
const STONE := Color("777975")
const DECK := Layout.FORGE_DECK
const FLOOR_Y := .09
const RAMP_HALF := Layout.FORGE_RAMP_HALF
const RAMP_END := Layout.FORGE_RAMP_END
const SIDE_POST := 3.16
const BACK_WALL := -1.86
const PORCH_JOIN := 1.66
const PORCH_POST := 3.24
const PREP_BENCH := Rect2(2.41,.26,.67,1.35)
const WOOD_RACK := Rect2(-3.09,1.79,.81,.86)
const DISPLAY_RACK := Rect2(2.43,-1.32,.67,1.51)
const TOOL_STAND := Rect2(2.41,1.69,.67,1.05)
const BENCH := Vector3(0,.92,-.50)
# Resting display is registered to the grade-zero grip, not to the changing
# silhouette. These are the three original blank placements on this anvil
# (offsets from BENCH); conventional product branches share the iron blank.
const REST_SCALE := .94
const IRON_REST := Vector3(.122392,.100398,0.)
const INDEPENDENT_RESTS := {
 "world_tree_blade":Vector3(.225509,.280313,-.014610),
 "streamfish_blade":Vector3(.267665,.133936,.020259)
}
const ANVIL_SURFACE := .921
const HEARTH_SURFACE := .705
const FURNACE_AXIS := -1.59
const FURNACE_TIP := -1.345
const FURNACE_APPROACH := .55
const SIGHT := Vector3(0,1.057,-.60)
const CLOSE_VIEW := Vector3(0,1.89,.72)
const FIRE_VIEW := Vector3(-1.18,1.65,.16)
const FIRE_SIGHT := Vector3(-1.53,.77,-.96)
const QUENCH_VIEW := Vector3(.94,2.02,.72)
const QUENCH_SIGHT := Vector3(1.59,.63,-.77)
# Distinct poses: the workshop tool on its solid valet, and the raised tool in the forge camera.
# The centre of the level top polygon on forge_station_dress.glb's Hammer rest cap.
const HAMMER_CAP_CENTER := Vector3(.941,.7745,.085)
const HAMMER_PARK_ANGLE := Vector3(0.,-.13,PI*.5)
const HAMMER_REST := Vector3(1.28,.95,.19)
const REST_ANGLE := 1.02
const GRIP_YAW := -.60
const FIRE_OPENING := AABB(Vector3(-1.87,.67,-1.19),Vector3(.56,.35,.86))
const TRANSFER_HEIGHT := 1.19
const HAMMER_FACE := Vector3(-.22,.49,0)
const SWING_PERIOD := .40
const FRENZY_PERIOD := .17
const WATER := Vector3(1.59,.657,-.79)
const TROUGH_HALF := Vector2(.414,.842)
const TROUGH_INNER := Vector2(.355,.786)
const TROUGH_FLOOR := .18
const PLAQUE_PIXEL_SIZE := .00225
const PICK_AREA := AABB(Vector3(-3.58,.015,-2.29),Vector3(7.16,4.12,6.35))
const Picker := preload("res://scripts/prop_picker.gd")
const FIXTURES := [
 Rect2(-3.30,-1.98,6.60,.25),Rect2(3.04,-1.78,.25,3.60),Rect2(-3.29,-1.90,.25,2.12),
 # North doorway z=.22..1.58; annex perimeter uses the same placement as the GLBs.
 Rect2(-3.29,1.58,.25,1.99),
 Rect2(-3.29,3.10,.28,.28),Rect2(3.02,3.10,.28,.28),
 PREP_BENCH,WOOD_RACK,DISPLAY_RACK,TOOL_STAND,
 Rect2(-.91,-.83,1.82,.68),Rect2(-2.12,-1.70,1.04,1.25),Rect2(1.16,-1.64,.86,1.70),
 Rect2(.65,-.05,.44,.27),Rect2(-1.61,-.34,.69,.43)
]

var camera: Camera3D
var _roof: Node3D
var _emblem: Node3D
var _walking_inside := false
var _walk_first_person := false
var collection_wall: Node3D
var _focused := false
var _blade: Node3D
var _hammer: Node3D
var _settle_hammer: Tween
var _stroke: Tween
var _stroke_clock_us:=0
var _swing_epoch:=0
var _contact_normal:=Vector3.UP
var _hammer_centroid:=BENCH
var _strike_parts:Array[Dictionary]=[]
var _rain_steel:MeshInstance3D
var _steel_before:Material
var _prism_steel:ShaderMaterial
var _afterheads:Array[MeshInstance3D]=[]
# Two thin steel-edge ribbons share a bounded history of actual rigid head poses.
var _edge_history:Array[Transform3D]=[]
var _edge_time:Array[int]=[]
var _edge_gain:=0.
var _trail_decay:Tween
var _prism_wave:Tween
var _prism_on:=false
var _trail_on:=false
var _rim: Node3D
var _work_light: OmniLight3D
var feedback: Node3D
var _materials: Dictionary = {}
var _camera_tween: Tween
var _camera_aim := SIGHT
var _jolt: Tween
var _transfer: Tween
var _fusion_root:Node3D
var _fusion_tween:Tween
var _flames: Array[ShaderMaterial]=[]
var _embers_light: OmniLight3D
var _sparks: CPUParticles3D
var _coal_glow: OmniLight3D
var _resting_point: Vector3
var _waves: Array[MeshInstance3D]=[]
var _steam: CPUParticles3D
var _splash: CPUParticles3D
var _steam_sound: AudioStreamPlayer3D
var _water_ring: MeshInstance3D
var _water_edge: MeshInstance3D
var _bellows: Node3D
var _tongs: Node3D
var _sleeve: MeshInstance3D
var _cuff: MeshInstance3D
var _gain: Label3D
var _quote_motion: Tween
var _appraisal_value: Label3D
var _appraisal_name: Label3D
var _appraisal_detail: Label3D
var _appraisal_metric: Label3D
var _appraisal_next: Label3D
var _appraisal_odds: Node3D
var _odds_values: Dictionary={}
var _odds_tints: Dictionary={}
var _risk_plate: MeshInstance3D
var _appraisal_pulse: Tween
var _odds_allowed:=false
var _shape_bounds := AABB()
var _bench_stock := ""
var _workpiece_mode := ""
var _carrying := false
var _last_contact := BENCH

func build(land: Node3D) -> void:
 name="ForgeWorkshop"
 position=land.ground_position(Layout.FORGE_CENTER)
 rotation.y=Layout.FORGE_YAW
 _carpentry()
 _build_roof()
 collection_wall=preload("res://scripts/forge_collection_wall.gd").new()
 add_child(collection_wall)
 collection_wall.build(_roof)
 _fit_wings(land)
 _build_appraisal()
 _hearth()
 _anvil()
 _build_tongs()
 _build_entry_ramp(land)
 _landmark()
 preload("res://scripts/forge_yard_art.gd").build(self,land)
 preload("res://scripts/forge_yard_art.gd").light(self)
 camera=Camera3D.new()
 camera.name="AnvilCamera"
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 camera.near=.065
 camera.far=29.
 add_child(camera)
 get_viewport().size_changed.connect(_fit_lens)
 _fit_lens()
 _look_from(CLOSE_VIEW)

func _build_tongs() -> void:
 _tongs=Node3D.new()
 _tongs.name="FirstPersonTongs"
 add_child(_tongs)
 for x in [-.029,.029]:
  _box(_tongs,Vector3(x,0,-.107),Vector3(.021,.027,.34),Color("383e43"),0.,.61)
  _box(_tongs,Vector3(x*.66,-.01,-.29),Vector3(.024,.032,.067),Color("b7aaa0"),0.,.57)
  _box(_tongs,Vector3(x,0,.049),Vector3(.033,.036,.153),Color("745344"))
 _round(_tongs,Vector3(0,.017,-.14),.035,.038,Color("bda889"),0.,.5)
 var mitt:=SphereMesh.new()
 mitt.radial_segments=12
 mitt.rings=8
 var fingers:=_mesh(_tongs,mitt,Vector3(0,-.048,.075),Color("ba8858"))
 fingers.scale=Vector3(.132,.131,.177)
 _sleeve=_round(_tongs,Vector3.ZERO,.069,1.,Color("657b68"))
 _cuff=_round(_tongs,Vector3.ZERO,.073,.042,Color("a8ad89"))
 _tongs.hide()

func hold_tongs(enabled: bool) -> void:
 _tongs.visible=enabled and _blade.visible
 if not _tongs.visible:return
 var grip_bounds:=AABB()
 var has_grip:=false
 var inverse:Transform3D=_blade.global_transform.affine_inverse()
 if is_instance_valid(_blade._grip):
  for part:MeshInstance3D in _blade._grip.find_children("*","MeshInstance3D",true,false):
   if part.mesh:
    var piece:AABB=(inverse*part.global_transform)*part.mesh.get_aabb()
    grip_bounds=grip_bounds.merge(piece) if has_grip else piece
    has_grip=true
 var edge:=Vector3(lerpf(grip_bounds.position.x,grip_bounds.end.x,.35),grip_bounds.get_center().y,grip_bounds.get_center().z) if grip_bounds.size.length_squared()>.00001 else Vector3(_shape_bounds.position.x+.075,0.,_shape_bounds.get_center().z)
 var contact: Vector3=_blade.to_global(edge)
 var shoulder: Vector3=camera.to_global(Vector3(-.30,-.64,.00) if _workpiece_mode=="quench" else Vector3(-.30,-.56,.07))
 var reach: Vector3=(shoulder-contact).normalized()
 var up:=camera.global_basis.y
 if absf(up.dot(reach))>.98:up=camera.global_basis.x
 _tongs.look_at_from_position(contact+reach*.31,contact,up)
 var wrist:=_tongs.to_global(Vector3(.011,-.047,.135))
 var arm:=shoulder-wrist
 var cuff_axis:=Basis(Quaternion(Vector3.UP,arm.normalized()))
 var arm_width:=.73
 _sleeve.global_transform=Transform3D(cuff_axis.scaled_local(Vector3(arm_width,arm.length(),arm_width)),wrist.lerp(shoulder,.5))
 _cuff.global_transform=Transform3D(cuff_axis,wrist)

func floor_at(point: Vector2,terrain: float) -> float:
 if not is_visible_in_tree():return terrain
 var local:=to_local(Vector3(point.x,global_position.y,point.y))
 var floor_y:=global_position.y+FLOOR_Y
 if DECK.has_point(Vector2(local.x,local.z)) or Layout.FORGE_GALLERY_DECK.has_point(Vector2(local.x,local.z)):return maxf(terrain,floor_y)
 if local.z>=DECK.end.y-.004 and local.z<RAMP_END and absf(local.x)<_ramp_half_width(local.z)+.004:
  return _ramp_height(local.z,terrain)
 return terrain

func _ramp_half_width(z: float) -> float:
 return lerpf(RAMP_HALF,RAMP_HALF-.22,smoothstep(DECK.end.y,RAMP_END,z))

func _ramp_height(z: float,terrain: float) -> float:
 return maxf(terrain,lerpf(global_position.y+FLOOR_Y,terrain,smoothstep(DECK.end.y,RAMP_END,z)))

func can_use_from(at: Vector3) -> bool:
 if not is_visible_in_tree():return false
 var point:=to_local(at)
 return absf(point.x)<1.06 and point.z>.08 and point.z<1.27 and point.y>-.22 and point.y<.53

func update_walk_view(at: Vector3,walking: bool,first_person: bool=false) -> void:
 var inside:=false
 if walking:
  var point:=to_local(at)
  var p:=Vector2(point.x,point.z)
  var margin:=.04 if _walking_inside else .18
  # The two floors share a doorway; do not flash the roof as the walker crosses the seam.
  inside=DECK.grow(-margin).has_point(p) or Layout.FORGE_GALLERY_DECK.grow(-margin).has_point(p) or Rect2(-3.40,.22,.44,1.36).has_point(p)
 if inside==_walking_inside and first_person==_walk_first_person:return
 _walking_inside=inside
 _walk_first_person=first_person
 _update_roof()

func _update_roof() -> void:
 _roof.visible=not (_focused or (_walking_inside and not _walk_first_person))

func interaction_point() -> Vector3:
 return to_global(BENCH+Vector3.UP*.33)

func selection_distance(origin: Vector3,direction: Vector3,nearest: float) -> float:
 if not is_visible_in_tree():return nearest
 var inverse:=global_transform.affine_inverse()
 if PICK_AREA.intersects_ray(inverse*origin,inverse.basis*direction)==null:return nearest
 var distance:=Picker.distance(_roof,origin,direction,nearest)
 distance=Picker.distance(_emblem,origin,direction,distance)
 if distance<nearest:return distance
 var body:=AABB(Vector3(DECK.position.x,.07,DECK.position.y),Vector3(DECK.size.x,2.33,DECK.size.y))
 var impact: Variant=body.intersects_ray(inverse*origin,inverse.basis*direction)
 return minf(nearest,origin.distance_to(to_global(impact))) if impact!=null else nearest

func solid_rects(radius: float) -> Array[Rect2]:
 var blocks: Array[Rect2] = []
 var local_rects:Array=FIXTURES.duplicate()
 for wall:Rect2 in [Rect2(3.16,-2.50,4.86,.16),Rect2(7.88,-2.42,.16,6.12),Rect2(3.16,3.62,4.86,.16)]:
  local_rects.append(Layout.gallery_rect(wall))
 for rect in local_rects:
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
 var timber:=preload("res://assets/environment/forge_collection/ForgeTimberDoor.glb").instantiate() as Node3D
 # This single existing timber frame has the open bay; mirror only carpentry,
 # never the smithing camera, tools, letters, or the displayed collections.
 timber.transform=Transform3D(Basis.from_scale(Vector3(-1.,1.,1.)),Vector3.ZERO)*timber.transform
 add_child(timber)
 var craft:=MeshCraft.new()
 var rubble:=Color("746f64")
 var oak:=Color("8c6245")
 var deck_center:=DECK.get_center()
 craft.box(Vector3(0,-.089,deck_center.y),Vector3(DECK.size.x,.262,DECK.size.y),"Footing",rubble)
 var bay_depth:=PORCH_JOIN-DECK.position.y
 var tile_depth:=bay_depth/8.
 for row in 8:
  for column in 11:
   var mix:=(row*13+column*7)%5
   var tint:=Color("b4a083").lerp(Color("8c8879"),float(mix)*.19)
   var x:=DECK.position.x+(column+.5)*.60
   var z:=DECK.position.y+(row+.5)*tile_depth
   craft.box(Vector3(x,FLOOR_Y-.024,z),Vector3(.593,.048,tile_depth-.007),"Paving%d"%mix,tint)
 var porch_depth:=DECK.end.y-PORCH_JOIN
 for board in 15:
  var tint:=CEDAR.lerp(FRAME,.24+(board%3)*.135)
  var x:=DECK.position.x+(board+.5)*.44
  craft.box(Vector3(x,FLOOR_Y-.024,PORCH_JOIN+porch_depth*.5),Vector3(.432,.048,porch_depth-.02),"Porch%d"%(board%3),tint)
 craft.box(Vector3(0,.066,PORCH_JOIN),Vector3(DECK.size.x,.042,.094),"Sill",oak)
 craft.box(Vector3(0,.062,DECK.end.y-.048),Vector3(DECK.size.x,.055,.097),"Sill",oak)
 for side: float in [-1.,1.]:
  var x:=side*SIDE_POST
  if side<0.:
   _doorway_returns(craft,x,oak)
   continue
  var side_middle:=(BACK_WALL+PORCH_JOIN)*.5
  craft.box(Vector3(x,.294,side_middle),Vector3(.126,.408,3.50),"WallCap",STONE)
  craft.box(Vector3(x,.513,side_middle),Vector3(.235,.052,3.57),"Sill",oak)
  craft.box(Vector3(x,1.178,side_middle),Vector3(.139,.081,3.59),"Oak",FRAME)
  for z in [-1.43,-.83,-.23,.37,.97]:
   craft.box(Vector3(x,.83,z),Vector3(.101,.64,.101),"Rail",CEDAR)
 craft.box(Vector3(0,.581,-1.934),Vector3(6.60,1.02,.028),"Mortar",Color("686760"))
 craft.box(Vector3(0,1.72,-1.925),Vector3(6.60,1.36,.032),"Oak",FRAME)
 for i in 15:
  var wood:=(i*7)%4
  var tint:=CEDAR.lerp(FRAME,.11+wood*.082)
  craft.box(Vector3(-3.08+i*.44,1.73,-1.86),Vector3(.430,1.32,.12),"Cedar%d"%wood,tint)
 craft.box(Vector3(0,1.07,-1.78),Vector3(6.57,.068,.145),"Sill",oak)
 craft.mount(self)

func _doorway_returns(craft:RefCounted,x:float,oak:Color) -> void:
 # Terminate each layer at the jamb rather than drawing a door over a solid wall.
 for span:Vector2 in [Vector2(-1.85,.22),Vector2(1.58,1.70)]:
  var center:float=(span.x+span.y)*.5
  var length:float=span.y-span.x
  craft.box(Vector3(x,.294,center),Vector3(.126,.408,length),"WallCap",STONE)
  craft.box(Vector3(x,.513,center),Vector3(.235,.052,length),"Sill",oak)
  craft.box(Vector3(x,1.178,center),Vector3(.139,.081,length),"Oak",FRAME)
 for z in [-1.43,-.83,-.23]:
  craft.box(Vector3(x,.83,z),Vector3(.101,.64,.101),"Rail",CEDAR)

func _tilted_box(craft: RefCounted,at: Vector3,size: Vector3,basis: Basis,part: String,tint: Color) -> void:
 var tile:=BoxMesh.new()
 tile.size=size
 craft.add(tile,Transform3D(basis,at),part,tint)

func _build_roof() -> void:
 _roof=Node3D.new()
 _roof.name="WorkshopRoof"
 add_child(_roof)
 _roof.add_child(preload("res://assets/environment/forge_art/ForgeRoof.glb").instantiate())
 _roof.add_child(preload("res://assets/environment/smithy_art/forge_chimney.glb").instantiate())
 _chimney_smoke()

func _chimney_smoke() -> void:
 # Sparse, softly feathered puffs from the open flue. Hidden with the roof.
 var plume:=CPUParticles3D.new()
 plume.name="ForgeChimneySmoke"
 plume.position=Vector3(-1.59,4.025,-1.31)
 plume.amount=7
 plume.lifetime=2.4
 plume.preprocess=1.2
 plume.randomness=.37
 plume.direction=Vector3(.27,1.,-.10)
 plume.spread=12.
 plume.gravity=Vector3(.032,.018,-.009)
 plume.initial_velocity_min=.30
 plume.initial_velocity_max=.46
 plume.scale_amount_min=.72
 plume.scale_amount_max=1.16
 var growth:=Curve.new()
 growth.add_point(Vector2(0.,.36))
 growth.add_point(Vector2(.64,.86))
 growth.add_point(Vector2(1.,1.))
 plume.scale_amount_curve=growth
 var life:=Gradient.new()
 life.offsets=PackedFloat32Array([0.,.18,.68,1.])
 life.colors=PackedColorArray([Color(.53,.48,.44,0.),Color(.64,.60,.55,.24),Color(.72,.69,.64,.12),Color(.76,.73,.70,0.)])
 plume.color_ramp=life
 plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var falloff:=Gradient.new()
 falloff.offsets=PackedFloat32Array([0.,.36,.72,1.])
 falloff.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.90),Color(1.,1.,1.,.37),Color(1.,1.,1.,0.)])
 var soft:=GradientTexture2D.new()
 soft.width=32
 soft.height=32
 soft.fill=GradientTexture2D.FILL_RADIAL
 soft.fill_from=Vector2(.5,.5)
 soft.fill_to=Vector2(1.,.5)
 soft.gradient=falloff
 var paint:=StandardMaterial3D.new()
 paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 paint.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
 paint.vertex_color_use_as_albedo=true
 paint.albedo_texture=soft
 var face:=QuadMesh.new()
 face.size=Vector2(.47,.40)
 face.material=paint
 plume.mesh=face
 _roof.add_child(plume)
 _roof.visibility_changed.connect(func():plume.emitting=_roof.is_visible_in_tree())

func _fit_wings(land: Node3D) -> void:
 var fittings:=Node3D.new()
 fittings.name="WorkshopStorage"
 add_child(fittings)
 var craft:=MeshCraft.new()
 var prep:=PREP_BENCH.get_center()
 var display:=DISPLAY_RACK.get_center()
 var wood:=WOOD_RACK.get_center()
 var tools:=TOOL_STAND.get_center()
 _stock_table(craft,PREP_BENCH,.76)
 _stock_table(craft,DISPLAY_RACK,.74)
 _stock_table(craft,TOOL_STAND,.65)
 craft.box(Vector3(wood.x,.115,wood.y),Vector3(WOOD_RACK.size.x,.05,WOOD_RACK.size.y),"StockOak",FRAME)
 for i in 3:
  var x:=prep.x+.16*(i%2)
  var z:=prep.y-.48+.138*i
  var metal:=Color("7f8d89").lerp(Color("be966a"),float(i)*.26)
  craft.rounded_box(Vector3(x,.796,z),Vector3(.37,.072,.119),.025,"Ingot%d"%i,metal)
 var board:=Vector3(prep.x,.780,prep.y+.34)
 craft.box(board,Vector3(.56,.037,.40),"Worktop",CEDAR)
 _tilted_box(craft,board+Vector3(-.07,.043,0.),Vector3(.031,.032,.29),
  Basis(Vector3.UP,-.24),"DisplayIron",Color("424e4a"))
 _tilted_box(craft,board+Vector3(.034,.043,.032),Vector3(.026,.033,.28),
  Basis(Vector3.UP,-.19),"DisplayIron",Color("424e4a"))
 craft.box(Vector3(display.x+.22,.992,display.y),Vector3(.07,.07,1.34),"StockOak",FRAME)
 for z in [-.55,.57]:
  craft.box(Vector3(display.x+.22,.919,display.y+z),Vector3(.085,.42,.080),"StockOak",FRAME)
 for i in 3:
  var z:=display.y-.42+i*.36
  craft.box(Vector3(display.x+.17,.856,z),Vector3(.038,.29,.040),"Worktop",CEDAR)
  craft.box(Vector3(display.x+.17,.959,z+.04),Vector3(.071,.108,.152),"DisplayIron",Color("424e4a"))
 for x in [-.206,.206]:
  craft.box(Vector3(tools.x+x,.807,tools.y),Vector3(.10,.34,.135),"StockOak",FRAME)
 var bearing:=Vector3(tools.x,.923,tools.y)
 craft.rod(bearing-Vector3.RIGHT*.236,bearing+Vector3.RIGHT*.236,.041,"DisplayIron",Color("424e4a"))
 craft.rod(bearing-Vector3.RIGHT*.078,bearing+Vector3.RIGHT*.078,.236,"GrindingStone",Color("828780"),.226,20)
 craft.rod(bearing-Vector3.RIGHT*.243,bearing-Vector3.RIGHT*.243+Vector3.UP*.127,.025,"DisplayIron",Color("424e4a"))
 craft.rod(bearing-Vector3.RIGHT*.360+Vector3.UP*.127,bearing-Vector3.RIGHT*.232+Vector3.UP*.127,.028,"Worktop",CEDAR)
 craft.mount(fittings)
 _mount_stock(land,fittings,preload("res://assets/environment/firewood_stack.glb"),Vector3(wood.x,.141,wood.y),.91,PI*.5)
 _mount_stock(land,fittings,preload("res://assets/environment/farm_crate.glb"),Vector3(display.x,.132,display.y+.15),.87,PI*.5)
 _mount_stock(land,fittings,preload("res://assets/environment/ranch_barrel.glb"),Vector3(prep.x,FLOOR_Y,prep.y+.31),.68,0.)

func _mount_stock(land: Node3D,parent: Node3D,scene: PackedScene,at: Vector3,size: float,yaw: float) -> void:
 var prop: Node3D=scene.instantiate()
 prop.position=at
 prop.scale=Vector3.ONE*size
 prop.rotation.y=yaw
 parent.add_child(prop)
 land._adapt_materials(prop)

func _stock_table(craft: RefCounted,area: Rect2,top: float) -> void:
 var middle:=area.get_center()
 craft.box(Vector3(middle.x,top-.041,middle.y),Vector3(area.size.x,.082,area.size.y),"Worktop",CEDAR)
 craft.box(Vector3(middle.x,.140,middle.y),Vector3(area.size.x-.07,.036,area.size.y-.07),"StockOak",FRAME)
 # The former legs ended at the TOP of the slab: each cap z-fought the worktop.
 var leg_top:=top-.082+.008 # concealed 8 mm joint under the slab
 var inset:=area.grow(-.078)
 for x: float in [inset.position.x,inset.end.x]:
  for z: float in [inset.position.y,inset.end.y]:
   craft.box(Vector3(x,(leg_top+FLOOR_Y)*.5,z),Vector3(.082,leg_top-FLOOR_Y,.082),"StockOak",FRAME)

func _build_appraisal() -> void:
 var plaque:=Node3D.new()
 plaque.name="ForgeWallAppraisal"
 plaque.position=Vector3(.01,1.343,-1.789)
 add_child(plaque)
 var craft:=MeshCraft.new()
 var steel:=Color("504743")
 var bronze:=Color("aa7948")
 var enamel:=Color("302720")
 craft.rounded_box(Vector3(0,0,.024),Vector3(2.035,.72,.078),.035,"Backing",steel)
 craft.rounded_box(Vector3(0,0,.063),Vector3(1.975,.66,.057),.023,"CastBronze",bronze)
 craft.rounded_box(Vector3(0,0,.087),Vector3(1.895,.586,.026),.012,"Inlay",enamel)
 for x in [-.947,.947]:
  for y in [-.279,.279]:
   craft.rod(Vector3(x,y,.083),Vector3(x,y,.103),.021,"Rivets",steel)
   craft.box(Vector3(x,y,.103),Vector3(.020,.004,.003),"RivetSlots",enamel)
 for x in [-.72,.72]:
  craft.box(Vector3(x,.218,.103),Vector3(.25,.004,.004),"Rules",bronze)
 craft.box(Vector3(0,-.066,.103),Vector3(1.74,.005,.004),"Rules",bronze)
 craft.mount(plaque,{"Backing":_mat(steel,0.,.27),"CastBronze":_mat(bronze,0.,.45),"Inlay":_mat(enamel,0.,.12),
  "Rivets":_mat(steel,0.,.43),"RivetSlots":_mat(enamel),"Rules":_mat(bronze,.06,.32)})
 _appraisal_name=_inscription(plaque,"Workpiece","铁砧空闲",.218,34,Color("fff0cf"))
 _appraisal_metric=_inscription(plaque,"Heading","工坊估价",.062,25,Color("d7bf9d"))
 _appraisal_metric.position.x=-.622
 _gain=_inscription(plaque,"ValueChange","",.046,30,Color("ffd469"))
 _gain.position.x=.686
 _appraisal_value=_inscription(plaque,"Estimate","—",.077,61,Color("ffe3a7"))
 _appraisal_next=_inscription(plaque,"NextEstimate","",-.018,20,Color("d7bf9d"))
 _appraisal_detail=_inscription(plaque,"Quote","",-.174,28,Color("d7bf9d"))
 _appraisal_odds=Node3D.new()
 _appraisal_odds.name="ForgeBoardOdds"
 plaque.add_child(_appraisal_odds)
 var captions:=["大成功","成功","保持","碎裂"]
 var keys:=["crit","steady","chip","shatter"]
 var tones:=["ffd17a","c7dfbd","ffb381","ff927e"]
 _risk_plate=_box(_appraisal_odds,Vector3(.657,-.173,.103),Vector3(.394,.182,.004),Color("714236"),.22)
 _risk_plate.hide()
 for i in range(4):
  var key: String=keys[i]
  var x: float=(float(i)-1.5)*.438
  if i>0:_box(_appraisal_odds,Vector3(x-.219,-.175,.105),Vector3(.003,.132,.004),Color("795e44"),.12)
  var label:=_inscription(_appraisal_odds,key.capitalize()+"Caption",captions[i],-.126,24,Color("ebd2b3"))
  label.position.x=x
  _odds_tints[key]=Color(tones[i])
  var reading:=_inscription(_appraisal_odds,key.capitalize()+"Percent","—",-.213,35,_odds_tints[key])
  reading.position.x=x
  _odds_values[key]=reading
 _appraisal_odds.hide()

func _inscription(plaque: Node3D,title: String,copy: String,y: float,points: int,tint: Color) -> Label3D:
 var engraving:=Label3D.new()
 engraving.name=title
 engraving.position=Vector3(0,y,.108)
 engraving.font=INSCRIPTION_FONT
 engraving.font_size=points
 engraving.pixel_size=PLAQUE_PIXEL_SIZE
 engraving.modulate=tint
 engraving.outline_size=3
 engraving.outline_modulate=Color("241b16")
 engraving.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 engraving.text=copy
 plaque.add_child(engraving)
 return engraving

func set_appraisal(estimate: String,workpiece: String,quote: String,metric: String="工坊估价") -> void:
 if _appraisal_value.text!=estimate:_stop_quote()
 _appraisal_value.text=estimate
 _appraisal_detail.text=quote
 _appraisal_metric.text=metric
 if _appraisal_name.text!=workpiece:
  _appraisal_name.text=workpiece
  var width:=INSCRIPTION_FONT.get_string_size(workpiece,HORIZONTAL_ALIGNMENT_LEFT,-1,_appraisal_name.font_size).x
  _appraisal_name.pixel_size=minf(PLAQUE_PIXEL_SIZE,1.10/maxf(1.,width))

func set_next_estimate(copy: String) -> void:
 _appraisal_next.text=copy

func set_appraisal_odds(chart: Dictionary) -> void:
 _odds_allowed=not chart.is_empty()
 _risk_plate.visible=int(chart.get("shatter",0))>=350
 for key in _odds_values:
  _odds_values[key].text="%.1f%%"%(int(chart.get(key,0))/10.) if _odds_allowed else "—"

func set_appraisal_odds_visible(allowed: bool) -> void:
 _appraisal_odds.visible=_odds_allowed and allowed
 _appraisal_detail.visible=not _appraisal_odds.visible

func pulse_appraisal_outcome(outcome: String) -> void:
 if _appraisal_pulse and _appraisal_pulse.is_valid():_appraisal_pulse.kill()
 for key in _odds_values:_odds_values[key].modulate=_odds_tints[key]
 var label: Label3D=_odds_values.get(outcome)
 if not label:return
 label.modulate=Color("fff8e1")
 _appraisal_pulse=create_tween()
 _appraisal_pulse.tween_property(label,"modulate",_odds_tints[outcome],.23)


func _build_fire() -> void:
 # Stagger two sheets between the grate bars. Each flame bends higher up
 # while the base stays on the coals, independently of the bellows.
 var shader:=Shader.new()
 shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float layer;
uniform float air = 0.0;

void fragment() {
 float y = 1.0 - UV.y;
 float t = TIME * 5.2 + layer * 3.8;
 float x = UV.x;
 float fire = 0.0;
 for (int i=0; i<5; i++) {
  float k = float(i);
  float phase = t + k * 2.34;
  float h = 0.54 + 0.32*air + 0.09*sin(phase) + 0.065*sin(phase*1.73);
  h -= 0.10*layer + 0.12*(1.0-abs(k-2.0)*0.5);
  float v = y / h;
  float axis = 0.12 + k*0.19 + (layer-0.5)*0.055;
  axis += v*(0.061*sin(phase-v*5.2) + 0.024*sin(phase*1.44-v*9.0));
  float width = mix(0.19,0.035,smoothstep(0.28,1.0,v));
  float r = (x-axis)/(width*(1.0+0.19*sin(phase-v*6.0)));
  fire = max(fire, 1.0 - sqrt(r*r + v*v));
 }
 float edge = smoothstep(0.0,0.08,min(x,1.0-x));
 float mask = edge * smoothstep(0.0,0.12,y);
 vec3 col = mix(vec3(0.96,0.075,0.009),vec3(1.0,0.37,0.017),smoothstep(0.04,0.23,fire));
 col = mix(col,vec3(1.0,0.71,0.17),smoothstep(0.27,0.53,fire));
 ALBEDO = col;
 ALPHA = mask * smoothstep(0.0,0.09,fire) * (0.88 - layer*0.12);
}
"""
 for i in 2:
  var mat:=ShaderMaterial.new()
  mat.shader=shader
  mat.set_shader_parameter("layer",float(i))
  _flames.append(mat)
  var sheet:=QuadMesh.new()
  sheet.size=Vector2(.54,.61)
  var flame:=MeshInstance3D.new()
  flame.mesh=sheet
  flame.material_override=mat
  flame.position=Vector3(FURNACE_AXIS,.73,-1.21+i*.31)
  flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(flame)

func _hearth() -> void:
 self.add_child(preload("res://assets/environment/smithy_art/forge_hearth.glb").instantiate())
 _build_bellows()
 _embers_light=_light(Vector3(-1.50,.66,-.89),Color("ffc385"),.81,2.36)
 _build_fire()
 _build_quench_trough()
 _work_light=_light(Vector3(.14,2.31,.39),Color("ffe8c3"),1.15,3.6)
 _work_light.hide()
 _build_steam()

func _build_quench_trough() -> void:
 var surface:=_box(self,WATER-Vector3.UP*.008,Vector3(TROUGH_INNER.x*2.,.014,TROUGH_INNER.y*2.),Color("599f9b"),.10,.10)
 var water_paint:=surface.material_override.duplicate() as StandardMaterial3D
 water_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 water_paint.albedo_color=Color(.25,.57,.55,.62)
 water_paint.roughness=.23
 surface.material_override=water_paint
 var border:=BoxMesh.new()
 border.size=Vector3(.033,.015,TROUGH_INNER.y*2.)
 _water_edge=_mesh(self,border,WATER+Vector3(-TROUGH_INNER.x,.007,0),Color("7dcab3"),.50,.15)
 for side:float in [-1.,1.]:
  _box(_water_edge,Vector3(TROUGH_INNER.x,0.,side*TROUGH_INNER.y),Vector3(TROUGH_INNER.x*2.,.013,.022),Color("7dcab3"),.50,.15)
  if side>0:_box(_water_edge,Vector3(TROUGH_INNER.x*2.,0.,0.),Vector3(.033,.015,TROUGH_INNER.y*2.),Color("7dcab3"),.50,.15)
 _water_edge.hide()


func _build_bellows() -> void:
 var at:=Vector3(-1.27,.17,-.10)
 _bellows=Node3D.new()
 _bellows.name="FurnaceBellows"
 _bellows.position=at+Vector3(-.28,.09,0.)
 add_child(_bellows)
 _bellows.add_child(preload("res://assets/environment/smithy_art/forge_bellows.glb").instantiate())
 _bellows.rotation.z=.27

func _build_steam() -> void:
 var mist:=QuadMesh.new()
 mist.size=Vector2(.26,.36)
 var cloud:=GradientTexture2D.new()
 cloud.width=64
 cloud.height=64
 cloud.fill=GradientTexture2D.FILL_RADIAL
 cloud.fill_from=Vector2(.5,.5)
 cloud.fill_to=Vector2(1.,.5)
 cloud.gradient=Gradient.new()
 cloud.gradient.offsets=PackedFloat32Array([0.,.44,1.])
 cloud.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.48),Color(1,1,1,0)])
 var vapor:=StandardMaterial3D.new()
 vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 vapor.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 vapor.billboard_keep_scale=true
 vapor.vertex_color_use_as_albedo=true
 vapor.albedo_texture=cloud
 mist.material=vapor
 _steam=CPUParticles3D.new()
 _steam.emitting=false
 _steam.position=WATER+Vector3(-.048,.015,0)
 _steam.amount=40
 _steam.lifetime=.79
 _steam.direction=Vector3.UP
 _steam.gravity=Vector3(.12,.34,0)
 _steam.spread=25.
 _steam.initial_velocity_min=.4
 _steam.initial_velocity_max=.79
 _steam.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 _steam.emission_box_extents=Vector3(.19,.004,.55)
 _steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _steam.scale_amount_curve=Curve.new()
 _steam.scale_amount_curve.add_point(Vector2(0,.21))
 _steam.scale_amount_curve.add_point(Vector2(1,1))
 _steam.scale_amount_curve.max_value=1.6
 _steam.scale_amount_curve.set_point_value(1,1.55)
 var fade:=Gradient.new()
 fade.offsets=PackedFloat32Array([0.,.13,.56,1.])
 fade.colors=PackedColorArray([Color(.8,.96,1.,0),Color(.9,1.,1.,.38),Color(.94,.98,1.,.15),Color(1.,1.,1.,0.)])
 _steam.color_ramp=fade
 _steam.mesh=mist
 add_child(_steam)
 var bead:=QuadMesh.new()
 bead.size=Vector2(.025,.054)
 bead.material=vapor
 _splash=CPUParticles3D.new()
 _splash.name="QuenchSplash"
 _splash.position=WATER
 _splash.emitting=false
 _splash.one_shot=true
 _splash.explosiveness=1.0
 _splash.amount=23
 _splash.lifetime=.42
 _splash.direction=Vector3.UP
 _splash.spread=65.
 _splash.gravity=Vector3(0,-5.5,0)
 _splash.initial_velocity_min=.95
 _splash.initial_velocity_max=1.62
 _splash.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 _splash.emission_box_extents=Vector3(.17,.001,.50)
 _splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _splash.mesh=bead
 var water_fade:=Gradient.new()
 water_fade.colors=PackedColorArray([Color(.65,.94,.97,.92),Color(.66,1.,.96,0.)])
 _splash.color_ramp=water_fade
 add_child(_splash)
 var ripple:=TorusMesh.new()
 ripple.inner_radius=.156
 ripple.outer_radius=.162
 ripple.rings=48
 ripple.ring_segments=5
 for i in 2:
  var wave:=_mesh(self,ripple,WATER+Vector3(0,.006,-.32+.63*float(i)),Color("afe8d9"),.19)
  wave.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wave.hide()
  _waves.append(wave)
 _water_ring=_waves[0]
 _coal_glow=_light(Vector3(FURNACE_AXIS,.92,-1.05),Color("ff6228"),0.,.58)
 var fleck:=QuadMesh.new()
 fleck.size=Vector2(.006,.029)
 var coal:=vapor.duplicate() as StandardMaterial3D
 coal.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 fleck.material=coal
 _sparks=CPUParticles3D.new()
 _sparks.emitting=false
 _sparks.mesh=fleck
 _sparks.position=Vector3(FURNACE_AXIS,.68,-.91)
 _sparks.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 _sparks.emission_box_extents=Vector3(.2,.01,.1)
 _sparks.gravity=Vector3(.08,-.6,.35)
 _sparks.direction=Vector3.UP
 _sparks.spread=21.
 _sparks.initial_velocity_min=.55
 _sparks.initial_velocity_max=1.08
 _sparks.lifetime=.48
 _sparks.amount=24
 _sparks.color_ramp=Gradient.new()
 _sparks.color_ramp.colors=PackedColorArray([Color("fff3ab"),Color("ff631000")])
 _sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(_sparks)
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
 self.add_child(preload("res://assets/environment/smithy_art/forge_station_dress.glb").instantiate())
 _blade=Blade.new()
 _blade.name="WorkingBlade"
 _blade.position=BENCH
 _blade.scale=Vector3.ONE*REST_SCALE
 add_child(_blade)
 _blade.hide()
 _hammer=Node3D.new()
 add_child(_hammer)
 _park_hammer()
 var tool:=MeshCraft.new()
 var brass:=Color("b98a58")
 var iron:=Color("313d4a")
 var edge:=Color("8fa8b4")
 var grip:=Color("613c31")
 var welt:=Color("ac7656")
 tool.rod(Vector3(0,-.093,0),Vector3(0,.477,0),.041,"Oak",Color("805333"),.038,12)
 tool.rod(Vector3(0,-.086,0),Vector3(0,.227,0),.046,"Grip",grip,.051,12)
 for i in 7:
  var y: float=-.069+i*.043
  var radius:=lerpf(.049,.054,i/6.)
  tool.rod(Vector3(0,y,0),Vector3(0,y+.010,0),radius,"Welt",welt,radius,12)
 for y in [-.105,.222,.359]:
  tool.rod(Vector3(0,y,0),Vector3(0,y+.033,0),.056,"Brass",brass,.051,12)
 # A square striking face on one side, tapered peen on the other.
 # Keep the outer center of the square face exactly at HAMMER_FACE.
 tool.rounded_box(Vector3(-.030,.49,0),Vector3(.28,.186,.202),.027,"Iron",iron)
 tool.rounded_box(Vector3(-.186,.49,0),Vector3(.068,.203,.216),.013,"Edge",edge)
 tool.rod(Vector3(.080,.49,0),Vector3(.192,.49,0),.099,"Iron",iron,.043,8)
 tool.rounded_box(Vector3(.193,.49,0),Vector3(.039,.077,.123),.014,"Edge",edge)
 tool.rounded_box(Vector3(.003,.49,0),Vector3(.092,.198,.213),.014,"Brass",brass)
 for side in [-1.,1.]:
  tool.rod(Vector3(.007,.49,.101*side),Vector3(.007,.49,.120*side),.035,"Iron",iron,.031,10)
  tool.rod(Vector3(.007,.49,.120*side),Vector3(.007,.49,.124*side),.017,"Brass",brass,.014,8)
 var hammer_parts:=tool.mount(_hammer,{"Brass":_mat(brass,0.,.41),"Iron":_mat(iron,0.,.38),"Edge":_mat(edge,0.,.54),"Welt":_mat(welt,0.,.08)})
 for item in hammer_parts:
  if item.name==&"Iron":
   _init_hammer_prism(item)
   break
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

func _park_hammer() -> void:
 # Seat the entire flat striking face (local -X) down on the small wooden stand.
 # Anchor the face rather than the handle pivot; this is the same mesh used for every strike.
 var seat:=Basis.from_euler(HAMMER_PARK_ANGLE)
 _hammer.transform=Transform3D(seat,HAMMER_CAP_CENTER-seat*HAMMER_FACE)
 _hammer.show()

# Local-only polish; the steel body, timing and input remain unchanged.
func _init_hammer_prism(head:MeshInstance3D) -> void:
 _rain_steel=head
 _steel_before=head.material_override
 var shader:=Shader.new()
 shader.code="""
 shader_type spatial;
 varying vec3 p;
 void vertex(){p=VERTEX;}
 void fragment(){
  vec3 tint=0.55+0.42*cos(6.283*(vec3(0.04,0.38,0.70)+p.x*1.25+p.z*0.54+TIME*0.64));
  float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),1.9);
  float band=smoothstep(0.62,0.98,cos(12.*p.x+5.*p.z+TIME*4.35));
  ALBEDO=mix(vec3(0.13,0.17,0.21),tint,0.08+0.38*rim+0.10*band);
  EMISSION=tint*(0.03+0.42*rim+0.08*band); METALLIC=0.64; ROUGHNESS=0.34;
 }"""
 _prism_steel=ShaderMaterial.new()
 _prism_steel.shader=shader
 for i in 2:
  var edge:=MeshInstance3D.new()
  edge.name="HammerEdgeRibbon%d"%i
  edge.mesh=ImmediateMesh.new()
  edge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var paint:=StandardMaterial3D.new()
  paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  paint.vertex_color_use_as_albedo=true
  paint.cull_mode=BaseMaterial3D.CULL_DISABLED
  edge.material_override=paint
  add_child(edge)
  edge.hide()
  _afterheads.append(edge)

func _clear_hammer_trail() -> void:
 _trail_on=false
 _edge_gain=0.
 _edge_history.clear()
 _edge_time.clear()
 if _trail_decay and _trail_decay.is_valid():_trail_decay.kill()
 for item in _afterheads:item.hide()

func _start_hammer_trail() -> void:
 _clear_hammer_trail()
 if not _prism_on:return
 _trail_on=true
 _edge_gain=.26
 _edge_history.append(_hammer.transform)
 _edge_time.append(Time.get_ticks_usec())
 for node in _afterheads:
  (node.material_override as StandardMaterial3D).albedo_color=Color.WHITE

func _seal_hammer_trail() -> void:
 # After contact the head stops drawing. Attenuate the last slice, not the whole hammer.
 _trail_on=false
 if _edge_history.size()<2:return
 if _trail_decay and _trail_decay.is_valid():_trail_decay.kill()
 _trail_decay=create_tween().set_parallel(true)
 for node in _afterheads:
  _trail_decay.tween_property(node.material_override,"albedo_color:a",0.,.045).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 _trail_decay.chain().tween_callback(_clear_hammer_trail)
 # A new SceneTree tween otherwise consumes the preceding long frame immediately.
 # Preserve one presented final edge sample even at the minimized 10 Hz cap.
 # No strike state or gameplay time waits for this presentation-only fade.
 var sealed:=_trail_decay
 sealed.pause()
 get_tree().process_frame.connect(func():
  if sealed.is_valid():sealed.play(),CONNECT_ONE_SHOT)

func _set_hammer_prism(active:bool) -> void:
 _prism_on=active
 if is_instance_valid(_rain_steel):
  _rain_steel.material_override=_prism_steel if active else _steel_before
 if not active:
  _clear_hammer_trail()
  if _prism_wave and _prism_wave.is_valid():_prism_wave.kill()

func _update_hammer_trail() -> void:
 if not _prism_on or not _trail_on or not _hammer.visible or _afterheads.size()!=2:return
 var pose:=_hammer.transform
 var tick:=Time.get_ticks_usec()
 if not _edge_history.is_empty() and (pose*HAMMER_FACE).distance_squared_to(_edge_history.back()*HAMMER_FACE)<.000001:return
 _edge_history.append(pose)
 _edge_time.append(tick)
 while _edge_history.size()>7 or (_edge_time.size()>2 and tick-_edge_time[0]>72000):
  _edge_history.pop_front()
  _edge_time.pop_front()
 for rail in 2:
  var geo:=_afterheads[rail].mesh as ImmediateMesh
  geo.clear_surfaces()
  geo.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  var side:=1. if rail==0 else -1.
  for j in _edge_history.size():
   var u:=float(j)/maxf(1.,_edge_history.size()-1.)
   var a:=_edge_history[j]
   var center:=a*Vector3(-.203,.49+side*.081,.082)
   var breadth:=a.basis*Vector3(.011+.012*u,.005*side,.016+.006*u)
   var tint:=Color("92dcea").lerp(Color("f3d88d"),u) if rail==0 else Color("a6aceb").lerp(Color("efacb0"),u)
   tint.a=_edge_gain*(.025+.71*u*u)
   geo.surface_set_color(tint)
   geo.surface_add_vertex(center-breadth)
   geo.surface_set_color(tint)
   geo.surface_add_vertex(center+breadth)
  geo.surface_end()
  _afterheads[rail].show()

func _pulse_prism_surface(entry:bool,critical:bool) -> void:
 if not _prism_on or not _blade._prism:return
 var paint:ShaderMaterial=_blade._prism
 if _prism_wave and _prism_wave.is_valid():_prism_wave.kill()
 paint.set_shader_parameter("contact_origin",to_global(_last_contact))
 paint.set_shader_parameter("pulse_reach",.64 if entry else (.43 if critical else .26))
 paint.set_shader_parameter("pulse_gain",.65 if entry else (.58 if critical else .30))
 paint.set_shader_parameter("pulse_age",0.)
 _prism_wave=create_tween()
 _prism_wave.tween_method(func(t:float):paint.set_shader_parameter("pulse_age",t),0.,1.,.18 if entry else .115)

func _landmark() -> void:
 _emblem=Node3D.new()
 _emblem.name="CopperHammerLandmark"
 _emblem.position=Vector3(0,2.138,3.816)
 _roof.add_child(_emblem)
 # CopperHammerLandmark stays pickable; sign geometry was authored in workshop-space.
 var sign:=preload("res://assets/environment/forge_art/ForgeSign.glb").instantiate() as Node3D
 sign.position=-_emblem.position
 _emblem.add_child(sign)
 self.add_child(preload("res://assets/environment/forge_art/ForgeLamps.glb").instantiate())

func _build_entry_ramp(land: Node3D) -> void:
 var ramp:=SurfaceTool.new()
 ramp.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in 10:
  var z0:=lerpf(DECK.end.y,RAMP_END,row/10.)
  var z1:=lerpf(DECK.end.y,RAMP_END,(row+1)/10.)
  for column in 6:
   var x0:=float(column)/3.-1.
   var x1:=float(column+1)/3.-1.
   var tone:=Color("a89981").lerp(Color("84796b"),.27+.16*cos(column*1.8+row*.7))
   if column==0 or column==5:tone=tone.darkened(.15)
   ramp.set_color(tone)
   for sample in [Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z0),Vector2(x1,z1),Vector2(x0,z1)]:
    ramp.add_vertex(_ramp_vertex(land,sample))
 ramp.generate_normals()
 var threshold:=_mesh(self,ramp.commit(),Vector3.ZERO,Color.WHITE)
 threshold.name="ForgeEntryRamp"
 var stone:=threshold.material_override.duplicate() as StandardMaterial3D
 stone.vertex_color_use_as_albedo=true
 stone.vertex_color_is_srgb=true
 threshold.material_override=stone
 var sides:=SurfaceTool.new()
 sides.begin(Mesh.PRIMITIVE_TRIANGLES)
 for sign_value in [-1.,1.]:
  for row in 10:
   var start:=_ramp_vertex(land,Vector2(sign_value,lerpf(DECK.end.y,RAMP_END,row/10.)))
   var end:=_ramp_vertex(land,Vector2(sign_value,lerpf(DECK.end.y,RAMP_END,(row+1)/10.)))
   var foot:=start-Vector3.UP*.18
   var tail:=end-Vector3.UP*.18
   var face: Array=[start,end,foot,end,tail,foot] if sign_value>0. else [start,foot,end,end,foot,tail]
   for vertex in face:sides.add_vertex(vertex)
 sides.generate_normals()
 _mesh(self,sides.commit(),Vector3.ZERO,Color("968673")).name="ForgeEntryRampSides"

func _ramp_vertex(land: Node3D,sample: Vector2) -> Vector3:
 var x:=sample.x*_ramp_half_width(sample.y)
 var world:=to_global(Vector3(x,0.,sample.y))
 var terrain: float=land.height_at(world.x,world.z)
 return Vector3(x,_ramp_height(sample.y,terrain)-global_position.y+.006,sample.y)

func cancel_fusion() -> void:
 if _fusion_tween and _fusion_tween.is_valid():_fusion_tween.kill()
 _fusion_tween=null
 if is_instance_valid(_fusion_root):_fusion_root.queue_free()
 _fusion_root=null

func play_fusion(id:String,completed:Callable) -> void:
 cancel_fusion()
 _frame_view(CLOSE_VIEW,SIGHT)
 _fusion_root=Node3D.new()
 _fusion_root.name="MaterialFusionPreview"
 _fusion_root.position=BENCH+Vector3(0,.25,0)
 add_child(_fusion_root)
 var tree:=id=="world_tree_blade"
 var source:Node3D
 if tree:
  source=Node3D.new()
  _fusion_root.add_child(source)
  var seed:=SphereMesh.new()
  seed.radial_segments=10
  seed.rings=6
  seed.radius=.09
  seed.height=.26
  var kernel:=_mesh(source,seed,Vector3.ZERO,Color("b4763b"),.07,.15)
  kernel.scale=Vector3(.69,1.,.74)
  kernel.rotation.z=.88
 else:
  source=FusionFish.new()
  _fusion_root.add_child(source)
  source.setup(FishCatalog.SPECIES["dace"],.47)
  source.rotation.y=PI*.5
  source.move(false,1.3)
 var streams: Array[Node3D]=[]
 # Animated coherent spiral ribbons rather than unrelated loose particles.
 for strand in 3:
  var craft:=MeshCraft.new()
  var tint:=Color("bb863f") if tree else Color("83d7ec")
  for j in 23:
   var a:=float(j)/23.
   var b:=float(j+1)/23.
   var theta:=a*TAU*1.14+TAU*strand/3.
   var theta_b:=b*TAU*1.14+TAU*strand/3.
   var pos:=Vector3(-.34+a*.68,.10*sin(theta),.10*cos(theta))
   var next:=Vector3(-.34+b*.68,.10*sin(theta_b),.10*cos(theta_b))
   craft.rod(pos,next,(.011 if tree else .026)*sin(a*PI*.87+.13),"Flow",tint)
  var spiral:=Node3D.new()
  _fusion_root.add_child(spiral)
  craft.mount(spiral,{"Flow":_mat(tint,.30 if tree else .47,.16)})
  spiral.scale=Vector3.ONE*.01
  streams.append(spiral)
 var motes:Array[Node3D]=[]
 for i in 9:
  var fleck:=SphereMesh.new()
  fleck.radial_segments=7
  fleck.rings=4
  fleck.radius=.022 if tree else .031
  fleck.height=fleck.radius*2.
  var mote:=_mesh(_fusion_root,fleck,Vector3.ZERO,Color("dfd576") if tree else Color("a4e9ee"),.38)
  mote.scale=Vector3(.70,1.6,.70) if tree else Vector3.ONE
  motes.append(mote)
 var sprout:=Node3D.new()
 _fusion_root.add_child(sprout)
 if tree:
  var craft:=MeshCraft.new()
  craft.rod(Vector3(0,-.02,0),Vector3(.015,.23,.02),.018,"Stem",Color("8ebd42"))
  craft.mount(sprout,{"Stem":_mat(Color("8ebd42"),.09)})
  for side:float in [-1.,1.]:
   var leaf:=SphereMesh.new()
   leaf.radius=.075
   leaf.height=.15
   leaf.radial_segments=8
   leaf.rings=5
   var bough:=_mesh(sprout,leaf,Vector3(side*.072,.205,0.),Color("85b83d"),.10)
   bough.rotation.z=side*.88
   bough.scale=Vector3(.40,1.4,.45)
  sprout.scale=Vector3.ONE*.01
 var preview:=Blade.new()
 _fusion_root.add_child(preview)
 # The approved +0 form is shown prospectively; no gameplay state is committed yet.
 preview.display_record({"id":id,"hits":0})
 var bounds:=preview.model_bounds()
 preview.position=Vector3(-bounds.get_center().x*.65,0.,-bounds.get_center().z*.65)
 preview.scale=Vector3.ONE*.001
 preview.hide()
 _fusion_tween=create_tween()
 _fusion_tween.tween_method(func(t:float):
  var gather:=smoothstep(0.,.36,t)
  var evolve:=smoothstep(.28,.73,t)
  var dissolve:=smoothstep(.55,.82,t)
  source.position=Vector3(-.30*(1.-gather),.09+.035*sin(t*TAU),0.)
  source.rotation.z=.12*sin(t*TAU*2.)
  source.scale=Vector3.ONE*(.9+.15*gather)*(1.-.98*dissolve)
  for k in streams.size():
   streams[k].scale=Vector3.ONE*maxf(.01,evolve*(1.-.87*dissolve))
   streams[k].rotation.x=t*TAU*2.0
  for j in motes.size():
   var angle:=TAU*float(j)/motes.size()+t*TAU*1.4
   var radius:=lerpf(.38,.04,smoothstep(.10,.84,t))
   motes[j].position=Vector3(cos(angle)*radius,.03+.17*sin(t*PI)+.05*sin(angle*2.),sin(angle)*radius)
   motes[j].scale=Vector3.ONE*(1.-.98*dissolve)
  if tree:
   sprout.scale=Vector3.ONE*maxf(.01,smoothstep(.28,.65,t)*(1.-dissolve))
  if t>.66:
   preview.show()
   preview.scale=Vector3.ONE*lerpf(.02,.65,smoothstep(.66,1.,t))
 ,0.,1.,2.10)
 _fusion_tween.tween_interval(.22)
 _fusion_tween.tween_callback(func():completed.call())


func focus(enabled: bool) -> void:
 if _camera_tween:_camera_tween.kill()
 _focused=enabled
 _update_roof()
 _work_light.visible=enabled
 set_drop_hover("")
 if not enabled:
  cancel_fusion()
  if _transfer:_transfer.kill()
  _blade.hide()
  _rim.hide()
  feedback.stop()
  _stop_quote()
  if _settle_hammer:_settle_hammer.kill()
  stop_treatment(false)
  _swing_epoch+=1
  if _stroke:_stroke.kill()
  set_process(false)
  _strike_parts.clear()
  _set_hammer_prism(false)
  _blade.prism(false)
  if _jolt and _jolt.is_valid():_jolt.kill()
  camera.v_offset=0.
  _park_hammer()
  return
 _hammer.transform=Transform3D(Basis.from_euler(Vector3(0,GRIP_YAW,REST_ANGLE)),HAMMER_REST)
 _hammer.show()
 camera.make_current()
 _look_from(CLOSE_VIEW+Vector3(0,.12,.12),SIGHT)
 _frame_view(CLOSE_VIEW,SIGHT)

func _fit_lens() -> void:
 var extent:=get_viewport().get_visible_rect().size
 var aspect:=extent.x/maxf(1.,extent.y)
 var half_angle:=tan(deg_to_rad(34.5))
 camera.fov=rad_to_deg(2.*atan(half_angle*maxf(1.,1.72/maxf(1.,aspect))))

func _look_from(at: Vector3,aim: Vector3=SIGHT) -> void:
 _camera_aim=aim
 camera.look_at_from_position(to_global(at),to_global(aim))

func _frame_view(at: Vector3,aim: Vector3) -> void:
 if _camera_tween:_camera_tween.kill()
 var before:=camera.position
 var old_aim:=_camera_aim
 _camera_tween=create_tween()
 _camera_tween.tween_method(func(ratio: float):_look_from(before.lerp(at,ratio),old_aim.lerp(aim,ratio)),0.,1.,.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func frame_finished_work() -> Tween:
 _frame_view(Vector3(.17,1.58,.38),BENCH+Vector3.UP*.11)
 return _camera_tween

func _stop_quote() -> void:
 if _quote_motion:_quote_motion.kill()
 _gain.text=""
 _appraisal_value.modulate=Color("ffe3a7")

func show_gain(previous: int,current: int,promoted: bool,fast: bool) -> void:
 _stop_quote()
 var gain:=current-previous
 if gain==0:return
 var tint:=Color("ff9879") if gain<0 else (Color("afead5") if fast else Color("ffd469"))
 _gain.text="%+d"%gain
 _gain.modulate=tint
 _gain.position.y=.041
 _appraisal_value.modulate=Color("fff8d4") if promoted else tint
 _quote_motion=create_tween().set_parallel()
 _quote_motion.tween_method(_count_price,previous,current,.075 if fast else .11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 _quote_motion.tween_property(_gain,"position:y",.112,.17 if fast else .34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
 _quote_motion.tween_property(_appraisal_value,"modulate",Color("ffe3a7"),.22)
 _quote_motion.tween_property(_gain,"modulate:a",0.,.12 if fast else .21).set_delay(.11 if fast else .3)

func _count_price(value: int) -> void:
 _appraisal_value.text="%d 金币"%value

func frame_workbench() -> void:
 _frame_view(CLOSE_VIEW,SIGHT)

func show_blade(job: Dictionary,_form: int,_tint: Color) -> void:
 _bench_stock=String(job.get("id",""))
 _blade.visible=not job.is_empty()
 _hammer.visible=not _focused or (_blade.visible and not _carrying and _workpiece_mode.is_empty())
 _rim.visible=_blade.visible
 if _blade.visible:
  _blade.set_finish(Color.WHITE,0.)
  # Historical mutation fields do not select an appearance in the playable forge.
  _blade.display_record(job,100 if String(job.get("phase","")) in ["heated","final_heated"] else 0,false)
  _shape_bounds=_blade.model_bounds()
  if _workpiece_mode.is_empty() and not _carrying and (not _transfer or not _transfer.is_running()):
   var fit:=_bench_scale()
   _blade.scale=Vector3.ONE*fit
   _blade.position=_bench_position(fit)

func workpiece_prism(active: bool,phase: float=0.) -> void:
 _blade.prism(active,phase)
 if active==_prism_on:return
 _set_hammer_prism(active)
 if feedback:
  feedback.set_frenzy_visible(active)
  feedback.frenzy_audio(active)
  if active:_pulse_prism_surface(true,false)

func device_at(screen: Vector2) -> String:
 var local:=global_transform.affine_inverse()
 var origin:=local*camera.project_ray_origin(screen)
 var ray:=local.basis*camera.project_ray_normal(screen)
 if FIRE_OPENING.intersects_ray(origin,ray)!=null:return "heat"
 if ray.y>=-.001:return ""
 var depth:=(WATER.y-origin.y)/ray.y
 if depth<=0.:return ""
 var offset:=origin+ray*depth-WATER
 return "quench" if absf(offset.x)<=TROUGH_HALF.x and absf(offset.z)<=TROUGH_HALF.y else ""

func set_drop_hover(mode: String) -> void:
 _embers_light.light_energy=1.36 if mode=="heat" else .81
 _water_edge.visible=mode=="quench"

func drag_workpiece(screen: Vector2) -> void:
 if _transfer and _transfer.is_valid():_transfer.kill()
 var origin:=camera.project_ray_origin(screen)
 var ray:=camera.project_ray_normal(screen)
 if ray.y>=-.018:return
 var height:=TRANSFER_HEIGHT
 var point:=to_local(origin+ray*((to_global(Vector3(0,height,0)).y-origin.y)/ray.y))
 _carrying=true
 _hammer.hide()
 _blade.position=Vector3(clampf(point.x,-1.96,1.96),height,clampf(point.z,-1.31,.66))
 _blade.rotation=Vector3(.07,0.,-.13)
 _blade.scale=Vector3.ONE*.82
 _rim.hide()

func _bench_scale() -> float:
 if Smithing.is_formal_series(_bench_stock):return REST_SCALE
 # Utility/contract tools still fit the workbench as before.
 return minf(REST_SCALE,minf(1.80/maxf(.1,_shape_bounds.size.x),_blade.workbench_depth_limit()/maxf(.1,_shape_bounds.size.z)))

func _bench_position(fit: float) -> Vector3:
 if Smithing.is_formal_series(_bench_stock):
  # A fixed world anchor also holds perspective magnification constant. AABB
  # centring would move the grip towards/away from the same camera as wings grow.
  var rest: Vector3=INDEPENDENT_RESTS.get(_bench_stock,IRON_REST)
  return BENCH+rest
 var middle:=_shape_bounds.get_center()
 return Vector3(BENCH.x-middle.x*fit,ANVIL_SURFACE-_shape_bounds.position.y*fit+.003,BENCH.z-middle.z*fit)

func _oriented_bounds(tilt: Vector3,fit: float) -> AABB:
 return Transform3D(Basis.from_euler(tilt).scaled(Vector3.ONE*fit),Vector3.ZERO)*_shape_bounds

func place_workpiece(mode: String="") -> void:
 if _transfer and _transfer.is_valid():_transfer.kill()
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
  # Blade points toward the far end; fit to the actual transformed dimensions.
  # Fit only during treatment; the anvil still uses the approved fixed grip scale.
  tilt=Vector3(0.,PI*.5,-.23)
  var extent:=_oriented_bounds(tilt,1.)
  var immersed_height:=.67 if extent.size.y>1.2 else .45
  shrink=minf(REST_SCALE,minf((TROUGH_INNER.x*2.-.045)/maxf(.1,extent.size.x),minf((TROUGH_INNER.y*2.-.05)/maxf(.1,extent.size.z),immersed_height/maxf(.1,extent.size.y))))
  extent=_oriented_bounds(tilt,shrink)
  destination=Vector3(WATER.x-extent.get_center().x,TROUGH_FLOOR+.055-extent.position.y,WATER.z-extent.get_center().z)
  # Leave visible metal/wood just under the surface while the thick body is safely above the trough floor.
  destination.y=maxf(destination.y,WATER.y-.04-extent.end.y)
 if prior=="" and mode=="" and _blade.position.is_equal_approx(destination) and _blade.rotation.is_equal_approx(tilt) and _blade.scale.is_equal_approx(Vector3.ONE*shrink):
  _rim.show()
  _hammer.show()
  return
 _transfer=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 if prior=="heat":
  _transfer.tween_property(_blade,"position:z",_blade.position.z+FURNACE_APPROACH,.11)
 var reach:=destination+(Vector3.BACK*FURNACE_APPROACH if mode=="heat" else Vector3.ZERO)
 _resting_point=destination
 # Keep the original .43 s transfer, with one continuous lift, swing and dip.
 var origin:=_blade.position
 if prior=="heat":origin.z+=FURNACE_APPROACH
 var initial_rotation:=_blade.rotation
 var initial_scale:=_blade.scale
 _transfer.tween_method(func(t:float):
  var turn:=smoothstep(.1,.89,t)
  var pos:=origin.lerp(reach,smoothstep(.11,.85,t))
  var peak:=maxf(TRANSFER_HEIGHT,maxf(origin.y,reach.y)+.055)
  if t<.48:pos.y=lerpf(origin.y,peak,sin(t/.48*PI*.5))
  else:pos.y=lerpf(peak,reach.y,smoothstep(.48,1.,t))
  _blade.position=pos
  _blade.rotation=initial_rotation.lerp(tilt,turn)+Vector3(.085,0.,.07)*sin(PI*t)
  _blade.scale=initial_scale.lerp(Vector3.ONE*shrink,turn),0.,1.,.43).set_trans(Tween.TRANS_LINEAR)
 if mode=="heat":_transfer.tween_property(_blade,"position",destination,.12)
 _rim.visible=mode==""
 _hammer.visible=mode==""

func start_treatment(mode: String) -> void:
 place_workpiece("" if mode=="normalize" else mode)
 if mode=="heat":_frame_view(FIRE_VIEW,FIRE_SIGHT)
 elif mode=="normalize":
  _frame_view(CLOSE_VIEW,SIGHT)
  _rim.hide()
  _hammer.hide()
 else:
  _frame_view(QUENCH_VIEW,QUENCH_SIGHT)
  if _transfer:
   _transfer.tween_callback(func():
    _steam.emitting=true
    _splash.restart()
    _splash.emitting=true
    for wave in _waves:wave.show()
    if not Farm.muted:_steam_sound.play())

func workpiece_moving() -> bool:
 return (_transfer and _transfer.is_running())

func _cross_radius() -> float:
 return Vector2(maxf(absf(_shape_bounds.position.y),absf(_shape_bounds.end.y)),
  maxf(absf(_shape_bounds.position.z),absf(_shape_bounds.end.z))).length()

func treatment_frame(mode: String,elapsed: float,heat: int,pressure: float=0.,surface: float=-1.) -> void:
 if mode=="quench":
  _blade.set_finish(Color.WHITE,0.)
  if not workpiece_moving():
   _blade.position=_resting_point+Vector3(0,-.024*sin(elapsed*11.)*exp(-3.*elapsed),.013*sin(elapsed*4.))
   _steam.emitting=elapsed<1.26
   for i in _waves.size():
    var time:=elapsed-i*.32
    var phase:=fposmod(maxf(time,0.),.79)/.79
    var radius:=.24+1.85*(1.-pow(1.-phase,2.))
    _waves[i].scale=Vector3(radius*.72,.52,radius*1.15)
    _waves[i].transparency=1.-smoothstep(0.,.09,phase)*(1.-smoothstep(.15,1.,phase))*clampf(1.-time*.33,0.,1.)
 elif mode=="heat" and not workpiece_moving():
  var pulse:=.5+.5*sin(elapsed*7.-1.)
  var draft:=pressure*(.73+.27*pulse)
  _blade.position=_resting_point+Vector3.BACK*.041*(1.-cos(elapsed*4.))
  _bellows.rotation.z=.27-draft*(.07+.19*pulse)
  _sparks.emitting=true
  var warmth:=smoothstep(35.,92.,heat)
  _embers_light.light_energy=.56+draft*.37
  _coal_glow.light_energy=(.35+warmth*.67)*(.83+.17*pulse)
  for flame in _flames:
   flame.set_shader_parameter("air",.24+.46*draft+.28*warmth)
 _blade.set_heat(heat,surface)

func stop_treatment(return_to_bench: bool=true) -> void:
 if return_to_bench:_frame_view(CLOSE_VIEW,SIGHT)
 _steam.emitting=false
 _splash.emitting=false
 _tongs.hide()
 for wave in _waves:wave.hide()
 _sparks.emitting=false
 _coal_glow.light_energy=0.
 _steam_sound.stop()
 _embers_light.light_energy=.81
 _bellows.rotation.z=.27
 for flame in _flames:
  flame.set_shader_parameter("air",0.)

func hit_test(screen: Vector2) -> bool:
 var origin:=camera.project_ray_origin(screen)
 var normal:=camera.project_ray_normal(screen)
 if _blade.visible:
  var local:=_blade.global_transform.affine_inverse()
  if _shape_bounds.grow(.055).intersects_ray(local*origin,local.basis*normal)!=null:return true
 if absf(normal.y)<.0001:return false
 var depth:=(to_global(BENCH).y-origin.y)/normal.y
 if depth<=0.:return false
 var point:=to_local(origin+normal*depth)-BENCH
 return absf(point.x)<1.08 and absf(point.z)<.61

# The face follows the arc; the grip is solved from a rigid offset each frame.
# A Tween created from a click/process callback can consume the whole preceding
# long frame. Advance only this stroke, from its actual birth; no SceneTree or
# global clock changes. A lagged hit may land late but cannot land before input.
func _drive_stroke(stage:Tween) -> void:
 _stroke=stage
 stage.pause()
 _stroke_clock_us=Time.get_ticks_usec()
 set_process(true)

func _process(_delta:float) -> void:
 if not _stroke or not _stroke.is_valid():
  set_process(false)
  return
 var current:=_stroke
 var now:=Time.get_ticks_usec()
 var elapsed:=maxf(0.,(now-_stroke_clock_us)/1000000.)
 _stroke_clock_us=now
 var left:=current.custom_step(elapsed)
 if not left and _stroke==current:
  current.kill()
  set_process(false)

func _hammer_face_world() -> Vector3:
 return _hammer.transform*HAMMER_FACE

func _swing_pose(t:float,start:Vector3,finish:Vector3,angle_from:float,angle_to:float,arc:float) -> void:
 var bow:=sin(PI*t)
 bow*=bow
 var angle:=lerpf(angle_from,angle_to,t)-arc*.28*bow
 var face:=start.lerp(finish,t)+Vector3(.20,1.,.31)*arc*bow
 # A tilted square head has a lower corner before it seats flush.
 face.y=maxf(face.y,ANVIL_SURFACE+absf(cos(angle))*.102)
 _hammer.rotation.z=angle
 _hammer.position=face-_hammer.basis*HAMMER_FACE
 _update_hammer_trail()

func play_swing(landed:Callable,recovered:Callable,fast:bool,zone:int=-1,screen:Vector2=Vector2.INF) -> void:
 if _settle_hammer:_settle_hammer.kill()
 if _stroke:_stroke.kill()
 _swing_epoch+=1
 var epoch:=_swing_epoch
 var period:=FRENZY_PERIOD if fast else SWING_PERIOD
 _last_contact=_strike_point(zone,screen)
 var contact:=_hammer_centroid
 var side:=0. if zone<0 else float(zone-1)
 var start:=_hammer_face_world()
 var entry:=_hammer.rotation.z
 var angle:=PI*.5
 var raised:=.96 if fast else .60+.025*side
 var lift:=contact+Vector3(.175+.020*side,.395,.082-.016*side)*(.53 if fast else 1.)
 var crest:=lift+Vector3(.007,.006,.002)*(.5 if fast else 1.)
 var rise:=period*(.27 if fast else .30)
 var apex:=period*(.035 if fast else .065)
 var fall:=period*(.23 if fast else .225)
 var rest_time:=period-rise-apex-fall
 if fast and _prism_on:_start_hammer_trail()
 _drive_stroke(create_tween())
 _stroke.tween_method(_swing_pose.bind(start,lift,entry,raised,.051 if not fast else .023),0.,1.,rise).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 _stroke.tween_method(_swing_pose.bind(lift,crest,raised,raised-.008,.002),0.,1.,apex).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 _stroke.tween_callback(func():
  if fast and _trail_on:_edge_gain=.92
  feedback.swing(fast))
 _stroke.tween_method(_swing_pose.bind(crest,contact,raised-.008,angle,.022 if fast else .045),0.,1.,fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 _stroke.tween_callback(func():
  _seal_hammer_trail()
  var outcome:String=await landed.call()
  if epoch!=_swing_epoch:return
  var dwell:float=(.016 if outcome=="crit" else .010) if fast else (.048 if outcome=="crit" else (.034 if outcome=="shatter" else .024))
  var recoil_time:=rest_time*.42
  var recoil:=.055 if fast else (.076 if outcome=="chip" else (.142 if outcome in ["crit","shatter"] else .104))
  var bounce:=contact+Vector3(recoil*.75,recoil,.035)
  var bounce_angle:=1.44 if outcome=="chip" else (1.22 if outcome in ["crit","shatter"] else 1.32)
  var rest_face:=HAMMER_REST+Basis.from_euler(Vector3(0,GRIP_YAW,REST_ANGLE))*HAMMER_FACE
  var ready:=bounce.lerp(rest_face,.48 if fast else .58)
  ready.y=maxf(ready.y,contact.y+(.070 if fast else .092))
  var recovery:=create_tween()
  _drive_stroke(recovery)
  recovery.tween_interval(dwell)
  recovery.tween_method(_swing_pose.bind(contact,bounce,angle,bounce_angle,.015),0.,1.,recoil_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  recovery.tween_method(_swing_pose.bind(bounce,ready,bounce_angle,1.13,.014),0.,1.,rest_time-recoil_time-dwell).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
  recovery.finished.connect(func():
   if epoch!=_swing_epoch:return
   _settle_hammer=create_tween()
   _settle_hammer.tween_method(_swing_pose.bind(ready,rest_face,1.13,REST_ANGLE,.012),0.,1.,.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
   recovered.call())
 )

const HIT_FRACTIONS := [.37,.59,.81]

func zone_screen(zone: int) -> Vector2:
 var extent: AABB=_blade.transform*_shape_bounds
 var target:=extent.get_center()
 target.x=extent.position.x+extent.size.x*HIT_FRACTIONS[zone]
 return camera.unproject_position(to_global(target))

func strike_zone(point: Vector2) -> int:
 var span:=zone_screen(0).distance_to(zone_screen(1))
 for i in HIT_FRACTIONS.size():
  if point.distance_to(zone_screen(i))<=span*.46:return i
 return -1

# Native triangle BVHs are cached by Godot on the actual mesh, including the
# complex terminal forms. Poses are sampled fresh for moving fins and wings.
func _build_strike_parts() -> void:
 _strike_parts.clear()
 var inverse:=global_transform.affine_inverse()
 for part:MeshInstance3D in _blade.find_children("*","MeshInstance3D",true,false):
  if not part.mesh or not part.is_visible_in_tree() or part.has_meta("forge_decoration"):continue
  var pose:=inverse*part.global_transform
  if absf(pose.basis.determinant())<.0000001:continue
  _strike_parts.append({"mesh":part.mesh,"pose":pose,"inv":pose.affine_inverse(),"box":pose*part.get_aabb().grow(.002)})

func _surface_segment(start:Vector3,finish:Vector3) -> Dictionary:
 var result:Dictionary={}
 var best:=INF
 for candidate:Dictionary in _strike_parts:
  var bounds:AABB=candidate.box
  if bounds.intersects_segment(start,finish)==null:continue
  var mesh:Mesh=candidate.mesh
  var tree:=mesh.generate_triangle_mesh()
  if tree==null:continue
  var inv:Transform3D=candidate.inv
  var hit:=tree.intersect_segment(inv*start,inv*finish)
  if hit.is_empty():continue
  var pose:Transform3D=candidate.pose
  var point:Vector3=pose*Vector3(hit.position)
  var dist:=start.distance_squared_to(point)
  if dist<best:
   best=dist
   var normal:Vector3=(inv.basis.transposed()*Vector3(hit.normal)).normalized()
   if normal.dot(start-finish)<0.:normal=-normal
   result={"p":point,"n":normal}
 return result

func _point_top(x:float,z:float,ceiling:float) -> Dictionary:
 return _surface_segment(Vector3(x,ceiling,z),Vector3(x,ANVIL_SURFACE-.006,z))

func _strike_point(zone:int=-1,screen:Vector2=Vector2.INF) -> Vector3:
 _build_strike_parts()
 var extent:AABB=_blade.transform*_shape_bounds
 var ceiling:=extent.end.y+.06
 var selected:Dictionary={}
 # A pointer targets the actual picked surface; button/key fall back to the
 # existing safe fractions of the workpiece on the anvil.
 if screen.is_finite():
  var inv:=global_transform.affine_inverse()
  var origin:=inv*camera.project_ray_origin(screen)
  var direction:=inv.basis*camera.project_ray_normal(screen)
  var picked:=_surface_segment(origin,origin+direction*8.)
  if not picked.is_empty():
   var p:Vector3=picked.p
   selected=_point_top(p.x,p.z,ceiling)
 if selected.is_empty():
  var middle:=extent.get_center()
  var samples:Array=[.69,.62,.79,.53,.41,.85,.34]
  if zone>=0 and zone<HIT_FRACTIONS.size():
   var aim:float=HIT_FRACTIONS[zone]
   samples=[aim,aim-.035,aim+.035,aim-.07,aim+.07]+samples
  for fraction:float in samples:
   var x:=clampf(lerpf(extent.position.x,extent.end.x,fraction),-.86,.86)
   for offset:float in [0.,.12,-.12,.22,-.22]:
    var z:=clampf(middle.z+extent.size.z*offset,-.81,-.23)
    selected=_point_top(x,z,ceiling)
    if not selected.is_empty():break
   if not selected.is_empty():break
 if selected.is_empty():
  _contact_normal=Vector3.UP
  _hammer_centroid=Vector3(0,ANVIL_SURFACE,BENCH.z)
  _strike_parts.clear()
  return _hammer_centroid
 var center:Vector3=selected.p
 var first:=selected
 # First touching point can be off-centre on a ridge; the horizontal steel
 # face seats at that height rather than being buried up to its centre.
 var pose:=Basis.from_euler(Vector3(0,GRIP_YAW,PI*.5))
 for u:float in [-.091,0.,.091]:
  for v:float in [-.098,0.,.098]:
   if u==0. and v==0.:continue
   var offset:=pose*Vector3(0.,u,v)
   var sample:=_point_top(center.x+offset.x,center.z+offset.z,ceiling)
   if not sample.is_empty() and Vector3(sample.p).y>Vector3(first.p).y:first=sample
 _strike_parts.clear()
 var point:Vector3=first.p
 _contact_normal=first.n
 _hammer_centroid=Vector3(center.x,maxf(ANVIL_SURFACE,point.y),center.z)
 return point

func impact(outcome: String,fast: bool) -> void:
 var normal:Vector3=(global_transform.basis*_contact_normal).normalized()
 feedback.position=_last_contact+_contact_normal*.003
 feedback.set_contact_frame(normal,global_transform.basis*Vector3(-.17,-.395,-.082),_blade.global_basis.x.normalized())
 if outcome=="shatter":_blade.prime_fracture(to_global(_last_contact),to_global(Vector3(_last_contact.x,ANVIL_SURFACE,_last_contact.z)))
 feedback.play(outcome,Engine.max_fps,fast)
 if fast:_pulse_prism_surface(false,outcome=="crit")
 if _jolt and _jolt.is_valid():_jolt.kill()
 camera.v_offset=0.
 if fast or outcome not in ["crit","shatter"]:return
 camera.v_offset=.007 if outcome=="shatter" else .004
 _jolt=create_tween()
 _jolt.tween_property(camera,"v_offset",-camera.v_offset*.23,.042)
 _jolt.tween_property(camera,"v_offset",0.,.095).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
