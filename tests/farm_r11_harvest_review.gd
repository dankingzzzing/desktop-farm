extends SceneTree
## In isolated --test --save-dir=<empty path> only. Native --harvest-photos
## records same-engine framebuffer reads; the default modes test logic headless.
const Layout=preload("res://scripts/ranch_layout.gd")

var farm: Node
var game: Node3D
var field: Node3D
var garden: Node3D
var fx: Node3D
var camera: Camera3D
var checks:=0
var bad:=0
var photos:=false
var receipts: Array[Dictionary]=[]

func _initialize() -> void:
 print("HARVEST_REVIEW_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(passed: bool,label: String) -> bool:
 checks+=1
 bad+=int(not passed)
 print("HARVEST_CHECK ",passed," ",label)
 return passed

func settle(frames:=3) -> void:
 for i in frames:await process_frame

func press(code: Key) -> void:
 var input:=InputEventKey.new()
 input.keycode=code;input.pressed=true;game._input(input)

func use_button(button: Button) -> void:
 for down in [true,false]:
  var input:=InputEventMouseButton.new()
  input.position=button.get_global_transform_with_canvas()*(button.size*.5)
  input.button_index=MOUSE_BUTTON_LEFT;input.pressed=down
  root.push_input(input,true)

func at(i: int) -> Vector3:
 return game.world.plot_position(i)

func plant(i: int,crop: String,mature:=1.,variant:="plain",pests:=false) -> void:
 var p:Dictionary=farm.plots[i]
 p.erase("result")
 p.merge({"crop":crop,"progress":mature,"watered":true,"moisture":82.,"form_locked":true,
  "variant":variant,"giant":false,"weeds":false,"pests":pests,"pest_mask":1 if pests else 0,"weed_mask":0},true)
 if not p.has("seed_roll"):p.seed_roll=93053+i
 farm.changed.emit()

func traces(i: int,fruit_only: bool) -> Dictionary:
 var rows:={}
 for item in garden.beds[i].find_children("*","MultiMeshInstance3D",true,false):
  var m:=item as MultiMeshInstance3D
  if not m.is_visible_in_tree() or m.get_meta("fixed_growth",false):continue
  if fruit_only and m.material_override.get_shader_parameter("produce")!=true:continue
  rows[m.multimesh.get_rid()]={"xf":m.global_transform,"paint":m.material_override}
 return rows

func shape(i: int,expected: Dictionary) -> Node3D:
 var result: Node3D=fx.get_node_or_null("CropLift%d"%i)
 if not check(result!=null and not expected.is_empty(),"plot %d captured visible crop geometry"%i):return null
 var expect_pivot:=at(i)+Vector3.UP*.12
 var ok:bool=result.get_child_count()==expected.size() and result.global_position.is_equal_approx(expect_pivot)
 for child in result.get_children():
  var part:=child as MultiMeshInstance3D
  if part==null:ok=false;continue
  var row:Dictionary=expected.get(part.multimesh.get_rid(),{})
  ok=ok and not row.is_empty() and part.global_transform.is_equal_approx(row.get("xf",Transform3D.IDENTITY))
  ok=ok and part.material_override==row.get("paint") and part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 check(ok,"active-only resources, exact placement/material and no duplicate shadows")
 return result

func expect_receipt(i: int,crop: String,before: int,result: Dictionary,notices: int) -> void:
 var item: Dictionary=receipts.back() if not receipts.is_empty() else {}
 check(receipts.size()==notices+1 and item.get("id",-1)==i and item.get("product")==crop
  and item.get("amount")==result.amount and item.get("stars")==result.stars and item.get("variant")==result.variant
  and int(farm.inventory.get(crop,0))==before+int(result.amount) and farm.plots[i].crop=="",
  "one real harvest: the existing receipt, item variant and quantity match stock")

func first_person_at(i: int) -> void:
 press(KEY_C)
 field.position=Vector3(11.20,field.floor_height(Vector2(11.20,-2.0)),-2.0)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,.02)
 game._update_camera()
 var ray:=camera.global_position.direction_to(at(i)+Vector3.UP*.18)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 field._update_prompt()
 camera.size=7.
 garden.tick(Vector4.ZERO)

