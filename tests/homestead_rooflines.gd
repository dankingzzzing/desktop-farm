extends SceneTree

const Layout := preload("res://scripts/ranch_layout.gd")
const SITES := ["house","warehouse","kitchen"]
const ROOFS := ["QWorkshopBuiltRoof","SortingSkylights","CopperBakehouse"]
const DETAILS := ["HoneyGlass","LoadingTackle","DryingBundles"]
const ANNEX := ["WorkshopAnnex","SortingAnnex","KitchenPrepWing"]
const EXTENTS := [Vector2(1.22,1.94),Vector2(1.55,2.08),Vector2(2.39,.90)]

var farm: Node
var game: Node3D
var sites: Node3D
var checks:=0
var failures:=0
var board: Image

func _initialize() -> void:
 create_timer(105.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 return ok

func key(code: Key) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 game._input(event)

func press(id: String) -> bool:
 var button:=game.hud.root.find_child(id,true,false) as Button
 if not button or not button.is_visible_in_tree() or button.disabled:return false
 button.pressed.emit()
 return true

func build(id: String,tier: int) -> bool:
 var rules=farm.construction
 key(KEY_B)
 if not check(game.hud.buildings.panel.visible and press("BuildSite_"+id) and press("StartConstruction") and rules.active_job().get("id")==id,"B opens real construction for %s %d: %s"%[id,tier,rules.get_block_reason(id)]):return false
 game.hud.close_modals()
 if rules.awaiting_materials() and not check(rules.deliver_materials(),"first foundation delivery"):return false
 var i:=SITES.find(id)
 var root3d: Node3D=sites.sites[id].variants
 var duration: float=rules.active_job().duration
 for step in 3:
  if step>0:rules.tick(duration*.36)
  sites.refresh()
  if i<0:continue
  check(rules.level(id)==tier-1,"perks not granted early")
  check((root3d.find_child(DETAILS[i],true,false)!=null)==(tier==3 or tier==2 and step==2),"second grade detail at roof closure only: "+id)
  check((root3d.find_child(ROOFS[i],true,false)!=null)==(tier==3 and step==2),"third grade roof at closure only: "+id)
 rules.tick(duration)
 farm.changed.emit()
 sites.refresh()
 return check(rules.level(id)==tier and rules.active_job().is_empty(),"finish "+id)

func verify(i: int,tier: int) -> void:
 var id: String=SITES[i]
 var spec: Dictionary=sites.sites[id]
 var model: Node3D=spec.variants
 var roof:=model.find_child(ROOFS[i],true,false) as MeshInstance3D
 check(model.find_children(DETAILS[i],"MeshInstance3D",true,false).size()==int(tier>=2),"one second grade fitting: "+id)
 check((roof!=null)==(tier==3),"third grade roof: "+id)
 var count:=int(tier>=2 and i<2)*2+int(tier==3)
 check(spec.blockers.size()==count,"unchanged number of posts and annex blocks: "+id)
 if tier>=2 and i<2:
  for post in spec.blockers.slice(0,2):
   check(post.rect.size.is_equal_approx(Vector2(.32,.32)),"only the old pier is solid")
 if tier<3 or roof==null:return
 var bounds:=roof.get_aabb()
 var annex:=model.find_child(ANNEX[i],true,false) as Node3D
 var block: Dictionary=spec.blockers.back()
 var center:=Vector2(annex.global_position.x,annex.global_position.z)
 check(block.rect.size.is_equal_approx(EXTENTS[i]) and block.rect.get_center().is_equal_approx(center),"annex remains inside surveyed plot: "+id)
 check(roof.get_parent()==annex and roof.mesh.get_surface_count()==1 and bounds.position.y>1.60,"single high roof batch: "+id)
 check(bounds.size.x<=EXTENTS[i].x+.28 and bounds.size.z<=EXTENTS[i].y+.28,"eaves stay within former overhang: "+id)
 check(model.find_children(ROOFS[i],"MeshInstance3D",true,false).size()==1,"no duplicated roof: "+id)
 var arrays:=roof.mesh.surface_get_arrays(0)
 var pts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var bad:=0
 for n in range(0,indices.size(),3):
  var p:=pts[indices[n]]
  if (pts[indices[n+1]]-p).cross(pts[indices[n+2]]-p).length_squared()<1e-16:bad+=1
 print("ROOF ",id," triangles=",indices.size()/3," degenerate=",bad," bounds=",bounds)
 check(bad==0,"no collapsed faces: "+id)

func move(i: int) -> void:
 var layout=game.world.buildings
 var model: Node3D=sites.sites[SITES[i]].variants
 var id: String=sites.building_id(SITES[i])
 var before: Vector3=model.find_child(ROOFS[i],true,false).global_position
 var old_area: Rect2=layout.footprint(id)
 var original: Array=sites.sites[SITES[i]].blockers.duplicate(true)
 var delta:=Vector2.INF
 for x in range(-24,33,2):
  for z in range(-26,29,2):
   if layout.check(id,Vector2(x,z),game.residents).has("shift"):
    delta=Vector2(x,z)
    break
  if delta.is_finite():break
 if not check(delta.is_finite() and layout.commit(id,delta,game).has("shift"),"F9 destination: "+id):return
 check(layout.footprint(id).position.is_equal_approx(old_area.position+delta) and layout.footprint(id).size==old_area.size,"movable footprint unchanged")
 check(model.find_child(ROOFS[i],true,false).global_position.is_equal_approx(before+layout.displacement(id)),"annex travels exactly once")
 for j in original.size():
  var box: Rect2=sites.sites[SITES[i]].blockers[j].rect
  check(box.position.is_equal_approx(original[j].rect.position+delta) and box.size==original[j].rect.size,"individual blocker follows move")
 check(layout.commit(id,Vector2.ZERO,game).has("shift") and model.find_child(ROOFS[i],true,false).global_position.is_equal_approx(before),"return to authored location")

func compare(i: int,tier: int) -> void:
 var target: Vector2=[Layout.HOUSE+Vector2(0,.6),Layout.WAREHOUSE+Vector2(.42,2.13),game.world.kitchen.world_point(Vector2(0.,.38))][i]
 game.hud.root.hide()
 game._camera_target=game.world.ground_position(target)+Vector3.UP*[2.71,1.42,1.29][i]
 game._camera_pitch=[34.,33.,31.][i]
 game._camera_yaw=[-24.,22.,18.][i]
 game._pan=Vector3.ZERO
 game._camera_size=[8.85,6.85,5.02][i]
 game._update_camera()
 for k in 4:await process_frame
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 var cell:=Vector2i(704,440)
 frame.resize(cell.x,cell.y,Image.INTERPOLATE_LANCZOS)
 if not board:
  board=Image.create_empty(cell.x*3+12,cell.y*3+12,false,frame.get_format())
  board.fill(Color("fff2da"))
 board.blit_rect(frame,Rect2i(Vector2i.ZERO,cell),Vector2i(tier-1,i)*(cell+Vector2i(6,6)))
 game.hud.root.show()

func eye_height(images: bool) -> void:
 key(KEY_F7)
 var player: Node3D=game.field_control
 var camera: Camera3D=game.world.camera
 key(KEY_C)
 if not check(player.first_person.active,"C enters first person"):return
 for i in 3:
  var p: Vector2=[Vector2(2.75,-3.35),Vector2(11.75,-3.21),game.world.kitchen.world_point(Vector2(0.,3.20))][i]
  player.position=Vector3(p.x,player.floor_height(p),p.y)
  player.velocity=Vector2.ZERO
  player.avatar.reset_feet()
  game._camera_yaw=[0.,-7.,rad_to_deg(game.world.kitchen.YAW)][i]
  player.first_person.pitch=[-20.,-17.,-19.][i]
  game._update_camera()
  check(camera.global_position.distance_to(player.position+Vector3.UP*player.first_person.EYE_HEIGHT)<.001 and camera.fov==player.first_person.FOV,"eye-level view: "+SITES[i])
  if images:
   game.hud.root.hide()
   for k in 5:await process_frame
   await RenderingServer.frame_post_draw
   var frame:=root.get_texture().get_image()
   frame.resize(928,580,Image.INTERPOLATE_LANCZOS)
   check(frame.save_png(farm.save_dir.path_join(SITES[i]+".png"))==OK,"save first person")
   game.hud.root.show()
 key(KEY_ESCAPE)
 key(KEY_F7)

func run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 if not farm.test_mode or not Array(args).any(func(arg):return arg.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 print("UPGRADE_PID ",OS.get_process_id())
 farm.new_farm(false)
 farm.coins=5000
 farm.construction.operations.grant_materials(500,500)
 farm.campaign.state().chapter=2
 farm.minute=680.
 farm.weather="sun"
 farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 sites=game.world.homestead
 if game.field_control.active:game.toggle_field_mode()
 await create_timer(.3).timeout
 var layout=game.world.buildings
 var footprints: Array=[layout.footprint("farmhouse"),layout.footprint("warehouse")]
 for tier in range(1,4):
  if tier<=2 and not build("fields",tier):
   quit(1)
   return
  for i in 3:
   var id: String=SITES[i]
   if not build(id,tier):
    quit(1)
    return
   verify(i,tier)
   if tier==1:
    var real: Array=sites.sites[id].blockers.duplicate(true)
    sites.try_finish(id,2)
    check(sites.sites[id].variants.find_child(ROOFS[i],true,false)!=null and sites.sites[id].blockers==real and farm.construction.level(id)==1,"preview does not grant a room: "+id)
    sites.try_finish()
    verify(i,tier)
  check(farm.construction.operations.capacity()==[8,24,40][tier-1] and is_equal_approx(farm.construction.work_time(100.),[100.,80.,70.][tier-1]),"real warehouse and house perks")
  check(footprints==[layout.footprint("farmhouse"),layout.footprint("warehouse")],"authored F9 footprints stable")
  if "--roof-images" in args:
   await create_timer(.43).timeout
   for i in 3:await compare(i,tier)
 if board:check(board.save_png(farm.save_dir.path_join("rooflines.png"))==OK,"save in-world comparison")
 await eye_height("--roof-images" in args)
 for i in 2:move(i)
 check(farm.load_game(false) and SITES.all(func(id):return farm.construction.level(id)==3),"actual upgrades survive save")
 game.queue_free()
 await process_frame
 await create_timer(.25).timeout
 print("ROOFLINES ",checks-failures,"/",checks)
 quit(int(failures>0))
