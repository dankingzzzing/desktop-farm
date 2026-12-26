extends "res://tests/ranch_roundtrip.gd"

# Original launcher: --script res://tests/open_land_review.gd -- --test --save-dir=<fresh dir>
# No teleports. Follow the live mailbox, enclosure doors and paths. Only grant
# supplies and advance the building timer, not the unlocks or the gate states.

func _mail() -> void:
 var post: Vector3=field.mailbox.global_position
 var ui: Node=hud.town_ui
 var stock: Dictionary=farm.inventory.duplicate(true)
 var coins: int=farm.coins
 select_view(game.PlayView.FIRST);await settle()
 var plan:=preload("res://scripts/j19_homestead_plan.gd")
 var via:Array[Vector2]=[]
 for i in range(1,Layout.MAIN_ROAD.size()):via.append(Layout.MAIN_ROAD[i])
 var ring:=plan.ring_points()
 for i in range(12,25,2):via.append(ring[i])
 via.append(plan.MAIL_STANCE)
 for point:Vector2 in via:
  if not _walk(point):return
 field.first_person.resume_pointer()
 aim(post+Vector3.UP*.84)
 if not check(field._interactable.get("kind")=="mail" and field.prompt.is_visible_in_tree(),"mailbox, not parked vehicle"):return
 tap(KEY_E)
 await create_timer(.33).timeout
 if not check(ui.panel.is_visible_in_tree() and pointer_free() and not hud.dashboard.is_visible_in_tree(),"mail releases the pointer, preserves the first-person eye and owns the HUD"):return
 if ui.tab!="daily":
  click(ui.panel.find_child("Read_daily",true,false))
  await settle()
 var jump: Button
 for b in ui._jumpbar.get_children():
  if b.text=="物价表":jump=b
 if not check(jump!=null,"price index available"):return
 click(jump)
 await settle()
 var quote:=ui.paper_content.find_child("IssueQuote_carrot",true,false) as Button
 if not check(quote!=null and not quote.disabled and bounds(ui.paper_content.get_parent()).encloses(bounds(quote)),"visible, actionable bid"):return
 click(quote)
 await create_timer(.33).timeout
 if not check(ui.market_panel.is_visible_in_tree() and ui.commodity=="carrot" and ui._selected_day==farm.day and not ui.panel.is_visible_in_tree(),"newspaper opens the corresponding quote"):return
 var board: Control=ui.market_panel
 click(board.find_child("MarketCategory_meals",true,false))
 await settle()
 var shelf: ScrollContainer=ui._item_scroll
 var zoom: float=game._camera_size
 var look: float=game._camera_yaw
 for i in 12:
  for down in [true,false]:
   var event:=InputEventMouseButton.new()
   event.position=bounds(shelf).get_center()
   event.button_index=MOUSE_BUTTON_WHEEL_DOWN
   event.pressed=down
   root.push_input(event,true)
 await settle()
 var anchor:=shelf.scroll_vertical
 if not check(anchor>0 and is_equal_approx(zoom,game._camera_size) and is_equal_approx(look,game._camera_yaw),"wheel scrolls the shelf, not the farm"):return
 var item: Button
 for b in shelf.get_child(0).get_children():
  if b is Button and bounds(shelf).encloses(bounds(b)):item=b
 if not check(item!=null,"visible last whole row"):return
 var id:=String(item.name).trim_prefix("MarketItem_")
 click(item)
 await settle()
 if not check(ui.commodity==id and ui._item_scroll.scroll_vertical==anchor,"stable selection at shelf offset "+str(anchor)):return
 var quantity:=board.find_child("TradeQuantity",true,false) as SpinBox
 var buy:=board.find_child("BuyCommodity",true,false) as Button
 var sell:=board.find_child("SellCommodity",true,false) as Button
 for n in [quantity.max_value,quantity.min_value]:
  quantity.value=n
  await settle(3)
  var clip:=bounds(ui.market_content.get_parent()).grow(1.)
  check(clip.encloses(bounds(buy)) and clip.encloses(bounds(sell)) and clip.encloses(bounds(quantity)),"trade controls visible for "+str(n))
  check(bounds(hud.root).encloses(bounds(board)) and not bounds(buy).intersects(bounds(sell)) and not bounds(quantity).intersects(bounds(buy)) and not bounds(quantity).intersects(bounds(sell)),"no overlapping controls")
  check(ui.trade_amount==int(n) and buy.text.contains(str(farm.market.ask(id)*int(n))) and sell.disabled and shelf.scroll_vertical==anchor,"price preview without reflow")
 click(board.find_child("ReadQuoteIssue",true,false))
 await create_timer(.33).timeout
 check(ui.panel.is_visible_in_tree() and not board.is_visible_in_tree() and ui.issue_id=="daily/%d"%farm.day,"back to the same newspaper")
 tap(KEY_ESCAPE)
 await settle()
 check(_dashboard() and first_selected() and field.active and not farm.paused and farm.coins==coins and farm.inventory==stock,"browsing preserves wallet, stock, first-person selection and controls")

