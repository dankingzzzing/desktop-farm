extends "res://tests/farm_ui_layers.gd"
## Real farm inputs, cosmetic camera on the same world, absolute empty private save.
## --grow-cycle-photos enables real-window framebuffer capture on a private desktop.
const FILE:="farm.json"
const GOOD_PLOT:=2
const CAMERA_VIEW:=Vector2i(1360,900)
var ui:Node
var capture:=false
var world_camera:Camera3D
var review_camera:Camera3D
var pen:="poultry"
var bin:Node3D

func _initialize() -> void:
	print("GROW_CYCLE_REVIEW_PID ",OS.get_process_id())
	create_timer(180.).timeout.connect(func():quit(90))
	call_deferred("run")

func verify(ok:bool,what:String) -> bool:
	check(ok,what)
	return ok

func node(parent:Node,name:String) -> Control:
	return parent.find_child(name,true,false) as Control if is_instance_valid(parent) else null

func visible_text(parent:Node) -> String:
	var lines:Array[String]=[]
	for child:Label in parent.find_children("*","Label",true,false):
		if child.is_visible_in_tree():lines.append(child.text)
	return " | ".join(lines)

func reveal(control:Control,scroll:ScrollContainer=null) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree():return false
	if is_instance_valid(scroll):
		for _i in 3:
			if bounds(scroll).grow(1.).encloses(bounds(control)):break
			scroll.scroll_vertical+=roundi(bounds(control).get_center().y-bounds(scroll).get_center().y)
			await settle(2)
		if not bounds(scroll).grow(1.).encloses(bounds(control)):return false
	return root.get_visible_rect().grow(2.).encloses(bounds(control))

func go(control:Control,scroll:ScrollContainer=null) -> bool:
	if not await reveal(control,scroll) or (control is BaseButton and control.disabled):return false
	click(control)
	await settle(5)
	return true

func photo_actual(id:String) -> void:
	if not capture:return
	await create_timer(.31).timeout
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty():
		check(false,"Framebuffer absent "+id);return
	var sample:=image.duplicate() as Image
	sample.resize(16,12,Image.INTERPOLATE_BILINEAR)
	var colors:={}
	for y in sample.get_height():
		for x in sample.get_width():colors[sample.get_pixel(x,y).to_rgba32()]=true
	check(image.get_width()>=900 and image.get_height()>=600 and colors.size()>20 and image.save_png(farm.save_dir.path_join("farm-grow-"+id+".png"))==OK,"actual "+id+" "+str(image.get_size())+" sampled colors="+str(colors.size()))

func photo_world(id:String,target:Vector3,eye:Vector3,zoom:=44.) -> void:
	if not capture:return
	hud.hide()
	review_camera.fov=zoom
	review_camera.look_at_from_position(eye,target,Vector3.UP)
	review_camera.make_current()
	await photo_actual(id)
	world_camera.make_current()
	hud.show()
	await settle(3)

func save_bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(farm.save_dir.path_join(FILE))

func payload() -> Dictionary:
	return {"compost":farm.compost_status(GOOD_PLOT).duplicate(true),"plot":farm.plots[GOOD_PLOT].duplicate(true),
		"coins":farm.coins,"seeds":farm.seeds,"xp":farm.progress_data.xp}

func rolls_back(action:Callable,label:String) -> bool:
	var before:=payload()
	var bytes:=save_bytes()
	var fault:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if DirAccess.make_dir_absolute(fault)!=OK:
		check(false,"create exact fixture blocker before "+label);return false
	var rejected:bool=not action.call()
	var cleaned:=DirAccess.remove_absolute(fault)==OK
	return verify(rejected and cleaned and before==payload() and bytes==save_bytes(),"failed save rolls back "+label+" completely")

func open_fields() -> bool:
	if hud.modal_open():key(KEY_ESCAPE);await settle(4)
	var plant:=node(hud.care_dock,"Plant")
	return await go(plant) and ui.field_index==0 and ui.field_panel.is_visible_in_tree()

func open_bed() -> bool:
	return await open_fields() and await go(ui.field_plots[GOOD_PLOT],ui.field_scroll) and ui.plot_index==GOOD_PLOT and ui.plot_panel.is_visible_in_tree()

