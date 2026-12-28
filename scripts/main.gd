extends Node3D

const Prologue=preload("res://scripts/farm_intro.gd")
const WorldScript = preload("res://scripts/world_builder.gd")
const AnimalScript = preload("res://scripts/animal.gd")
const HudScript = preload("res://scripts/hud.gd")
var world: Node3D
var residents: Node3D
var hud: CanvasLayer
var music: AudioStreamPlayer
var selected: Node3D
var desktop_mode: bool = false
var _normal_size := Vector2i(1600,900)
var _normal_pos := Vector2i.ZERO
var _pan := Vector3.ZERO
var _camera_size: float = WorldScript.VIEW_SIZE
var _camera_target: Vector3 = WorldScript.VIEW_TARGET
var _camera_yaw: float = WorldScript.VIEW_YAW
var _camera_pitch: float = WorldScript.VIEW_PITCH
var _view_mode: int = 0
# The farm camera has exactly one user-owned choice. A tool lens is not a choice.
enum PlayView { OVERVIEW, THIRD, FIRST }
var selected_view: int = PlayView.THIRD
var _desktop_saved_view: Dictionary = {}
var _desktop_saved_window_mode: int = Window.MODE_WINDOWED
var _fullscreen_window_size := Vector2i(1600,900)
var _fullscreen_window_position := Vector2i.ZERO
var _advance: float = 0.0
var _dragging: bool = false
var _drag_origin := Vector2i.ZERO
var _window_origin := Vector2i.ZERO

var _was_focused: bool = true
var qa_mode: bool = false
var weather_fx: Node3D
var roof_visibility: Node3D
var decorating: Node
var building_editor: CanvasLayer
var pipe_editor: Node3D
var order_field_locator: Node3D
var action_feedback: Node3D
var farmhouse_visit: CanvasLayer
var harvest_fx: Control
var recipe_discovery: Control
var field_control: Node3D
var forge_station: CanvasLayer
var fishing: Node3D
var _hd_fullscreen:=false
var intro: CanvasLayer
const OrbitFraming=preload("res://scripts/field_orbit_framing.gd")
var _field_orbit:=OrbitFraming.new()
var _framed_field_limit:=32.
var _camera_dirty=false
var _world_ready:=false
var _loading: CanvasLayer
var _ssil_on: int = -1
var _residents_cache: Array = []
var _residents_dirty:=true

func _ready() -> void:
 if not Farm.layout_migration_error.is_empty():
  _abort_layout_upgrade(Farm.layout_migration_error)
  return
 if not _check_animal_models():return
 world=WorldScript.new()
 var layout_error:String=world.prepare_layout_preflight()
 if not layout_error.is_empty():
  world.free();world=null
  _abort_layout_upgrade(layout_error)
  return
 var creator_reload:=get_tree().has_meta("creator_reload")
 var resume_desktop:=bool(get_tree().get_meta("creator_reload",false))
 if creator_reload:get_tree().remove_meta("creator_reload")
 qa_mode = Farm.test_mode
 _apply_frame_limit()
 # Activate the render features before the bulk of the meshes/materials are loaded.
 get_viewport().msaa_3d=Viewport.MSAA_DISABLED if Farm.quality==1 else Viewport.MSAA_2X
 get_viewport().use_taa=Farm.quality==1
 get_window().title = "桌面农场 · 慢慢来，就很好"
 if DisplayServer.get_name()!="headless":
  var window:=get_window()
  if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
   _hd_fullscreen=true
   var screen:=DisplayServer.screen_get_usable_rect(window.current_screen)
   _fullscreen_window_size=Vector2i(1600,900).min(screen.size-Vector2i(80,92))
   _fullscreen_window_position=screen.position+Vector2i(Vector2(screen.size-_fullscreen_window_size)*.5)
  elif not Farm.test_mode:fit_window_to_screen()
 get_tree().auto_accept_quit = false
 var paced:=not qa_mode or "--paced-test" in OS.get_cmdline_user_args()
 if paced:
  _show_loading()
  await get_tree().process_frame
  await get_tree().process_frame
 world.name = "Ranch"
 add_child(world)
 if paced:world.hide()
 await world.build(paced)
 if not world.build_completed:
  var failure:="新布局场景装配未完整成功，已暂停以保护存档。"
  Farm.reject_layout_migration(failure)
  _abort_layout_upgrade(failure)
  return
 # A failed dependency can abort _structures() while build() still returns.
 # Stop before showing a half-built world behind the loading cover.
 if not is_instance_valid(world.forge_workshop) or not is_instance_valid(world.forge_workshop.collection_wall):
  _startup_error("工坊资源未能加载。请关闭旧窗口，双击「启动桌面农场.cmd」修复资源，或用 Godot 重新导入 project.godot。")
  return
 world.show()
 world.forge_workshop.collection_wall.activate()
 residents = Node3D.new()
 residents.name = "Animals"
 add_child(residents)
 _sync_animals()
 if paced:await get_tree().process_frame
 var waterways_ready: Dictionary={}
 for animal in residents.get_children():
  if animal.data["type"]!="duck":continue
  for clearance in [animal.radius,animal.radius*.5 if animal.life_scale==1. else animal.radius*2.]:
   var key=ceili(clearance/.05)
   if waterways_ready.has(key):continue
   world.duck_waterways._grid(clearance);waterways_ready[key]=true
 field_control=preload("res://scripts/field_control.gd").new()
 add_child(field_control);field_control.setup(self)
 roof_visibility=load("res://scripts/roof_visibility.gd").new();add_child(roof_visibility);roof_visibility.setup(world)
 weather_fx=load("res://scripts/weather_effects.gd").new()
 add_child(weather_fx)
 weather_fx.setup(world,residents)
 if paced:await get_tree().process_frame
 hud = HudScript.new()
 add_child(hud)
 hud.build()
 world.gates.field_requested.connect(hud.field_ui.open_fields)
 fishing=preload("res://scripts/fishing.gd").new()
 add_child(fishing);fishing.setup(self)
 field_control.setup_prompt()
 forge_station=preload("res://scripts/forge_station.gd").new()
 add_child(forge_station)
 forge_station.setup(self)
 hud.desktop_requested.connect(toggle_desktop)
 hud.fullscreen_requested.connect(toggle_fullscreen)
 hud.zoom_requested.connect(zoom)
 hud.reset_requested.connect(reset_camera)
 hud.view_requested.connect(set_view)
 hud.audio_changed.connect(_audio)
 hud.quality_changed.connect(func():_apply_quality();Farm.save_game())
 hud.pet_requested.connect(_pet)
 hud.companion_requested.connect(_companion_action)
 hud.collect_requested.connect(_collect)
 harvest_fx=preload("res://scripts/harvest_fx.gd").new();hud.root.add_child(harvest_fx);harvest_fx.setup(self)
 Farm.harvested.connect(harvest_fx.launch)
 recipe_discovery=preload("res://scripts/recipe_discovery.gd").new()
 hud.root.add_child(recipe_discovery)
 Farm.harvested.connect(recipe_discovery.on_harvest)
 Farm.delivery_completed.connect(harvest_fx.payment)
 decorating=preload("res://scripts/ranch_decorating.gd").new();add_child(decorating);decorating.setup(self)
 building_editor=preload("res://scripts/building_editor.gd").new();add_child(building_editor);building_editor.setup(self)
 pipe_editor=preload("res://scripts/farm_pipe_editor.gd").new();add_child(pipe_editor);pipe_editor.setup(self)
 order_field_locator=preload("res://scripts/order_field_locator.gd").new();add_child(order_field_locator);order_field_locator.setup(self)
 hud.journal_ui.placement_requested.connect(building_editor.open_decor)
 action_feedback=preload("res://scripts/farm_action_feedback.gd").new();add_child(action_feedback);action_feedback.setup(self)
 Farm.farm_action.connect(action_feedback.action)
 Farm.harvested.connect(action_feedback.harvest)
 farmhouse_visit=preload("res://scripts/farmhouse_visit.gd").new();add_child(farmhouse_visit);farmhouse_visit.setup(self)
 Farm.changed.connect(_state_changed)
 Farm.resident_records_restored.connect(_sync_animals)
 music = preload("res://scripts/meadow_music.gd").new()
 add_child(music)
 _apply_quality()
 _world_ready=true
 _load_play_view()
 _apply_play_view()
 if Farm.layout_migration_pending:
  Farm.complete_layout_migration(self)
  if Farm.layout_migration_pending:
   _world_ready=false
   var failure:="布局升级尚未达到场景就绪条件。"
   Farm.reject_layout_migration(failure)
   _abort_layout_upgrade(failure)
   return
 preload("res://scripts/startup_cache.gd").world_ready.call_deferred()
 if _loading:_loading.queue_free()
 if creator_reload:
  if resume_desktop:toggle_desktop()
 elif not Farm.skip_next_intro and (not Farm.test_mode or "--intro-test" in OS.get_cmdline_user_args()) and not Prologue.seen(Farm.primary_save_dir):
  play_prologue(true)
 Farm.skip_next_intro=false
 await get_tree().process_frame
 if intro and intro.active:
  intro.completed.connect(_show_farm_arrival.bind(creator_reload),CONNECT_ONE_SHOT)
 else:_show_farm_arrival(creator_reload)

