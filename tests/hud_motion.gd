extends "res://tests/farm_ui_layers.gd"

# Real launch: --script res://tests/hud_motion.gd -- --test --save-dir=<fresh folder>
# Append --hud-review to save the two sizes' native flyout frames.
func _initialize() -> void:
 print("HUD_MOTION_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func _exercise(size: Vector2i) -> void:
 root.size=size
 await settle(8)
 var views: Control=hud.view_strip
 var ledger: Control=hud.management_scroll
 hud.show_toast("从三畦小田开荒。按 B 建房，按 G 布置庭院。")
 var triggers: Array[Control]=[hud.view_toggle,hud.management_toggle]
 var origin: Array[Rect2]=[bounds(triggers[0]),bounds(triggers[1])]
 for i in 10:
  click(triggers[i%2])
  var paper: Control=views if i%2==0 else ledger
  check(views.visible!=ledger.visible and paper.visible and paper.modulate.a>=.7,"readable immediately · "+str(i))
  await settle(1)
  check(paper.scale==Vector2.ONE and origin[0].is_equal_approx(bounds(triggers[0])) and origin[1].is_equal_approx(bounds(triggers[1])),"no movement of click areas · "+str(i))
 await create_timer(.18).timeout
 check(ledger.modulate.a==1. and bounds(hud.root).encloses(bounds(ledger)) and not hud.tutorial.visible,"ledger fits and finishes fade")
 for route in ["OpenHomesteadJournal","OpenBuildingEditor","OpenGardenStudio"]:
  var entry: Button=hud.management.get_node(route)
  check(bounds(entry).encloses(bounds(entry.get_node("KeyHint"))) and entry.size.x>=entry.get_combined_minimum_size().x,"side hint fits "+route)
 var zoom: float=game._camera_size
 mouse(bounds(ledger).get_center(),MOUSE_BUTTON_WHEEL_DOWN)
 check(game._camera_size==zoom,"scrolling a ledger does not zoom farm")
 check(not bounds(hud.toast).intersects(bounds(ledger)),"first day tip clear of ledger")
 await photo("ledger-"+str(size.x))
 hud.select_animal(farm.animals[0].id)
 hud.show_toast("今天照料的这批番茄和草莓已放入仓库，去镇上交货前记得留好晚上要做菜的食材。")
 await settle()
 check(not bounds(hud.toast).intersects(bounds(ledger)) and not bounds(hud.toast).intersects(bounds(hud.detail)) and bounds(hud.root).encloses(bounds(hud.toast)),"long receipt clear of both cards")
 hud.select_animal(-1)
 hud.toast_timer=0.
 hud.toast.hide()
 key(KEY_TAB)
 check(not hud.root.visible and not hud.navigation_open(),"hidden HUD never leaves a blocking menu")
 key(KEY_TAB)
 check(hud.root.visible and hud.tutorial.visible and not hud.navigation_open(),"restore dashboard without a dangling menu")
 click(triggers[1])
 key(KEY_C)
 check(game.field_control.first_person.active and not hud.navigation_open() and not hud.tutorial.visible,"C directly from ledger")
 key(KEY_ESCAPE)
 check(not game.field_control.first_person.active and not hud.navigation_open() and hud.tutorial.visible,"walk restores tools, not menus")
 click(triggers[0])
 await settle(4)
 check(bounds(hud.root).encloses(bounds(views)) and not bounds(views).intersects(bounds(game.fishing.ui.goal)),"camera strip in safe space")
 var options: Array[Button]=[]
 for child in views.get_children():
  if child is Button:
   options.append(child)
   check(bounds(child).encloses(bounds(child.get_node("KeyHint"))) and child.get_node("KeyHint").mouse_filter==Control.MOUSE_FILTER_IGNORE,"caption belongs to "+child.name)
 check(options.size()==7,"five views, field guide, watch")
 var strip: Rect2=bounds(views)
 var cursor:=InputEventMouseMotion.new()
 cursor.position=bounds(options[2]).get_center()
 root.push_input(cursor,true)
 await create_timer(.19).timeout
 check(views.modulate.a==1. and options[2].scale==Vector2.ONE and strip.is_equal_approx(bounds(views)),"hover and reveal keep geometry fixed")
 await photo("camera-"+str(size.x))
 click(options[2].get_node("KeyHint"))
 check(game._view_mode==2 and not game.field_control.active and not hud.navigation_open(),"click F3 key caption opens field view")
 click(triggers[1])
 key(KEY_F6)
 check(game._view_mode==4 and not hud.navigation_open() and hud.tutorial.visible,"F6 closes ledger in observation")
 click(triggers[0])
 mouse(root.get_visible_rect().size*.5)
 check(not hud.navigation_open() and not hud.modal_open(),"first click outside dismisses")
 click(triggers[0])
 await settle(1)
 click(options[5].get_node("KeyHint"))
 check(hud.field_ui.book_panel.visible and not hud.navigation_open(),"guide from key caption")
 key(KEY_ESCAPE)
 key(KEY_F7)
 await settle()
 check(game.field_control.active and not hud.modal_open() and not hud.navigation_open() and hud.tutorial.visible,"back on foot")

func run() -> void:
 farm=root.get_node("Farm")
 var dir: String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or not OS.get_cmdline_user_args().has("--save-dir="+dir) or not DirAccess.dir_exists_absolute(dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():
  push_error("Use --test and a fresh isolated --save-dir")
  quit(2)
  return
 review="--hud-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 if farm.animals.is_empty():farm.animals.append(farm.make_animal("cow"))
 if change_scene_to_file("res://scenes/main.tscn")!=OK:
  quit(3)
  return
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 for size in [Vector2i(900,600),Vector2i(1440,900)]:
  hud.toast_timer=0.
  hud.toast.hide()
  await _exercise(size)
 print("HUD_MOTION ",checks-failures,"/",checks)
 quit(int(failures>0))