func open_compost() -> bool:
	if not await open_fields():return false
	var toggle:=node(ui.field_panel,"FarmCompostToggle") as BaseButton
	if toggle==null:return false
	var stage:=node(ui.field_panel,"FarmCompostStage")
	if stage!=null and stage.is_visible_in_tree():return true
	return await go(toggle,ui.field_scroll)

func open_auto() -> bool:
	if not await open_fields():return false
	var disclosure:=node(ui.field_panel,"AutomationDisclosure")
	var body:=node(ui.field_panel,"AutomationOptions")
	return body!=null and (body.is_visible_in_tree() or await go(disclosure,ui.field_scroll))

func seed_and_guide() -> void:
	if not verify(await open_bed(),"production dock → field row → empty plot"):return
	if not verify(await go(ui.seed_cards.pumpkin) and await go(node(ui.plot_panel,"CultivationMode1")),"actual crop and premium cultivation selector"):return
	var forecast:=node(ui.plot_panel,"FieldMutationForecast") as Label
	var premium:Dictionary=farm.cultivation.gene_profile("pumpkin",1)
	check(forecast!=null and "18%" in forecast.text and "21%" in forecast.text and "%s" not in forecast.text and premium.mutation_bp==1800 and farm.selected_crop=="pumpkin" and farm.planting_mode==1,"sowing view shows live planned mutation before any planting: "+(forecast.text if forecast else ""))
	await photo_actual("01-seed-odds")
	var guide:Button
	for b:Button in ui.plot_panel.find_children("*","Button",true,false):
		if b.text=="作物图鉴" and b.is_visible_in_tree():
			guide=b;break
	if not verify(await go(guide) and ui.book_panel.is_visible_in_tree(),"real apparent crop-book link opens encyclopedia"):return
	var card:=node(ui.book_panel,"CropGuide_pumpkin") as Button
	if not verify(await go(card) and ui.book_key=="pumpkin","choose real pumpkin entry in the full catalog"):return
	var rates:=node(ui.book_panel,"CropGuideMutation") as Label
	var plan:=node(ui.book_panel,"CropGuidePlan")
	check(rates!=null and plan!=null and "异色" in rates.text and "%" in rates.text,"guide shows real crop, current chance and route details")
	await photo_actual("02-crop-guide")
	key(KEY_ESCAPE)
	await settle()

func compost_course() -> void:
	var stock:Dictionary=farm.compost_status()
	if not verify(stock.get("stage")=="idle" and int(stock.get("fertilizer",-1))==0,"initial inventory never offers free fertilizer"):return
	farm.advance(30.05,false)
	farm.advance(30.05,false)
	await settle()
	var penready:=0
	for row:Dictionary in farm.compost_status().pens:
		if row.key==pen:penready=int(row.ready)
	if not verify(penready==2,"healthy adult poultry produces two online piles under the cap"):return
	if not verify(await open_compost(),"real collapsible organic fertilizer panel in field management"):return
	var manure:=node(ui.field_panel,"CollectManure_"+pen)
	if not verify(is_instance_valid(manure),"poultry has its actual collection button"):return
	if not verify(await reveal(manure,ui.field_scroll) and not (manure as Button).disabled,"manure button visibly offers two ready piles"):return
	await photo_actual("03-manure-source")
	if not rolls_back(func():return farm.collect_manure(pen),"collecting manure"):return
	if not verify(await go(manure,ui.field_scroll) and farm.compost_status().manure==2,"one real pen collection yields actual staged manure"):return
	check(not farm.collect_manure(pen) and farm.compost_status().manure==2,"repeat manure claim cannot duplicate")
	var start:=node(ui.field_panel,"StartFarmCompost")
	if not verify(farm.compost_status().can_start,"batch is eligible before injecting save failure"):return
	if not rolls_back(func():return farm.start_compost(),"starting batch"):return
	if not verify(await go(start,ui.field_scroll) and farm.compost_status().stage=="processing" and farm.compost_status().manure==0,"actual start spends exactly two piles and enters curing"):return
	var stage:=node(ui.field_panel,"FarmCompostStage") as Label
	check(stage!=null and not stage.text.strip_edges().is_empty(),"curing state is shown by actual field UI")
	await photo_actual("04-compost-working")
	if is_instance_valid(bin):
		var pos:=bin.global_position
		check(str(bin.get("visual_stage"))=="processing" and (bin.find_child("CuringMix",true,false) as Node3D).visible,"existing 3D bin shows actual curing material")
		await photo_world("05-bin-working",pos+Vector3.UP*.45,pos+Vector3(-2.55,1.62,2.))
	var remaining:=float(farm.compost_status().remaining)
	if not verify(remaining>0. and not farm.collect_compost(),"cannot collect while actual work is still curing"):return
	var partial:=remaining*.45
	farm.advance(partial,false)
	var written_left:=float(farm.compost_status().remaining)
	check(written_left>0. and written_left<remaining and not farm.collect_compost(),"partial online seconds advance, still no early claiming")
	if not verify(farm.save_game() and farm.load_game(false,false) and is_equal_approx(written_left,float(farm.compost_status().remaining)),"reload preserves existing compost clock without reroll or extra progress"):return
	farm.advance(written_left+.05,false)
	await settle()
	if not verify(farm.compost_status().stage=="ready" and farm.compost_status().fertilizer==0,"true timer commits ready stage without automatically collecting"):return
	if is_instance_valid(bin):
		var pos:=bin.global_position
		check(str(bin.get("visual_stage"))=="ready" and (bin.find_child("FinishedCrumbs",true,false) as Node3D).visible,"same 3D bin shows matured material, not timer projection")
		await photo_world("06-bin-ready",pos+Vector3.UP*.45,pos+Vector3(-2.55,1.62,2.))
	var collect:=node(ui.field_panel,"CollectFarmCompost")
	if not verify(farm.compost_status().can_collect,"finished batch is eligible before injecting save failure"):return
	if not rolls_back(func():return farm.collect_compost(),"collecting cured batch"):return
	if not verify(await go(collect,ui.field_scroll) and farm.compost_status().fertilizer==2 and farm.compost_status().stage=="idle","real claimed batch adds exactly two fertilizers"):return
	check(not farm.collect_compost() and farm.compost_status().fertilizer==2,"repeat finished-batch claim cannot flood inventory")
	key(KEY_ESCAPE)
	await settle()

