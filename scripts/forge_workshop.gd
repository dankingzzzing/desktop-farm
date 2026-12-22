extends Node3D

const Blade := preload("res://scripts/forge_blade.gd")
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
const PREP_BENCH := Rect2(-3.09,-.31,.79,1.40)
const WOOD_RACK := Rect2(-3.09,1.79,.81,.86)
const DISPLAY_RACK := Rect2(2.43,-.72,.67,1.51)
const TOOL_STAND := Rect2(2.41,1.41,.67,1.05)
const BENCH := Vector3(0,.92,-.50)
const ANVIL_SURFACE := .921
const HEARTH_SURFACE := .705
const FURNACE_AXIS := -1.59
const FURNACE_TIP := -1.345
const FURNACE_APPROACH := .55
const SIGHT := Vector3(0,1.057,-.60)
const CLOSE_VIEW := Vector3(0,1.89,.72)
const FIRE_VIEW := Vector3(-1.18,1.65,.16)
const FIRE_SIGHT := Vector3(-1.53,.77,-.96)
const QUENCH_VIEW := Vector3(1.24,1.65,.19)
const QUENCH_SIGHT := Vector3(1.56,.74,-1.10)
const HAMMER_REST := Vector3(.96,.82,.09)
const FIRE_OPENING := AABB(Vector3(-1.87,.67,-1.19),Vector3(.56,.35,.86))
const TRANSFER_HEIGHT := 1.19
const HAMMER_FACE := Vector3(-.22,.49,0)
const SWING_PERIOD := .40
const FRENZY_PERIOD := .17
const WATER := Vector3(1.59,.657,-1.17)
const WATER_RADIUS := .394
const PLAQUE_PIXEL_SIZE := .00225
const PICK_AREA := AABB(Vector3(-3.58,.015,-2.29),Vector3(7.16,4.12,6.35))
const Picker := preload("res://scripts/prop_picker.gd")
const FIXTURES := [
 Rect2(-3.30,-1.98,6.60,.25),Rect2(-3.29,-1.78,.25,3.60),Rect2(3.04,-1.78,.25,3.60),
 Rect2(-3.29,3.10,.28,.28),Rect2(3.02,3.10,.28,.28),
 PREP_BENCH,WOOD_RACK,DISPLAY_RACK,TOOL_STAND,
 Rect2(-.91,-.83,1.82,.68),Rect2(-2.12,-1.70,1.04,1.25),Rect2(1.19,-1.61,.85,.88),
 Rect2(.65,-.05,.44,.27),Rect2(-1.61,-.34,.69,.43)
]

var camera: Camera3D
var _roof: Node3D
var _emblem: Node3D
var _walking_inside := false
var _focused := false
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
var _water_edge: MeshInstance3D
var _bellows: Node3D
var _tongs: Node3D
var _sleeve: MeshInstance3D
var _cuff: MeshInstance3D
var _appraisal_value: Label3D
var _appraisal_name: Label3D
var _appraisal_detail: Label3D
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
 _build_roof()
 _fit_wings(land)
 preload("res://scripts/forge_room.gd").dress(self)
 _build_appraisal()
 _hearth()
 _anvil()
 _build_tongs()
 _build_entry_ramp(land)
 _landmark()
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
 var edge:=Vector3(_shape_bounds.position.x+.075,0.,_shape_bounds.get_center().z)
 var contact: Vector3=_blade.to_global(edge)
 var shoulder: Vector3=camera.to_global(Vector3(-.30,-.56,.07))
 var reach: Vector3=(shoulder-contact).normalized()
 var up:=camera.global_basis.y
 if absf(up.dot(reach))>.98:up=camera.global_basis.x
 _tongs.look_at_from_position(contact+reach*.31,contact,up)
 var wrist:=_tongs.to_global(Vector3(.011,-.047,.135))
 var arm:=shoulder-wrist
 var cuff_axis:=Basis(Quaternion(Vector3.UP,arm.normalized()))
 _sleeve.global_transform=Transform3D(cuff_axis.scaled_local(Vector3(1.,arm.length(),1.)),wrist.lerp(shoulder,.5))
 _cuff.global_transform=Transform3D(cuff_axis,wrist)