func lens(i: int,near_mode: bool) -> void:
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=57.
 camera.size=7. if near_mode else 13.
 var target:=at(i)+Vector3.UP*.38
 camera.look_at_from_position(target+Vector3(2.05,1.66,2.55),target)
 garden.tick(Vector4.ZERO)

func capture(label: String,plot: int) -> Image:
 if not photos:return null
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_jpg(farm.save_dir.path_join(label+".jpg"),.94)==OK,"screenshot "+label)
 var screen:=camera.unproject_position(at(plot)+Vector3.UP*.48)
 var crop:=Rect2i(Vector2i(screen)-Vector2i(160,115),Vector2i(320,230))
 crop=crop.intersection(Rect2i(Vector2i.ZERO,image.get_size()))
 return image.get_region(crop)

func changed_pixels(a: Image,b: Image) -> int:
 if a==null or b==null or a.get_size()!=b.get_size():return 0
 var pixels:=0
 for y in a.get_height():
  for x in a.get_width():
   var p:=a.get_pixel(x,y);var q:=b.get_pixel(x,y)
   if absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b)>.17:pixels+=1
 return pixels

func finish_lift(node: Node3D) -> void:
 if node==null:return
 var frozen:=node.global_transform
 farm.paused=true
 fx._process(.22)
 check(node.global_transform==frozen,"pause holds the live visual without touching stock")
 farm.paused=false
 fx._process(.51)
 await settle()
 check(not is_instance_valid(node) and fx.plucks.is_empty(),"lift expires without a remaining 3D node")

func carrot() -> void:
 var i:=0
 plant(i,"carrot",1.,"gold")
 first_person_at(i)
 check(field.first_person.active and field._interactable.get("id",-1)==i and field.prompt_text.text.contains("收割"),"first-person C/E targets the ready carrot through the real aim gate")
 var marks:=traces(i,false)
 var was:=int(farm.inventory.get("carrot",0))
 var result:Dictionary=farm.cultivation.result(farm.plots[i])
 var n:=receipts.size()
 var before:=await capture("farm-r11-01-carrot-ready",i)
 press(KEY_E)
 check(field._pending.is_valid() and fx.plucks.is_empty() and receipts.size()==n,"press begins the authentic hand reach, no product or receipt before contact")
 for j in 25:field.step(Vector2.ZERO,1./60.)
 var lift:=shape(i,marks)
 expect_receipt(i,"carrot",was,result,n)
 if lift:
  var start:=lift.global_position
  fx._process(.23)
  check(lift.global_position.y-start.y>.26,"whole carrot rises from its own bed")
  var live:=await capture("farm-r11-02-carrot-contact",i)
  await finish_lift(lift)
  var after:=await capture("farm-r11-03-carrot-deposited",i)
  if photos:
   var visual:=changed_pixels(live,after)
   check(visual>230 and changed_pixels(before,after)>230,"native framebuffer displays the crop during lift (%d pixels)"%visual)
 # The game can advertise a new sow on the empty bed, so use the harvest-only
 # command for the no-duplicate check rather than pressing E on a changed cue.
 check(not farm.tend_plot(i,"harvest") and int(farm.inventory.get("carrot",0))==was+int(result.amount),"empty bed cannot pay the harvest twice")
 press(KEY_C)

