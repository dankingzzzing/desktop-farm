extends "res://tests/farm_ui_layers.gd"

# Run this test through the shipped field UI, never against a player's save.
var planner:RefCounted
var field_ui:Node
var capture_native:=false
var original_layout:=false

func _initialize()->void:
 print("J14_SOWING_PID ",OS.get_process_id())
 create_timer(150.).timeout.connect(func():quit(90))
 call_deferred("run")

func press_control(b:Button,scroll_to:=true)->bool:
 if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():return false
 var scroll:ScrollContainer=field_ui.field_scroll
 var inner:=planner.page.get_node_or_null("PlanScroll") as ScrollContainer
 if inner and inner.is_ancestor_of(b):scroll=inner
 if scroll_to and scroll.is_ancestor_of(b):
  scroll.ensure_control_visible(b)
  await settle(4)
 var r:=bounds(b)
 if not root.get_visible_rect().grow(2.).encloses(r):return false
 if scroll.is_ancestor_of(b) and not bounds(scroll).grow(2.).encloses(r):return false
 click(b)
 await settle(4)
 return true

func shot(stem:String)->void:
 if not capture_native:return
 await settle(3)
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 if not im or im.is_empty():
  check(false,"actual framebuffer "+stem)
  return
 var preview:=im.duplicate() as Image
 preview.resize(20,14,Image.INTERPOLATE_BILINEAR)
 var colors:Dictionary={}
 for y in preview.get_height():
  for x in preview.get_width():colors[preview.get_pixel(x,y).to_rgba32()]=true
 check(im.get_size()==root.size and colors.size()>32 and im.save_png(farm.save_dir.path_join(stem+".png"))==OK,"actual screenshot "+stem+" "+str(im.get_size()))

func seed_fixture()->void:
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000
 farm.seeds=60
 farm.muted=true
 farm.weather="sun"
 farm.weather_mode="sun"
 farm.minute=670.
 for index in 12:
  farm.plots[index].merge({"crop":"","progress":0.,"moisture":55.,"watered":false,"weeds":false,"pests":false,"weed_mask":0,"pest_mask":0,"giant":false,"variant":"plain"},true)
 for i in [1,4]:
  farm.plots[i].merge({"crop":"cabbage","progress":.80,"moisture":61.,"watered":true},true)
 check(farm.save_game(),"isolated fixture")

