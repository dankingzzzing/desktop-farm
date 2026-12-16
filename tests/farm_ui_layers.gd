extends SceneTree

# --script res://tests/farm_ui_layers.gd -- --test --save-dir=<empty folder>
var farm: Node
var game: Node3D
var hud: CanvasLayer
var checks:=0
var failures:=0
var review:=false

func _initialize() -> void:
 print("UI_LAYERS_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:print("UI_LAYERS_CHECK ",label)
 else:
  failures+=1
  push_error(label)

func bounds(control: Control) -> Rect2:
 var map:=control.get_global_transform_with_canvas()
 return Rect2(map*Vector2.ZERO,map*control.size-map*Vector2.ZERO)

func mouse(p: Vector2,index: MouseButton=MOUSE_BUTTON_LEFT) -> void:
 for down in [true,false]:
  var e:=InputEventMouseButton.new()
  e.position=p
  e.button_index=index
  e.pressed=down
  root.push_input(e,true)

func click(control: Control) -> void:
 mouse(bounds(control).get_center())

func key(code: Key) -> void:
 for down in [true,false]:
  var e:=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=down
  root.push_input(e,true)

func settle(frames:=7) -> void:
 for i in frames:await process_frame

func photo(label: String) -> void:
 if not review:return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,"native screenshot "+label)

