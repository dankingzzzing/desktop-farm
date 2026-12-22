extends Node

const Land=preload("res://scripts/compact_land.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Paving=preload("res://scripts/yard_paving.gd")
const Companion=preload("res://scripts/companion_adventures.gd")
const MASK_SIZE:=1024
var game: Node3D
var active:=false
var nodes: Dictionary={}
var roads: Node3D
var _paving:=Paving.new()
var _revision:=""
var _decor_hash:=-1
var _road_revision:=-1
var _mask: ImageTexture
var _background:=true
var _lamps: Array[OmniLight3D]=[]
var greenhouse: Node3D
var wings:=preload("res://scripts/meadow_wings.gd").new()
var darter:=preload("res://scripts/lake_darter.gd").new()

func setup(owner_game: Node3D) -> void:
 game=owner_game
 name="ArrangeMyRanch"
 wings.setup(game.world)
 darter.setup(game.world)
 Farm.yard.check_space=_space
 Farm.changed.connect(refresh)
 refresh()

func flower_hit(origin: Vector3,ray: Vector3,nearest: float) -> bool:
 return flower_depth(origin,ray)<nearest

func flower_depth(origin: Vector3,ray: Vector3) -> float:
 if not is_instance_valid(greenhouse) or not greenhouse.is_visible_in_tree():return INF
 var local: Transform3D=greenhouse.global_transform.affine_inverse()
 var height: float=[1.36,2.1,2.38][Farm.yard.nursery.state().level-1]
 var bounds:=AABB(Vector3(-1.,0.,-.78),Vector3(2.,height,1.56))
 var hit: Variant=bounds.intersects_ray(local*origin,local.basis*ray)
 return origin.distance_to(greenhouse.global_transform*hit) if hit!=null else INF

func _space(p: Vector2,radius: float,road: bool) -> String:
 var layout: RefCounted=game.world.buildings
 var error: String=layout.yard_space(p,radius,road)
 if error!="":return error
 var area:=Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.)
 for obstacle in game.field_control.solids:
  if area.intersects(obstacle.rect):return "请避开固定设施"
 for obstacle in game.world.details.polish.blockers+game.world.details.woodland.blockers:
  if obstacle is Vector3 and p.distance_to(Vector2(obstacle.x,obstacle.y))<obstacle.z+radius+.05:return "请避开树木和岩石"
 if road:
  for row in Farm.progress_data.decor:
   if area.grow(Farm.journey.DECOR[row.key].radius).has_point(Vector2(row.x,row.z)):return "请先挪开装饰"
 else:
  var vehicle:Vector3=game.world.pickup_parking
  if p.distance_to(Vector2(vehicle.x,vehicle.z))<radius+1.75:return "请留出车辆通道"
  for gate in game.world.gates.entries:
   if p.distance_to(Vector2(gate.centre.x,gate.centre.z))<radius+.84:return "请给院门留出通路"
  if p.distance_to(Geometry2D.get_closest_point_to_segment(p,Layout.PUBLIC_STREET_START,Layout.PUBLIC_STREET_END))<radius+Layout.PUBLIC_STREET_WIDTH*.5:return "这里是外侧街道的通行空间"
  for path in [Layout.MAIN_ROAD,Layout.CROSS_ROAD,Layout.GARDEN_ROAD,Layout.HOUSE_APPROACH]:
   for i in path.size()-1:
    if p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[i],path[i+1]))<radius+.33:return "请留出主路的通行空间"
  var player: Vector3=game.field_control.position
  if p.distance_to(Vector2(player.x,player.z))<radius+.34:return "请给角色留出空位"
  for animal in game.residents.get_children():
   if p.distance_to(Vector2(animal.position.x,animal.position.z))<radius+animal.radius:return "请避开动物"
  for animal in game.world.details.wildlife.animals:
   if p.distance_to(animal.home)<radius+1.2:return "请避开野生动物的家"
   var at: Vector3=animal.node.global_position
   if p.distance_to(Vector2(at.x,at.z))<radius+animal.radius:return "请避开野生动物"
 return ""