func fertilizer_and_care() -> void:
	if not verify(await open_bed(),"enter same empty plot after compost batch"):return
	if not verify(await go(ui.seed_cards.pumpkin) and await go(node(ui.plot_panel,"CultivationMode1")) and await go(ui.actions.plant),"plant the crop with the same displayed cultivation rules"):return
	var plot:Dictionary=farm.plots[GOOD_PLOT]
	var saved_rule:Dictionary=farm.cultivation.planted_gene_profile(plot)
	if not verify(plot.crop=="pumpkin" and not saved_rule.get("legacy",true) and int(saved_rule.get("mutation_bp",0))>0,"actual manual sow installs versioned gene data"):return
	var fertilizer:=node(ui.plot_panel,"FieldFertilize")
	if not verify(is_instance_valid(fertilizer),"planted plot has real fertilizer control"):return
	await photo_actual("07-bed-before")
	if not verify(farm.compost_status(GOOD_PLOT).can_fertilize,"fertilization eligible before injecting save failure"):return
	if not rolls_back(func():return farm.fertilize_plot(GOOD_PLOT),"fertilizing a planted bed"):return
	if not verify(await go(fertilizer),"use one genuine fertilizer with its actual control"):return
	plot=farm.plots[GOOD_PLOT]
	var boosted:Dictionary=farm.cultivation.planted_gene_profile(plot)
	check(farm.compost_status().fertilizer==1 and boosted.mutation_bp>saved_rule.mutation_bp and float(plot.progress)==.02 and float(plot.moisture)==0.,"fertilizer raises mutation chance once, not growth, XP, or moisture")
	check(not farm.fertilize_plot(GOOD_PLOT) and farm.compost_status().fertilizer==1,"repeat fertilizer use is not consumed")
	await photo_actual("08-bed-fertilized")
	check(farm.save_game() and farm.load_game(false,false) and farm.cultivation.planted_gene_profile(farm.plots[GOOD_PLOT]).mutation_bp==boosted.mutation_bp and farm.compost_status().fertilizer==1,"boosted planted probability and balance persist across load")

	for i:int in [0,1,GOOD_PLOT]:
		var p:Dictionary=farm.plots[i]
		p["crop"]="pumpkin"
		p["progress"]=.32
		p["weeds"]=true;p["weed_mask"]=1
		p["pests"]=true;p["pest_mask"]=2
	# A pest-only neighbor must not be mislabeled as a weed job.
	farm.plots[1]["weeds"]=false;farm.plots[1]["weed_mask"]=0
	farm.changed.emit()
	await settle()
	check(not farm.set_automation_option(0,"care",true),"level I cannot opt into automated weed and pest work")
	if not verify(await open_auto(),"real auto-care controls in field management"):return
	var upgrade:=node(ui.field_panel,"AutomationWorkbenchUpgrade")
	if not verify(await go(upgrade,ui.field_scroll) and farm.automation_upgrade_status(0).level==2,"real paid automation II unlock"):return
	var care:=node(ui.field_panel,"AutomationCare")
	if not verify(is_instance_valid(care) and await go(care,ui.field_scroll) and farm.automation_status(0).get("care",false),"responsibility opted in using real automation toggle"):return
	var care_hint:=node(ui.field_panel,"AutomationCareHint") as Label
	check(care_hint!=null and care_hint.visible and "第 1 畦（草、虫）" in care_hint.text and "第 2 畦（虫）" in care_hint.text,"workbench identifies the actual affected bed and hazards before dispatch")
	if capture and OS.get_cmdline_user_args().has("--care-detail-proof") and await reveal(care_hint,ui.field_scroll):await photo_actual("13-care-targets")
	var xp:int=farm.progress_data.xp
	var remaining:int=farm.compost_status().fertilizer
	var exact:Array[int]=[GOOD_PLOT]
	if not rolls_back(func():return farm._commit_automation_job("care",exact),"auto hazard treatment"):return
	check(farm.automation_receipt(0,"care").is_empty(),"failed care emits no success receipt")
	check(farm.automation.set_manual_hold(0,true) and not farm._commit_automation_job("care",exact) and farm.automation_status(0).get("manual_hold",false),"temporary handoff blocks the valid care target without deleting setting")
	farm.automation.set_manual_hold(0,false)
	var bedpoint:Vector3=game.world.to_global(game.world.plot_position(0))
	check(game.world.garden.care_targets[0].size()==2,"actual west bed contains separately targetable weed and pest models")
	await photo_world("11-hazards-before",bedpoint+Vector3.UP*.23,bedpoint+Vector3(-.78,2.75,1.72),39.)
	farm.advance(farm.automation.INTERVAL,false)
	await settle()
	var receipt:Dictionary=farm.automation_receipt(0,"care")
	if not verify(receipt.get("count")==1 and receipt.get("plots",[]).size()==1,"one eight-second automation job treats only one actual plot"):return
	var target:=int(receipt.plots[0])
	check(not farm.plots[target].weeds and not farm.plots[target].pests and farm.progress_data.xp==xp and farm.compost_status().fertilizer==remaining,"auto care removes both visible hazards, no fertilizer or bonus XP")
	check(target==0 and game.world.garden.care_targets[target].is_empty() and farm.plot_care_mask(1,"pest")>0,"only the committed work plot loses the actual hazard actors")
	if capture:await create_timer(.65).timeout
	await photo_world("12-hazards-after",bedpoint+Vector3.UP*.23,bedpoint+Vector3(-.78,2.75,1.72),39.)
	var history:=node(ui.field_panel,"AutomationHistoryDisclosure")
	if is_instance_valid(history):await go(history,ui.field_scroll)
	var care_history:=node(ui.field_panel,"AutomationReceipts") as Label
	check(care_history!=null and care_history.visible and "巡护第 1 畦 · 已除草、除虫" in care_history.text and "第 1 畦（" not in care_hint.text,"history reports only actual committed care while remaining workload updates")
	if capture and OS.get_cmdline_user_args().has("--care-detail-proof") and await reveal(care_history,ui.field_scroll):await photo_actual("14-care-receipt")
	await photo_actual("09-automation-care")
	if not verify(await open_bed(),"reopen independently affected planted bed"):return
	var bug:=node(ui.plot_panel,"FieldPest")
	check(await go(bug) and farm.plot_care_mask(GOOD_PLOT,"pest")==0 and farm.plot_care_mask(GOOD_PLOT,"weed")>0,"manual click removes only pests, not unrelated weeds")
	check(await go(ui.actions.weed) and farm.plot_care_mask(GOOD_PLOT,"weed")==0 and farm.compost_status().fertilizer==remaining,"manual weed click is separate, no fertilizer used")
	key(KEY_ESCAPE)
	await settle()


