extends "res://tests/farm_immersion_integration.gd"

# Real main scene and viewport input. Supply -- --test --save-dir=<fresh directory>
# with the original launcher. --clearance-stills additionally captures native frames.
const Layout=preload("res://scripts/ranch_layout.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const DETAILS:=["NorthLaneMeadow","EastFieldMeadow","LakeMargins"]
var accents: Array[MeshInstance3D]=[]
var triangles:=TriangleMesh.new()

func _index_details() -> bool:
 var faces:=PackedVector3Array()
 for label in DETAILS:
  var mesh:=game.world.find_child(label,true,false) as MeshInstance3D
  if not check(mesh!=null and mesh.mesh!=null and mesh.is_visible_in_tree(),"visible relief: "+label):return false
  accents.append(mesh)
  faces.append_array(mesh.global_transform*mesh.mesh.get_faces())
 return check(triangles.create_from_faces(faces),"indexed world-space triangles: "+str(floori(faces.size()/3.)))

func _roads() -> void:
 # Probe the walking centre and both shoulders at one avatar radius.
 # Keep low leaves below a step; the body and eye lines must stay open.
 var paths:=Layout.road_sections().map(func(row):return row[0])
 paths.append_array(Layout.OUTPOST_PATHS)
 paths.append(Wilds.harbor_route())
 var rays:=0
 for path in paths:
  for i in range(1,path.size()):
   var start: Vector2=path[i-1]
   var end: Vector2=path[i]
   var side: Vector2=start.direction_to(end).orthogonal()*field.RADIUS
   var steps:=ceili(start.distance_to(end)/.4)
   for offset in [Vector2.ZERO,-side,side]:
    var a: Vector3=game.world.walk_position(start+offset)
    for j in range(1,steps+1):
     var b: Vector3=game.world.walk_position(start.lerp(end,float(j)/steps)+offset)
     for h in [field.STEP_HEIGHT+.02,field.first_person.EYE_HEIGHT]:
      var hit:=triangles.intersect_segment(a+Vector3.UP*h,b+Vector3.UP*h)
      if not hit.is_empty():
       check(false,"new relief crosses lane at "+str(hit.position))
       return
      rays+=1
     a=b
 check(rays>0,"unobstructed road segments: "+str(rays))

func _sight(at: Vector3,target: Vector3,kind: String) -> void:
 stand(at)
 aim(target)
 check(field._interactable.get("kind")==kind and triangles.intersect_segment(camera.global_position,target).is_empty(),"clear sight & actual reticle: "+kind+" at "+str(at))

func _still(label: String) -> void:
 if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--clearance-stills"):return
 await settle(3)
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,"view: "+label)

func _views() -> void:
 tap(KEY_C)
 check(field.first_person.active,"enter sightline survey")
 var gate: Dictionary=game.world.gates.entries.filter(func(e):return e.zone=="farm")[0]
 _sight(Vector3(7.96,0.,gate.centre.z),gate.centre,"gate")
 check(not fish.spots.is_empty(),"fishing bank targets found")
 for spot in fish.spots:_sight(spot.stand,spot.water,"fish")
 var forward:=Vector3(harbor.inward.x,0.,harbor.inward.y)
 _sight(harbor.board_point()-forward*.74,harbor.boat.global_position+Vector3.UP*.23,"boat")
 await _still("pier")
 for view in [["north",Vector2(-2.28,-12.),Vector2(-3.6,-16.)],["east",Vector2(17.,0.),Vector2(17.,-6.)]]:
  stand(game.world.walk_position(view[1]))
  var target: Vector3=game.world.walk_position(view[2])+Vector3.UP*.61
  aim(target)
  check(field.first_person.active and triangles.intersect_segment(camera.global_position,target).is_empty(),"open walking view: "+view[0])
  await _still(view[0])
 tap(KEY_ESCAPE)