func _abort_layout_upgrade(reason:String)->void:
 var warning:="本轮农场布局升级已安全停止。\n\n%s\n\n现有正式存档及备份未改写。本版暂不支持该旧布局；请使用上一版游戏调整自定义建筑、道路或装饰后，再重启新版。"%reason
 push_error(warning)
 if DisplayServer.get_name()!="headless":OS.alert(warning,"桌面农场 · 布局升级保护")
 get_tree().quit(1)

func _show_farm_arrival(creator_reload: bool) -> void:
 if creator_reload:hud.show_toast("创建者数据已保存并加载。")
 elif Farm.offline_report != "":hud.show_toast(Farm.offline_report)
 elif not Farm.construction.built("house"):hud.show_toast("收下成熟胡萝卜，去经营手账的市集出售，或按 B 看开荒与扩建。")
 elif not Farm.tasks["reward"]:hud.show_toast("欢迎回家。先添点牧草，再收下今天的小礼物吧")

func _check_animal_models() -> bool:
 var missing := PackedStringArray()
 var source_project := FileAccess.file_exists("res://project.godot")
 var animal_types: Array = Farm.CATALOG.keys() + ["deer_forest", "horse"]
 for animal_type in animal_types:
  var path := "res://assets/animals/%s.glb" % Farm.animal_model(animal_type)
  var source_missing := source_project and not FileAccess.file_exists(path)
  if source_missing or not ResourceLoader.load(path, "PackedScene") is PackedScene:
   missing.append(path.trim_prefix("res://"))
 if missing.is_empty():return true

 var message := "以下动物模型缺失或尚未导入。\n\n%s\n\n请按 README 补齐动物素材，用 Godot 打开 project.godot，等资源导入完成后再启动。" % "\n".join(missing)
 _startup_error(message)
 return false

func _startup_error(message: String) -> void:
 push_error(message)
 if not Farm.test_mode and DisplayServer.get_name() != "headless":
  OS.alert(message, "桌面农场启动失败")
 get_tree().quit(1)

