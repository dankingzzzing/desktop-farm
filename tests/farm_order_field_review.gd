extends "res://tests/farm_ui_layers.gd"
## Run the shipped farm scene with an empty absolute --test --save-dir.
## Optional --order-field-photos requires a real renderer and extracts PNGs from
## the shipping scene. Do not launch visibly if it would steal player's focus.

const PLAN_PATH:="res://scripts/order_field_plan.gd"
const FILE:="farm.json"
var journal:Node
var planner:Node
var locator:Node3D
var plan:GDScript
var capture:=false
var base_camera:Camera3D
var position_before:Vector3
var order_signals:=0
var write_signals:=0
var farm_actions:=0
var original:Dictionary
var disk_before:PackedByteArray

func _initialize() -> void:
	print("ORDER_FIELD_REVIEW_PID ",OS.get_process_id())
	create_timer(135.).timeout.connect(func():quit(90))
	call_deferred("run")

func verify(ok:bool,what:String) -> bool:
	check(ok,what)
	return ok

func frame_image(filename:String) -> void:
	if not capture:return
	# Let the normal modal entrance settle before recording the final state.
	await create_timer(.30).timeout
	await RenderingServer.frame_post_draw
	var shot:=root.get_texture().get_image()
	if shot==null or shot.is_empty():
		check(false,"graphics readback failed: "+filename)
		return
	var proxy:=shot.duplicate() as Image
	proxy.resize(16,12,Image.INTERPOLATE_BILINEAR)
	var pixels:={}
	for y in proxy.get_height():
		for x in proxy.get_width():pixels[proxy.get_pixel(x,y).to_rgba32()]=true
	check(shot.get_width()>=900 and shot.get_height()>=600 and pixels.size()>20 and shot.save_png(farm.save_dir.path_join(filename+".png"))==OK,"native front-to-back frame "+filename+" "+str(shot.get_size())+" colors="+str(pixels.size()))

func button(at:Node,node_name:String) -> Button:
	return at.find_child(node_name,true,false) as Button if is_instance_valid(at) else null

func label(at:Node,node_name:String) -> Label:
	return at.find_child(node_name,true,false) as Label if is_instance_valid(at) else null

func reach(target:Control,scroll:ScrollContainer) -> bool:
	for i in 2:
		if not is_instance_valid(target) or not target.is_visible_in_tree():return false
		if is_instance_valid(scroll) and not bounds(scroll).grow(1.).encloses(bounds(target)):
			scroll.scroll_vertical+=roundi(bounds(target).get_center().y-bounds(scroll).get_center().y)
		await settle(3)
	return root.get_visible_rect().grow(1.).encloses(bounds(target)) and (not is_instance_valid(scroll) or bounds(scroll).grow(1.).encloses(bounds(target)))

func choose(target:Button,scroll:ScrollContainer=null) -> bool:
	if not await reach(target,scroll) or target.disabled:return false
	click(target)
	await settle(6)
	return true

func captions(at:Node) -> String:
	var result:Array[String]=[]
	for child:Node in at.find_children("*","Label",true,false):
		if child.is_visible_in_tree():result.append(child.text)
	return "\n".join(result)

func new_order(id:String,title:String,cargo:Dictionary,stars:=1,feature:="") -> Dictionary:
	return {"id":id,"name":title,"cargo":cargo,"minimum_stars":stars,"feature":feature,"status":"open","premium":30,"xp":14}

func crop(index:int,key:String,progress:float) -> void:
	var bed:Dictionary=farm.plots[index]
	bed.merge({"crop":key,"progress":progress,"moisture":54.,"watered":true,"waters":1,"pests":false,"weeds":false,"style":0},true)
	bed.erase("result")

func durable_state() -> Dictionary:
	return {"coins":farm.coins,"seeds":farm.seeds,"inventory":farm.inventory.duplicate(true),
		"inventory_lots":farm.inventory_lots.duplicate(true),"plots":farm.plots.duplicate(true),
		"orders":farm.progress_data.orders.duplicate(true),"delivery":farm.delivery.duplicate(true),
		"xp":farm.progress_data.xp,"harvest_records":farm.harvest_records.duplicate(true)}

func stable() -> bool:
	var now:=durable_state()
	var disk_same:=disk_before==FileAccess.get_file_as_bytes(farm.save_dir.path_join(FILE))
	var unchanged:=original==now and disk_same and write_signals==0 and order_signals==0 and farm_actions==0
	if not unchanged:
		var differences:=original.keys().filter(func(k:String)->bool:return original[k]!=now[k])
		print("ORDER_READONLY_DIFF fields=",differences," disk_equal=",disk_same," signals writes=",write_signals," changed=",order_signals," actions=",farm_actions)
		if "inventory_lots" in differences:print("ORDER_READONLY_LOTS ",original.inventory_lots," -> ",now.inventory_lots)
	return unchanged

