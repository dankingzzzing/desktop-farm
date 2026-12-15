extends SceneTree

const Layout:=preload("res://scripts/ranch_layout.gd")
const Rules:=preload("res://scripts/homestead_buildings.gd")
const IDS:=["house","fields","warehouse","coop","barns","mill"]
const VIEWS:=["house","warehouse","fields","mill","coop","cattle","sheep","pigs","rabbits","meadow"]

var game: Node3D
var farm: Node
var sites: Node3D
var checks:=0
var errors:=0
var boards: Dictionary={}

func _initialize() -> void:
 create_timer(110.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:
  errors+=1
  push_error(label)
 return ok

func press(id: String) -> bool:
 var button:=game.hud.root.find_child(id,true,false) as Button
 if not button or not button.is_visible_in_tree() or button.disabled:return false
 button.pressed.emit()
 return true

const FIRST:={"house":"LoftShutters","warehouse":"LoadingBraces","fields":"WheelStand","mill":"MillTransfer","coop":"NestLoft","barns":"DryRack"}
const FINAL:={"house":"WorkshopLights","warehouse":"ParcelCounter","fields":"BellHeader","mill":"GrainChute","coop":"WinterDrapes","barns":"RainCask"}

func verify(id: String,grade: int) -> void:
 var shell: Node3D=sites.sites[id].variants
 for stage in [2,3]:
  var label: String=FIRST[id] if stage==2 else FINAL[id]
  var expected:=Rules.BARN_ZONES.size() if id=="barns" else (2 if id=="fields" and stage==2 else 1)
  var pieces:=shell.find_children(label,"MeshInstance3D",true,false)
  check(pieces.size()==(expected if grade>=stage else 0),"fitting count %s %d %d"%[id,grade,stage])
  for part in pieces:
   check(part.mesh.get_surface_count()==1 and part.get_aabb().has_volume(),"one valid batch: "+label)

func move(id: String) -> void:
 var layout=game.world.buildings
 var key: String=sites.building_id(id)
 var feature: String=FINAL[id]
 var variants: Node3D=sites.sites[id].variants
 var before: Vector3=variants.find_child(feature,true,false).global_position
 var old_area: Rect2=layout.footprint(key)
 var delta:=Vector2.INF
 for x in range(-24,33,2):
  for z in range(-26,29,2):
   if layout.check(key,Vector2(x,z),game.residents).has("shift"):
    delta=Vector2(x,z)
    break
  if delta.is_finite():break
 if not check(delta.is_finite() and layout.commit(key,delta,game).has("shift"),"F9 relocate "+id):return
 check(layout.footprint(key).size==old_area.size and variants.find_child(feature,true,false).global_position.is_equal_approx(before+layout.displacement(key)),"F9 no double shift: "+id)
 check(layout.commit(key,Vector2.ZERO,game).has("shift") and variants.find_child(feature,true,false).global_position.is_equal_approx(before),"F9 return: "+id)

func mechanisms(tier: int) -> void:
 var ops=farm.construction.operations
 var wheels: Dictionary=sites.trades.wheels
 if not check(wheels.size()==3,"three working wheels"):return
 for i in [0,6]:
  if farm.plots[i].crop=="":farm.plant_plot(i,"carrot")
  farm.plots[i].moisture=12.
  farm.plots[i].progress=0.
 farm.lots.add("wheat",2)
 var north: Basis=wheels.north.basis
 var south: Basis=wheels.south.basis
 var mill: Basis=wheels.mill.basis
 sites.workstations.animate(.127)
 check(north==wheels.north.basis and south==wheels.south.basis and mill==wheels.mill.basis,"no idle motion")
 check(ops.irrigate("north") and ops.start_mill(),"dispatch real irrigation and milling")
 farm.paused=true
 sites.workstations.animate(.127)
 check(north==wheels.north.basis and mill==wheels.mill.basis,"pause freezes a live mill and race")
 farm.paused=false
 sites.workstations.animate(.127)
 check(north!=wheels.north.basis and mill!=wheels.mill.basis,"live jobs turn machinery")
 check((south!=wheels.south.basis)==(tier==3) and (farm.plots[6].moisture==100.)==(tier==3),"southern race turns only with linked flow")
 check(ops.mill_batch().get("qty")==tier+1,"actual recipe unchanged")
 farm.active_seconds+=24.
 ops.tick()
 north=wheels.north.basis
 mill=wheels.mill.basis
 sites.workstations.animate(.126)
 check(north==wheels.north.basis and mill==wheels.mill.basis,"stopped after deadlines")

func cutaway() -> void:
 for zone in Rules.BARN_ZONES+["poultry"]:
  var variant: Node3D=sites.upgrade_model(zone)
  var top:=variant.get_node("RaisedRoofVent") as Node3D
  var cover:=variant.get_node("InsulatedBrooder" if zone=="poultry" else "FeedLoft/RainCask") as Node3D
  sites.trades.set_cutaway(zone,true)
  check(not top.visible and not cover.visible,"roof fitting clears selected animal: "+zone)
  sites.trades.set_cutaway(zone,false)
  check(top.visible and cover.visible,"restore fittings: "+zone)

func build(id: String,tier: int) -> bool:
 var rules=farm.construction
 var key:=InputEventKey.new()
 key.keycode=KEY_B
 key.pressed=true
 game._input(key)
 if not check(game.hud.buildings.panel.visible and press("BuildSite_"+id) and press("StartConstruction") and rules.active_job().get("id")==id,"B start %s %d: %s"%[id,tier,rules.get_block_reason(id)]):return false
 game.hud.close_modals()
 if rules.awaiting_materials() and not check(rules.deliver_materials(),"deliver first foundation"):return false
 var time: float=rules.active_job().duration
 for phase in 3:
  if phase>0:rules.tick(time*.35)
  sites.refresh()
  verify(id,tier-1+int(phase==2))
  check(rules.level(id)==tier-1,"no early perks: "+id)
 rules.tick(time)
 farm.changed.emit()
 sites.refresh()
 return check(rules.level(id)==tier and rules.active_job().is_empty(),"finish "+id)

func capture(i: int,tier: int) -> void:
 var zone: String=VIEWS[i]
 var p: Vector2
 match zone:
  "house":p=Layout.HOUSE+Vector2(0,.6)
  "warehouse":p=Layout.WAREHOUSE+Vector2(.42,2.13)
  "fields":p=Vector2(15.70,-2.38)
  "mill":p=Layout.MILL+Vector2(-.36,0.)
  _:
   var shelter: Dictionary=Layout.SHELTERS["poultry" if zone=="coop" else zone]
   p=Vector2(shelter.position)+Vector2(0,shelter.depth*.55)
 game._camera_target=game.world.ground_position(p)+Vector3.UP*[2.71,1.42,.78,3.12,1.28,1.49,1.42,1.02,1.,1.38][i]
 game._camera_pitch=[34.,33.,31.,32.,25.,28.,26.,30.,24.,24.][i]
 game._camera_yaw=[-24.,22.,56.,-8.,16.,11.,17.,-12.,-14.,14.][i]
 game._pan=Vector3.ZERO
 game._camera_size=[8.85,6.85,5.57,10.52,5.61,6.74,5.98,5.44,5.4,5.3][i]
 game._update_camera()
 for k in 4:await process_frame
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 var cell:=Vector2i(512,320)
 frame.resize(cell.x,cell.y,Image.INTERPOLATE_LANCZOS)
 var label:="farm" if i<5 else "barns"
 if not boards.has(label):
  boards[label]=Image.create_empty(cell.x*3+12,cell.y*5+24,false,frame.get_format())
  boards[label].fill(Color("fff2da"))
 boards[label].blit_rect(frame,Rect2i(Vector2i.ZERO,cell),Vector2i(tier-1,i%5)*(cell+Vector2i(6,6)))

func run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 if not farm.test_mode or not Array(args).any(func(arg):return arg.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 print("TRADES_PID ",OS.get_process_id())
 farm.new_farm(false)
 farm.coins=7000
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
 for tier in range(1,4):
  for id in IDS:
   if not build(id,tier):
    quit(1)
    return
   verify(id,tier)
   if tier==1:
    var blocks: Array=sites.sites[id].blockers.duplicate(true)
    sites.try_finish(id,2)
    verify(id,3)
    check(sites.sites[id].blockers==blocks and farm.construction.level(id)==1,"preview stays visual only: "+id)
    sites.try_finish()
    verify(id,1)
  if tier>=2:mechanisms(tier)
  if "--trades-images" in args:
   await create_timer(.43).timeout
   game.hud.root.hide()
   for i in VIEWS.size():await capture(i,tier)
   game.hud.root.show()
 for label in boards:
  check(boards[label].save_png(farm.save_dir.path_join(label+".png"))==OK,"save comparison")
 cutaway()
 for id in ["house","warehouse","coop","fields","barns"]:move(id)
 check(farm.load_game(false) and IDS.all(func(id):return farm.construction.level(id)==3),"all upgrades survive save")
 game.queue_free()
 await process_frame
 await create_timer(.25).timeout
 print("TRADES ",checks-errors,"/",checks)
 quit(int(errors>0))
