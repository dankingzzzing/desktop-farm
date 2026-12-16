extends SceneTree

# Controlled time/weather/standing points; real actors, input, HUD and slot.
var game: Node3D
var field: Node3D
var farm: Node
var book: Control
var camera: Camera3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(75.).timeout.connect(func():quit(91))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("SCENERY ",ok," ",label)

func press(code: Key) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 root.push_input(event,true)
 event.pressed=false
 root.push_input(event,true)

func stand(p: Vector2) -> void:
 field.position=Vector3(p.x,field.floor_height(p),p.y)
 field.velocity=Vector2.ZERO
 field._follow_y=field.position.y
 game._camera_target=field.position+Vector3.UP*.52
 game._update_camera()

func aim(point: Vector3) -> void:
 var ray:=camera.global_position.direction_to(point)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()

func season(minute: int,weather: String) -> void:
 farm.minute=float(minute)
 farm.weather=weather
 game.hud.refresh()
 game.world.tick(0.)
 game.decorating._process(0.)

func frame_swarm(swarm: MultiMeshInstance3D,key: String) -> int:
 var m:=swarm.multimesh
 var n:=m.visible_instance_count if m.visible_instance_count>=0 else m.instance_count
 var grove: Node3D=game.world.details.woodland
 if DisplayServer.get_name()!="headless":
  var same:=true
  for i in n:
   var at: Vector3=grove.fly_points[i] if key=="glow" else swarm.subjects[i].position
   var seed_value: float=grove.fly_seeds[i] if key=="glow" else swarm.subjects[i].phase/TAU
   var color:=m.get_instance_custom_data(i)
   if m.get_instance_transform(i).origin.distance_to(at)>.001 or absf((color.r if key=="glow" else color.g)-seed_value)>.001:same=false
  check(same,"rendered "+key+" matches all "+str(n)+" observed positions and colours")
 for i in n:
  var point:=swarm.to_global(grove.fly_points[i] if key=="glow" else swarm.subjects[i].position)
  for j in 8:
   var p:=Vector2(point.x,point.z)+Vector2.from_angle(j*PI/4.)*(.96 if key=="wings" else 1.8)
   if not field._clear(p,p):continue
   stand(p)
   aim(point)
   if book._find(field).get("scene")==key:
    print("FOUND ",key," ",i," ",p," ",point)
    return i
 return -1

