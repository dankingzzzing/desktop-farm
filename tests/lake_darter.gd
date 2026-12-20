extends SceneTree

const Wilds=preload("res://scripts/wilds_terrain.gd")
var game: Node3D
var farm: Node
var field: Node3D
var dock: Node3D
var bug: MeshInstance3D
var checks:=0
var failures:=0
var sheet: Image
var page:=0

func _initialize() -> void:
 create_timer(80.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:return
 failures+=1
 push_error("DARTER "+label)

func _key(code: Key) -> void:
 var key:=InputEventKey.new()
 key.keycode=code
 key.pressed=true
 game._input(key)

func _advance(n: int) -> void:
 for i in n:game.decorating._process(1./60.)

func _shot(label: String) -> void:
 var dest:=OS.get_environment("DARTER_SHOTS")
 if dest=="" or DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 print("DARTER_SHOT ",label," ",frame.get_size()," ",game.world.camera.unproject_position(bug.global_position))
 check(frame!=null and frame.save_png(dest.path_join(label+".png"))==OK,"capture "+label)
 if not sheet:sheet=Image.create(frame.get_width()*2,frame.get_height()*2,false,frame.get_format())
 sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(page%2,page>>1)*frame.get_size())
 page+=1
 if page==4:check(sheet.save_png(dest.path_join("北湖晴蜓.png"))==OK,"native storyboard")

