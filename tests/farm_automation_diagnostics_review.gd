extends "res://tests/farm_ui_layers.gd"
## Optional --diagnostics-photos requires a real rendering backend. Captures the
## shipping scene, input, controls and meshes, never draws a substitute image.
const Grid=preload("res://scripts/farm_pipe_grid.gd")
var edit:Node3D
var panel:Control
var fields:Node
var path:String
var capture:=false

func _initialize() -> void:
	print("DIAGNOSTICS_REVIEW_PID ",OS.get_process_id())
	create_timer(160.).timeout.connect(func():quit(90))
	call_deferred("run")

func visible_button(control:Control) -> void:
	await settle(2)
	fields.field_scroll.scroll_vertical+=roundi(bounds(control).get_center().y-bounds(fields.field_scroll).get_center().y)
	await settle(3)

func open_care() -> bool:
	var plant:=hud.dashboard.find_child("Plant",true,false) as Button
	if plant==null:return false
	click(plant)
	await settle()
	fields=hud.field_ui
	panel=fields.field_panel
	var disclosure:=panel.find_child("AutomationDisclosure",true,false) as Button
	var card:=panel.find_child("AutomationWorkbench",true,false) as Control
	if disclosure==null or card==null:return false
	if not card.is_visible_in_tree():
		await visible_button(disclosure)
		click(disclosure)
		await settle()
	return card.is_visible_in_tree()

func hover(at:Vector2i) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=edit.camera.unproject_position(Grid.point(game.world,0,at))
	root.push_input(event,true)

func stamp(label:String) -> void:
	if not capture:return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	# Includes transparent/black/constant-capture guard; shell/visual checks
	# additionally verify the PNG on the requested display backend.
	if image==null or image.is_empty():
		check(false,"empty graphics readback "+label)
		return
	var sample:=image.duplicate() as Image
	sample.resize(16,12,Image.INTERPOLATE_BILINEAR)
	var colors:={}
	for y in sample.get_height():
		for x in sample.get_width():colors[sample.get_pixel(x,y).to_rgba32()]=true
	check(image.get_width()>=900 and image.get_height()>=600 and colors.size()>20 and image.save_png(farm.save_dir.path_join(label+".png"))==OK,"rendered "+label+" : "+str(image.get_size())+" / sampled colors="+str(colors.size()))

func staged_plot(index:int) -> void:
	var row:Dictionary=farm.plots[index]
	row.merge({"crop":"carrot","progress":.18,"moisture":0.,"watered":false,"waters":0,"reserve":0,"pests":false,"weeds":false,"style":0},true)
	row.erase("result")