func model(key: String,preview: bool=false) -> Node3D:
 var spec: Dictionary=Farm.journey.DECOR[key]
 var root:=Node3D.new()
 game.world.add_child(root)
 if not spec.has("asset"):
  preload("res://scripts/flower_house_view.gd").new().build(root,key)
  if key=="glasshouse" and not preview and Farm.yard.nursery.state().level>=2:_light(root,1.35,3.4)
  if preview and root.has_node("ReadyFlowers"):root.get_node("ReadyFlowers").hide()
  return root
 var asset: PackedScene=load("res://assets/environment/%s.glb"%spec.asset)
 var prop: Node3D=asset.instantiate()
 root.add_child(prop)
 prop.scale=Vector3.ONE*spec.scale
 game.world._adapt_materials(prop)
 if key=="lamp":
  var pole:=preload("res://scripts/mesh_craft.gd").new()
  pole.rod(Vector3.DOWN*.055,Vector3.UP*.85,.052,"Cedar",Color("78533c"),.041)
  pole.rod(Vector3.DOWN*.025,Vector3.UP*.17,.124,"Foot",Color("928874"),.105)
  pole.rod(Vector3.UP*.78,Vector3.UP*.86,.118,"Brass",Color("c89348"))
  pole.mount(root)
  prop.position.y=.85
  if not preview:_light(root,1.10,2.65)
 return root

func _light(root: Node3D,height: float,reach: float) -> void:
 var light:=OmniLight3D.new()
 light.position.y=height
 light.light_color=Color("ffcc86")
 light.omni_range=reach
 light.distance_fade_enabled=true
 light.distance_fade_begin=32.
 light.light_energy=0.
 root.add_child(light)
 _lamps.append(light)

func refresh() -> void:
 var nursery: RefCounted=Farm.yard.nursery
 var phase:=str([nursery.state().level,nursery.state().flower,nursery.phase()])
 var stamp:=hash(Farm.progress_data.decor)
 var revision:=str(stamp,phase)
 var paths: bool=_road_revision!=Farm.yard.road_revision
 if revision==_revision and not paths:return
 if paths:rebuild_roads()
 if revision!=_revision:
  var first:=_revision.is_empty()
  _revision=revision
  greenhouse=null
  var changed_points: Array[Vector2]=[]
  var alive: Dictionary={}
  for row in Farm.progress_data.decor:
   var id:=int(row.id)
   alive[id]=true
   var point:=Vector2(row.x,row.z)
   var node: Node3D=nodes.get(id)
   var replace: bool=node!=null and node.get_meta("kind")!=row.key
   var rebuild: bool=node!=null and row.key=="glasshouse" and node.get_meta("phase")!=phase
   if replace or rebuild:
    node.hide()
    node.queue_free()
    node=null
   if not node:
    node=model(row.key)
    node.name="PlayerDecor_%d"%id
    node.set_meta("kind",row.key)
    node.set_meta("phase",phase)
    nodes[id]=node
    if not rebuild:changed_points.append(point)
   else:
    var old:=Vector2(node.position.x,node.position.z)
    if not old.is_equal_approx(point):changed_points.append_array([old,point])
   node.position=game.world.walk_position(point)
   node.rotation.y=row.yaw
   node.set_meta("outer",not Land.contains(point))
   if row.key=="glasshouse":greenhouse=node
  for id in nodes.keys():
   if not alive.has(id):
    var node: Node3D=nodes[id]
    changed_points.append(Vector2(node.position.x,node.position.z))
    node.queue_free()
    nodes.erase(id)
  if not first and not changed_points.is_empty():
   refresh_navigation(changed_points)
   Companion.invalidate_layout(game.world)
  wings.sync(nodes)
 if paths or _decor_hash!=stamp:
  _decor_hash=stamp
  _update_mask()
 _update_visibility()

func rebuild_roads(terrain_changed: bool=false) -> void:
 _road_revision=Farm.yard.road_revision
 if terrain_changed:
  for node in nodes.values():
   node.position=game.world.walk_position(Vector2(node.position.x,node.position.z))
 if is_instance_valid(roads):
  roads.hide()
  roads.queue_free()
 roads=_paving.build(game.world,Farm.yard.cells,terrain_changed)
 game.world.add_child(roads)
 _update_visibility()

