extends SceneTree

# Real HUD controls, never a player's farm. Optional native images stay in --save-dir.
var farm: Node
var hud: CanvasLayer
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(95.).timeout.connect(func():quit(2))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  push_error(label)
  failures+=1

func control(id: String) -> Control:
 return hud.root.find_child(id,true,false) as Control

func rect(node: Control) -> Rect2:
 return node.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,node.size)

func click(node: Button) -> void:
 check(node!=null and node.is_visible_in_tree() and not node.disabled and root.get_visible_rect().has_point(rect(node).get_center()),"visible action")
 if not node:return
 var point:=rect(node).get_center()
 for down in [true,false]:
  var mouse:=InputEventMouseButton.new()
  mouse.position=point
  mouse.button_index=MOUSE_BUTTON_LEFT
  mouse.pressed=down
  root.push_input(mouse,true)

func frame(label: String="") -> void:
 for i in 6:await process_frame
 if label=="" or DisplayServer.get_name()=="headless" or not "--journal-images" in OS.get_cmdline_user_args():return
 await create_timer(.35).timeout
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_png(farm.save_dir.path_join(label+".png"))==OK,"capture "+label)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Requires --test and an empty --save-dir.")
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.new_farm(false)
 farm.lots.add("carrot",4)
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"actual farm")
 await scene_changed
 while not current_scene._world_ready:await process_frame
 hud=current_scene.hud
 var daybook=hud.journal_ui
 var sites=hud.buildings
 await frame()
 daybook.open()
 await frame("orders")
 check(root.get_visible_rect().encloses(rect(daybook.panel)) and rect(daybook.scroll).grow(1.).encloses(rect(control("Order_2"))),"three orders fit without scrolling")
 check(not hud.toast.visible and control("OrderState_1").text.contains("还差"),"missing stock, no overlapping toast")
 var supplies: int=farm.seeds
 var requested: String=farm.progress_data.orders[2].cargo.keys()[0]
 click(control("PlantForOrder_2"))
 await frame()
 var planner: RefCounted=hud.field_ui.planner
 check(planner.page.is_visible_in_tree() and planner.crop==requested and planner.mode==0,"jump to requested crop")
 check(planner.draft.is_empty() and farm.seeds==supplies,"order link only previews")
 hud.close_modals()
 daybook.open_orders()
 await frame()
 click(control("RanchPage_1"))
 await frame("growth")
 check(daybook.tab==1 and daybook.scroll.get_v_scroll_bar().max_value<=daybook.scroll.size.y+1,"growth notes fit")
 click(control("RanchPage_2"))
 await frame("decor")
 check(daybook.tab==2 and control("PlaceDecor_flowers")!=null and control("PlaceDecor_cart")==null,"locked decor has no active action")
 var catalog: Control=control("RanchDecorCatalog")
 check(catalog.get_child_count()==13 and control("PlaceDecor_porch_trough")!=null,"standard catalog includes the existing porch trough")
 check(rect(daybook.scroll).grow(1.).encloses(rect(catalog.get_child(0))),"first furnishing is visible when opening the catalog")
 var last_tile:Control=catalog.get_child(catalog.get_child_count()-1)
 daybook.scroll.ensure_control_visible(last_tile)
 await frame()
 check(rect(daybook.scroll).grow(1.).encloses(rect(last_tile)),"the expanded catalog can scroll to its final furnishing")
 click(control("StoryJournalTab"))
 await frame()
 check(daybook.story_journal.is_visible_in_tree() and not daybook.notes.visible,"story remains independent")
 click(control("RanchPage_0"))
 await frame()
 click(control("DeliverOrder_0"))
 await frame()
 check(farm.progress_data.orders[0].status=="shipping" and control("OrderState_0").text=="运送中" and farm.inventory.carrot==1,"real order reserved once")
 check(daybook.notes.text.contains("订单装车") and not hud.toast.visible,"delivery receipt occupies the footer")
 farm.advance(16.)
 await frame()
 check(control("OrderState_0").text=="已送达" and farm.progress_data.completed==1,"real payout")
 farm.journey.award(680,false)
 farm.changed.emit()
 check(daybook.progress.ratio==1. and daybook.milestone.text.contains("已满级"),"max level remains filled")
 sites.open("house")
 await frame("house")
 check(root.get_visible_rect().encloses(rect(sites.panel)) and rect(sites.start_button).end.y<rect(sites.slot_button).position.y,"construction and save actions separated")
 click(sites.route_toggle)
 await frame()
 click(sites.rows.mill)
 await frame("mill")
 check(sites.route.visible and sites.route._rows.get_child_count()==8 and not sites.start_button.is_visible_in_tree(),"longest preview not a purchase")
 check(root.get_visible_rect().encloses(rect(sites.panel)) and rect(sites.route._rows.get_child(-1)).end.y<=rect(sites.route._total[0]).position.y+1,"route within the viewport")
 click(sites.route_toggle)
 await frame()
 click(sites.rows.house)
 await frame()
 click(sites.start_button)
 await frame()
 check(farm.construction.awaiting_materials() and sites.start_button.text=="去交建材","construction enters material delivery")
 hud.show_toast("已准备建材")
 check(sites.advice.text=="已准备建材" and not hud.toast.visible,"construction notice is inline")
 hud.close_modals()
 farm.construction.data().levels.warehouse=1
 farm.lots.add("carrot",8)
 farm.lots.add("tomato",3)
 sites.open_packing()
 await frame()
 click(control("PackingGood_carrot"))
 await frame()
 click(sites.pack_five)
 await frame("packing")
 check(farm.construction.operations.kept("carrot")==5 and sites._packing_bar.value==5,"real reservation and capacity bar")
 click(sites.unpack)
 await frame()
 check(farm.construction.operations.kept_total()==0 and sites._packing_bar.value==0,"release all")
 click(control("PackingBack"))
 await frame()
 check(sites.selected=="warehouse" and sites.build_view.is_visible_in_tree(),"return to selected worksite")
 root.size=Vector2i(1440,900)
 daybook._switch_tab(0)
 daybook.open()
 await frame("wide")
 check(root.get_visible_rect().encloses(rect(daybook.panel)) and rect(daybook.scroll).grow(1.).encloses(rect(control("Order_2"))),"wide window")
 hud.close_modals()
 print("FARM JOURNALS checks=",checks," failures=",failures)
 await create_timer(.25).timeout
 quit(0 if failures==0 else 1)
