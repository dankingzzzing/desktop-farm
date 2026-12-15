extends SceneTree

var game: Node3D
var farm: Node
var field: Node3D
var wings: MultiMeshInstance3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(82.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error("WINGS "+label)

func _key(code: Key) -> void:
 var key:=InputEventKey.new()
 key.keycode=code
 key.pressed=true
 game._input(key)

func _point(near: Vector2) -> Vector2:
 for i in 10:
  for j in 8:
   var p: Vector2=(near+Vector2.RIGHT.rotated(j*PI/4.)*i*.5).snapped(Vector2.ONE*.125)
   if farm.journey.placement_reason("flowers",p)=="" and field._clear(p,p) and field._clear(p+Vector2.DOWN,p+Vector2.DOWN):return p
 return Vector2.INF

func _advance(frames: int) -> void:
 for i in frames:game.decorating._process(1./60.)

func _shot(label: String) -> void:
 var dest:=OS.get_environment("MEADOW_SHOTS")
 if dest=="" or DisplayServer.get_name()=="headless":return
 # Sample this draw, not a paused frame (which exits first-person).
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 check(frame!=null and frame.save_jpg(dest.path_join(label+".jpg"),.96)==OK,"capture "+label)
 check(field.first_person.active and game.world.camera.fov==63.,"capture retains the walk camera")


func _run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 farm.minute=920.
 farm.weather="sun"
 farm.coins=1000
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 if DisplayServer.get_name()!="headless":
  # Let initial window focus notifications settle before C in a hidden run.
  for i in 8:await process_frame
 field=game.field_control
 wings=game.decorating.wings
 if not is_instance_valid(wings):
  quit(4)
  return
 game._update_camera()
 _advance(2)
 print("WINGS_PID ",OS.get_process_id()," meadow=",wings.meadow.size()," visible=",wings.multimesh.visible_instance_count)
 check(wings.is_visible_in_tree() and wings.multimesh.visible_instance_count>0,"day visitors under the production scene")
 check(wings.multimesh.mesh.get_surface_count()==1 and wings.multimesh.instance_count<=16,"one shared opaque silhouette with capped slots")
 check(wings.planted.is_empty(),"no unowned visits")
 var base:=wings.multimesh.visible_instance_count
 var garden: Node3D=game.world.decoration_nodes.garden
 check(not garden.visible,"unowned garden hidden")
 garden.show()
 _advance(1)
 check(wings.multimesh.visible_instance_count>base,"border only visits visible flowerbeds")
 garden.hide()
 _advance(1)
 check(wings.multimesh.visible_instance_count==base,"no visitor remains after hiding the border")
 var a:=_point(Vector2(-1.9,7.65))
 var b:=_point(Vector2(5.8,5.2))
 print("WINGS_PLACEMENT ",a," ",b)
 if not a.is_finite() or not b.is_finite():
  quit(3)
  return
 _key(KEY_G)
 _advance(1)
 check(game.building_editor.active and not wings.visible,"yard plans and previews do not spawn a visit")
 var studio: PanelContainer=game.building_editor.yard
 studio.switch(1)
 studio.choose("flowers")
 studio.focus(a,7.)
 studio._preview(a)
 check(studio.ghost!=null and wings.planted.is_empty(),"ghost flower ignored")
 var coins: int=farm.coins
 check(farm.journey.place("flowers",a,.36),"plant real flowers")
 game.building_editor.close()
 game._update_camera()
 _advance(1)
 check(wings.planted.size()==1 and wings.visible,"first bouquet attracts one visit")
 var id: int=farm.progress_data.decor[0].id
 var visitor=wings.planted[0]
 var host: Node3D=game.decorating.nodes[id]
 check(visitor.plant==host,"saved decor node not ghost")
 check(farm.journey.place("flowers",b,.92,id),"move and rotate the actual flower bunch")
 _advance(1)
 print("WINGS_MOVE ",host.position," visitor ",visitor.position," eye ",game.world.camera.position)
 check(wings.planted.size()==1 and wings.planted[0]==visitor and visitor.position.distance_to(host.position)<.89,"no duplicate or orphan after moving")
 check(farm.journey.place("flowers",a,0.,id),"return to original planting")
 _key(KEY_C)
 check(field.first_person.active,"first-person view available")
 var flower: Vector3=host.transform*visitor.bloom
 var p:=Vector2(flower.x,flower.z)+Vector2(0.,1.32)
 field.position=game.world.walk_position(p)
 field.velocity=Vector2.ZERO
 game._camera_yaw=0.
 field.first_person.pitch=20.
 field.step(Vector2.ZERO,.02)
 game._update_camera()
 _advance(160)
 check(is_zero_approx(visitor.lift),"a still observer is no threat")
 for i in 540:
  if visitor.position.distance_to(flower)<.012 and visitor.flap<.65:break
  _advance(1)
 check(visitor.position.distance_to(flower)<.012,"feeding on the actual blossom")
 game.hud.root.hide()
 game.set_process(false)
 game.decorating.set_process(false)
 await _shot("rest")
 for i in 23:
  field.step(Vector2(0.,1.),1./60.)
  _advance(1)
 check(visitor.lift>.5 and visitor.position.y>flower.y+.34,"walking nearby causes a real take-off")
 check(visitor.position.z<flower.z,"flight is away from the walker")
 field.first_person.pitch=-9.
 game._update_camera()
 await _shot("flight")
 game.set_process(true)
 game.decorating.set_process(true)
 var frozen: Vector3=visitor.position
 var angle: float=visitor.flap
 farm.paused=true
 _advance(40)
 check(visitor.position==frozen and visitor.flap==angle,"pause freezes flight and wing pose")
 game.toggle_desktop()
 _advance(2)
 check(not wings.visible and game.desktop_mode,"desktop transparent border stays clear even on pause")
 game.toggle_desktop()
 farm.paused=false
 _advance(320)
 check(wings.visible and is_zero_approx(visitor.lift),"undisturbed butterflies settle again")
 farm.weather="rain"
 _advance(1)
 check(not wings.visible,"rain")
 farm.weather="sun"
 farm.minute=1300.
 _advance(1)
 check(not wings.visible,"night")
 farm.minute=660.
 _advance(2)
 check(farm.journey.remove_decor(id),"return flowers")
 _advance(2)
 check(wings.planted.is_empty() and farm.coins==coins,"no synthetic reward, refund or orphan")
 print("MEADOW_WINGS ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
