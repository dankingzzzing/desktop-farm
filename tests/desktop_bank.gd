extends SceneTree

# --script res://tests/desktop_bank.gd -- --test --save-dir=<empty folder>
# With a display, also drive F8, the gate, F9, reload and check real screen alpha.
const Land=preload("res://scripts/compact_land.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
var farm: Node
var game: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 print("DESKTOP_BANK_PID ",OS.get_process_id())
 create_timer(150.).timeout.connect(func():quit(3))
 call_deferred("run")

func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:
  push_error(label)
  failures+=1
 return ok

func key(code: Key) -> void:
 for pressed in [true,false]:
  var event:=InputEventKey.new()
  event.keycode=code
  event.physical_keycode=code
  event.pressed=pressed
  root.push_input(event,true)

func load_world() -> void:
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 await process_frame

func inspect_mesh() -> void:
 var world: Node3D=game.world
 var top:=world.ground_root.get_node("DesktopBank") as MeshInstance3D
 var base:=world.ground_root.get_node("DesktopBankBase") as MeshInstance3D
 var edge:=world.ground_root.get_node("DesktopCutEarthEdge") as MeshInstance3D
 var ground:=world.ground_root.get_node("CompactFarmGround") as MeshInstance3D
 check(not top.is_visible_in_tree() and not base.is_visible_in_tree() and not edge.is_visible_in_tree(),"ordinary terrain unchanged")
 check(top.material_override==ground.material_override and base.material_override==edge.material_override,"share grass and earth")
 var faces:=top.mesh.get_faces()
 var mesh:=top.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
 var floor_vertices: PackedVector3Array=base.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var main_vertices: PackedVector3Array=ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var seam:=0
 var capped:=true
 var aligned:=true
 var wound:=true
 for i in vertices.size():
  var v:=vertices[i]
  if is_equal_approx(v.z,-13.2):
   seam+=1
   aligned=aligned and main_vertices.has(v)
  capped=capped and (v-floor_vertices[i]).is_equal_approx(Vector3.UP*Land.EARTH_DEPTH)
 for i in range(0,faces.size(),3):
  wound=wound and (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).y<-.00001
 check(seam>26 and aligned,"every shared vertex uses the original ground")
 check(capped and wound,"closed underside and well-oriented surface triangles")
 var through:=0
 var border: PackedVector3Array=edge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 for p in border:
  if is_equal_approx(p.z,-13.2) and p.x>8. and p.x<16.4:through+=1
 check(through==0,"old internal cut wall removed")
 print("DESKTOP_BANK seam=",seam," vertices=",vertices.size()," triangles=",faces.size()/3)

func capture(title: String) -> void:
 game.hud.toast_timer=0.
 game.hud.toast.hide()
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_png(farm.save_dir.path_join(title+".png"))==OK,"render "+title)
 check(game.desktop_mode and root.transparent_bg and not game.world.background_land.visible and not game.world.lake_harbor.boat.is_visible_in_tree(),"no sky, woodland or boat: "+title)
 var camera: Camera3D=game.world.camera
 var factor:=Vector2(image.get_size())/root.get_visible_rect().size
 var layout: RefCounted=game.world.buildings
 var pen: Rect2=layout.footprint("rabbits")
 var holes:=0
 var samples:=0
 for i in 13:
  for j in 8:
   var p:=pen.position+pen.size*Vector2((i+.5)/13.,(j+.5)/8.)
   var pixel:=Vector2i(camera.unproject_position(game.world.walk_position(p))*factor)
   if not Rect2i(Vector2i.ZERO,image.get_size()).has_point(pixel):continue
   samples+=1
   if image.get_pixelv(pixel).a<.95:holes+=1
 print(title," size=",image.get_size()," samples=",samples," holes=",holes)
 check(samples==104 and holes==0,"solid ground under pen: "+title)
 if title in ["farm","restored"]:check(image.get_pixel(5,5).a<.01 and image.get_pixel(image.get_width()-6,5).a<.01,"corner transparency: "+title)