func floor_at(point: Vector2,terrain: float) -> float:
 if not is_visible_in_tree():return terrain
 var local:=to_local(Vector3(point.x,global_position.y,point.y))
 var floor_y:=global_position.y+FLOOR_Y
 if DECK.has_point(Vector2(local.x,local.z)):return maxf(terrain,floor_y)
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

func update_walk_view(at: Vector3,walking: bool) -> void:
 var inside:=false
 if walking and Layout.FORGE_FLOOR_BOUNDS.has_point(Vector2(at.x,at.z)):
  var point:=to_local(at)
  var margin:=.04 if _walking_inside else .18
  inside=DECK.grow(-margin).has_point(Vector2(point.x,point.z))
 if inside==_walking_inside:return
 _walking_inside=inside
 _roof.visible=not (_focused or _walking_inside)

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
 for rect in FIXTURES:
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
  for z: float in [BACK_WALL,PORCH_JOIN,PORCH_POST]:
   var top:=2.19 if z==PORCH_POST else 2.51
   craft.box(Vector3(x,(top+FLOOR_Y)*.5,z),Vector3(.205,top-FLOOR_Y,.212),"Oak",FRAME)
   craft.box(Vector3(x,.18,z),Vector3(.28,.19,.28),"Footing",rubble)
  var side_middle:=(BACK_WALL+PORCH_JOIN)*.5
  craft.box(Vector3(x,.294,side_middle),Vector3(.20,.408,3.50),"WallCap",STONE)
  craft.box(Vector3(x,.513,side_middle),Vector3(.235,.052,3.57),"Sill",oak)
  craft.box(Vector3(x,1.178,side_middle),Vector3(.139,.081,3.59),"Oak",FRAME)
  for z in [-1.43,-.83,-.23,.37,.97]:
   craft.box(Vector3(x,.83,z),Vector3(.101,.64,.101),"Rail",CEDAR)
  _tilted_box(craft,Vector3(x,1.898,PORCH_POST-.16),Vector3(.13,.66,.145),
   Basis(Vector3.RIGHT,-.53),"Rail",CEDAR)
  _tilted_box(craft,Vector3(side*(SIDE_POST-.21),1.977,PORCH_POST),Vector3(.13,.66,.145),
   Basis(Vector3.BACK,side*.69),"Rail",CEDAR)
 for row in 4:
  for i in 12:
   var tone:=(i+row*3)%5
   var tint:=STONE.lerp(Color("a19a86"),.12+.085*tone)
   craft.box(Vector3(-3.025+i*.55,.19+row*.257,-1.88),Vector3(.542,.249,.18),"Stone%d"%tone,tint)
 craft.box(Vector3(0,.581,-1.934),Vector3(6.60,1.02,.028),"Mortar",Color("686760"))
 craft.box(Vector3(0,1.72,-1.925),Vector3(6.60,1.36,.032),"Oak",FRAME)
 for i in 15:
  var wood:=(i*7)%4
  var tint:=CEDAR.lerp(FRAME,.11+wood*.082)
  craft.box(Vector3(-3.08+i*.44,1.73,-1.86),Vector3(.430,1.32,.12),"Cedar%d"%wood,tint)
 craft.box(Vector3(0,1.07,-1.78),Vector3(6.57,.068,.145),"Sill",oak)
 craft.box(Vector3(-1.59,1.46,-1.34),Vector3(.85,.28,.56),"HearthLintel",Color("807264"))
 craft.box(Vector3(-1.59,2.065,-1.34),Vector3(.65,1.04,.57),"HearthLintel",Color("807264"))
 craft.mount(self)
 _box(self,Vector3(1.56,1.63,-1.76),Vector3(.65,.075,.10),FRAME)
 for i in 2:
  var tool:=_round(self,Vector3(1.40+i*.30,1.47,-1.69),.027,.29,Color("5a4234"))
  tool.rotation.z=.11*sin(i*2.3)
  _box(self,Vector3(1.40+i*.30,1.34,-1.69),Vector3(.132,.078,.055),Color("54615b"),0.,.36)