func do_size(target:Vector2i,do_transaction:bool)->void:
 root.size=target
 await settle(7)
 hud.close_modals()
 field_ui.open_fields(0)
 await settle(7)
 var tag:Button=planner.toggle
 check(await press_control(tag),"open real planner: "+str(target))
 var pick:Button=planner.crops.carrot
 check(await press_control(pick),"mouse selects carrot")
 var row0:Button=planner.row_buttons[0]
 var row1:Button=planner.row_buttons[1]
 var planted_before:Dictionary=farm.plots[1].duplicate(true)
 var seeds_before:int=farm.seeds
 check(await press_control(row0),"north row actual mouse")
 print("DRAFT after north ",planner.draft.keys()," active=",planner.page.visible," crop=",planner.crop," blocked=",row0.disabled)
 check(planner.draft.size()==2 and planner.draft.has(0) and planner.draft.has(2) and not planner.draft.has(1),"north draft excludes planted")
 row1.grab_focus()
 await settle(2)
 key(KEY_ENTER)
 await settle(4)
 check(planner.draft.size()==4 and not planner.draft.has(4) and farm.seeds==seeds_before,"south row: Enter + no debit")
 var scroll:ScrollContainer=field_ui.field_scroll
 scroll.scroll_vertical=0
 await settle(3)
 var inner:=planner.page.get_node_or_null("PlanScroll") as ScrollContainer
 if inner:scroll=inner
 var footer_bounds:=bounds(planner.apply)
 var active_bottom:=bounds(scroll).end.y
 var unscrolled_visible:=root.get_visible_rect().grow(2.).encloses(footer_bounds) and (not scroll.is_ancestor_of(planner.apply) or bounds(scroll).grow(1.).encloses(footer_bounds))
 var overflow:int=maxi(0,roundi(scroll.get_v_scroll_bar().max_value-scroll.get_v_scroll_bar().page))
 print("SOW_LAYOUT ",target," real_window=",root.size," scroll_range=",overflow," checkout_visible=",unscrolled_visible," button=",footer_bounds," scroll_edge=",active_bottom)
 var stem:="%dx%d"%[target.x,target.y]
 await shot(stem)
 if not original_layout:
  check(root.get_visible_rect().grow(2.).encloses(bounds(field_ui.field_panel)),"panel inside window "+stem)
  check(unscrolled_visible and not scroll.is_ancestor_of(planner.apply),"checkout pinned outside scroll "+stem)
  check(not scroll.get_h_scroll_bar().visible,"no horizontal scrollbar "+stem)
  var buttons_overlap:=false
  for i in planner.cards.size():
   for j in range(i+1,planner.cards.size()):
    buttons_overlap=buttons_overlap or bounds(planner.cards[i]).intersects(bounds(planner.cards[j]))
  check(not buttons_overlap,"onscreen field cards have distinct targets")
  check(root.get_visible_rect().encloses(bounds(planner.clear)) and bounds(planner.clear).end.x<=bounds(field_ui.field_panel).end.x,"no clipped bulk action")
  var crop_grid:=planner.shelf as GridContainer
  var crop_cards_fit:=true
  for seed_card:Button in planner.crops.values():
   crop_cards_fit=crop_cards_fit and seed_card.size.x+.1>=seed_card.get_combined_minimum_size().x and bounds(seed_card).end.x<=bounds(scroll).end.x+1.
  check(planner.crops.size()==farm.CROP_DATA.size() and crop_cards_fit,"each crop has its full-width selectable card")
  var example:=planner.crops.carrot as Button
  var pixel_width:=bounds(example).size.x*float(target.x)/root.get_visible_rect().size.x
  print("SOW_SEEDS ",stem," columns=",crop_grid.columns," physical_width=",pixel_width)
  check(crop_grid.columns>=1 and crop_grid.columns<=7 and pixel_width>=101.,"seed shelf keeps readable physical width")
  if target.x<=1000:check(crop_grid.columns<7,"narrow window wraps seeds instead of squeezing them into seven columns")
  var stable:=bounds(planner.apply).position
  # Force content overflow only in this stress fixture. Otherwise this layout
  # normally fits outright and setting scroll_vertical would test nothing.
  var choices:=planner.contents as VBoxContainer
  var normal_min:=choices.custom_minimum_size
  choices.custom_minimum_size.y=maxf(normal_min.y,scroll.size.y+100.)
  await settle(4)
  scroll.scroll_vertical=10000
  await settle(3)
  check(scroll.scroll_vertical>0 and stable.distance_to(bounds(planner.apply).position)<1.,"checkout stays still when actual content scrolls")
  choices.custom_minimum_size=normal_min
  scroll.scroll_vertical=0
  await settle(3)
 farm.seeds=1
 planner.refresh()
 var low:bool=planner.apply.disabled and planner.draft.size()==4 and planner.balance.text.contains("差")
 check(low,"visible shortage disables submit, keeps plan")
 if not original_layout and target.x==900:await shot(stem+"-insufficient")
 farm.seeds=seeds_before
 planner.refresh()
 tag.grab_focus()
 await settle(2)
 key(KEY_ENTER)
 await settle(5)
 check(not planner.page.visible and planner.draft.is_empty() and farm.seeds==seeds_before and farm.plots[1]==planted_before,"keyboard cancel has no effects")
 if do_transaction and not original_layout:
  check(await press_control(tag) and await press_control(pick) and await press_control(row0),"reopen and plan two vacant north plots")
  # Keyboard reachability must use Tab events; never programmatically focus Apply.
  var found:bool=root.gui_get_focus_owner()==planner.apply
  for i in 75:
   if found:break
   key(KEY_TAB)
   await settle(1)
   found=root.gui_get_focus_owner()==planner.apply
  check(found,"Tab reaches enabled confirmation")
  if found:
   key(KEY_SPACE)
   await settle(6)
   check(not planner.page.visible and planner.draft.is_empty(),"Space actually commits")
   check(farm.seeds==seeds_before-2 and farm.plots[0].crop=="carrot" and farm.plots[2].crop=="carrot" and farm.plots[1]==planted_before and farm.plots[3].crop=="","only two purchased; preserves planted neighbor and opposite row")
   check(farm.load_game(false,false) and farm.seeds==seeds_before-2 and farm.plots[0].crop=="carrot" and farm.plots[2].crop=="carrot","confirmed state only survives reload")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 capture_native=args.has("--sowing-shots")
 original_layout=args.has("--j13-layout")
 if capture_native and DisplayServer.get_name()=="headless":quit(3);return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1360,900)
 seed_fixture()
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 hud=game.hud
 field_ui=hud.field_ui
 planner=field_ui.planner
 for target in [Vector2i(1360,900),Vector2i(1000,650),Vector2i(900,600)]:
  await do_size(target,target.x==900)
 print("J14_SOWING_RESULT ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
