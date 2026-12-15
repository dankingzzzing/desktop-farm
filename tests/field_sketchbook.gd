extends SceneTree

const KEY:="valley_sketches"
var farm: Node
var game: Node3D
var field: Node3D
var ui: Node
var book: Control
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
 print("SKETCH_CHECK ",ok," ",label)

func press(code: Key,ctrl:=false,echo:=false) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.ctrl_pressed=ctrl
 event.pressed=true
 event.echo=echo
 root.push_input(event,true)
 event.pressed=false
 root.push_input(event,true)

func pages() -> Array:
 return farm.progress_data.get(KEY,[])

func stand(p: Vector2) -> void:
 field.position=Vector3(p.x,field.floor_height(p),p.y)
 field.velocity=Vector2.ZERO
 field._follow_y=field.position.y
 game._camera_target=field.position+Vector3.UP*.52
 game._update_camera()

func frame(animal: Dictionary) -> bool:
 var target: Vector3=animal.node.global_position+Vector3.UP*animal.get("height",.20)*.50
 var centre:=Vector2(target.x,target.z)
 for i in range(28):
  var bank:=centre+Vector2.from_angle(i*2.4)*(1.9+.11*i)
  if not field._clear(bank,Vector2.ZERO):continue
  stand(bank)
  var ray: Vector3=game.world.camera.global_position.direction_to(target)
  game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
  field.first_person.pitch=-rad_to_deg(asin(ray.y))
  game._update_camera()
  if book._find(field).get("species")==animal.get("type","turtle"):return true
 return false

func open_album() -> void:
 press(KEY_F4)
 ui._sketch_tab.pressed.emit()

