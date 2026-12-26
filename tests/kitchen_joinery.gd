extends SceneTree

# --headless -s res://tests/kitchen_joinery.gd -- --test --save-dir=<empty>
# Omit --headless and add --interior-images for the real camera + worktop sheet.
const JOINERY:=preload("res://scripts/kitchen_joinery.gd")
const SOUP:={"carrot":2,"cabbage":1,"tomato":1}
var farm: Node
var game: Node3D
var sites: Node3D
var kitchen: Node3D
var checks:=0
var failures:=0
var sheet: Image
var pictures:=false

func _initialize() -> void:
 create_timer(114.).timeout.connect(func():quit(90))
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

func build(id: String,tier: int) -> bool:
 var rules=farm.construction
 if not check(rules.start(id),"start "+id+": "+rules.get_block_reason(id)):return false
 if rules.awaiting_materials() and not check(rules.deliver_materials(),"first delivery"):return false
 var duration: float=rules.active_job().duration
 rules.tick(duration*.79)
 sites.refresh()
 if id=="kitchen":check(kitchen._fitted_tier==tier-1,"no early interior")
 rules.tick(duration)
 sites.refresh()
 return check(rules.level(id)==tier and rules.active_job().is_empty(),"finish "+id)

func fit(tier: int) -> void:
 var part:=kitchen.get_node_or_null(NodePath(JOINERY.NAMES[tier-1])) as MeshInstance3D
 if not check(part!=null and part.is_visible_in_tree(),"correct interior %d"%tier):return
 var matches:=0
 for child in kitchen.get_children():
  if child.name in JOINERY.NAMES:matches+=1
 check(matches==1 and part.mesh.get_surface_count()==1,"single visible room batch")
 var bounds:=part.get_aabb()
 check(bounds.position.z>=-1.80 and bounds.end.z<=-.051 and bounds.position.x>=-2.50 and bounds.end.x<=2.50 and bounds.position.y>=.12 and bounds.end.y<=2.15,"interior clear of deck and eaves")
 var data:=part.mesh.surface_get_arrays(0)
 var points: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var collapsed:=0
 var tap:=0
 var faucet:=AABB(Vector3(1.145,1.28,-.978),Vector3(.07,.159,.314))
 for i in range(0,indices.size(),3):
  var a:=points[indices[i]]
  var b:=points[indices[i+1]]
  var c:=points[indices[i+2]]
  if (b-a).cross(c-a).length_squared()<1e-16:collapsed+=1
  if AABB(a,Vector3.ZERO).expand(b).expand(c).intersects(faucet):tap+=1
 print("KITCHEN ",part.name," triangles=",indices.size()/3," collapsed=",collapsed," faucet=",tap," bounds=",bounds)
 check(collapsed==0 and indices.size()<24000 and tap==0,"sound geometry, open faucet")
 check(is_equal_approx(kitchen.chimney_smoke.position.y,3.21 if tier>1 else 2.96),"smoke above flue")
 sites.refresh()
 check(kitchen._interior==part,"no rebuild on ordinary refresh")

func place_player(distance: float) -> void:
 var player: Node3D=game.field_control
 var p: Vector2=kitchen.world_point(Vector2(0,distance))
 player.position=Vector3(p.x,player.floor_height(p),p.y)
 player.velocity=Vector2.ZERO
 player.avatar.reset_feet()
 game._camera_yaw=rad_to_deg(kitchen.YAW)
 if player.first_person.active:
  var eye:Vector3=player.global_position+Vector3.UP*player.first_person.EYE_HEIGHT
  var direction:=eye.direction_to(kitchen.interaction_point())
  game._camera_yaw=rad_to_deg(atan2(-direction.x,-direction.z))
  player.first_person.pitch=-rad_to_deg(asin(direction.y))
 game._update_camera()
 player._update_prompt()

func capture(source: Viewport,tier: int,row: int) -> void:
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var frame:=source.get_texture().get_image()
 var cell:=Vector2i(704,440)
 if not sheet:
  sheet=Image.create_empty(cell.x*3+12,cell.y*2+6,false,frame.get_format())
  sheet.fill(Color("fff2da"))
 frame.convert(sheet.get_format())
 var factor:=minf(float(cell.x)/frame.get_width(),float(cell.y)/frame.get_height())
 var size:=Vector2i(roundi(frame.get_width()*factor),roundi(frame.get_height()*factor))
 frame.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
 var top:=0 if row==0 else cell.y+6
 sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,size),Vector2i((tier-1)*(cell.x+6)+(cell.x-size.x)/2,top))
 if tier==3 and row==1:sheet.crop(sheet.get_width(),top+size.y)

func walk_in(tier: int) -> void:
 game.hud.field_toggle.item_selected.emit(game.PlayView.THIRD)
 await process_frame
 var player: Node3D=game.field_control
 player.refresh_homestead_bounds()
 var p: Vector2=kitchen.world_point(Vector2(0,kitchen.RAMP_END+.08))
 var clear:=true
 for i in 20:
  var target:Vector2=kitchen.world_point(Vector2(0,kitchen.RAMP_END+.08-.10*(i+1)))
  if not player._clear(target,p,player.floor_height(p)):
   clear=false
   print("KITCHEN blocked ",target)
  p=target
 check(clear,"open front approach")
 check(is_equal_approx(kitchen.DECK.size.x*kitchen.DECK.size.y,18.),"expanded physical deck")
 # At eye-level, sweep across the wide entry instead of checking only a
 # single point. Serving station and back cabinets must not block it.
 var left: Vector2=kitchen.world_point(Vector2(-.80,.86))
 var right: Vector2=kitchen.world_point(Vector2(.80,.86))
 var traversable:=true
 var prior:=left
 for i in range(1,17):
  var at:=left.lerp(right,i/16.)
  if not player._clear(at,prior,player.floor_height(prior)):traversable=false
  prior=at
 check(traversable,"expanded deck has at least 1.60m clear lateral walk")
 place_player(.66)
 check(kitchen.can_use_from(player.position) and player._nearest_interaction().get("kind")=="kitchen","third-person prompt")
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 await process_frame
 place_player(1.22)
 check(player.first_person.active and player._nearest_interaction().get("kind")=="kitchen","first-person aim")
 if pictures:
  place_player(2.28)
  game.hud.root.hide()
  await capture(root,tier,0)
  game.hud.root.show()
 game.hud.field_toggle.item_selected.emit(game.PlayView.OVERVIEW)
 await process_frame