func snap(label: String) -> void:
 if DisplayServer.get_name()=="headless":return
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,"render "+label)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 print("SCENERY_PID ",OS.get_process_id())
 farm.minute=780.
 farm.weather="sun"
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"main scene")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control
 book=game.hud.field_ui._sketches
 camera=game.world.camera
 if DisplayServer.get_name()!="headless":
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1440,900)
 for i in 8:await process_frame
 game.set_process(false)
 game.decorating.set_process(false)
 var prior: Array=[]
 for species in book.VERSES:
  for habit in book.VERSES[species]:
   prior.append({"species":species,"habit":habit,"day":1,"minute":410+prior.size(),"rain":false})
 farm.progress_data[book.SAVE_KEY]=prior
 var balance: int=farm.coins
 var goods: Dictionary=farm.inventory.duplicate(true)
 var xp: int=farm.progress_data.xp
 press(KEY_C)
 check(field.first_person.active,"C first person")
 season(780,"sun")
 var wings: MultiMeshInstance3D=game.decorating.wings
 var id:=frame_swarm(wings,"wings")
 check(id>=0,"native free butterfly in walking view")
 if id>=0:
  var butterfly:=wings.to_global(wings.subjects[id].position)
  var expected_color: bool=wings.subjects[id].phase/TAU<.43
  var size:=wings.multimesh.visible_instance_count
  wings.multimesh.visible_instance_count=0
  check(book.Sights.look(field).is_empty(),"unrendered butterfly slots cannot be drawn")
  wings.multimesh.visible_instance_count=size
  wings.hide()
  check(book.Sights.look(field).is_empty(),"hidden swarm")
  wings.show()
  var centre:=field.position.lerp(butterfly,.5)
  field._add_solid(Rect2(Vector2(centre.x,centre.z)-Vector2.ONE*.10,Vector2(.2,.2)))
  check(book.Sights.look(field).is_empty(),"blocked by actual solid")
  field.solids.pop_back()
  var deer: Dictionary=game.world.details.wildlife.animals[0]
  var old: Vector3=deer.node.global_position
  # Only the target priority check puts an animal at an artificial offset.
  deer.node.global_position=butterfly+camera.global_basis.x*.14-Vector3.UP*deer.height*.5
  wings.hide()
  check(book._find(field).get("species")=="deer_forest","edge animal would be eligible")
  wings.show()
  check(book._find(field).get("scene")=="wings","explicit aim wins over off-axis animal")
  deer.node.global_position=butterfly-Vector3.UP*deer.height*.5
  check(book._find(field).get("species")=="deer_forest","overlapping centre retains animal preference")
  press(KEY_C)
  stand(Vector2(field.position.x,field.position.z))
  check(book._find(field).get("species")=="deer_forest","animal priority overhead")
  deer.node.global_position=old
  press(KEY_C)
  aim(butterfly)
  await snap("flower")
  press(KEY_N)
  var leaf: Dictionary=farm.progress_data[book.SAVE_KEY][-1]
  check(leaf.get("scene")=="wings" and leaf.get("blue")==expected_color,"actual wing colour kept")
  season(792,"sun")
  press(KEY_N)
  check(farm.progress_data[book.SAVE_KEY][-1]==leaf,"no replacing first observation")
 var pier: Node3D=game.world.lake_harbor
 var deck: Vector3=pier.board_point()
 stand(Vector2(deck.x,deck.z))
 var seats: MeshInstance3D=pier.boat.get_node("CarvedSeats")
 var centre:=seats.to_global(seats.get_aabb().get_center())
 aim(centre)
 check(book.Sights.look(field).is_empty(),"no rain scene on a clear day")
 season(823,"rain")
 check(book._find(field).get("scene")=="boat","rainy harbour seats actually in view")
 seats.hide()
 check(book.Sights.look(field).is_empty(),"hidden boat is not a subject")
 seats.show()
 aim(2.*camera.position-centre)
 check(book.Sights.look(field).is_empty(),"no sketch behind camera")
 aim(centre)
 var before: Array=farm.progress_data[book.SAVE_KEY].duplicate(true)
 game.hud.help_panel.show()
 press(KEY_N)
 game.hud.close_modals()
 check(farm.progress_data[book.SAVE_KEY]==before,"modal blocks scenery notes")
 var path: String=farm.save_dir
 var blocked:=path.path_join("file")
 FileAccess.open(blocked,FileAccess.WRITE).close()
 farm.save_dir=blocked
 press(KEY_N)
 farm.save_dir=path
 check(farm.progress_data[book.SAVE_KEY]==before and "没有保存" in game.hud.toast_label.text,"failed append to full wildlife journal rolls back")
 # Opening the help modal can already release C. Restore a controlled
 # third-person framing rather than toggling into the wrong camera.
 if field.first_person.active:press(KEY_C)
 game._camera_yaw=0.
 game._camera_pitch=42.
 stand(Vector2(deck.x,deck.z))
 check(not field.first_person.active and book._find(field).get("scene")=="boat","third-person harbour sketch")
 press(KEY_N)
 check(farm.progress_data[book.SAVE_KEY][-1].get("scene")=="boat","N records boat")
 press(KEY_C)
 season(1170,"sun")
 var flies: MultiMeshInstance3D=game.world.details.woodland.fireflies
 check(frame_swarm(flies,"glow")>=0,"19:30 lit insects count before night cutoff")
 var light: float=flies.material_override.get_shader_parameter("night_amount")
 flies.material_override.set_shader_parameter("night_amount",0.)
 check(book.Sights.look(field).is_empty(),"dark shader slots cannot be drawn")
 flies.material_override.set_shader_parameter("night_amount",light)
 farm.weather="rain"
 check(book.Sights.look(field).is_empty(),"rain suppresses stale glow")
 farm.weather="sun"
 press(KEY_N)
 check(farm.progress_data[book.SAVE_KEY][-1].get("scene")=="glow","N records glow")
 var album: Array=farm.progress_data[book.SAVE_KEY].duplicate(true)
 check(farm.coins==balance and farm.inventory==goods and farm.progress_data.xp==xp,"no economy effects")
 check(album.size()==19 and album.slice(0,16)==prior and book._valid_entries(album),"all original habits and three scenes")
 check(not book._valid_entries([album[-1],album[-1]]) and not book._valid_entries([{"scene":"wings","minute":505,"day":1,"rain":false}]) and not book._valid_entries([prior[0].merged({"scene":"glow"})]),"duplicates and mismatched records refused")
 farm.progress_data.erase(book.SAVE_KEY)
 check(farm.load_game(false,false) and farm.progress_data[book.SAVE_KEY]==JSON.parse_string(JSON.stringify(album)),"same ordered album after disk reload")
 season(630,"sun")
 press(KEY_F4)
 game.hud.field_ui._sketch_tab.pressed.emit()
 check(book.is_visible_in_tree() and not field.first_person.active and "19:30" in book._stamp.text,"F4 restores stamped dusk rather than live time")
 for i in 3:
  book._sheets.get_child(i).pressed.emit()
  var page: Dictionary=book._picture._note
  check(page.has("scene") and book._heading.text==book.Sights.LEAVES[page.scene][1],"record and illustrated page agree")
  await snap(str(page.get("scene","other"))+"-page")
  if i==2 and DisplayServer.get_name()!="headless":
   root.size=Vector2i(900,600)
   await snap("small")
  for j in 3:await process_frame
  var panel: Control=game.hud.field_ui.book_panel
  var rect:=Rect2(panel.get_global_transform_with_canvas().origin,panel.size*game.hud.root.scale)
  check(root.get_visible_rect().grow(1.).encloses(rect),"album fits viewport "+str(root.size))
 book._sheets.get_child(-1).pressed.emit()
 check("林鹿" in book._stamp.text,"first animal leaf still readable")
 print("FIELD_SCENERY ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