func seed_fixture() -> bool:
	farm.coins=253
	farm.seeds=17
	farm.minute=670.
	farm.weather="sun";farm.weather_mode="sun"
	var levels:Dictionary=farm.construction.data().levels
	levels["fields"]=1
	crop(0,"carrot",1.)
	crop(1,"carrot",.36)
	for id:int in [2,3,4,5]:crop(id,"",0.)
	crop(6,"carrot",1.) # planted-looking but locked; intentionally not a possible source.
	farm.inventory.erase("carrot");farm.inventory_lots.erase("carrot")
	farm.inventory.erase("wheat");farm.inventory_lots.erase("wheat")
	farm.lots.add("carrot",1,{"stars":3,"variant":"gold"})
	farm.lots.add("carrot",2,{"stars":5})
	farm.lots.add("carrot",3,{"stars":2,"variant":"gold"})
	farm.progress_data["orders"]=[
		new_order("1/0","邻居的胡萝卜篮",{"carrot":3},3,"special"),
		new_order("1/1","面包坊的小麦单",{"wheat":2},3),
		new_order("1/2","午餐的鲜奶单",{"milk":1})]
	farm.progress_data["board_day"]=farm.day
	return farm.save_game()

func open_journal() -> bool:
	if not await choose(hud.management_toggle):return false
	var opener:=button(hud.management,"OpenRanchJournal")
	if not await choose(opener,hud.management_scroll):return false
	journal=hud.journal_ui
	var tab:=button(journal.panel,"RanchPage_0")
	if not await choose(tab):return false
	return journal.panel.is_visible_in_tree() and hud.modal_open()

func open_plan(index:int) -> bool:
	var entry:=button(journal.panel,"OrderFieldPlan_%d"%index)
	if not await choose(entry,journal.scroll):return false
	var card:=planner.find_child("OrderFieldPlanner",true,false) as Control
	# HUD owns the modal under its root rather than under the helper Node.
	if card==null:card=hud.root.find_child("OrderFieldPlanner",true,false) as Control
	return card!=null and card.is_visible_in_tree() and hud.modal_open() and not journal.panel.visible

func planner_node() -> Control:
	return hud.root.find_child("OrderFieldPlanner",true,false) as Control

func plan_scroll() -> ScrollContainer:
	return planner_node().find_child("OrderFieldPlannerScroll",true,false) as ScrollContainer

func projected_real_bed(id:int) -> bool:
	var at:Vector3=game.world.to_global(game.world.plot_position(id))
	var lens:Camera3D=locator.camera
	var mesh:=locator.markers as MeshInstance3D
	return is_instance_valid(lens) and is_instance_valid(mesh) and mesh.mesh!=null and bounds_around(mesh,at) and lens.is_current() and not lens.is_position_behind(at) and root.get_visible_rect().grow(-3).has_point(lens.unproject_position(at))

func bounds_around(mesh:MeshInstance3D,point:Vector3) -> bool:
	return mesh.get_aabb().grow(.45).has_point(mesh.to_local(point))