func worktops(tier: int) -> void:
 var ui=game.hud.kitchen_ui
 for item in SOUP:farm.lots.add(item,SOUP[item])
 ui.open()
 var steps=ui.steps
 if not check(steps.begin_experiment(SOUP,1,"pot"),"manual soup"):return
 # Render each real stage using one ticket. Whole recipe input is separately
 # exercised by cooking_workflow.gd; no synthetic marks are submitted here.
 for i in steps.sequence.size():
  if i>0:
   steps.stage=i
   steps._show_stage()
  await process_frame
  await process_frame
  var board=steps.game.worktop
  var name_tile: String=["","TerracottaTiles","BanquetSlate"][tier-1]
  var tile: MeshInstance3D=board.world.get_node_or_null(NodePath(name_tile)) if tier>1 else null
  check(board.draw_counter and (tier==1 or tile!=null and is_equal_approx(tile.get_aabb().end.y,board.TABLE_Y)),"level finish in "+steps.sequence[i].kind)
  var target:=Vector3(.27,board.TABLE_Y,-.33)
  check(board.surface(board.screen(target),board.TABLE_Y).distance_to(target)<.0001,"interaction plane "+steps.sequence[i].kind)
  if i==0 and pictures:await capture(board.viewport,tier,1)
 steps.cancel()
 game.hud.close_modals()
 if not check(farm.kitchen._reserve(farm,"veg_soup",SOUP,1,false),"start cooking"):return
 var duration: float=farm.kitchen_data.duration
 check(is_equal_approx(duration,12.*farm.campaign.cook_time()*[1.,.85,.70][tier-1]),"unchanged cooking modifier")
 kitchen.tick(.2)
 check(kitchen.spoon.visible and kitchen.soup.visible and kitchen.steam.emitting and kitchen.chimney_smoke.emitting,"working stove")
 if tier<3:
  var lid: Node3D=kitchen.lid
  var before: Dictionary=farm.kitchen_data.duplicate(true)
  var blocks: Array=sites.sites.kitchen.blockers.duplicate(true)
  sites.try_finish("kitchen",2)
  fit(3)
  check(farm.construction.level("kitchen")==tier and sites.sites.kitchen.blockers==blocks,"preview grants no perks or blockers")
  sites.try_finish()
  check(kitchen.lid==lid and farm.kitchen_data==before and kitchen.steam.emitting,"preview retains active job and animation")
  fit(tier)
 farm.kitchen.tick(farm,duration+.1)
 kitchen.tick()
 check(farm.kitchen_data.is_empty() and not kitchen.soup.visible and not kitchen.steam.emitting,"stove clears")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(v):return v.begins_with("--save-dir=") and v.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 print("KITCHEN_PID ",OS.get_process_id())
 pictures="--interior-images" in args and DisplayServer.get_name()!="headless"
 farm.new_farm(false)
 farm.coins=5000
 farm.construction.operations.grant_materials(200,200)
 farm.minute=680.
 farm.weather="sun"
 farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 sites=game.world.homestead
 kitchen=game.world.kitchen
 if game.field_control.active:game.toggle_field_mode()
 if pictures:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1280,800)
 await create_timer(.5).timeout
 check(not kitchen.visible and kitchen._interior==null,"no premature upgrade")
 if not build("house",1):quit(1);return
 for tier in range(1,4):
  if tier>1 and not build("warehouse",tier-1):break
  if not build("kitchen",tier):break
  fit(tier)
  check(sites.workstations.models.serving.visible==(tier>=2),"real counter access")
  await walk_in(tier)
  await worktops(tier)
 if sheet:check(sheet.save_png(farm.save_dir.path_join("kitchen.png"))==OK,"write sheet")
 check(farm.load_game(false) and farm.construction.level("kitchen")==3,"completed upgrade saves")
 sites.sync_layout()
 fit(3)
 # Reload can detach cached pond sources one frame before queue_free. Pull
 # forward the next mirror refresh rather than relying on a four-frame timer.
 var pond=game.weather_fx.pond_reflection
 pond._visibility_stamp=""
 pond._sync_static()
 var detached:=0
 var leaked:=0
 for group in pond.groups:
  for i in group.entries.size():
   var source: Variant=group.entries[i].source
   if not is_instance_valid(source) or source.is_inside_tree():continue
   detached+=1
   if not group.mm.get_instance_transform(i).basis.is_equal_approx(Basis.from_scale(Vector3.ZERO)):leaked+=1
 print("KITCHEN reload pond detached=",detached," leaked=",leaked)
 check(leaked==0 and not pond.groups.is_empty(),"detached reflection sources hidden")
 game.queue_free()
 await process_frame
 await create_timer(.25).timeout
 print("KITCHEN_JOINERY ",checks-failures,"/",checks)
 quit(int(failures>0))