func inspector(i: int,crop: String,tag: String,near_mode: bool,variant: String,moved: bool,pest: bool) -> void:
 plant(i,crop,1.,variant,pest)
 lens(i,near_mode)
 var marks:=traces(i,true)
 var with_plant:=traces(i,false)
 check(with_plant.size()>marks.size() and marks.size()>0 and garden.detailed==near_mode,"requested renderer LOD contains separate fruit and standing foliage")
 if moved:
  var shift:Vector3=game.world.buildings.displacement("farm")
  check(shift.length()>.45 and garden.beds[i].global_position.is_equal_approx(shift),"restored off-origin farm group has a true displaced crop transform")
 var before:=int(farm.inventory.get(crop,0))
 var result:Dictionary=farm.cultivation.result(farm.plots[i])
 var n:=receipts.size()
 await capture("farm-r11-"+tag+"-ready",i)
 game.hud.field_ui.open_plot(i)
 await settle(7)
 var button: Button=game.hud.field_ui.actions["harvest"]
 check(button.is_visible_in_tree() and not button.disabled,"real field inspector offers harvest")
 use_button(button)
 await settle()
 game.hud.close_modals()
 var lift:=shape(i,marks)
 expect_receipt(i,crop,before,result,n)
 if lift:
  var start:=lift.global_position
  fx._process(.24)
  check(lift.global_position.y-start.y>.19,"fruit lifts without carrying the entire stake or weeds")
  var live:=await capture("farm-r11-"+tag+"-lift",i)
  await finish_lift(lift)
  if photos:
   await settle()
   var after:=await capture("farm-r11-"+tag+"-deposited",i)
   var visual:=changed_pixels(live,after)
   check(visual>115,"native fruit visible after the original bed was cleared (%d pixels)"%visual)

func bulk_and_auto() -> void:
 var open_plots:=Layout.field_plots(0).filter(func(i:int):return farm.construction.plot_open(i))
 var exact:=0
 for i: int in open_plots:
  plant(i,"carrot")
  exact+=int(farm.cultivation.result(farm.plots[i]).amount)
 var n:=receipts.size()
 var before:=int(farm.inventory.get("carrot",0))
 check(open_plots.size()>fx.PLUCK_LIMIT and farm.harvest_field(0)==exact,"bulk section harvest really exceeds the visual cap")
 check(fx.plucks.size()==fx.PLUCK_LIMIT and receipts.size()==n+open_plots.size() and int(farm.inventory.carrot)==before+exact,"visual descendants are bounded; all real quantities and receipts survive")
 fx._process(.52);await settle()
 plant(0,"carrot")
 before=int(farm.inventory.carrot)
 n=receipts.size()
 var actions_before:int=fx.launched.get("pluck",0)
 var auto_yield:=int(farm.cultivation.result(farm.plots[0]).amount)
 check(farm.set_automation_option(0,"harvest",true),"machine enabled through live settings")
 farm.advance(float(farm.automation.INTERVAL),false)
 await settle()
 var row:Dictionary=farm.automation_receipt(0,"harvest")
 check(fx.plucks.is_empty() and fx.launched.get("pluck",0)==actions_before and receipts.size()==n+1
  and int(farm.inventory.carrot)==before+auto_yield and int(row.get("amount",0))==auto_yield,
  "automatic harvester still publishes its own committed result without a hand-pull clone")

func run() -> void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 photos=flags.has("--harvest-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.weather="sun";farm.weather_mode="sun";farm.minute=680.;farm.muted=true
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1200,800)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 field=game.field_control;camera=game.world.camera;garden=game.world.garden;fx=game.action_feedback
 fx.set_process(false)
 farm.harvested.connect(func(item:Dictionary):receipts.append(item.duplicate(true)))
 await settle(6)
 await carrot()
 plant(1,"tomato",.70)
 check(not farm.tend_plot(1,"harvest") and fx.plucks.is_empty(),"immature crop produces no false lift")
 await inspector(1,"tomato","04-tomato",false,"plain",false,true)
 farm.progress_data["building_offsets"]={"farm":[.63,.10,.38]}
 game.world.buildings.restore()
 await inspector(0,"wind_bell","05-violet-bell",true,"violet",true,false)
 await bulk_and_auto()
 game.queue_free()
 await settle()
 print("HARVEST_REVIEW_RESULT ",checks-bad,"/",checks)
 quit(int(bad>0))