func journey() -> void:
	if not verify(await open_journal(),"open 经营手账 → 日记 → 邻里订单 using actual buttons"):return
	if not verify(stable(),"opening existing journal preserves stale lot counts, on-disk bytes and signals"):return
	if not verify(not farm.journey.can_deliver(0) and not farm.journey.can_deliver(1) and farm.journey.order_value(farm.progress_data.orders[0])>0 and stable(),"actual shipping gate and price preview are read-only with mismatched lot data"):return
	var summary:=label(journal.panel,"OrderSupply_0")
	var inventory:=label(journal.panel,"OrderInventory_0")
	check(summary!=null and inventory!=null and "1 / 3" in inventory.text and "2 畦" in summary.text and "还差 2 份" in summary.text,"journal registers qualified stock, in-field beds and true gap"+(" · "+summary.text if summary else ""))
	check(button(journal.panel,"DeliverOrder_0")==null and button(journal.panel,"OrderFieldPlan_2")==null,"no shipping thin air and no useless milk field control")
	await frame_image("farm-order-01-journal")
	if not verify(await open_plan(0),"real order action opens the app modal and replaces journal"):return
	var card:=planner_node()
	var row:Dictionary=plan.read(farm,0).rows[0]
	check(row.key=="carrot" and row.needed==3 and row.eligible==1 and row.shortage==2 and row.planted==2 and row.ripe==1 and row.fields[0].plots==[0,1],"real domain counts only unlocked beds and qualified feature & star stock")
	var card_copy:=captions(card)
	check("胡萝卜" in card_copy and "库存" in card_copy and "缺" in card_copy and "成熟" in card_copy,"modal exposes all four quantities through visible captions · "+card_copy.replace("\n"," | "))
	var quality:=label(card,"OrderFieldQuality_carrot")
	check(quality!=null and "异色或巨果" in quality.text and "至少 3 星" in quality.text,"detail keeps both feature and minimum stars required by real shipping")
	var locate:=button(card,"OrderFieldLocate_carrot_0")
	check(button(card,"OrderFieldLocate_carrot_1")==null and not farm.construction.plot_open(6),"locked matching crop is not locatable from the order")
	await frame_image("farm-order-02-supply")
	if not verify(await choose(locate,plan_scroll()) and locator.active,"locate from real row enters temporary production 3D lens"):return
	check(Array(locator.shown_indices)==[0,1] and projected_real_bed(0) and projected_real_bed(1) and not projected_real_bed(6),"exact two real bed coordinates project into locator; unrelated/locked is absent")
	check(stable() and game.field_control.global_position.is_equal_approx(position_before),"locate does not teleport, harvest, ship, reserve, spend, or save")
	await frame_image("farm-order-03-location")
	key(KEY_E);key(KEY_F7);key(KEY_A)
	await settle(3)
	check(locator.active and stable(),"locator absorbs other farm interaction keys without mutations")
	key(KEY_ESCAPE)
	await settle(5)
	if not verify(not locator.active and root.get_camera_3d()==base_camera and card.is_visible_in_tree() and hud.modal_open(),"Esc restores original lens and exact planner"):return
	var go_back:=button(card,"OrderFieldPlannerReturn")
	if not verify(await choose(go_back) and journal.panel.visible,"planner back button reopens orders"):return
	var returned:=button(journal.panel,"OrderFieldPlan_0")
	check(returned!=null and returned.has_focus(),"matching order regains keyboard focus on return from planner")
	if not verify(await open_plan(1),"missing-only row opens same planner without stale carrot content"):return
	card=planner_node()
	var barren:Dictionary=plan.read(farm,1).rows[0]
	check(barren.needed==2 and barren.eligible==0 and barren.shortage==2 and barren.planted==0 and barren.fields.is_empty(),"missing-only includes no invented stock/standing crops or quality promise")
	check("小麦" in captions(card) and "胡萝卜" not in captions(card) and button(card,"OrderFieldLocate_wheat_0")==null,"no stale locator and no invented planted location")
	await frame_image("farm-order-04-no-crop")
	if not verify(await choose(button(card,"OrderFieldLocateEmpty_wheat_0"),plan_scroll()) and locator.active,"missing-only crop may inspect truly empty unlocked plots"):return
	var sheet:=label(locator,"OrderFieldReadout")
	check(sheet!=null and "断线" in sheet.text and Array(locator.shown_indices)==[2,3,4,5] and projected_real_bed(2) and projected_real_bed(5) and not projected_real_bed(6),"distinct non-colour-only empty markers are plotted on genuinely empty beds, no overlap with locked field")
	check(stable(),"empty-field locator is a view, not automatic planting")
	await frame_image("farm-order-05-empty-field")
	if not verify(await choose(button(locator,"ReturnToOrder")) and not locator.active and card.is_visible_in_tree(),"locator's visible back button also restores the sheet"):return
	if not verify(await choose(button(card,"OrderFieldPlannerReturn")) and await open_plan(0),"return and reopen retain correct original order, controls not duplicated"):return
	card=planner_node()
	check(card.find_children("OrderFieldLocate_carrot_0","Button",true,false).size()==1 and not game.open_order_field_locator([6]),"locked-only direct entrance rejects, no duplicate locate controls")
	for dims:Vector2i in [Vector2i(900,600),Vector2i(2560,1080)]:
		if capture:break
		root.size=dims
		await settle(5)
		var hit:=await reach(button(card,"OrderFieldLocate_carrot_0"),plan_scroll())
		var viewport:=root.get_visible_rect()
		var rect:=bounds(card)
		# canvas_items with expand stretches logical UI coordinates, so compare
		# with its logical rect, not physical Window.size or the request alone.
		check(hit and root.size==dims and viewport.grow(1.).encloses(rect),"locate remains hittable after resize %s (actual %s): %s inside %s"%[dims,root.size,rect,viewport])
	if not verify(await choose(button(card,"OrderFieldPlannerClose")) and not hud.modal_open(),"close returns dashboard, world and no modal"):return
	check(stable(),"all read-only operations preserve coins, plants, lots, orders, delivery, progression, signals and save bytes")

func run() -> void:
	farm=root.get_node("Farm")
	var slot:String=farm.save_dir
	var args:=Array(OS.get_cmdline_user_args())
	if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2);return
	capture=args.has("--order-field-photos")
	if capture and DisplayServer.get_name()=="headless":
		push_error("Rendering backend needed for --order-field-photos");quit(3);return
	plan=load(PLAN_PATH)
	if plan==null or not seed_fixture():
		push_error("Failed to prepare isolated order fixtures");quit(4);return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1360,900) if capture else Vector2i(900,600)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	game.set_process(false);hud=game.hud
	await settle()
	base_camera=root.get_camera_3d()
	position_before=game.field_control.global_position
	planner=hud.order_field_planner
	locator=game.order_field_locator
	# Make the lot discrepancy after normal startup reconciliation. The old
	# totals imply one extra 1-star plain lot; browsing must not materialize it.
	farm.inventory["carrot"]+=1
	farm.inventory["wheat"]=1
	original=durable_state()
	disk_before=FileAccess.get_file_as_bytes(slot.path_join(FILE))
	farm.changed.connect(func():order_signals+=1)
	farm.save_status_changed.connect(func():write_signals+=1)
	farm.automation_action.connect(func(_kind,_index):farm_actions+=1)
	await journey()
	print("FARM_ORDER_FIELD_REVIEW_RESULT ",checks-failures,"/",checks)
	game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