func _tilted_box(craft: RefCounted,at: Vector3,size: Vector3,basis: Basis,part: String,tint: Color) -> void:
 var tile:=BoxMesh.new()
 tile.size=size
 craft.add(tile,Transform3D(basis,at),part,tint)

func _build_roof() -> void:
 _roof=Node3D.new()
 _roof.name="WorkshopRoof"
 add_child(_roof)
 var craft:=MeshCraft.new()
 var pitch:=.252
 var peak:=3.36
 var eave:=3.50
 var roof_depth:=4.31
 var roof_center:=-.045
 var underlay:=Color("384d48")
 for side: float in [-1.,1.]:
  var pitch_basis:=Basis(Vector3.BACK,-side*pitch)
  var half_rise:=eave*.5*tan(pitch)
  _tilted_box(craft,Vector3(side*eave*.5,peak-half_rise,roof_center),Vector3(eave/cos(pitch),.109,roof_depth),
   pitch_basis,"Sheathing",underlay)
  for course in 5:
   var x:=(course+.5)*eave/5.
   for column in 11:
    var tint:=(course*17+column*7+(1 if side>0 else 0))%4
    var z:=-2.002+column*.392
    _tilted_box(craft,Vector3(side*x,peak-x*tan(pitch)+.071,z),Vector3(.724,.036,.381),
     pitch_basis,"Shingles%d"%tint,ROOF.lerp(Color("7f9180"),tint*.13))
  for z in [-2.21,2.11]:
   _tilted_box(craft,Vector3(side*eave*.5,peak-half_rise-.007,z),Vector3(3.66,.109,.115),
    pitch_basis,"Fascia",Color("946950"))
  craft.box(Vector3(side*SIDE_POST,2.443,-.10),Vector3(.23,.174,3.99),"Oak",FRAME)
 craft.box(Vector3(0,peak+.069,roof_center),Vector3(.17,.104,roof_depth+.13),"Fascia",Color("946950"))
 for z in [BACK_WALL,PORCH_JOIN]:
  craft.box(Vector3(0,2.443,z),Vector3(6.57,.20,.22),"Oak",FRAME)
  for plank in 21:
   var x:=-3.20+plank*.32
   var height:=peak-absf(x)*tan(pitch)-2.49
   if height<.045:continue
   craft.box(Vector3(x,2.49+height*.50,z),Vector3(.318,height,.117),"Gable%d"%(plank%3),CEDAR.lerp(FRAME,.33+(plank%3)*.095))
  craft.box(Vector3(0,2.89,z+.052),Vector3(.14,.83,.076),"Oak",FRAME)
 _porch_roof(craft)
 _chimney(craft)
 craft.mount(_roof)

func _porch_roof(craft: RefCounted) -> void:
 var angle:=.176
 var pitch_basis:=Basis(Vector3.RIGHT,angle)
 var z_mid:=2.70
 var y_mid:=2.366
 _tilted_box(craft,Vector3(0,y_mid,z_mid),Vector3(7.08,.102,2.15),pitch_basis,"Sheathing",Color("384d48"))
 for row in 4:
  var z:=1.92+row*.52
  var y:=y_mid-(z-z_mid)*tan(angle)+.070
  for i in 13:
   var tint:=(i*3+row*7)%4
   var x:=-3.27+i*.545
   _tilted_box(craft,Vector3(x,y,z),Vector3(.530,.038,.522),pitch_basis,"Shingles%d"%tint,ROOF.lerp(Color("7f9180"),tint*.13))
 craft.box(Vector3(0,2.173,PORCH_POST),Vector3(6.54,.157,.19),"Oak",FRAME)
 craft.box(Vector3(0,2.173,3.772),Vector3(7.10,.117,.125),"Fascia",Color("946950"))
 for x in [-2.77,-1.84,-.92,0.,.92,1.84,2.77]:
  _tilted_box(craft,Vector3(x,y_mid-.085,z_mid),Vector3(.08,.093,2.08),pitch_basis,"Oak",FRAME)