func _update_mask() -> void:
 # One texture lookup per grass clump regardless of the number of paths and props.
 var image:=Image.create(MASK_SIZE,MASK_SIZE,false,Image.FORMAT_R8)
 var middle:=Vector2i.ONE*(MASK_SIZE/2)
 # A loaded full hall may sit on the old meadow. Paint only its *real*, rotated
 # floor in the already existing local grass mask; no persisted yard cells.
 var hall:Node3D=game.world.lapidary_workshop
 if is_instance_valid(hall) and hall.placed and hall.large_hall:
  var deck:Rect2=preload("res://scripts/lapidary_craft_hall.gd").DECK
  var bounds:=Rect2()
  for q:Vector2 in [deck.position,Vector2(deck.end.x,deck.position.y),deck.end,Vector2(deck.position.x,deck.end.y)]:
   var w:=hall.to_global(Vector3(q.x,0.,q.y));var pt:=Vector2(w.x,w.z)
   if q==deck.position:bounds=Rect2(pt,Vector2.ZERO)
   else:bounds=bounds.expand(pt)
  var a:=middle+Vector2i((bounds.position*8.).floor());var b:=middle+Vector2i((bounds.end*8.).ceil())
  image.fill_rect(Rect2i(a,b-a).intersection(Rect2i(0,0,MASK_SIZE,MASK_SIZE)),Color.WHITE)
 for at in Farm.yard.cells:
  var pixel:=middle+Vector2i(at)*roundi(8.*Farm.yard.TILE)
  image.fill_rect(Rect2i(pixel-Vector2i(4,4),Vector2i(8,8)),Color.WHITE)
 for row in Farm.progress_data.decor:
  var pixel:=middle+Vector2i((Vector2(row.x,row.z)*8.).round())
  var radius:=ceili((Farm.journey.DECOR[row.key].radius+.08)*8.)
  for y in range(-radius,radius+1):
   var width:=roundi(sqrt(radius*radius-y*y))
   image.fill_rect(Rect2i(pixel+Vector2i(-width,y),Vector2i(width*2+1,1)),Color.WHITE)
 if _mask:_mask.update(image)
 else:
  _mask=ImageTexture.create_from_image(image)
  for mat in [game.world.grass_material,game.world.forest_grass_material,game.world.details.margin_material if game.world.details else null]:
   if mat:mat.set_shader_parameter("yard_mask",_mask)

func _update_visibility() -> void:
 _background=game.world.background_land.visible
 for node in nodes.values():node.visible=_background or not node.get_meta("outer",false)
 var outer:=roads.get_node_or_null("Outskirts")
 if outer:outer.visible=_background

func _process(delta: float) -> void:
 if _background!=game.world.background_land.visible:_update_visibility()
 wings.tick(delta,game.field_control,game.world.camera,_background and not game.building_editor.active)
 darter.tick(delta,game)
 if _lamps.is_empty():return
 var night:=1.-smoothstep(5.5,8.,Farm.minute/60.)*(1.-smoothstep(17.,21.,Farm.minute/60.))
 for i in range(_lamps.size()-1,-1,-1):
  if not is_instance_valid(_lamps[i]):_lamps.remove_at(i)
  else:_lamps[i].light_energy=.95*night

func refresh_navigation(points: Array[Vector2]=[]) -> void:
 var motion: RefCounted=game.world.details.wildlife.motion
 motion._profiles.clear()
 motion._connected.clear()
 var region: Rect2i=motion.grid.region
 if not points.is_empty():
  var local:=Rect2i(motion.cell(points.front()),Vector2i.ONE)
  for point in points:local=local.expand(motion.cell(point))
  region=region.intersection(local.grow(10))
 for y in range(region.position.y,region.end.y):
  for x in range(region.position.x,region.end.x):
   var id:=Vector2i(x,y)
   var solid: bool=motion._clearances[motion._grid_index(id)]<.47 or not motion._placed_clear(Vector2(id)*.25,.47)
   motion.grid.set_point_solid(id,solid)