func _show_loading() -> void:
 _loading=CanvasLayer.new()
 _loading.layer=19
 add_child(_loading)
 var paper:=ColorRect.new()
 paper.color=Color("1e2b28")
 _loading.add_child(paper)
 paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var label:=Label.new()
 label.text="溪谷生活手记  /  正在准备田野"
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 label.add_theme_font_override("font",preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf"))
 label.add_theme_font_size_override("font_size",27)
 label.add_theme_color_override("font_color",Color("e4dcc6"))
 paper.add_child(label);label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _state_changed() -> void:
 _sync_animals()
 world.update_state()
 field_control.refresh_homestead_bounds()

func play_prologue(first_visit:bool=false):
 if intro and intro.active:return
 if intro:intro.queue_free()
 intro=Prologue.new();add_child(intro);intro.setup(self,first_visit)

func fit_window_to_screen() -> void:
 var window:=get_window()
 if window.mode!=Window.MODE_WINDOWED:return
 var usable:=DisplayServer.screen_get_usable_rect().grow(-12)
 var border:=window.get_size_with_decorations()-window.size
 var inset:=window.position-window.get_position_with_decorations()
 var available:=usable.size-border
 var factor:=minf(1.,minf(available.x/float(window.size.x),available.y/float(window.size.y)))
 if factor<1.:
  window.size=Vector2i(Vector2(window.size)*factor)
  window.position=usable.position+Vector2i(Vector2(usable.size-window.get_size_with_decorations())*.5)+inset

func _sync_animals() -> void:
 var live_ids: Dictionary = {}
 var roster_changed:=false
 for record in Farm.animals:
  live_ids[int(record["id"])] = true
 var ordinals: Dictionary={}
 for old in residents.get_children():
  if not live_ids.has(old.animal_id):
   roster_changed=true
   if selected==old:_select(null)
   if is_instance_valid(field_control) and field_control.held==old:field_control.clear_carry()
   residents.remove_child(old);old.queue_free()
 for i in Farm.animals.size():
  var record: Dictionary=Farm.animals[i]
  var label: String="Animal_%d"%record["id"]
  var key: String=Farm.Coats.visual_key(record)
  var old: Node3D=residents.get_node_or_null(label)
  var previous:=Vector3(INF,0,INF)
  var previous_yaw:=0.0
  var habitat: String=Farm.outposts.habitat(record)
  var zone: String=world.animal_zone(habitat)
  var ordinal: int=ordinals.get(zone,0);ordinals[zone]=ordinal+1
  # A reload can replace a Dictionary without changing ID, coat or habitat.
  # Keep normal ticks cheap, but never let an interaction reach yesterday's row.
  if old and is_same(old.data,record) and old.visual_key==key and old.habitat_key==habitat:
   old.zone_ordinal=ordinal;continue
  if old:
   # If a held resident matures, carry has a camera-local presentation pose.
   # Only pass the validated, grounded pose to its replacement.
   if is_instance_valid(field_control) and field_control.held==old:field_control.release(true)
   previous=old.position;previous_yaw=old.visual.rotation.y
   if selected==old:_select(null)
   residents.remove_child(old);old.queue_free()
  roster_changed=true
  var animal:=AnimalScript.new();animal.name=label
  residents.add_child(animal);animal.setup(record,world,i)
  if previous.is_finite() and animal.pasture.has_point(Vector2(previous.x,previous.z)) and world.animal_point_clear(habitat,Vector2(previous.x,previous.z),animal.radius) and animal.spacing.clear(previous,previous_yaw,.035):
   animal.position=previous;animal.position.y=world.animal_floor_height(habitat,previous.x,previous.z)+.025
   animal.target=animal.position;animal._facing=previous_yaw;animal.visual.rotation.y=previous_yaw
 if roster_changed:
  _residents_dirty=true
  for animal in residents.get_children():animal.spacing.reset_neighbours()

func locate_forge() -> void:
 hud.close_modals()
 if field_control.active and not desktop_mode:
  _face_location(world.forge_workshop.to_global(Vector3(0,1.10,.73)))
  return
 _camera_target=world.forge_workshop.to_global(Vector3(0,1.10,.73))
 _camera_size=11.9
 _camera_pitch=35.
 _camera_yaw=-68.
 _pan=Vector3.ZERO
 _update_camera()
 hud.show_toast("点击带铜锤标志的工坊即可进入。实地模式可到铁砧前按 E。")

func locate_outpost(id: String) -> void:
 if not WorldScript.Layout.OUTPOSTS.has(id):return
 hud.close_modals()
 if desktop_mode:toggle_desktop()
 var spec: Dictionary=WorldScript.Layout.OUTPOSTS[id]
 var rect: Rect2=world.buildings.translated_rect(id,spec.rect)
 if field_control.active and not desktop_mode:
  _face_location(world.walk_position(rect.get_center()))
  return
 _camera_target=world.walk_position(rect.get_center())+Vector3.UP*.35
 _camera_size=11.8;_camera_pitch=51.;_camera_yaw=0.
 _pan=Vector3.ZERO;_view_mode=0
 _update_camera()
 hud.show_toast("点击「%s」入口旁的养护工具箱打开管理。"%spec.name)

func locate_homestead_site(id: String) -> void:
 var place: Vector3=world.homestead.point(id)
 if not place.is_finite():return
 hud.close_modals()
 if field_control.active and not desktop_mode:
  _face_location(place)
  return
 _camera_target=place+Vector3.UP*.40
 _camera_size=9.2
 _camera_pitch=42.
 _camera_yaw=0.
 if id=="house":
  _camera_target=world.ground_position(WorldScript.Layout.HOUSE+Vector2(0,.58))+world.buildings.displacement("farmhouse")+Vector3.UP*1.8
  _camera_size=10.8
  if Farm.construction.level("house")>=3:_camera_yaw=-32.
 elif id=="fields" and Farm.construction.level("fields")>=2:
  _camera_target=world.ground_position(WorldScript.Layout.FARM_RECT.get_center())+world.buildings.displacement("farm")+Vector3(.72,.44,0.)
  _camera_size=12.2
  _camera_yaw=-16.
 elif id=="mill":
  _camera_target=world.ground_position(WorldScript.Layout.MILL)+Vector3.UP*2.35
  _camera_size=12.3
 elif world.homestead.workstations.STATIONS.has(id):
  _camera_target=place+Vector3.UP*.67
  _camera_size=7.6
  if id=="packing":_camera_yaw=-14.
  if id=="egg_cabinet":_camera_yaw=144.
 _pan=Vector3.ZERO
 _camera_dirty=true

# The same durable valve action is used from the field ray and orbit click.
# Pressurization visuals are driven by a successful irrigation job, not a click.
func open_pipe_editor(section:int) -> bool:
 return is_instance_valid(pipe_editor) and (not is_instance_valid(order_field_locator) or not order_field_locator.active) and pipe_editor.open(section)

func open_order_field_locator(indices: Array,empty: bool=false) -> bool:
 return is_instance_valid(order_field_locator) and order_field_locator.open(indices,empty)

func toggle_field_irrigation(section: int) -> bool:
 var status: Dictionary=Farm.irrigation_status(section)
 if not status.get("installed",false):return false
 if not status.get("can_toggle",false):
  hud.show_toast(str(status.get("reason","现在不能操作水阀")))
  return false
 if not Farm.set_irrigation_valve(section,not status.open):
  hud.show_toast("水阀设置未保存，已保留原状态")
  return false
 var enabled: bool=Farm.automation_status(section).water
 hud.show_toast("已关阀 · 保留自动浇水设置" if status.open else ("已开阀 · 等待缺水作物" if enabled else "已开阀 · 要自动喷水，请启用自动浇水"))
 return true

func use_farm_work(id: String) -> void:
 if Farm.paused or world.homestead.interaction(id).is_empty():return
 var work=Farm.construction.operations
 match id:
  "foundation_delivery":Farm.construction.deliver_materials()
  "sluice_north":work.irrigate("north")
  "sluice_south":work.irrigate("south")
  "packing":hud.buildings.open_packing()
  "egg_cabinet":
   if Farm.collect_nest("chicken")==0:hud.show_toast("集蛋柜暂时是空的。")
  "feed_counter":work.refill_barns()
  "serving":hud.town_ui.open_bulk_order()
  "grist":work.start_mill()

func _view_path() -> String:
 return Farm.primary_save_dir.path_join("view-mode.cfg")

func _load_play_view() -> void:
 var config:=ConfigFile.new()
 if config.load(_view_path())==OK:
  selected_view=clampi(int(config.get_value("camera","selected",PlayView.THIRD)),PlayView.OVERVIEW,PlayView.FIRST)
 elif (not Farm.test_mode or "--intro-test" in OS.get_cmdline_user_args()) and not FileAccess.file_exists(Farm.primary_save_dir.path_join(Prologue.SEEN)):
  selected_view=PlayView.FIRST

func _apply_play_view() -> void:
 field_control.set_active(selected_view!=PlayView.OVERVIEW)
 if selected_view==PlayView.FIRST:
  if not field_control.first_person.active:field_control.first_person.toggle(true)
 elif field_control.first_person.active:field_control.first_person.leave()
 hud.set_field_mode(field_control.active,field_control.first_person.active)
 hud.update_view_choice()
 _update_camera()

# This is the ONLY user entry point that changes the selected play view.
# A button press (including normal keyboard/accessibility activation) calls it.
func choose_play_view(mode: int) -> void:
 if not _world_ready or mode<PlayView.OVERVIEW or mode>PlayView.FIRST:return
 if view_modal() or Farm.paused or field_control.airborne or field_control._pending.is_valid() or field_control.riding.busy():return
 if selected_view==mode:return
 if desktop_mode:toggle_desktop()
 hud.dismiss_navigation()
 selected_view=mode
 _select(null)
 _apply_play_view()
 var config:=ConfigFile.new()
 config.set_value("camera","selected",selected_view)
 if config.save(_view_path())!=OK:push_warning("Could not save the camera preference (farm save unchanged).")

# The legacy method exists only as a test-fixture entry point. Production
# interaction code never invokes it, and no keyboard shortcut bypasses the selector.
func toggle_field_mode() -> void:
 if not qa_mode:return
 hud.field_toggle.item_selected.emit(PlayView.OVERVIEW if field_control.active else PlayView.THIRD)

# Tools may borrow a camera and/or pointer, but must not change selected_view.
func view_modal() -> bool:
 return (hud.modal_open() or field_control.collection_open() or decorating.active or building_editor.active
  or pipe_editor.active or order_field_locator.active or farmhouse_visit.active or forge_station.active
  or fishing.stage!=fishing.Stage.IDLE or (intro and intro.active))

func view_override() -> bool:
 return desktop_mode or building_editor.active or fishing.stage!=fishing.Stage.IDLE

func frame_snapshot() -> Dictionary:
 return {"target":_camera_target,"pan":_pan,"size":_camera_size,"pitch":_camera_pitch,"yaw":_camera_yaw,
  "mode":_view_mode,"walk_pitch":field_control.first_person.pitch,"near":world.camera.near,
  "fov":world.camera.fov,"lens_size":world.camera.size,"projection":world.camera.projection,
  "field_visible":field_control.visible,"avatar_visible":field_control.avatar.visible}

func restore_frame(saved: Dictionary) -> void:
 _camera_target=saved.target;_pan=saved.pan;_camera_size=saved.size
 _camera_pitch=saved.pitch;_camera_yaw=saved.yaw;_view_mode=saved.mode
 field_control.first_person.pitch=saved.walk_pitch
 world.camera.near=saved.near
 field_control.visible=saved.field_visible
 field_control.avatar.visible=saved.avatar_visible
 _update_camera()
 field_control.first_person.update_pointer()


func _audio() -> void:
 if music:music.sync_audio()

func _apply_quality() -> void:
 var viewport:=get_viewport()
 viewport.scaling_3d_scale=1.0
 _hd_fullscreen=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
 var sharp:=_hd_fullscreen and not desktop_mode
 viewport.use_taa=Farm.quality==1 and not desktop_mode and not sharp
 # Native fullscreen keeps canvas text and the 3D view at the monitor's resolution.
 # 2x MSAA preserves crisp edges at 1080p without smearing grass through TAA.
 viewport.msaa_3d=Viewport.MSAA_2X if sharp or not viewport.use_taa else Viewport.MSAA_DISABLED
 viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
 if sharp and get_window().size.x>=3000:
  viewport.msaa_3d=Viewport.MSAA_DISABLED
  viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
 world.update_state()

func toggle_fullscreen() -> void:
 if desktop_mode:toggle_desktop()
 var window:=get_window()
 if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
  _hd_fullscreen=false
  window.mode=Window.MODE_WINDOWED
  window.size=_fullscreen_window_size
  window.position=_fullscreen_window_position
 else:
  _fullscreen_window_size=window.size
  _fullscreen_window_position=window.position
  _hd_fullscreen=true
  window.mode=Window.MODE_FULLSCREEN
 _apply_quality()
 call_deferred("_apply_quality")

func _process(delta: float) -> void:
 _apply_frame_limit()
 if not _world_ready:return
 field_control.first_person.update_pointer()
 if (intro and intro.active) or forge_station.active:return
 if farmhouse_visit.active or pipe_editor.active or order_field_locator.active or building_editor.active:
  pass # Keep time, weather and automation running, but never move/aim the player.
 elif field_control.active and not desktop_mode:
  var axis:=Vector2.ZERO
  var can_move: bool=get_window().has_focus() and not Farm.paused and not hud.modal_open() and not decorating.active and not field_control.first_person.pointer_released
  if can_move:axis=_wasd()
  else:field_control.velocity=Vector2.ZERO
  field_control.step(axis,delta if not Farm.paused else 0.,Input.is_physical_key_pressed(KEY_SHIFT))
 elif not building_editor.active:_move_view(delta)
 fishing.ui.update_goal(delta)
 if _camera_dirty and not farmhouse_visit.active and not pipe_editor.active and not order_field_locator.active:_ease_camera(delta)
 fishing.update_framing()
 var want_ssil: int = 1 if (Farm.quality == 1 and world.camera.size < 38.) else 0
 if want_ssil != _ssil_on:
  _ssil_on = want_ssil
  world.environment.ssil_enabled = want_ssil == 1
 if not Farm.paused and not Farm.kitchen_data.is_empty():Farm.kitchen.tick(Farm,delta)
 world.tick(delta)
 if weather_fx:weather_fx.tick(delta)
 if _residents_dirty:
  _residents_dirty = false
  _residents_cache = residents.get_children()
 world.update_grass_contacts(delta,_residents_cache)
 _advance += delta
 if _advance >= .5:
  Farm.advance(_advance,false)
  _advance = 0.0
 if selected and hud.selected_id >= 0:
  hud.activity.text = "%s · %s" % [Farm.CATALOG[selected.data["type"]]["name"],selected.activity_name()]
 elif selected:
  selected.set_selected(false)
  selected = null
 var focus := get_window().has_focus()
 if focus != _was_focused and not qa_mode:
  _was_focused = focus
  if not focus:Farm.save_game()

func _apply_frame_limit() -> void:
 var cap: int=10 if get_window().mode==Window.MODE_MINIMIZED else Farm.frame_limit
 if Engine.max_fps!=cap:Engine.max_fps=cap

func _exit_tree() -> void:
 if is_instance_valid(field_control):field_control.first_person.release_mouse()
 if is_instance_valid(music):music.stop()
 if is_instance_valid(weather_fx):weather_fx.shutdown()

func _notification(what: int) -> void:
 if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
  if _world_ready and is_instance_valid(farmhouse_visit) and farmhouse_visit.active:farmhouse_visit.focus_lost()
  if _world_ready and is_instance_valid(field_control):field_control.first_person.focus_lost()
 if what == NOTIFICATION_WM_CLOSE_REQUEST:
  if Farm.layout_migration_pending:Farm.cancel_layout_migration()
  elif _world_ready:Farm.save_game()
  get_tree().quit()

func reload_after_creator() -> void:
 if not hud.creator_ui or not hud.creator_ui.is_open():return
 var was_desktop:=desktop_mode
 hud.close_modals()
 if was_desktop:toggle_desktop()
 var tree:=get_tree()
 tree.set_meta("creator_reload",was_desktop)
 if tree.reload_current_scene()!=OK:
  tree.remove_meta("creator_reload")
  hud.show_toast("数据已保存。重新启动游戏即可加载。")

func _input(event: InputEvent) -> void:
 if not _world_ready or field_control.collection_open():return
 if farmhouse_visit.active:
  if farmhouse_visit.handle_input(event):get_viewport().set_input_as_handled()
  return
 if order_field_locator.active:
  if order_field_locator.handle_input(event):get_viewport().set_input_as_handled()
  return
 if pipe_editor.active:
  if pipe_editor.handle_input(event):get_viewport().set_input_as_handled()
  return
 var walk=field_control.first_person
 walk.update_pointer()
 if building_editor.active:
  if (event is InputEventKey and building_editor.handle_key(event)) or building_editor.captured_mouse(event):
   get_viewport().set_input_as_handled()
  return
 if hud.creator_ui and hud.creator_ui.is_open():
  if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
   hud.close_modals()
   get_viewport().set_input_as_handled()
  return
 if forge_station.active:
  forge_station.handle_input(event)
  return
 if hud.kitchen_ui.steps.visible:
  if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
   toggle_fullscreen()
   get_viewport().set_input_as_handled()
   return
  if event is InputEventKey:
   hud.kitchen_ui.steps.handle_key(event)
   get_viewport().set_input_as_handled()
  return
 if intro and intro.active:return
 if fishing.stage!=fishing.Stage.IDLE:
  if event is InputEventKey:
   # Keep keyboard navigation and confirmations in the game's visible fishing controls.
   # OptionButton popups own their keys first, including Esc; don't end the session.
   if fishing.ui.picker_open():return
   if fishing.ui.handle_charge_key(event) or fishing.ui.move_keyboard_focus(event):
    get_viewport().set_input_as_handled()
    return
   if event.is_action("ui_accept",true) and fishing.ui.has_focused_action():return
  if event is InputEventKey and event.pressed and not event.echo:
   match event.keycode:
    KEY_ESCAPE:fishing.stop()
    KEY_C,KEY_F7:
     # Only the dedicated farm view selector chooses a view. Fishing keeps
     # the inherited lens; V is a close-up tool for a visible float only.
     return
    KEY_F8:
     if fishing.stage==fishing.Stage.RESULT and not fishing.catch_data.has("xp"):
      fishing.ui.result_text.text="先选择留入仓库或放回水中，再按 F8 返回桌面。"
      get_viewport().set_input_as_handled()
      return
     fishing.stop()
     if fishing.stage==fishing.Stage.IDLE:toggle_desktop()
    KEY_E,KEY_ENTER,KEY_KP_ENTER:
     if fishing.stage==fishing.Stage.RESULT:fishing.stop()
    KEY_F11:toggle_fullscreen()
    KEY_V:
     if not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):fishing.framing.toggle_observation(fishing)
    KEY_R:fishing.pay_out()
    KEY_Q:fishing.nudge_bait()
    KEY_G:
     if not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):fishing.scatter_bait()
    KEY_SPACE:fishing.pump_rod()
    _:return
   get_viewport().set_input_as_handled()
  elif event is InputEventMouseMotion and fishing.rod_motion(event):
   get_viewport().set_input_as_handled()
  elif event is InputEventMouseButton and fishing.stage==fishing.Stage.PREP and fishing.simple_mode and event.button_index==MOUSE_BUTTON_LEFT:
   # GUI buttons, the pop-up picker and the farm dashboard handle their own
   # events; an unobstructed scene click casts at the selected bank-side point.
   var local:Vector2=fishing.ui.get_global_transform_with_canvas().affine_inverse()*event.position
   if not fishing.ui.tackle.get_rect().has_point(local) and not fishing._over_fishing_dashboard(event.position) and not hud.modal_open() and not fishing.ui.picker_open():
    if event.pressed:fishing.easy_cast()
    get_viewport().set_input_as_handled()
  elif event is InputEventMouseButton and fishing.stage not in [fishing.Stage.PREP,fishing.Stage.RESULT]:
   if event.button_index==MOUSE_BUTTON_LEFT:fishing.handle_pointer(event.pressed,event.position)
   elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:fishing.stop()
   get_viewport().set_input_as_handled()
  return
 # While a farm paper panel is open only window-level shortcuts bypass it.
 # Return unhandled for GUI text editing and Tab focus traversal.
 if hud.modal_open():
  if event is InputEventKey and event.pressed and not event.echo:
   match event.keycode:
    KEY_ESCAPE:hud.close_modals()
    KEY_F8:
     hud.close_modals()
     toggle_desktop()
    KEY_F11:toggle_fullscreen()
    _:return
   get_viewport().set_input_as_handled()
  return
 if get_viewport().gui_get_focus_owner() is LineEdit:return
 if walk.active and not desktop_mode and event is InputEventMouse and not walk.pointer_released and not walk._pointer_blocked():
  walk.mouse(event)
  get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_C,KEY_F7:
    # These old shortcuts are not alternate view selectors.
    return
   KEY_F10:
    if hud.creator_ui:
     hud.creator_ui.open()
     get_viewport().set_input_as_handled()
   KEY_F8:toggle_desktop();get_viewport().set_input_as_handled()
   KEY_F9:building_editor.open();get_viewport().set_input_as_handled()
   KEY_G:
    if hud.management_scroll.visible:hud.open_yard()
    elif not hud.modal_open():building_editor.open_yard(4 if Farm.yard.nursery.phase()==3 else 0)
    get_viewport().set_input_as_handled()
   KEY_ESCAPE:
    if field_control.active and field_control.resource_work.active():field_control.resource_work.cancel()
    elif walk.active and not desktop_mode:
     if walk.pointer_released:walk.resume_pointer()
     else:walk.release_pointer()
     hud.root.show()
     get_viewport().set_input_as_handled()
    elif not hud.root.visible:hud.root.show()
    elif hud.modal_open() or hud.navigation_open():hud.close_modals()
    elif hud.watching():hud.toggle_watch()
    elif desktop_mode:toggle_desktop()
    else:_select(null)
   KEY_SPACE,KEY_P:
    if hud.modal_open():return
    if event.keycode==KEY_SPACE and field_control.active and not desktop_mode:
     field_control.jump()
    else:hud.toggle_pause()
    get_viewport().set_input_as_handled()
   KEY_HOME:reset_camera()
   KEY_F1:set_view(0)
   KEY_F2:set_view(1)
   KEY_F3:set_view(2)
   KEY_F4:
    hud.root.show()
    hud.field_ui.open_book()
    get_viewport().set_input_as_handled()
   KEY_B:
    hud.root.show()
    hud.buildings.open()
    get_viewport().set_input_as_handled()
   KEY_F5:set_view(3)
   KEY_F6:set_view(4)
   KEY_F11:toggle_fullscreen()
   KEY_V:
    if event.ctrl_pressed or event.meta_pressed or event.alt_pressed or get_viewport().gui_get_focus_owner() is TextEdit:return
    if not hud.root.visible or hud.modal_open() or decorating.active:return
    hud.toggle_watch()
    get_viewport().set_input_as_handled()
   KEY_TAB:
    hud.dismiss_navigation()
    if not hud.root.visible:hud.root.show()
    elif hud.modal_open():return
    elif hud.watching():hud.toggle_watch()
    else:hud.root.hide()
    get_viewport().set_input_as_handled()
   KEY_T:
    if field_control.active and field_control.encounter.open_nearby():get_viewport().set_input_as_handled()
   KEY_X:
    if not walk.active:field_control.toggle_knife()
   KEY_F:
    if field_control.active and world.lake_harbor.field==field_control:
     world.lake_harbor.disembark()
     get_viewport().set_input_as_handled()
    elif walk.active and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
     walk.animal_action("lift")
     get_viewport().set_input_as_handled()
   KEY_R:
    if world.lake_harbor.field==field_control or field_control.shore.wet():
     get_viewport().set_input_as_handled()
     return
    field_control.riding.toggle()
    get_viewport().set_input_as_handled()
   KEY_Q:
    if walk.active:
     if not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed) and walk.cycle_seed(-1 if event.shift_pressed else 1):
      get_viewport().set_input_as_handled()
     return
    _camera_yaw-=7.5
    _camera_dirty=true
   KEY_E:
    if field_control.active and not desktop_mode:
     field_control.interact()
     get_viewport().set_input_as_handled()
    else:_camera_yaw+=7.5;_camera_dirty=true
 if desktop_mode and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
  if event.pressed and event.position.y < 20:
   _dragging = true
   _drag_origin = DisplayServer.mouse_get_position()
   _window_origin = get_window().position
  elif not event.pressed:_dragging = false
 if _dragging and event is InputEventMouseMotion:
  get_window().position = _window_origin+DisplayServer.mouse_get_position()-_drag_origin