func check_ownership() -> void:
 var world: Node3D=game.world
 var shift: Vector3=world.buildings.displacement("rabbits")
 var props: Dictionary={}
 var intact:=true
 for member in world.buildings.sites.rabbits.members:
  if not is_instance_valid(member.node):
   intact=false
   continue
  var asset: String=member.node.get_meta("source_asset","")
  if asset in ["forest_log","hay_bundle","kitchen_herbs"]:
   props[asset]=props.get(asset,0)+1
   intact=intact and member.node.position.is_equal_approx(member.position+shift) and member.node.is_visible_in_tree()
 check(intact and props.get("forest_log",0)==2 and props.get("hay_bundle",0)==1 and props.get("kitchen_herbs",0)==3,"F9 owns all six loose rabbit props")
 var gate: Dictionary=world.gates.entries.filter(func(entry):return entry.zone=="rabbits")[0]
 var pen: Dictionary=Layout.ZONES.rabbits
 var anchor: Vector3=world.ground_position(Vector2(pen.rect.position.x,pen.gate_z))
 check(gate.centre.is_equal_approx(anchor+Vector3.UP*gate.height*.5+shift),"gate and pick centre moved exactly once")
 var sides:=0
 for item in world.island_edges:
  if not is_instance_valid(item):
   check(false,"freed desktop cut")
  elif item.name=="DesktopYardCut":
   sides+=1
   check(item.is_visible_in_tree()==game.desktop_mode,"relocated lip in desktop only")
 check(sides==(0 if shift.is_zero_approx() else 1),"one matching cut for relocated foundation")

func move_pen(target: Vector2) -> void:
 key(KEY_F9)
 var editor: CanvasLayer=game.building_editor
 if not check(editor.active and not game.desktop_mode,"F9 restores the whole map"):return
 editor._locate(game.world.buildings.sites.keys().find("rabbits")+1)
 editor._move_to(target)
 key(KEY_ENTER)
 check(game.world.buildings.horizontal("rabbits").is_equal_approx(target),"place rabbit pen: "+editor.status.text)
 key(KEY_F9)
 check(game.desktop_mode and not editor.active,"editor returns to F8")
 await process_frame
 check_ownership()

func frame_pen() -> void:
 var center: Vector2=game.world.buildings.footprint("rabbits").get_center()
 game._camera_target=game.world.walk_position(center)+Vector3.UP*.4
 game._camera_pitch=38.
 game._camera_yaw=-32.
 game._camera_size=10.8
 game._pan=Vector3.ZERO
 game._update_camera()

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Requires --test and empty --save-dir")
  quit(2)
  return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.construction.data().levels.barns=3
 farm.gates.rabbits=false
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 await load_world()
 inspect_mesh()
 check_ownership()
 if DisplayServer.get_name()!="headless":
  key(KEY_F8)
  key(KEY_V)
  await capture("farm")
  frame_pen()
  await capture("yard")
  var gate: Dictionary=game.world.gates.entries.filter(func(entry):return entry.zone=="rabbits")[0]
  var point: Vector2=game.world.camera.unproject_position(gate.centre)
  for pressed in [true,false]:
   var click:=InputEventMouseButton.new()
   click.button_index=MOUSE_BUTTON_LEFT
   click.position=point
   click.global_position=point
   click.pressed=pressed
   root.push_input(click,true)
  check(farm.gates.rabbits,"real gate responds to click in F8")
  key(KEY_V)
  var target:=Vector2.INF
  for x in range(28,-43,-2):
   for z in range(38,-12,-2):
    if (absf(x)>8. or absf(z)>6.) and game.world.buildings.check("rabbits",Vector2(x,z),game.residents).has("shift"):
     target=Vector2(x,z)
     break
   if target.is_finite():break
  print("F9 shift=",target)
  if check(target.is_finite(),"found a legal destination"):
   await move_pen(target)
   frame_pen()
   key(KEY_V)
   await capture("moved")
   key(KEY_V)
   key(KEY_F8)
   check(farm.save_game() and farm.load_game(false),"reload moved farm")
   await load_world()
   check(game.world.buildings.horizontal("rabbits").is_equal_approx(target),"relocation persisted")
   check_ownership()
   key(KEY_F8)
   await move_pen(Vector2.ZERO)
   key(KEY_V)
   await capture("restored")
   key(KEY_V)
   key(KEY_F8)
   key(KEY_F7)
   check(not game.desktop_mode and game.field_control.active and game.world.background_land.visible and game.world.island_edges.all(func(n):return not n.visible),"F7 restores original terrain")
 print("DESKTOP_BANK checks=",checks," failures=",failures)
 quit(1 if failures else 0)