func _chimney(craft: RefCounted) -> void:
 var center:=Vector3(-1.59,3.27,-1.31)
 var mortar:=Color("75645a")
 var coping:=Color("484c45")
 for side in [-1.,1.]:
  craft.box(center+Vector3(side*.29,0.,0.),Vector3(.14,1.44,.68),"Chimney",mortar)
  craft.box(center+Vector3(0.,0.,side*.27),Vector3(.45,1.44,.14),"Chimney",mortar)
  craft.box(center+Vector3(side*.338,.70,0.),Vector3(.16,.108,.80),"Coping",coping)
  craft.box(center+Vector3(0.,.70,side*.322),Vector3(.53,.108,.156),"Coping",coping)
 for band: float in [-.12,.12,.36,.57]:
  var band_center:=center+Vector3.UP*band
  for side in [-1.,1.]:
   craft.box(band_center+Vector3(side*.363,0.,0.),Vector3(.011,.013,.68),"MortarLine",Color("554a43"))
   craft.box(band_center+Vector3(0.,0.,side*.347),Vector3(.715,.013,.012),"MortarLine",Color("554a43"))
 craft.box(center-Vector3.UP*.42,Vector3(.50,.065,.47),"Soot",Color("312b26"))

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
 var inset:=area.grow(-.078)
 for x: float in [inset.position.x,inset.end.x]:
  for z: float in [inset.position.y,inset.end.y]:
   craft.box(Vector3(x,(top+FLOOR_Y)*.5,z),Vector3(.082,top-FLOOR_Y,.082),"StockOak",FRAME)

func _build_appraisal() -> void:
 var plaque:=Node3D.new()
 plaque.name="ForgeWallAppraisal"
 plaque.position=Vector3(.01,1.33,-1.789)
 add_child(plaque)
 var craft:=MeshCraft.new()
 var steel:=Color("504743")
 var bronze:=Color("aa7948")
 var enamel:=Color("2c3433")
 craft.rounded_box(Vector3(0,0,.024),Vector3(1.99,.69,.078),.035,"Backing",steel)
 craft.rounded_box(Vector3(0,0,.063),Vector3(1.93,.63,.057),.023,"CastBronze",bronze)
 craft.rounded_box(Vector3(0,0,.087),Vector3(1.82,.54,.026),.012,"Inlay",enamel)
 for x in [-.915,.915]:
  for y in [-.258,.258]:
   craft.rod(Vector3(x,y,.083),Vector3(x,y,.103),.021,"Rivets",steel)
   craft.box(Vector3(x,y,.103),Vector3(.020,.004,.003),"RivetSlots",enamel)
 for x in [-.59,.59]:
  craft.box(Vector3(x,.188,.103),Vector3(.37,.005,.004),"Rules",bronze)
 craft.box(Vector3(0,-.083,.103),Vector3(1.53,.005,.004),"Rules",bronze)
 craft.mount(plaque,{"Backing":_mat(steel,0.,.27),"CastBronze":_mat(bronze,0.,.45),"Inlay":_mat(enamel,0.,.12),
  "Rivets":_mat(steel,0.,.43),"RivetSlots":_mat(enamel),"Rules":_mat(bronze,.06,.32)})
 _inscription(plaque,"Heading","工坊估价",.191,30,Color("d8b686"))
 _appraisal_value=_inscription(plaque,"Estimate","—",.051,66,Color("ffe3a7"))
 _appraisal_name=_inscription(plaque,"Workpiece","铁砧空闲",-.132,35,Color("f2dbc0"))
 _appraisal_detail=_inscription(plaque,"Quote","",-.217,28,Color("d4b898"))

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