func tomato_stages() -> void:
	# Combined frame crops are actual renders of the same real bed and authored
	# meshes/materials, not synthetic illustration. No stage writes to save.
	var g:Node3D=game.world.garden
	var plot_index:=GOOD_PLOT
	var old:Dictionary=farm.plots[plot_index].duplicate(true)
	var bed:Vector3=game.world.to_global(game.world.plot_position(plot_index))
	var old_size:=world_camera.size
	world_camera.size=7.
	g.tick(Vector4.ZERO)
	var signatures:=[]
	var frames:Array[Image]=[]
	if capture:
		hud.hide()
		review_camera.fov=40.
		review_camera.look_at_from_position(bed+Vector3(-.93,1.85,2.25),bed+Vector3.UP*.32,Vector3.UP)
		review_camera.make_current()
	for stage:float in [.35,.62,1.]:
		farm.plots[plot_index].merge({"crop":"tomato","progress":stage,"giant":false,"variant":"plain","weeds":false,"pests":false},true)
		g.refresh()
		await settle(2)
		var near:Node3D=g.beds[plot_index].find_child("CropDetailNear",true,false)
		var signal_points:=0
		if near!=null:
			for piece:MultiMeshInstance3D in near.get_children():
				var sizes:int=piece.multimesh.mesh.surface_get_array_len(0)
				signal_points+=sizes
		signatures.append(signal_points)
		if not capture:continue
		await RenderingServer.frame_post_draw
		var whole:=root.get_texture().get_image()
		if whole==null or whole.is_empty():continue
		var edge:=mini(whole.get_width(),whole.get_height())
		var origin:=(whole.get_size()-Vector2i(edge,edge))/2
		var tile:=whole.get_region(Rect2i(origin,Vector2i(edge,edge)))
		tile.convert(Image.FORMAT_RGBA8)
		tile.resize(600,600,Image.INTERPOLATE_LANCZOS)
		frames.append(tile)
	check(signatures.size()==3 and signatures[0]>0 and signatures[1]>0 and signatures[2]>0 and signatures[0]!=signatures[1] and signatures[1]!=signatures[2] and signatures[0]!=signatures[2],"three true tomato stages rebuild different near-view geometry: "+str(signatures))
	if capture:
		world_camera.make_current();hud.show()
		var atlas:=Image.create_empty(1824,600,false,Image.FORMAT_RGBA8)
		atlas.fill(Color("f0e7d7"))
		if frames.size()==3:
			for i in 3:atlas.blit_rect(frames[i],Rect2i(0,0,600,600),Vector2i(i*612,0))
		check(frames.size()==3 and atlas.save_png(farm.save_dir.path_join("farm-grow-10-tomato-stages.png"))==OK,"same lens actual garden frames combined left blossom, center green set, right ripe")
	farm.plots[plot_index]=old
	world_camera.size=old_size
	g.tick(Vector4.ZERO)
	g.refresh()

