extends Node

const Layout=preload("res://scripts/ranch_layout.gd")
const Land=preload("res://scripts/compact_land.gd")
const Stream=preload("res://scripts/valley_stream.gd")
var game: Node3D
var active =false
var key =""
var yaw =0.
var ghost: Node3D
var marker: MeshInstance3D
var markers: Node3D
var nodes: Dictionary={}
var _revision =""
var point =Vector2.ZERO

func setup(owner_game: Node3D) -> void:
 game=owner_game;name="ArrangeMyRanch";Farm.journey.placement_check=_clear
 Farm.changed.connect(refresh);refresh()

func _clear(kind: String,p: Vector2) -> bool:
 var radius: float=Farm.journey.DECOR[kind]["radius"]
 if game.world.buildings.footprint("rabbits").grow(radius+.35).has_point(p):return false
 if not Land.contains(p) or Stream.sample(p).x<radius+.4:return false
 for area in game.world.buildings.clearance_rects():
  if Rect2(area).grow(radius+.10).has_point(p):return false
 for obstacle in game.world.details.polish.blockers+game.world.details.woodland.blockers:
  if obstacle is Vector3 and p.distance_to(Vector2(obstacle.x,obstacle.y))<obstacle.z+radius+.15:return false
 # Existing tree and rock placements use authored footprints, including their
 # canopies. New furniture cannot seal a drink station or a wildlife home.
 for animal in game.world.details.wildlife.animals:
  if p.distance_to(animal["home"])<radius+1.2:return false
 return true

func refresh() -> void:
 var revision =JSON.stringify(Farm.progress_data.get("decor",[]))
 if revision==_revision:return
 _revision=revision
 var alive: Dictionary={}
 for row in Farm.progress_data.get("decor",[]):
  var id =int(row["id"]);alive[id]=true
  var decor_point:=Vector2(row["x"],row["z"])
  if nodes.has(id):
   nodes[id].position=game.world.walk_position(decor_point)
   continue
  var spec: Dictionary=Farm.journey.DECOR[row["key"]]
  var model: Node3D=game.world.model(spec["asset"],game.world.walk_position(decor_point),spec["scale"],row["yaw"])
  model.name="PlayerDecor_%d"%id;model.set_meta("batchable",false);nodes[id]=model
 for id in nodes.keys():
  if not alive.has(id):nodes[id].queue_free();nodes.erase(id)
 var exclusions =PackedVector4Array()
 for row in Farm.progress_data.get("decor",[]):exclusions.append(Vector4(row["x"],row["z"],float(Farm.journey.DECOR[row["key"]]["radius"])+.08,0))
 exclusions.resize(24)
 for mat in [game.world.grass_material,game.world.forest_grass_material]:
  if mat:mat.set_shader_parameter("player_decor_clearance",exclusions)
 refresh_navigation()

func refresh_navigation() -> void:
 var motion: RefCounted=game.world.details.wildlife.motion
 motion._profiles.clear();motion._connected.clear()
 for y in range(motion.grid.region.position.y,motion.grid.region.end.y):
  for x in range(motion.grid.region.position.x,motion.grid.region.end.x):
   motion.grid.set_point_solid(Vector2i(x,y),not motion.point_clear(Vector2(x,y)*.25,.47))

func start(kind: String) -> void:
 cancel()
 if Farm.paused:game.hud.show_toast("先继续牧场，再来布置小角落");return
 active=true;key=kind;yaw=0.
 var spec: Dictionary=Farm.journey.DECOR[kind]
 ghost=game.world.model(spec["asset"],Vector3.ZERO,spec["scale"]);ghost.name="DecorationPreview"
 for mesh in ghost.find_children("*","MeshInstance3D",true,false):
  var mat =StandardMaterial3D.new();mat.albedo_color=Color(.7,.9,.55,.55);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mesh.material_override=mat;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 markers=Node3D.new();game.world.add_child(markers)
 for area in Farm.journey.AREAS:
  var c: Vector2=area.get_center();var mesh =PlaneMesh.new();mesh.size=area.size;var preview =MeshInstance3D.new();preview.mesh=mesh
  var mat =StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color(.64,.85,.42,.18);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;preview.material_override=mat;preview.position=game.world.ground_position(c)+Vector3(0,.035,0);markers.add_child(preview)
 game.hud.show_toast("摆放"+spec["name"]+" · R 旋转 · 点击确认 · 右键取消")

func cancel() -> void:
 active=false
 if is_instance_valid(ghost):ghost.queue_free()
 if is_instance_valid(markers):markers.queue_free()
 ghost=null;markers=null

func _process(_delta: float) -> void:
 if not active or not is_instance_valid(ghost):return
 var p: Vector3=game._ground_pick(game.get_viewport().get_mouse_position())
 if is_inf(p.x):ghost.hide();return
 point=Vector2(p.x,p.z);ghost.show();ghost.position=p;ghost.rotation.y=yaw
 var good: bool=Farm.journey.placeable(key,point)
 for mesh in ghost.find_children("*","MeshInstance3D",true,false):mesh.material_override.albedo_color=Color(.68,.9,.53,.60) if good else Color(.92,.47,.37,.60)

func handle(event: InputEvent) -> bool:
 if not active:return false
 if event is InputEventKey and event.pressed:
  if event.keycode==KEY_ESCAPE:cancel();return true
  if event.keycode==KEY_R:yaw+=PI*.25;return true
 if event is InputEventMouseButton and event.pressed:
  if event.button_index==MOUSE_BUTTON_RIGHT:cancel();return true
  if event.button_index==MOUSE_BUTTON_LEFT:
   var p: Vector3=game._ground_pick(event.position)
   if not is_inf(p.x) and Farm.journey.place(key,Vector2(p.x,p.z),yaw):cancel()
   else:game.hud.show_toast("这里要留出空间，换到绿色空地试试")
   return true
 return false