func _open_east() -> bool:
 var rules=farm.construction
 farm.coins+=500
 rules.operations.grant_materials(20,20)
 var order: Dictionary=farm.campaign.CHAPTERS[0].choices[0]
 for crop in order:farm.lots.add(crop,order[crop])
 if not check(farm.campaign.finish(0,0),"earn canal blueprint"):return false
 for tier in [1,2]:
  if not check(rules.start("fields"),"start garden upgrade "+str(tier)):return false
  rules.tick(rules.active_job().duration)
  farm.changed.emit()
  await settle(3)
  if not check(rules.level("fields")==tier and game.world.find_child("FallowFields%d"%(tier-1),true,false)==null,"harvestable beds replace the matching flower patch"):return false
 if not check(farm.fields.unlock(farm.fields.EXTENSION),"open eastern passage"):return false
 await create_timer(.75).timeout
 return true

func _trail(east: MeshInstance3D) -> void:
 tap(KEY_C)
 for zone in ["cattle","poultry","sheep","pigs"]:
  var gate: Dictionary=game.world.gates.entries.filter(func(g):return g.zone==zone)[0]
  # Opposing doors can share a stop on the lane.
  if absf(field.position.z-gate.centre.z)>.15 and not _walk(Vector2(field.SPAWN.x,gate.centre.z)):return
  aim(gate.centre)
  check(field._interactable.get("gate",{}).get("zone")==zone,"reticle on "+zone)
 if not farm.fields.is_open(farm.fields.EXTENSION):
  if not await _open_east():return
 var gate: Dictionary=game.world.gates.entries.filter(func(g):return g.zone=="farm")[0]
 var approach:=[Layout.CROSS_ROAD[2],Layout.CROSS_ROAD[-1],Vector2(Layout.GARDEN_ROAD[0].x,gate.centre.z)]
 for p in approach:
  if not _walk(p):return
 if not farm.gates.get("farm",false):
  aim(gate.centre)
  tap(KEY_E)
  await create_timer(.75).timeout
 if not check(farm.gates.get("farm",false) and farm.gates.get("field_link",false),"both garden gates open"):return
 var west:float=Layout.GARDEN_ROAD[0].x
 var gap:float=(Layout.field_rect(0).end.y+Layout.field_rect(1).position.y)*.5+game.world.buildings.horizontal("farm").y
 var route:=[Vector2(west,gap)]
 # The new fence boundaries deliberately block the historical cut through
 # the home enclosure. Follow the real corridor between courts instead.
 for x:float in [11.,19.5,25.50,Layout.FIELD_LAND.end.x,(east.global_transform*east.get_aabb()).end.x]:
  route.append(Vector2(x,gap))
 for p in route:
  var heading:=Vector2(field.position.x,field.position.z).direction_to(p)
  if not _walk(p):return
  # Adjacent segments differ by only a fraction of a degree. A failed
  # near-parallel rotation can leave the feet pointing down the old leg.
  var facing: Vector3=field.avatar.travel_heading
  check(facing.is_normalized() and Vector2(facing.x,facing.z).distance_to(heading)<.0005,"stride settles onto the current path")
 route.pop_back()
 route.reverse()
 approach.reverse()
 for p in route+approach+[field.SPAWN]:
  if not _walk(p):return
 tap(KEY_ESCAPE)
 check(_dashboard() and mobile_again(),"return to spawn from the flower margin")

func run() -> void:
 farm=root.get_node("Farm")
 var dir: String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or not OS.get_cmdline_user_args().has("--save-dir="+dir) or not DirAccess.dir_exists_absolute(dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():
  push_error("Use --test and a fresh isolated --save-dir.")
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.muted=true
 if change_scene_to_file("res://scenes/main.tscn")!=OK:
  quit(3)
  return
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 field=game.field_control
 camera=game.world.camera
 await settle()
 var east:=game.world.find_child("WindbreakDaisies",true,false) as MeshInstance3D
 for label in ["FallowCattle","FallowFields0","FallowFields1","RibbonPoultry"]:
  var patch:=game.world.find_child(label,true,false) as MeshInstance3D
  check(patch!=null and patch.is_visible_in_tree(),"visible new-farm planting: "+label)
 for quality in [0,1]:
  farm.quality=quality
  game._apply_quality()
  await settle()
  if not check(game.world.sun.shadow_enabled==(quality==1) and east!=null and east.is_visible_in_tree(),"visible meadow on quality "+str(quality)):break
  await _mail()
  if failures:break
  await _trail(east)
  if failures:break
  tap(KEY_F8)
  await settle(12)
  check(game.desktop_mode and root.transparent_bg and not east.is_visible_in_tree(),"F8 excludes the outer meadow")
  tap(KEY_F7)
  await settle(12)
  check(field.active and _dashboard() and not root.transparent_bg and east.is_visible_in_tree(),"F7 restores meadow and HUD")
 print("OPEN_REVIEW ",checks-failures,"/",checks)
 quit(int(failures>0))