func _run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 print("DARTER_PID ",OS.get_process_id())
 farm.minute=632.
 farm.weather="sun"
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 if DisplayServer.get_name()!="headless":
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1440,900)
  for i in 8:await process_frame
 game.set_process(false)
 game.decorating.set_process(false)
 field=game.field_control
 dock=game.world.lake_harbor
 bug=game.decorating.darter
 var before: int=farm.coins
 var cap: Vector3=dock.darter_roost
 var side:=signf(cap.x)
 check(cap.x*dock.berth_side<0. and cap.z>5.5 and absf(cap.y-dock.pier_level-.468)<.001,"anchor on last open post")
 check(bug.mesh.get_surface_count()==1 and bug.get_child_count()==0,"one non-pickable surface")
 var faces:=bug.mesh.get_faces()
 var degens:=0
 for i in range(0,faces.size(),3):
  if (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length()<.0000001:degens+=1
 print("DARTER_MESH ",faces.size()/3," degenerate=",degens," cap=",cap," home=",dock.home)
 check(degens==0 and faces.size()<2400,"bounded mesh and no degenerate facets")
 game._update_camera()
 _advance(2)
 check(not bug.visible,"out of range from farmhouse")
 field.position=dock.to_global(Vector3(side*.535,dock.pier_level,5.30))
 field.velocity=Vector2.ZERO
 field.step(Vector2.ZERO,.02)
 _key(KEY_C)
 check(field.first_person.active,"C walks at deck level")
 var eye: Vector3=field.position+Vector3.UP*field.first_person.EYE_HEIGHT
 var face:=dock.to_global(Vector3(side*1.35,3.31,6.44))-eye
 game._camera_yaw=rad_to_deg(atan2(-face.x,-face.z))
 field.first_person.pitch=23.
 game._update_camera()
 game.hud.root.hide()
 _advance(3)
 check(bug.is_visible_in_tree() and bug.position.distance_to(cap+Vector3.UP*.023)<.001,"feet on cap")
 check(field.first_person.active and game.world.camera.global_position.distance_to(eye)<.0001 and game.world.camera.fov==63.,"walk camera unchanged")
 await _shot("1-rest")
 var touches:=0
 var worst:=0.
 var nearest:=INF
 for i in 890:
  var ring: Vector4=bug.ring
  var previous:=bug.global_position
  game.world.tick(1./60.)
  _advance(1)
  worst=maxf(worst,previous.distance_to(bug.global_position))
  if bug.position.y<cap.y:
   nearest=minf(nearest,Vector2(bug.position.x-cap.x,bug.position.z-cap.z).length())
  if bug.ring.w>0. and ring.w<=0.:
   touches+=1
   var at:=Vector2(bug.ring.x,bug.ring.y)
   var tip:=bug.to_global(Vector3.FORWARD*bug.TAIL)
   check(Vector2(tip.x,tip.z).distance_to(at)<.008 and absf(tip.y-Wilds.level(at))<.01,"tail lands on water, not the chest")
   check(Wilds.signed_shore(at)<-1. and not is_finite(dock.deck_height(at)) and at.distance_to(dock.home)>2.4,"deep open water away from boat")
   check(game.world.lake_water_material.get_shader_parameter("darter_ring")==bug.ring,"visible lake receives exact touch")
   var sway: Vector4=bug.paint.get_shader_parameter("surface_tip")
   check(Vector2(sway.x,sway.y).distance_to(at)<.001 and is_equal_approx(sway.z,game.world._clock) and sway.w>.99,"skimmer and wave share the same phase")
   print("DARTER_CONTACT ",touches," ",at," tip=",tip," pitch=",field.first_person.pitch)
   if touches==1:
    var pose: Transform3D=bug.transform
    var painted: Vector4=bug.ring
    var wing: Vector2=bug.paint.get_shader_parameter("fold")
    farm.paused=true
    _advance(100)
    check(bug.transform==pose and bug.ring==painted and bug.paint.get_shader_parameter("fold")==wing,"pause holds the whole pose")
    farm.paused=false
    await _shot("2-touch")
  if ring.w>0. and ring.z<.30 and bug.ring.z>=.30 and touches==1:await _shot("3-ripple")
 print("DARTER_ROUTE ",touches," max_step=",worst," nearest=",nearest)
 check(touches==2 and bug.ring.w==0.,"two touches and rings expire")
 check(worst<.095 and nearest>.2,"no teleportation or cutting through timber")
 check(bug.position.distance_to(cap+Vector3.UP*.023)<.001,"returns to same cap")
 game._camera_yaw+=19.
 game._update_camera()
 _advance(5)
 check(bug.lift==0.,"looking around does not startle")
 game._camera_yaw=rad_to_deg(atan2(-face.x,-face.z))
 for i in 9:
  field.step(Vector2(0.,1.),1./60.)
  _advance(1)
 check(bug.lift>.5 and bug.position.y>cap.y+.20 and absf(bug.position.x)>absf(cap.x),"step prompts a flight out, not into the walker")
 _key(KEY_C)
 game._camera_pitch=34.
 game._camera_size=3.4
 game._camera_target=field.position+Vector3.UP*.52
 game._update_camera()
 _advance(2)
 check(not field.first_person.active and bug.visible,"visible from third person")
 await _shot("4-startle")
 field.position=dock.board_point()
 field.velocity=Vector2.ZERO
 field.step(Vector2.ZERO,.02)
 _key(KEY_E)
 _advance(15)
 check(dock.field==field and bug.lift>.99,"board interaction unaffected and the oars clear")
 _advance(500)
 check(bug.lift>.99 and bug.ring.w==0.,"no false water contact during boat alarm")
 var ahead: Vector2=dock.home+dock.inward*3.4
 dock.boat.position.x=ahead.x
 dock.boat.position.z=ahead.y
 dock.float_during_fishing(.01)
 _key(KEY_E)
 _advance(1)
 check(game.fishing.stage==game.fishing.Stage.PREP and not bug.visible,"boat fishing view clear")
 game.fishing.stop()
 dock.disembark(true)
 game._update_camera()
 _advance(170)
 check(bug.visible and bug.lift==0.,"returns when the boat is back")
 farm.weather="rain"
 _advance(1)
 check(not bug.visible and bug.ring.w==0.,"rain clears all marks")
 farm.weather="sun"
 farm.minute=1320.
 _advance(1)
 check(not bug.visible,"after dark")
 farm.minute=612.
 _advance(1)
 check(bug.visible,"returns with daylight")
 game.toggle_desktop()
 _advance(1)
 check(not bug.is_visible_in_tree() and not bug.visible and bug.ring.w==0.,"F8 has no floating visitor")
 game.toggle_desktop()
 check(farm.coins==before,"no rewards")
 print("LAKE_DARTER ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