func _unhandled_input(event: InputEvent) -> void:
 if not _world_ready or farmhouse_visit.active or pipe_editor.active or order_field_locator.active or field_control.collection_open():return
 if not desktop_mode and field_control.first_person.active:
  if not building_editor.active and not view_modal() and field_control.first_person.pointer_released and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   field_control.first_person.resume_pointer()
   get_viewport().set_input_as_handled()
   return
  if not building_editor.active:return
 if forge_station.active:
  forge_station.click_bench(event)
  return
 if fishing.stage!=fishing.Stage.IDLE or hud.modal_open() or intro and intro.active:return
 if event is InputEventMouseButton and event.pressed:
  match event.button_index:
   MOUSE_BUTTON_WHEEL_UP:zoom(-1.2)
   MOUSE_BUTTON_WHEEL_DOWN:zoom(1.2)
   MOUSE_BUTTON_LEFT:
    # Clicking the world outside a flyout dismisses it, without spending
    # supplies or starting an interaction hidden behind the menu.
    if hud.navigation_open():
     hud.dismiss_navigation()
     get_viewport().set_input_as_handled()
     return
    if building_editor.active:building_editor.press(event.position)
    elif field_control.active and not desktop_mode:field_control.click(event.position,event.shift_pressed,event.ctrl_pressed)
    else:_pick_observation(event.position)
   MOUSE_BUTTON_RIGHT:
    if field_control.active and field_control.release():get_viewport().set_input_as_handled()
 if (not field_control.active or desktop_mode) and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
  var factor: float = world.camera.size/get_viewport().get_visible_rect().size.y
  var right: Vector3 = world.camera.global_basis.x
  var forward := Vector3(world.camera.global_basis.z.x,0,world.camera.global_basis.z.z).normalized()
  _pan -= right*event.relative.x*factor
  _pan -= forward*event.relative.y*factor*1.4
  # The observation camera can reach the upstream valley, the orchard and the
  # new mountain ring. Clamp its world-space aim, instead of an unrelated
  # +/-7 m offset per preset.
  _clamp_pan()
  _camera_dirty=true
 if not decorating.active and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
  _camera_yaw=wrapf(_camera_yaw-event.relative.x*.20,-180.,180.)
  _camera_pitch = clampf(_camera_pitch+event.relative.y*.12,14.0,65.0)
  _camera_dirty=true

