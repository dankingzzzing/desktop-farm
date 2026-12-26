extends SceneTree
## Tests the shipping input router, real planning camera and live grid projection.
const Grid=preload("res://scripts/farm_pipe_grid.gd")
var game:Node3D
var farm:Node
var n:=0
var failed:=0

func _initialize() -> void:
 print("PIPE_EDITOR_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String) -> bool:
 n+=1
 if not ok:
  failed+=1
  push_error("PIPE_EDITOR_FAIL "+label)
 return ok

func key(code:Key) -> void:
 if code==KEY_C and not game.pipe_editor.active:
  if game.field_control.active:game.hud.field_toggle.item_selected.emit(game.PlayView.THIRD if game.field_control.first_person.active else game.PlayView.FIRST)
  return
 var e:=InputEventKey.new()
 e.keycode=code;e.pressed=true
 game._input(e)

func click(pos:Vector2,index:MouseButton=MOUSE_BUTTON_LEFT) -> void:
 var e:=InputEventMouseButton.new()
 e.position=pos;e.button_index=index;e.pressed=true
 root.push_input(e,true)
 var up:=e.duplicate() as InputEventMouseButton
 up.pressed=false
 root.push_input(up,true)

func screen(at:Vector2i) -> Vector2:
 return game.pipe_editor.camera.unproject_position(Grid.point(game.world,0,at))

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2);return
 game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
 root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1060,660)
 await process_frame
 var live:Camera3D=root.get_camera_3d()
 var before:=live.global_transform
 var position:Vector3=game.field_control.global_position
 farm.coins=350
 if not check(game.open_pipe_editor(0),"open actual build controller"):
  quit(1);return
 await process_frame
 var edit:Node3D=game.pipe_editor
 check(root.get_camera_3d()==edit.camera and not game.hud.visible and edit.toolbar.is_visible_in_tree(),"dedicated lens and toolbar own the view")
 for y in 5:
  for x in 7:
   var at:=Vector2i(x,y)
   var pos:=screen(at)
   check(root.get_visible_rect().has_point(pos) and not edit.toolbar.get_global_rect().has_point(pos) and Grid.pick(game.world,0,pos)==at,"projected field cell outside toolbar & picks exact "+str(at))
 for view:Vector2i in [Vector2i(900,600),Vector2i(2560,1080)]:
  root.size=view
  await process_frame
  var visible:=true
  for y in 5:
   for x in 7:
    var at:=Vector2i(x,y)
    var pos:=screen(at)
    visible=visible and root.get_visible_rect().has_point(pos) and not edit.toolbar.get_global_rect().has_point(pos) and Grid.pick(game.world,0,pos)==at
  check(visible,"at "+str(view)+" every cell still visible/selectable on resize")
 root.size=Vector2i(1060,660)
 await process_frame
 edit.select_cell(Vector2i(6,1))
 check(edit.preview._last_cells==[Vector2i(6,2),Vector2i(6,1)] and edit.preview._last_valid,"world ghost displays physical link to inlet before purchase")
 edit.select_cell(Vector2i(3,1))
 var status:=edit.toolbar.find_child("PipeHoverQuote",true,false) as Label
 check(not edit.preview._last_valid and status!=null and "通道" in status.text,"blocked crop has a crossed ghost and a specific failure reason")
 var route:=[Vector2i(6,1),Vector2i(6,0),Vector2i(5,0)]
 click(screen(Vector2i(6,2)))
 check(farm.coins==350 and not farm.irrigation_network_state(0).active,"fixed source rejects build without switching cart or charging")
 click(screen(Vector2i(5,1)))
 check(farm.coins==350 and not game.hud.modal_open(),"crop rejects brush without triggering crop care")
 for at:Vector2i in route:click(screen(at))
 check(farm.coins==332 and farm.irrigation_network_state(0).pipes.size()==3,"actual clicks lay three contiguous segments")
 check("已铺设" in status.text,"successful click shows paid confirmation, not duplicate error")
 edit.select_cell(Vector2i(6,1))
 var select_remove:=edit.toolbar.find_child("PipeToolRemove",true,false) as Button
 if check(select_remove!=null,"real in-world tool button") and is_instance_valid(select_remove):
  click(select_remove.get_global_rect().get_center())
  check(edit.action=="remove" and farm.coins==332 and farm.irrigation_network_state(0).pipes.size()==3,"toolbar clicks select tool only, do not dig behind UI")
 key(KEY_1)
 click(screen(route[0]))
 check(farm.coins==332,"repeated click cannot buy same segment twice")
 key(KEY_2)
 click(screen(route[-1]))
 check(farm.coins==324 and farm.irrigation_network_state(0).wet==[2] and not farm.irrigation_network_state(0).open,"install nozzle; exact connected plot and no automatic opening")
 key(KEY_3)
 click(screen(route[0]))
 check(farm.coins==324 and farm.irrigation_network_state(0).wet.is_empty(),"real removal breaks water path without refund")
 key(KEY_E);key(KEY_F7);key(KEY_SPACE)
 check(edit.active and game.field_control.global_position.is_equal_approx(position) and not game.hud.modal_open(),"construction absorbs farm input")
 key(KEY_ESCAPE)
 check(not edit.active and game.hud.visible and not edit.toolbar.is_visible_in_tree() and root.get_camera_3d()==live and live.global_transform.is_equal_approx(before),"close restores exact previous pose/HUD, no leftover preview")
 check(game.open_pipe_editor(0),"reopen with existing infrastructure")
 click(screen(Vector2i(0,3)),MOUSE_BUTTON_RIGHT)
 check(not edit.active and root.get_camera_3d()==live,"right-click exits without laying or spending")
 key(KEY_C)
 var was_walk:bool=game.field_control.first_person.active
 var walk_pose:=live.global_transform
 if check(was_walk and game.open_pipe_editor(0),"first-person can enter survey without toggling modes"):
  game._process(.01)
  key(KEY_ESCAPE)
  check(game.field_control.first_person.active and root.get_camera_3d()==live and live.global_transform.is_equal_approx(walk_pose),"first-person pose, mode and original camera survive survey")
  key(KEY_C)
 check(not game.open_pipe_editor(-1),"closed section is not editable")
 await process_frame
 print("FARM_PIPE_EDITOR_RESULT ",n-failed,"/",n)
 game.queue_free();await process_frame;await process_frame;quit(int(failed>0))