func work() -> void:
	for cell:String in ["6:0","5:0","4:0","3:0"]:
		check(farm.edit_irrigation_network(0,"pipe",cell),"isolated dry island pipe "+cell)
	for head:String in ["3:0","5:0"]:
		check(farm.edit_irrigation_network(0,"nozzle",head),"isolated dry island head "+head)
	if not await open_care():
		check(false,"user can unfold auto-care from the farm dock");return
	var build:=panel.find_child("AutomationIrrigationAction",true,false) as Button
	await visible_button(build)
	click(build)
	await settle()
	edit=game.pipe_editor
	if not edit.active:
		check(false,"player's dock and auto-care launch real construction lens");return
	var label:=edit.toolbar.find_child("PipeCoverageImpact",true,false) as Label
	if label==null:
		check(false,"shipping construction impact text present");return
	var cash:int=farm.coins
	var before:=FileAccess.get_file_as_string(path)
	hover(Vector2i(6,1))
	await settle(2)
	check(edit.cell==Vector2i(6,1) and edit._diagnostic.gained==[1,2] and edit._diagnostic.disconnected_before==[1,2],"two existing disconnected heads gain continuity from real projected mouse hover")
	check(label.is_visible_in_tree() and label.text.contains("2") and (label.text.contains("接通") or label.text.contains("连通")),"impact label explains positive connection: "+label.text)
	check(farm.coins==cash and before==FileAccess.get_file_as_string(path) and farm.irrigation_network_state(0).wet.is_empty() and not farm.irrigation_status(0).open,"preview neither pays nor edits nor opens disconnected network")
	await stamp("farm-diagnostic-02-coverage")
	key(KEY_ENTER)
	await settle(2)
	check(farm.irrigation_network_state(0).wet==[1,2] and farm.coins==cash-6,"keyboard payment applies exactly the preview")
	key(KEY_3)
	await settle(2)
	check(edit._diagnostic.lost==[1,2] and edit._diagnostic.after.is_empty() and label.text.contains("2") and (label.text.contains("断") or label.text.contains("失")),"hovering bridge highlights two losses: "+label.text)
	before=FileAccess.get_file_as_string(path)
	await stamp("farm-diagnostic-03-disconnect")
	check(before==FileAccess.get_file_as_string(path) and farm.irrigation_network_state(0).wet==[1,2],"bridge warning leaves both purchased heads supplied")
	# Build alternative left branch as normal tile purchases; the original short
	# route is still shortest for plot 2 but no longer essential after this.
	for cell:String in ["5:2","4:2","4:1"]:
		check(farm.edit_irrigation_network(0,"pipe",cell),"alternative path piece "+cell)
	hover(Vector2i(6,0));hover(Vector2i(6,1))
	await settle(2)
	var projected:Array=edit._diagnostic.after.duplicate()
	var via:Array=edit._diagnostic.rerouted.duplicate()
	check(projected==[1,2] and edit._diagnostic.lost.is_empty() and 2 in via and label.text.contains("绕行"),"ring correctly distinguishes changed routes from lost beds: "+label.text)
	await stamp("farm-diagnostic-05-reroute")
	var balance:int=farm.coins
	key(KEY_ENTER)
	await settle(2)
	check(farm.irrigation_network_state(0).wet==projected and farm.coins==balance and not "6:1" in farm.irrigation_network_state(0).pipes,"real cut matches lossless loop preview without refund")
	var marks:Node=edit.coverage_marks
	key(KEY_ESCAPE)
	await settle(3)
	check(not edit.active and not is_instance_valid(marks) and hud.visible,"escaping releases overlay nodes and original HUD")
	if not await open_care():
		check(false,"return from field design to normal dock");return
	var reach:=panel.find_child("AutomationWorkbenchReach",true,false) as Label
	var upgrade:=panel.find_child("AutomationWorkbenchUpgrade",true,false) as Button
	if reach==null or upgrade==null:
		check(false,"upgrade controls and coverage in normal workbench");return
	await visible_button(upgrade)
	check(reach.text.contains("2") and reach.text.contains("畦") and not upgrade.disabled,"workbench quotes installed current field rather than nominal six: "+reach.text)
	await stamp("farm-diagnostic-01-workbench")
	click(upgrade)
	await settle(2)
	check(farm.automation_upgrade_status(0).level==2 and farm.coins==balance-120,"actual button purchases just once")
	key(KEY_ESCAPE)
	await settle(2)
	var world:Node=game.world.garden.get_node("FarmAutomationWorld")
	var actor:Node3D=world.irrigation_pipe(0)
	if actor==null:
		check(false,"production field received pipe actor");return
	var witness:=actor.get_node_or_null("PressureDistribution/FlowWitness/Float") as Node3D
	if witness==null:
		check(false,"physical float mounted on existing equipment");return
	var hardware:=actor.get_node("PressureDistribution") as Node3D
	var target:Vector3=world.irrigation_valve_position(0)
	var hit:Vector3=actor.valve_hit_half_extents()
	check(hit.is_equal_approx(Vector3(.22,.24,.22)) and hardware.find_children("*","CollisionObject3D",true,false).is_empty(),"same usable valve extents and no new colliders")
	check(farm.set_irrigation_valve(0,true) and is_zero_approx(witness.position.y) and world.irrigation_valve_position(0).is_equal_approx(target),"open static valve never fakes water")
	var inspection:Camera3D
	if capture:
		inspection=Camera3D.new()
		game.add_child(inspection)
		inspection.near=.025
		inspection.fov=42.
		var focus:=hardware.to_global(Vector3(.08,.27,0))
		inspection.look_at_from_position(hardware.to_global(Vector3(-.68,.70,.68)),focus,Vector3.UP)
		inspection.make_current()
		hud.hide()
		await settle(3)
		await stamp("farm-diagnostic-06-idle")
	farm.weather="sun";farm.weather_mode="sun"
	for index:int in [1,2]:staged_plot(index)
	check(farm.set_automation_option(0,"water",true),"register actual watering worker")
	farm.automation.tick(farm.automation.INTERVAL)
	await settle(2)
	var a:Node3D=world.irrigation_target_flow(0,1)
	var b:Node3D=world.irrigation_target_flow(0,2)
	if a==null or b==null:
		check(false,"both committed outlet flows exist; receipt="+str(farm.automation_receipt(0,"water")));return
	# Halt only the two replay clocks for deterministic image capture of actual
	# committed work. The float is never moved or forced by this test.
	a.set_process(false);b.set_process(false)
	a._process(.45);b._process(.45)
	check(a.is_playing() and b.is_playing() and witness.position.y>.07 and farm.automation_receipt(0,"water").plots==[1,2],"float rises only during recorded job on both real outlets")
	await stamp("farm-diagnostic-04-flow")
	a.cancel()
	check(witness.position.y>.07 and b.is_playing(),"one finished outlet cannot lower the other active outlet's float")
	check(farm.set_irrigation_valve(0,false) and is_zero_approx(witness.position.y) and not b.is_playing(),"closing valve cancels remaining flow and promptly seats float")
	check(not actor.is_processing() and target.is_equal_approx(world.irrigation_valve_position(0)),"unchanged target and no idle simulation")
	if is_instance_valid(inspection):inspection.queue_free()

func run() -> void:
	farm=root.get_node("Farm")
	var slot:String=farm.save_dir
	if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2);return
	capture="--diagnostics-photos" in OS.get_cmdline_user_args()
	if capture and DisplayServer.get_name()=="headless":
		push_error("Real display backend is required for screenshots");quit(3);return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,800) if capture else Vector2i(900,600)
	path=slot.path_join("farm.json")
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	game.set_process(false);hud=game.hud
	farm.coins=400
	farm.minute=660.
	await settle()
	await work()
	print("FARM_AUTOMATION_DIAGNOSTICS_REVIEW_RESULT ",checks-failures,"/",checks)
	game.queue_free();await process_frame;await process_frame;quit(int(failures>0))