func _pick(screen: Vector2) -> void:
 if field_control and field_control.active:field_control.click(screen)
 else:_pick_observation(screen)

func _pick_observation(screen: Vector2) -> void:
 var origin: Vector3 = world.camera.project_ray_origin(screen)
 var direction: Vector3 = world.camera.project_ray_normal(screen)
 var chosen: Node3D = null
 var nearest: float = 999.0
 # Ray/sphere intersections sort by depth, so foreground animals can be picked cleanly.
 for a in residents.get_children():
  if a.field_handled or not a.is_visible_in_tree():continue
  var center: Vector3 = a.position+Vector3(0,a.height*(.70 if a.data["type"]=="duck" else .48),0)
  if a.data["type"]=="duck":center += Vector3(sin(a.visual.rotation.y),0,cos(a.visual.rotation.y))*.10
  var oc := origin-center
  var b := oc.dot(direction)
  var r: float = maxf(a.radius,a.height*.43)
  if a.data["type"]=="duck":r = a.height*.34 # Select the visible body above water.
  var c := oc.length_squared()-r*r
  var discr := b*b-c
  if discr < 0:continue
  var hit := -b-sqrt(discr)
  if hit > 0 and hit < nearest:
   nearest = hit
   chosen = a
 var egg: Dictionary=world.nests.hit(origin,direction)
 if not egg.is_empty() and float(egg["distance"])<nearest:
  Farm.collect_nest(egg["type"]);_select(null);return
 if decorating.flower_hit(origin,direction,nearest):
  building_editor.open_yard(4)
  return
 var build_target: Dictionary=world.homestead.hit(origin,direction,nearest)
 if not build_target.is_empty():
  _select(null)
  match build_target["kind"]:
   "material":
    locate_homestead_site(build_target["id"])
    hud.show_toast("切到实地视角，到材料旁按 E 开始采集。")
   "farm_work":use_farm_work(build_target["id"])
   "construction":hud.buildings.open(build_target["id"])
  return
 # Intersect actual building/vehicle geometry bounds: a closed roof projects
 # outside its floor rectangle when viewed from a low camera angle.
 var picked_prop="";var prop_distance=nearest
 for label in ["FarmWarehouse","DeliveryPickup","EntranceMailbox","GardenKitchenModel","WorkingBeehive_0","WorkingBeehive_1"]:
  var prop: Node3D=world.get_node_or_null(label)
  if not prop or not prop.visible:continue
  if world._geometry_bounds(prop).intersects_ray(origin,direction)==null:continue
  var hit_distance=preload("res://scripts/prop_picker.gd").distance(prop,origin,direction,prop_distance)
  if hit_distance<prop_distance:prop_distance=hit_distance;picked_prop=label
 if world.service_roads and world.service_roads.yard:
  var freight:Dictionary=world.service_roads.yard.offering()
  if not freight.is_empty():
   var half:=Vector3(.18,.105,.15);var hit:Variant=AABB(freight.point-half,half*2.).intersects_ray(origin,direction)
   if hit!=null and origin.distance_to(hit)<prop_distance:
    _select(null);hud._shop_tab=2;hud.toggle_shop();return
 if world.forge_workshop.selection_distance(origin,direction,prop_distance)<prop_distance:
  if forge_station.enter(true):_select(null)
  return
 if picked_prop!="":
  _select(null)
  if picked_prop.begins_with("WorkingBeehive_"):Farm.apiary.collect(Farm,int(picked_prop.trim_prefix("WorkingBeehive_")));return
  if picked_prop=="GardenKitchenModel":hud.kitchen_ui.open();return
  if picked_prop=="EntranceMailbox":hud.town_ui.open_mailbox();return
  if picked_prop=="DeliveryPickup":hud.garage.open();return
  hud._shop_tab=2;hud.toggle_shop();return
 var care: Dictionary = world.garden.care_hit(origin,direction)
 if not care.is_empty() and float(care["distance"])<nearest:
  Farm.remove_plot_hazard(care["plot"],care["kind"],care["slot"])
  _select(null)
  return
 var valve: Dictionary=world.garden.automation_world.irrigation_valve_trace(origin,direction)
 if not valve.is_empty() and float(valve.distance)<nearest:
  _select(null);toggle_field_irrigation(int(valve.section));return
 if chosen:
  _select(chosen)
  return
 var point := _ground_pick(screen)
 if world.buildings.footprint("warehouse").has_point(Vector2(point.x,point.z)):
  _select(null);hud._shop_tab=2;hud.toggle_shop();return
 if world.pickup_model.is_visible_in_tree() and Farm.delivery.is_empty() and point.is_finite() and Rect2(Vector2(world.pickup_model.position.x,world.pickup_model.position.z)-WorldScript.Layout.PICKUP_HALF,WorldScript.Layout.PICKUP_HALF*2.).has_point(Vector2(point.x,point.z)):
  _select(null);hud.garage.open();return
 if world.gates and world.gates.pick(origin,direction):return
 var section: int=world.garden.field_fixture_hit(origin,direction)
 if section>=0:_select(null);hud.field_ui.open_fields(section);return
 var outpost: String=world.outpost_view.pick(origin,direction)
 if not outpost.is_empty():_select(null);hud.outpost_ui.open(outpost);return
 for i in Farm.plots.size():
  var plot: Vector3 = world.plot_position(i)
  var local: Vector2=Vector2(point.x-plot.x,point.z-plot.z).rotated(WorldScript.Layout.plot_yaw(i))/WorldScript.Layout.plot_scale(i)
  if absf(local.x) < .95 and absf(local.y) < 1.0:
   _select(null)
   if not Farm.construction.plot_open(i):hud.buildings.open("fields");return
   if Farm.plots[i]["crop"]!="" and float(Farm.plots[i]["progress"])>=1.:Farm.tend_plot(i,"harvest")
   elif Farm.plots[i]["crop"]=="":hud.field_ui.open_plot(i)
   return
 var care_role: String = world.care_at(point)
 if care_role != "":
  Farm.care(care_role)
  return
 _select(null)