func _presets() -> void:
 var world: Node3D=game.world
 var initial: int=farm.frame_limit
 # The headless display can report a minimized window, which requests 10 fps.
 var dummy_minimized:=DisplayServer.get_name()=="headless" and root.mode==Window.MODE_MINIMIZED
 for cap in farm.FRAME_LIMITS:
  hud._set_frame_limit(cap)
  await settle(2)
  var expected: int=10 if dummy_minimized else cap
  check(farm.frame_limit==cap and Engine.max_fps==expected,"frame cap requested %d, applied %d, mode %d"%[cap,Engine.max_fps,root.mode])
 hud._set_frame_limit(initial)
 check(not world.grass_chunks.is_empty(),"grass batches present")
 for level in [0,1]:
  farm.quality=level
  game._apply_quality()
  await settle(4)
  var full: bool=level==1
  var densities:=true
  for chunk in world.grass_chunks:
   var mm: MultiMesh=chunk.multimesh
   if mm.visible_instance_count!=(-1 if full else int(mm.instance_count*.6)):densities=false
  check(densities and world.sun.shadow_enabled==full and world.environment.ssao_enabled==full,"grass density, shadows and SSAO: "+str(level))
  if DisplayServer.get_name()!="headless":
   var msaa:=Viewport.MSAA_DISABLED if full else Viewport.MSAA_2X
   check(root.use_taa==full and root.msaa_3d==msaa and is_equal_approx(root.scaling_3d_scale,1.),"native window AA and resolution: "+str(level))
 tap(KEY_F8)
 await settle(10)
 check(game.desktop_mode and root.transparent_bg and accents.all(func(n):return not n.is_visible_in_tree()),"no off-island accents on transparent desktop")
 tap(KEY_F7)
 await settle(10)
 check(field.active and mobile_again() and not root.transparent_bg and accents.all(func(n):return n.is_visible_in_tree()),"field restores the three detail layers and avatar")

func _relocate() -> void:
 # Use F9 and an actual placement, not a direct write to the offsets dictionary.
 var buildings: RefCounted=game.world.buildings
 var editor: CanvasLayer=game.building_editor
 var material: ShaderMaterial=game.world.details.margin_material
 var gate: Dictionary=game.world.gates.entries.filter(func(e):return e.zone=="farm")[0]
 var original: Vector3=gate.centre
 tap(KEY_F9)
 if not check(editor.active,"F9 opens editor"):return
 editor._locate(1)
 if not check(editor.selected=="farm","select garden blueprint"):return
 tap(KEY_D)
 tap(KEY_ENTER)
 tap(KEY_F9)
 await settle()
 check(field.active and not editor.active and buildings.horizontal("farm")==Vector2(.5,0.),"F9 commits a half-step east")
 var rect: Rect2=buildings.translated_rect("farm",buildings.sites.farm.foundation_rect)
 var cut:=Vector4(rect.get_center().x,rect.get_center().y,rect.size.x*.5,rect.size.y*.5)
 var masks: Variant=material.get_shader_parameter("relocated_ground")
 check(material.get_shader_parameter("relocated_ground_count")==1 and masks!=null and masks[0].is_equal_approx(cut),"new meadow respects actual foundation after moving")
 check(is_equal_approx(gate.centre.x,original.x+.5),"gate moved with the garden")
 tap(KEY_C)
 _sight(Vector3(8.46,0.,gate.centre.z),gate.centre,"gate")
 tap(KEY_E)
 game.world.gates._process(.72)
 for i in 48:field.step(Vector2(0.,1.),1./60.)
 check(farm.gates.get("farm",false) and field.position.x>9.9,"walk through shifted gate")
 tap(KEY_ESCAPE)

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(s):return s.begins_with("--save-dir=") and s.length()>11) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and a fresh --save-dir.")
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900)
 farm.muted=true
 farm.minute=780.
 farm.weather="sun"
 if change_scene_to_file("res://scenes/main.tscn")!=OK:
  quit(3)
  return
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control
 hud=game.hud
 harbor=game.world.lake_harbor
 fish=game.fishing
 camera=game.world.camera
 await settle()
 if _index_details():
  _roads()
  await _still("start")
  await journey()
  await _views()
  await boat()
  await pond()
  await _presets()
  await _relocate()
 print("MEADOW_CLEARANCE ",checks-failures,"/",checks)
 quit(int(failures>0))