func set_appraisal(estimate: String,workpiece: String,quote: String) -> void:
 _appraisal_value.text=estimate
 _appraisal_detail.text=quote
 if _appraisal_name.text!=workpiece:
  _appraisal_name.text=workpiece
  var width:=INSCRIPTION_FONT.get_string_size(workpiece,HORIZONTAL_ALIGNMENT_LEFT,-1,_appraisal_name.font_size).x
  _appraisal_name.pixel_size=minf(PLAQUE_PIXEL_SIZE,1.68/maxf(1.,width))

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
 var surface:=_round(self,WATER-Vector3.UP*.0095,WATER_RADIUS,.019,Color("599f9b"),.16,.14)
 var rim:=TorusMesh.new()
 rim.inner_radius=WATER_RADIUS-.014
 rim.outer_radius=WATER_RADIUS
 rim.rings=32
 rim.ring_segments=5
 _water_edge=_mesh(self,rim,Vector3(WATER.x,.66,WATER.z),Color("7dcab3"),.67,.14)
 _water_edge.hide()
 var water_paint:=surface.material_override.duplicate() as StandardMaterial3D
 water_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 water_paint.albedo_color=Color(.32,.60,.57,.70)
 surface.material_override=water_paint
 var handle:=TorusMesh.new()
 handle.inner_radius=.052
 handle.outer_radius=.068
 handle.rings=16
 handle.ring_segments=5
 for side in [-1.,1.]:
  var lug:=Vector3(WATER.x+side*.428,.545,WATER.z)
  _box(self,lug,Vector3(.051,.083,.073),iron,0.,.45)
  var loop:=_mesh(self,handle,lug+Vector3(side*.035,-.055,0.),iron,0.,.52)
  loop.rotation.z=PI*.5-side*.18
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
 mist.radius=.057
 mist.height=.147
 mist.radial_segments=8
 mist.rings=5
 var vapor:=StandardMaterial3D.new()
 vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 vapor.vertex_color_use_as_albedo=true
 mist.material=vapor
 _steam=CPUParticles3D.new()
 _steam.position=WATER+Vector3.UP*.020
 _steam.amount=27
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
 fade.offsets=PackedFloat32Array([0.,.15,.58,1.])
 fade.colors=PackedColorArray([Color(.89,.97,.92,.19),Color(.89,.97,.92,.45),Color(.94,.98,.97,.20),Color(.95,1.,.97,0.)])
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
 _emblem.position=Vector3(0,2.138,3.816)
 _roof.add_child(_emblem)
 _box(_emblem,Vector3(0,.11,.029),Vector3(.16,.191,.112),FRAME)
 var disk:=_round(_emblem,Vector3(0,0,.071),.269,.075,Color("345954"),0.,.28)
 disk.rotation.x=PI*.50
 var bronze:=Color("f3b970")
 var handle:=_box(_emblem,Vector3(-.023,-.032,.125),Vector3(.055,.278,.033),bronze,.17,.27)
 handle.rotation.z=-.38
 var head:=_box(_emblem,Vector3(.035,.091,.126),Vector3(.237,.074,.040),bronze,.27,.38)
 head.rotation.z=-.38
 for side in [-1,1]:
  var twig:=_box(_emblem,Vector3(side*.114,-.094,.120),Vector3(.061,.077,.029),Color("84af76"),.10)
  twig.rotation.z=side*.52
 for side in [-1,1]:
  _mount_lantern(side*SIDE_POST)

func _mount_lantern(x: float) -> void:
 var metal:=Color("42463b")
 var post:=Node3D.new()
 post.position=Vector3(x,0,PORCH_POST)
 add_child(post)
 var bracket:=_box(post,Vector3(0,1.69,.121),Vector3(.147,.22,.084),metal,0.,.32)
 bracket.name="ForgeLanternBracketLeft" if x<0. else "ForgeLanternBracketRight"
 _box(post,Vector3(0,1.73,.247),Vector3(.062,.058,.33),metal,0.,.40)
 _box(post,Vector3(0,1.65,.236),Vector3(.043,.24,.044),metal).rotation.x=-.58
 _round(post,Vector3(0,1.645,.382),.026,.16,metal,0.,.49)
 _box(post,Vector3(0,1.43,.382),Vector3(.154,.197,.154),Color("f2bf76"),.50)
 for dx in [-.084,.084]:
  for dz in [-.084,.084]:
   _box(post,Vector3(dx,1.427,.382+dz),Vector3(.027,.22,.027),metal)
 _box(post,Vector3(0,1.314,.382),Vector3(.187,.043,.186),metal)
 _box(post,Vector3(0,1.554,.382),Vector3(.215,.055,.205),metal)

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