func _ground_pick(screen: Vector2) -> Vector3:
 var origin: Vector3 = world.camera.project_ray_origin(screen)
 var direction: Vector3 = world.camera.project_ray_normal(screen)
 if direction.y > -.005:return Vector3(INF,0,INF)
 var near_distance := 0.0
 var far_distance: float = world.camera.far
 var end := origin+direction*far_distance
 if end.y > world.walk_height_at(end.x,end.z):return Vector3(INF,0,INF)
 # Bracket the real rolling surface; fixed plane iteration is unstable at low angles.
 for i in 24:
  var middle := (near_distance+far_distance)*.5
  var point := origin+direction*middle
  if point.y > world.walk_height_at(point.x,point.z):near_distance = middle
  else:far_distance = middle
 return origin+direction*((near_distance+far_distance)*.5)

func _select(animal: Node3D) -> void:
 if selected:selected.set_selected(false)
 selected = animal
 if selected:selected.set_selected(true)
 hud.select_animal(selected.animal_id if selected else -1)

func _pet(id: int) -> bool:
 var data := Farm.get_animal(id)
 if data.is_empty():return false
 var before: float=data["pet_at"]
 Farm.pet(id)
 if float(data["pet_at"])==before:return false
 var actor: Node3D=residents.get_node_or_null("Animal_%d"%id)
 if actor:actor.react()
 return true