func snap(label: String) -> void:
 for i in 4:await process_frame
 var rect:=Rect2(ui.book_panel.get_global_transform_with_canvas().origin,ui.book_panel.size*game.hud.root.scale)
 check(root.get_visible_rect().grow(1.).encloses(rect),"book in viewport: "+label)
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 var path: String=farm.save_dir.path_join(label+".png")
 check(root.get_texture().get_image().save_png(path)==OK,"native capture "+path)
 print("SKETCH_RENDER ",root.size," / ",rect)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Explicit --test --save-dir with an empty isolated slot required.")
  quit(2)
  return
 print("SKETCH_PID ",OS.get_process_id())
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"production main scene")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control
 ui=game.hud.field_ui
 book=ui._sketches
 if DisplayServer.get_name()!="headless":
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1440,900)
 for i in 4:await process_frame
 check(not farm.progress_data.has(KEY),"old farm has no sketch data")
 press(KEY_N)
 check(not farm.progress_data.has(KEY),"no remote capture at doorstep")
 press(KEY_TAB)
 open_album()
 check(book.is_visible_in_tree() and not ui.book_grid.is_visible_in_tree(),"hidden HUD cannot open an invisible modal")
 check(not farm.progress_data.has(KEY),"reading the blank book is read-only")
 await snap("blank")
 press(KEY_ESCAPE)
 press(KEY_C)
 check(field.first_person.active,"C enters walking view through viewport keys")
 var woods: Node3D=game.world.details.wildlife
 var deer: Dictionary=woods.animals[0]
 check(frame(deer),"actual wild deer can be framed from clear ground")
 var yaw: float=game._camera_yaw
 game._camera_yaw+=180.
 game._update_camera()
 press(KEY_N)
 check(pages().is_empty(),"no capture behind camera")
 game._camera_yaw=yaw
 game._update_camera()
 var old: Vector3=field.position
 var offset: Vector3=deer.node.global_position-old
 var blocker:=Rect2(Vector2(old.x,old.z)+Vector2(offset.x,offset.z)*.5-Vector2.ONE*.4,Vector2.ONE*.8)
 field._add_solid(blocker)
 press(KEY_N)
 field.solids.pop_back()
 check(pages().is_empty(),"no capture behind a custom solid")
 woods.hide()
 press(KEY_N)
 woods.show()
 check(pages().is_empty(),"hidden animals cannot be drawn")
 press(KEY_N,true)
 press(KEY_N,false,true)
 check(pages().is_empty(),"Ctrl+N and key repeat do nothing")
 for edit in [LineEdit.new(),TextEdit.new()]:
  game.hud.root.add_child(edit)
  edit.grab_focus()
  press(KEY_N)
  check(pages().is_empty(),"no capture while editing "+edit.get_class())
  edit.release_focus()
  edit.free()
 press(KEY_TAB)
 press(KEY_N)
 check(pages().is_empty(),"no capture with hidden HUD")
 press(KEY_TAB)
 game.hud.help_panel.show()
 press(KEY_N)
 game.hud.close_modals()
 check(pages().is_empty(),"modal blocks capture")
 press(KEY_P)
 press(KEY_N)
 check(farm.paused and pages().is_empty(),"pause blocks capture")
 press(KEY_P)
 press(KEY_F7)
 press(KEY_N)
 check(not field.active and pages().is_empty(),"panorama blocks capture")
 press(KEY_F7)
 if not field.first_person.active:press(KEY_C)
 frame(deer)
 farm.lots.add("carrot",4,{"stars":3})
 var money: int=farm.coins
 var stocks: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var xp: int=farm.progress_data.xp
 var save: String=farm.save_dir
 var blocked:=save.path_join("not_a_directory")
 var dummy:=FileAccess.open(blocked,FileAccess.WRITE)
 dummy.close()
 farm.save_dir=blocked
 press(KEY_N)
 farm.save_dir=save
 check(not farm.progress_data.has(KEY) and "没有保存" in game.hud.toast_label.text,"failed write removes even the new key")
 check(farm.coins==money and farm.inventory==stocks and farm.inventory_lots==lots and xp==farm.progress_data.xp,"failed note preserves balances and lot metadata")
 press(KEY_N)
 check(pages().size()==1 and pages()[0].species=="deer_forest","live deer enters album through N")
 if pages().is_empty():quit(9);return
 var first: Array=pages().duplicate(true)
 farm.minute+=15.
 press(KEY_N)
 check(pages()==first,"repeat never overwrites a first sighting")
 press(KEY_F4)
 check(not field.first_person.active and not game.hud.toast.visible,"F4 leaves walking view without toast over the album")
 ui._sketch_tab.pressed.emit()
 check("林鹿" in book._stamp.text,"latest real sketch in F4")
 await snap("first")
 press(KEY_ESCAPE)
 check(not field.first_person.active,"third person restored")
 var found:=false
 for a in woods.animals:
  var pose: Vector3=a.node.global_position
  stand(Vector2(pose.x,pose.z)+Vector2(0.,1.65))
  game._camera_yaw=0.
  game._update_camera()
  if book._find(field).get("species")=="horse":
   press(KEY_N)
   found=true
   break
 check(found and pages().size()==2,"third person chooses nearby onscreen horse")
 press(KEY_C)
 var turtle: Dictionary=game.world.details.turtles.animals[0]
 check(frame(turtle),"pond turtle within view from reachable bank")
 press(KEY_N)
 check(pages().size()==3 and pages()[-1].species=="turtle","turtle recorded with its actual behaviour")
 check(frame(deer),"return to forest bank")
 # Set a deterministic second pose on the live actor; this is not a
 # claim that the naturally timed drinking interval happened during the test.
 deer.mode="drink"
 farm.minute=1075.
 press(KEY_N)
 check(pages().size()==4 and pages()[-1].habit=="drink","distinct activity gets a second page")
 check(farm.coins==money and farm.inventory==stocks and farm.inventory_lots==lots and xp==farm.progress_data.xp,"no payment, reward or inventory costs")
 var notes: Array=pages().duplicate(true)
 deer.mode="graze"
 farm.save_dir=blocked
 press(KEY_N)
 farm.save_dir=save
 check(pages()==notes,"failed append preserves all existing pages")
 farm.progress_data.erase(KEY)
 check(farm.load_game(false,false) and pages()==JSON.parse_string(JSON.stringify(notes)),"load restores exact diary from slot")
 open_album()
 check("饮水" in book._stamp.text and "17:55" in book._stamp.text,"saved time and habit, not a live caption")
 await snap("album")
 book._sheets.get_child(1).pressed.emit()
 check("溪龟" in book._stamp.text,"earlier page selectable")
 if DisplayServer.get_name()!="headless":root.size=Vector2i(900,600)
 await snap("turtle")
 ui.open_book("crops")
 check(ui.book_grid.is_visible_in_tree() and not book.visible and ui.book_detail.get_child_count()>2,"crop guide restored")
 ui.open_book("animals")
 check(ui.book_grid.is_visible_in_tree() and not book.visible and ui.book_detail.get_child_count()>2,"animal guide restored")
 # Exercise all leaves, including the scroll limit, with deterministic records.
 var atlas: Array=[]
 for species in book.VERSES:
  for habit in book.VERSES[species]:
   atlas.append({"species":species,"habit":habit,"day":atlas.size()+1,"minute":35 if habit=="rest" else 635,"rain":habit=="rest"})
 farm.progress_data[KEY]=atlas
 ui._sketch_tab.pressed.emit()
 check(book._sheets.get_child_count()==16 and book._valid_entries(atlas),"all four illustrated species and sixteen habits")
 for leaf in book._sheets.get_children():
  leaf.pressed.emit()
  if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 check(book._sheets.get_child(-1).button_pressed and "林鹿" in book._stamp.text,"oldest sketch remains readable")
 farm.progress_data[KEY]=notes
 var invalid: Array=[notes.front(),notes.front()]
 check(not book._valid_entries(invalid) and not book._valid_entries([{}]) and not book._valid_entries([123]),"malformed and duplicate entries rejected")
 print("VALLEY_SKETCHES ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