func focus(enabled: bool) -> void:
 if _camera_tween:_camera_tween.kill()
 _focused=enabled
 _roof.visible=not (_focused or _walking_inside)
 _work_light.visible=enabled
 _hammer.visible=enabled
 set_drop_hover("")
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

# A tour re-frames the existing workshop; no duplicate scene, hidden colliders
# or additional cameras. Each new request replaces the in-flight transition.
func frame_interior(view: int=0) -> void:
 if not _focused:return
 match view:
  0:_frame_view(Vector3(.03,3.89,4.68),Vector3(0.,.78,.56))
  1:_frame_view(Vector3(-1.17,1.89,1.51),Vector3(-2.72,.81,.37))
  2:_frame_view(Vector3(1.56,1.83,1.08),Vector3(2.71,.88,.135))

func frame_workbench() -> void:
 _frame_view(CLOSE_VIEW,SIGHT)

func show_blade(job: Dictionary,form: int,tint: Color) -> void:
 _blade.visible=not job.is_empty()
 _rim.visible=_blade.visible
 if _blade.visible:
  var finish: Dictionary=Smithing.TEMPER_FINISHES.get(job.get("finish",""),{})
  _blade.set_finish(Color(finish.get("color","a6b8c0")),.52 if not finish.is_empty() else 0.)
  _blade.display(job["id"],form,int(job["heat"]),tint,int(job["strain"])>=100,int(job["hits"]),job.get("giant",""),int(job.get("mutation",0)))
  _shape_bounds=_blade.model_bounds()
  if _workpiece_mode.is_empty() and not _carrying and (not _transfer or not _transfer.is_running()):
   var fit:=_bench_scale()
   _blade.scale=Vector3.ONE*fit
   _blade.position=_bench_position(fit)

func workpiece_prism(active: bool,phase: float=0.) -> void:
 _blade.prism(active,phase)

func device_at(screen: Vector2) -> String:
 var local:=global_transform.affine_inverse()
 var origin:=local*camera.project_ray_origin(screen)
 var ray:=local.basis*camera.project_ray_normal(screen)
 if FIRE_OPENING.intersects_ray(origin,ray)!=null:return "heat"
 if ray.y>=-.001:return ""
 var depth:=(WATER.y-origin.y)/ray.y
 if depth<=0.:return ""
 var offset:=origin+ray*depth-WATER
 return "quench" if Vector2(offset.x,offset.z).length_squared()<=WATER_RADIUS*WATER_RADIUS else ""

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
 if mode=="quench":
  var color:=Color("74a6bb").lerp(Color("bf8cc1"),smoothstep(.22,.87,elapsed))
  color=color.lerp(Color("cfaa76"),smoothstep(.87,1.43,elapsed))
  _blade.set_finish(color,smoothstep(.12,.72,elapsed)*.77)
  var radius:=.79+.96*fposmod(elapsed*2.4,1.)
  _water_ring.scale=Vector3(radius,1.,radius)
  _steam.emitting=elapsed<1.44 and not workpiece_moving()
 else:
  _bellows.rotation.z=.27-pressure*(.14+.12*sin(elapsed*16.))
  _embers_light.light_energy=.68+pressure*(1.05+.20*sin(elapsed*31.))
  for i in _flames.size():
   _flames[i].scale.y=.78+pressure*(1.08+.28*sin(elapsed*18.+i*1.9))
 _blade.set_heat(heat,surface)

func stop_treatment(return_to_bench: bool=true) -> void:
 if return_to_bench:_frame_view(CLOSE_VIEW,SIGHT)
 _steam.emitting=false
 _tongs.hide()
 _water_ring.hide()
 _steam_sound.stop()
 _embers_light.light_energy=.81
 _bellows.rotation.z=.27
 for flame in _flames:flame.scale.y=1.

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
