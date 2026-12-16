extends Node3D

var game: Node3D
var effects: Array[Dictionary]=[]
var audio: AudioStreamPlayer
var rng =RandomNumberGenerator.new()
var launched: Dictionary={}

func setup(owner_game: Node3D) -> void:
 game=owner_game;name="LittleFarmGestures";rng.seed=118621
 audio=AudioStreamPlayer.new();audio.volume_db=-18.;add_child(audio)

func launch(kind: String,index: int) -> void:
 if index<0 or index>=Farm.plots.size():return
 launched[kind]=int(launched.get(kind,0))+1
 var centre: Vector3=game.world.plot_position(index)+Vector3(0,.12,0)
 if kind=="pluck":
  var crop =Node3D.new();add_child(crop)
  for child in game.world.garden.beds[index].get_children():
   if child is MultiMeshInstance3D and not child.get_meta("fixed_growth",false):
    var copy =MultiMeshInstance3D.new();copy.multimesh=child.multimesh;copy.material_override=child.material_override;crop.add_child(copy)
  effects.append({"node":crop,"start":Vector3.ZERO,"age":0.,"life":.46,"kind":"crop","origin":centre})
 elif kind!="water" or game.field_control.hand_water_plot!=index:
  var count =18 if kind=="water" else 10
  var material =StandardMaterial3D.new();material.albedo_color=Color("c7a365") if kind=="seed" else Color("8ac8d1") if kind=="water" else Color("88a95d");material.roughness=.8
  for i in count:
   var node =MeshInstance3D.new();var mesh =SphereMesh.new();mesh.radius=.025 if kind=="seed" else .034;mesh.height=mesh.radius*1.5;mesh.radial_segments=7;mesh.rings=3;node.mesh=mesh;node.material_override=material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node)
   var offset =Vector3(rng.randf_range(-.65,.65),rng.randf_range(.5,.9),rng.randf_range(-.65,.65));node.position=centre+offset
   effects.append({"node":node,"start":node.position,"age":-i*.012,"life":.58,"kind":"drop","origin":centre,"velocity":Vector3(rng.randf_range(-.12,.12),-1.1,rng.randf_range(-.12,.12))})
 if kind in ["seed","water","pluck"] and not Farm.muted:
  audio.stream=load("res://assets/audio/"+{"seed":"plant_soft","water":"water_soft","pluck":"harvest_soft"}[kind]+".wav");audio.pitch_scale=rng.randf_range(.97,1.04);audio.play()

func _process(delta: float) -> void:
 if audio:
  audio.stream_paused=Farm.paused
  if Farm.muted:audio.stop()
 if Farm.paused:return
 for i in range(effects.size()-1,-1,-1):
  var e: Dictionary=effects[i];e["age"]+=delta
  var t: float=e["age"];var node: Node3D=e["node"]
  node.visible=t>=0.
  if t<0.:continue
  if t>=float(e["life"]):node.queue_free();effects.remove_at(i);continue
  if e["kind"]=="crop":
   # The multimesh contains world coordinates; translate it upward without
   # scaling around the world origin and dragging the plants across the map.
   node.position.y=sin(t/.46*PI*.55)*.62
   for child in node.get_children():child.transparency=smoothstep(.20,.46,t)
  else:
   node.position=e["start"]+e["velocity"]*t+Vector3(0,-2.8*t*t,0)
   var ground =float(e["origin"].y)
   if node.position.y<ground:
    node.position.y=ground
    node.scale=Vector3.ONE*(1.-smoothstep(.34,.58,t))