func run() -> void:
	farm=root.get_node("Farm")
	var flags:=Array(OS.get_cmdline_user_args())
	var slot:String=farm.save_dir
	if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2);return
	capture=flags.has("--grow-cycle-photos")
	if capture and DisplayServer.get_name()=="headless":quit(3);return
	preload("res://tests/established_farm.gd").prepare(farm)
	farm.seeds=36;farm.coins=360
	farm.selected_crop="pumpkin";farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
	farm.plots[GOOD_PLOT]["crop"]=""
	farm.plots[GOOD_PLOT]["progress"]=0.
	if not farm.save_game():quit(4);return
	root.mode=Window.MODE_WINDOWED
	root.size=CAMERA_VIEW if capture else Vector2i(900,600)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	game.set_process(false);hud=game.hud;ui=hud.field_ui
	await settle()
	world_camera=root.get_camera_3d()
	review_camera=Camera3D.new();review_camera.cull_mask=world_camera.cull_mask;game.add_child(review_camera)
	var ranch:Node3D=game.world.homestead
	bin=ranch.get("compost_yard") as Node3D if is_instance_valid(ranch) else null
	check(is_instance_valid(bin),"main shipping landscape contains physical compost station")
	await seed_and_guide()
	await compost_course()
	await fertilizer_and_care()
	await tomato_stages()
	print("FARM_GROW_CYCLE_REVIEW_RESULT ",checks-failures,"/",checks)
	game.queue_free();await process_frame;await process_frame;quit(int(failures>0))