func modal_isolated(panel: Control) -> bool:
 return panel.is_visible_in_tree() and not hud.dashboard.is_visible_in_tree() and not hud.view_strip.is_visible_in_tree() and not hud._watch_bar.is_visible_in_tree() and hud._modal_backdrop.visible

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Use --test and a new isolated --save-dir")
  quit(2)
  return
 review="--ui-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 var data: Dictionary=farm.make_animal("cow")
 farm.animals.append(data)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 await settle()
 hud.toast_timer=0.
 hud.toast.hide()
 check(hud.dashboard.visible and not hud.view_strip.visible and not hud.management_scroll.visible,"clean startup: no dropdown auto-open")
 var gear: Button=hud.side_tools.get_child(5)
 check(bounds(hud.root).encloses(bounds(gear)),"gear is accessible in the 900x600 layout")
 await photo("01-farm-default")
 click(hud.view_toggle)
 await settle()
 check(hud.view_strip.is_visible_in_tree() and not bounds(hud.view_toggle).intersects(bounds(hud.view_strip)),"view flyout has no overlap with its own trigger")
 check(not bounds(hud.management_toggle).intersects(bounds(hud.view_strip)),"visible view flyout clear of journal trigger")
 click(hud.management_toggle)
 await settle()
 check(hud.management_scroll.is_visible_in_tree() and not hud.view_strip.visible,"journal and camera menus are mutually exclusive")
 check(not bounds(hud.management_toggle).intersects(bounds(hud.management_scroll)) and bounds(hud.root).encloses(bounds(hud.management_scroll)),"journal menu fits within safe area")
 await photo("02-farm-journal-menu")
 var cow: Node3D=game.residents.get_node("Animal_%d"%int(data.id))
 game._select(cow)
 await settle()
 check(hud.detail.visible and hud.detail.is_visible_in_tree(),"selected animal has its companion card")
 click(gear)
 await settle(10)
 check(modal_isolated(hud.settings) and not hud.detail.is_visible_in_tree() and not hud.toast.visible and not hud.watching(),"settings hides whole background HUD, not a fake watch state")
 check(bounds(hud._modal_backdrop).size.distance_to(root.get_visible_rect().size)<2.,"scrim spans screen margins")
 var pos: Vector3=game._camera_target
 key(KEY_F2)
 key(KEY_F7)
 key(KEY_F9)
 mouse(Vector2(2.,2.),MOUSE_BUTTON_WHEEL_DOWN)
 await settle()
 check(hud.settings.visible and game._camera_target==pos and not game.building_editor.active,"world shortcuts and wheel don't alter the active modal")
 await photo("03-only-settings")
 mouse(Vector2(2.,2.))
 await settle()
 check(hud.dashboard.is_visible_in_tree() and not hud.settings.visible and not hud.modal_open() and hud.detail.is_visible_in_tree(),"outside click closes once and selected companion returns")
 check(not hud.view_strip.visible and not hud.management_scroll.visible,"dismissal does not reopen old dropdowns")
 hud.actions.open_rename(int(data.id))
 await settle()
 check(modal_isolated(hud.actions.dialog) and hud.actions.name_edit.has_focus() and not hud.detail.is_visible_in_tree(),"rename uses focused modal without duplicate card")
 key(KEY_ESCAPE)
 await settle()
 check(not hud.actions.dialog.visible and hud.detail.is_visible_in_tree(),"Esc dismisses focused text editor and restores card")
 key(KEY_TAB)
 await settle()
 check(not hud.root.visible,"Tab hides HUD")
 key(KEY_B)
 await settle()
 check(hud.root.visible and modal_isolated(hud.buildings.panel),"B won't open an invisible panel after Tab")
 key(KEY_ESCAPE)
 key(KEY_TAB)
 await settle()
 hud.field_ui.open_fields()
 await settle(10)
 check(hud.root.visible and modal_isolated(hud.field_ui.field_panel),"world framework panel also restores HUD after Tab")
 key(KEY_ESCAPE)
 key(KEY_V)
 await settle()
 check(hud.watching() and hud._watch_bar.is_visible_in_tree() and not hud.dashboard.visible,"V remains real watch mode")
 key(KEY_F4)
 await settle(10)
 check(hud.watching() and modal_isolated(hud.field_ui.book_panel),"F4 does not clear real watch, and watch bar quiets under guide")
 key(KEY_ESCAPE)
 await settle()
 check(hud.watching() and hud._watch_bar.is_visible_in_tree() and not hud.dashboard.visible,"guide closes back to watch")
 key(KEY_V)
 await settle()
 key(KEY_F8)
 await settle(20)
 check(game.desktop_mode and not hud.watching(),"F8 keeps its real independent desktop state")
 click(gear)
 await settle(10)
 check(modal_isolated(hud.settings) and is_zero_approx(hud._modal_backdrop.color.a),"desktop modal does not paint over transparent background")
 mouse(Vector2(2.,2.))
 await settle()
 check(game.desktop_mode and not hud.modal_open() and hud.dashboard.visible,"desktop dismiss returns to original window and dashboard")
 key(KEY_F8)
 await settle(20)
 root.size=Vector2i(1440,900)
 await settle(15)
 var shop_button: Button=hud.care_dock.find_child("Shop",true,false)
 click(shop_button)
 await settle(12)
 check(modal_isolated(hud.shop) and bounds(hud.root).encloses(bounds(hud.shop)),"real shop takes the foreground at 1440x900")
 click(hud._shop_tabs[2])
 await settle()
 check(hud._shop_tab==2 and hud._shop_tabs[2].button_pressed and not hud._shop_tabs[0].button_pressed,"shop shelf has a single active tab")
 await photo("04-shop-tabs")
 key(KEY_ESCAPE)
 await settle()
 click(gear)
 await settle()
 click(hud.settings.find_child("FarmSettingsTab1",true,false))
 await settle()
 check(hud.settings.find_child("ToggleFarmDesktop",true,false)!=null and hud.settings.find_child("FrameLimit60",true,false)==null,"companion preferences keep unrelated controls hidden")
 click(hud.settings.find_child("FarmSettingsTab2",true,false))
 await settle()
 check(hud.settings.find_child("RainDirection",true,false)!=null and bounds(hud.settings).encloses(bounds(hud._save_action)),"weather reads cleanly while save remains fixed")
 await photo("05-settings-weather")
 key(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and hud.dashboard.visible,"clean close after repeated transitions")
 print("UI_LAYERS ",checks-failures,"/",checks)
 quit(int(failures>0))
