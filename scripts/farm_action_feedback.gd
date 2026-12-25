extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
const PLUCK_LIMIT := 4
const PLUCK_LIFE := .50
const LIFT_WHOLE := ["carrot","cabbage"]

var game: Node3D
var effects: Array[Dictionary]=[]
var plucks: Array[Dictionary]=[]
var audio: AudioStreamPlayer
var rng =RandomNumberGenerator.new()
var launched: Dictionary={}
var _pending_plucks: Dictionary={}

func setup(owner_game: Node3D) -> void:
 game=owner_game;name="LittleFarmGestures";rng.seed=118621
 audio=AudioStreamPlayer.new();audio.volume_db=-18.;add_child(audio)

# A saved harvest carries the crop key while the bed still has its visible mesh.
# Keep one visible LOD and its instance data (including the fruit's actual
# mutation tint). Never snapshot weeds or the hidden version of the crop.
func _pluck(index: int,centre: Vector3,crop_key:String) -> void:
 var bed: Node3D=game.world.garden.beds[index]
 if not bed.is_visible_in_tree():return
 var parts: Array[MultiMeshInstance3D]=[]
 var fruit: Array[MultiMeshInstance3D]=[]
 for candidate in bed.find_children("*","MultiMeshInstance3D",true,false):
  var part:=candidate as MultiMeshInstance3D
  if not part.is_visible_in_tree() or part.get_meta("fixed_growth",false) or not part.multimesh:continue
  if not part.multimesh.mesh or part.multimesh.instance_count==0:continue
  parts.append(part)
  var paint:=part.material_override as ShaderMaterial
  if paint and paint.get_shader_parameter("produce")==true:fruit.append(part)
 if not fruit.is_empty() and crop_key not in LIFT_WHOLE:parts=fruit
 if parts.is_empty():return

 # Bulk collection can deliver many beds at once. Four nearby representatives
 # are enough to read the movement; unlike these visuals, the receipt is exact.
 if plucks.size()>=PLUCK_LIMIT:
  var camera: Camera3D=game.world.camera
  var focus:=camera.global_position
  var farthest:=focus.distance_squared_to(centre)
  var replace:=-1
  for i in plucks.size():
   var distance:=focus.distance_squared_to(plucks[i]["origin"])
   if distance<=farthest:continue
   replace=i;farthest=distance
  if replace<0:return
  _remove_pluck(replace)

 var lift:=Node3D.new()
 lift.name="CropLift%d"%index
 add_child(lift,true)
 lift.global_position=centre
 for part in parts:
  var copy:=MultiMeshInstance3D.new()
  copy.multimesh=part.multimesh
  copy.material_override=part.material_override
  copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  copy.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  copy.layers=part.layers
  copy.extra_cull_margin=part.extra_cull_margin
  lift.add_child(copy)
  # Instance transforms already contain the field's stored coordinates.
  # Preserve the node's separate world transform, including moved farmland;
  # animate around this bed rather than rotating about the world origin.
  copy.global_transform=part.global_transform
 var root_pull:=crop_key in LIFT_WHOLE
 var lean:=Vector3(sin(Layout.plot_yaw(index)),0.,cos(Layout.plot_yaw(index)))
 plucks.append({"node":lift,"age":0.,"origin":centre,"lean":lean,"root_pull":root_pull})

func _remove_pluck(index: int) -> void:
 var node: Node3D=plucks[index]["node"]
 node.hide()
 node.queue_free()
 plucks.remove_at(index)

func action(kind:String,index:int) -> void:
 if kind=="pluck":
  _pending_plucks[index]=true
  return
 launch(kind,index)

func harvest(item:Dictionary) -> void:
 if item.get("source","")=="plot" and _pending_plucks.erase(item.id):
  launch("pluck",item.id,item.product)
  game.field_control.hand_harvest_receipt(item)

func launch(kind: String,index: int,crop_key:String="") -> void:
 if index<0 or index>=Farm.plots.size():return
 launched[kind]=int(launched.get(kind,0))+1
 var centre: Vector3=game.world.plot_position(index)+Vector3(0,.12,0)
 if kind=="pluck":
  if not game.field_control.hand_shows(kind,index):_pluck(index,centre,crop_key)
 elif (kind!="water" or game.field_control.hand_water_plot!=index) and not game.field_control.hand_shows(kind,index):
  var count =18 if kind=="water" else 10
  var material =StandardMaterial3D.new();material.albedo_color=Color("c7a365") if kind=="seed" else Color("8ac8d1") if kind=="water" else Color("88a95d");material.roughness=.8
  for i in count:
   var node =MeshInstance3D.new();var mesh =SphereMesh.new();mesh.radius=.025 if kind=="seed" else .034;mesh.height=mesh.radius*1.5;mesh.radial_segments=7;mesh.rings=3;node.mesh=mesh;node.material_override=material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node)
   var offset =Vector3(rng.randf_range(-.65,.65),rng.randf_range(.5,.9),rng.randf_range(-.65,.65));node.position=centre+offset
   effects.append({"node":node,"start":node.position,"age":-i*.012,"life":.58,"origin":centre,"velocity":Vector3(rng.randf_range(-.12,.12),-1.1,rng.randf_range(-.12,.12))})
 if kind in ["seed","water","pluck"] and not Farm.muted:
  audio.stream=load("res://assets/audio/"+{"seed":"plant_soft","water":"water_soft","pluck":"harvest_soft"}[kind]+".wav");audio.pitch_scale=rng.randf_range(.97,1.04);audio.play()

func _process(delta: float) -> void:
 if audio:
  audio.stream_paused=Farm.paused
  if Farm.muted:audio.stop()
 if Farm.paused:return
 for i in range(plucks.size()-1,-1,-1):
  var action: Dictionary=plucks[i]
  action.age+=delta
  var t: float=action.age/PLUCK_LIFE
  if t>=1.:
   _remove_pluck(i)
   continue
  var lift: Node3D=action.node
  var lean: Vector3=action.lean
  var lift_height:=.39 if action.root_pull else .28
  var rise:=smoothstep(0.,.59,t)
  var sweep:=smoothstep(.12,.82,t)
  lift.global_position=Vector3(action.origin)+Vector3.UP*lift_height*rise+lean*.14*sweep
  var scale_out:=1.-smoothstep(.66,1.,t)*.22
  lift.global_basis=Basis(Vector3.UP.cross(lean),(.17 if action.root_pull else .22)*sweep).scaled(Vector3.ONE*scale_out)
  # Forward+ fades the clone; the final tuck also keeps the silhouette
  # readable in renderers that ignore GeometryInstance3D.transparency.
  var fade:=smoothstep(.64,.99,t)
  for part in lift.get_children():part.transparency=fade
 for i in range(effects.size()-1,-1,-1):
  var e: Dictionary=effects[i];e["age"]+=delta
  var t: float=e["age"];var node: Node3D=e["node"]
  node.visible=t>=0.
  if t<0.:continue
  if t>=float(e["life"]):node.queue_free();effects.remove_at(i);continue
  node.position=e["start"]+e["velocity"]*t+Vector3(0,-2.8*t*t,0)
  var ground =float(e["origin"].y)
  if node.position.y<ground:
   node.position.y=ground
   node.scale=Vector3.ONE*(1.-smoothstep(.34,.58,t))