func _collect(id: int) -> void:
 var actor: Node3D=residents.get_node_or_null("Animal_%d"%id)
 if Farm.collect(id)>0 and actor:actor.react()

func zoom(amount: float) -> void:
 var limits := camera_zoom_limits()
 # Smaller steps near an animal preserve control over the new close-up range.
 var step_scale:=clampf(_camera_size/18.,.18,1.)
 _camera_size = clampf(_camera_size+amount*step_scale,limits.x,limits.y)
 _camera_dirty=true

func camera_zoom_limits() -> Vector2:
 # Compact west/east farm spans about 75m by 33m; leave the HUD
 # allowance and manual zoom without restoring the oversized old viewport.
 if desktop_mode:return Vector2(6.0,96.0)
 if building_editor and building_editor.active:return Vector2(4.2,130.0)
 if field_control and field_control.active:return Vector2(3.2,32.0)
 match _view_mode:
  1:return Vector2(3.0,22.0)
  2:return Vector2(4.2,_framed_field_limit)
  3:return Vector2(4.2,80.0)
  4:return Vector2(4.2,130.0)
 return Vector2(4.2,105.0)

func _face_location(place: Vector3) -> void:
 var offset:=place-field_control.position
 if Vector2(offset.x,offset.z).length_squared()>.01:
  _camera_yaw=rad_to_deg(atan2(-offset.x,-offset.z))
  if field_control.first_person.active:field_control.first_person.pitch=0.
  _camera_dirty=true
 hud.show_toast("已朝向目的地 · 距离 %.1f 米"%Vector2(offset.x,offset.z).length())

func reset_camera() -> void:
 if hud:hud.dismiss_navigation()
 if field_control and field_control.active and not desktop_mode and not building_editor.active:
  if field_control.first_person.active:return
  _camera_size=field_control.FOLLOW_SIZE;_camera_pitch=34.
  _pan=Vector3.ZERO;_update_camera();return
 _view_mode = 0
 _pan = Vector3.ZERO
 _camera_size = WorldScript.VIEW_SIZE
 _camera_target = WorldScript.VIEW_TARGET
 _camera_yaw = WorldScript.VIEW_YAW
 _camera_pitch = WorldScript.VIEW_PITCH
 _update_camera()

func set_view(index: int) -> void:
 if field_control and field_control.active and not desktop_mode:
  hud.show_toast("使用视角按钮选择观景后，可调整景观机位")
  return
 reset_camera()
 _view_mode = index
 if index == 1:
  _camera_target = (selected.position+Vector3.UP*selected.height*.56 if selected else Vector3(-3.7,1.0,5.65))
  _camera_size = 8.8
  _camera_pitch = 34.0
 elif index == 2:
  var fit:=OrbitFraming.fields_frame(world,_lens_aspect(),desktop_mode)
  _camera_target=fit["target"];_camera_size=fit["size"];_framed_field_limit=maxf(32.,_camera_size)
  _camera_yaw=0.;_camera_pitch=OrbitFraming.FIELD_PITCH
 elif index == 3:
  _camera_target=Vector3(-8.0,.9,-14.7);_camera_size=18.5;_camera_yaw=0;_camera_pitch=42.0
 elif index == 4:
  _camera_target=Vector3(-3.6,.8,-7.3);_camera_size=44.0;_camera_yaw=0;_camera_pitch=58.0
 _update_camera()

func _lens_aspect()->float:
 var size_px:=get_viewport().get_visible_rect().size
 return size_px.x/maxf(1.,size_px.y)

func _free_follow_orbit()->bool:
 return (_world_ready and selected_view==PlayView.THIRD and field_control.active and not field_control.first_person.active
  and not view_override() and not farmhouse_visit.active and not pipe_editor.active and not order_field_locator.active
  and not forge_station.active and not (intro and intro.active) and not field_control.riding.busy()
  and world.lake_harbor.field!=field_control)

func _ease_camera(delta: float) -> void:
 var previous=world.camera.global_transform;var previous_size=world.camera.size
 _update_camera()
 var desired=world.camera.global_transform;var desired_size=world.camera.size
 var following:=_free_follow_orbit()
 var pivot:=_camera_target+_pan
 # Reclaim room gradually when stepping out from a wall. Retraction below
 # remains immediate; only a widening third-person boom gets the softer ease.
 var extending:bool=following and pivot.distance_to(desired.origin)>pivot.distance_to(previous.origin)+.14
 var blend:=1.-exp(-delta*(8. if extending else 22.))
 var pose:Transform3D=previous.interpolate_with(desired,blend)
 if following and pose.origin.distance_squared_to(desired.origin)>.000001:
  # A blend between two safe endpoints can still cut a corner through a wall.
  var safe:=_field_orbit.guard(world,pivot,pose.origin,world.camera.near,_lens_aspect())
  if not safe.is_equal_approx(pose.origin):
   pose.origin=safe
   if (pivot-safe).cross(Vector3.UP).length_squared()>.00000001:pose=pose.looking_at(pivot,Vector3.UP)
 world.camera.global_transform=pose;world.camera.size=lerpf(previous_size,desired_size,blend)
 _camera_dirty=world.camera.global_position.distance_to(desired.origin)>.0005 or world.camera.global_basis.get_rotation_quaternion().angle_to(desired.basis.get_rotation_quaternion())>.0001 or absf(world.camera.size-desired_size)>.001

# WASD pans the observation camera on the ground plane, sharing the exact pan
# limits of the middle-mouse drag. Speed follows the current zoom so a key press
# covers the same fraction of the screen at every distance.
func _move_view(delta: float) -> void:
 if not get_window().has_focus():return
 if hud and hud.modal_open():return
 if decorating and decorating.active:return
 if intro and intro.active:return
 if get_viewport().gui_get_focus_owner() is LineEdit:return
 var axis:=_wasd()
 if axis == Vector2.ZERO:return
 axis = axis.normalized()
 var right: Vector3 = world.camera.global_basis.x
 var forward := Vector3(-world.camera.global_basis.z.x,0,-world.camera.global_basis.z.z).normalized()
 _pan += (right*axis.x+forward*axis.y)*world.camera.size*.75*delta
 _clamp_pan()
 _camera_dirty=true

func _wasd() -> Vector2:
 var axis:= Vector2.ZERO
 if Input.is_physical_key_pressed(KEY_W):axis.y += 1.0
 if Input.is_physical_key_pressed(KEY_S):axis.y -= 1.0
 if Input.is_physical_key_pressed(KEY_D):axis.x += 1.0
 if Input.is_physical_key_pressed(KEY_A):axis.x -= 1.0
 return axis.normalized()

func _clamp_pan() -> void:
 _pan.x=clampf(_pan.x,-60.-_camera_target.x,48.-_camera_target.x)
 _pan.z=clampf(_pan.z,-57.-_camera_target.z,36.-_camera_target.z)

func _update_camera() -> void:
 if field_control and field_control.first_person.active and not view_override():
  field_control.first_person.sync_camera()
  return
 _camera_dirty=false
 var limits := camera_zoom_limits()
 _camera_size = clampf(_camera_size,limits.x,limits.y)
 var fishing_view: bool=is_instance_valid(fishing) and fishing.stage!=fishing.Stage.IDLE
 var minimum_pitch:=8. if fishing_view else (20. if field_control and field_control.active else (24. if _view_mode==1 else 30.))
 _camera_pitch=clampf(_camera_pitch,minimum_pitch,72.)
 _camera_yaw=wrapf(_camera_yaw,-180.,180.)
 world.camera.size = _camera_size
 world.camera.projection = Camera3D.PROJECTION_ORTHOGONAL if desktop_mode else Camera3D.PROJECTION_PERSPECTIVE
 world.camera.fov = WorldScript.VIEW_FOV
 var yaw := deg_to_rad(_camera_yaw)
 var pitch := deg_to_rad(_camera_pitch)
 var distance := 40.0 if desktop_mode else _camera_size*.5/tan(deg_to_rad(WorldScript.VIEW_FOV*.5))
 var offset := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
 var pivot:=_camera_target+_pan
 var eye:=pivot+offset
 if _free_follow_orbit():eye=_field_orbit.guard(world,pivot,eye,world.camera.near,_lens_aspect())
 world.camera.look_at_from_position(eye,pivot)

func toggle_desktop() -> void:
 hud.dismiss_navigation()
 var window := get_window()
 desktop_mode = not desktop_mode
 if desktop_mode:
  _desktop_saved_view=frame_snapshot()
  field_control.settle_residents()
  field_control.first_person.update_pointer()
  field_control.hide()
  _desktop_saved_window_mode = window.mode
  _normal_size = window.size
  _normal_pos = window.position
  window.mode = Window.MODE_WINDOWED
  window.borderless = true
  window.always_on_top = true
  window.transparent = true
  get_viewport().transparent_bg = true
  window.content_scale_size = Vector2i(1440,900)
  _camera_target = Vector3(-3.15,.8,2.10)
  _camera_size = 61.0
  _camera_yaw = 22.0
  _camera_pitch = 34.0
  _pan = Vector3.ZERO
  _update_camera()
  world.environment.background_mode = Environment.BG_CLEAR_COLOR
  world.background_land.visible = false
  world.set_wilds_visible(false)
  for edge in world.island_edges:edge.show()
  var screen := DisplayServer.screen_get_usable_rect()
  window.size = Vector2i(960,600)
  window.position = screen.position+screen.size-window.size-Vector2i(18,18)
  hud.show_toast("桌面陪伴已开启 · 拖动窗口上沿移动 · Esc 返回")
 else:
  window.transparent = false
  get_viewport().transparent_bg = false
  world.environment.background_mode = Environment.BG_SKY if world.environment.sky else Environment.BG_COLOR
  world.background_land.visible = true
  world.set_wilds_visible(true)
  for edge in world.island_edges:edge.hide()
  window.borderless = false
  window.always_on_top = false
  window.content_scale_size = Vector2i(1920,1080)
  restore_frame(_desktop_saved_view)
  window.size = _normal_size
  window.position = _normal_pos
  window.mode = _desktop_saved_window_mode as Window.Mode
  hud.show_toast("回到完整牧场")
 _apply_quality()

func _companion_action(id: int) -> void:
 var actor: Node3D=residents.get_node_or_null("Animal_%d"%id)
 if not actor or not actor.adventure:return
 if actor.adventure.phase=="home":actor.adventure.request_trip()
 _camera_target=actor.position+Vector3.UP*.3;_pan=Vector3.ZERO;_camera_size=7.;_update_camera()
