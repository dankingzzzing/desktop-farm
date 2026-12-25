extends PanelContainer

const Yard=preload("res://scripts/farm_yard.gd")
const Paving=preload("res://scripts/yard_paving.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Kitchen=preload("res://scripts/garden_kitchen.gd")
const Catalog=preload("res://scripts/yard_catalog.gd")
const Blueprint=preload("res://shaders/building_blueprint.gdshader")
const ROAD:=0
const DECOR:=1
const FINISH:=2
const VISIT:=3
const FLOWERS:=4
const PLANS:=5
var deleting:=false
var sketch:=preload("res://scripts/yard_sketch.gd").new()
var stamp:=preload("res://scripts/yard_stamp.gd").new()
var editor: CanvasLayer
var game: Node3D
var catalog:=Catalog.new()
var tab:=ROAD
var tool:=""
var site:="house"
var palette:="sage"
var finish_tier:=1
var skin_page:=false
var preview_skin:="base"
var comparing:=false
var yaw:=0.
var moving:=-1
var painting:=false
var patch: Dictionary={}
var route:=preload("res://scripts/yard_route.gd").new()
var automatic:=false
var road_width:=2 # 0.75m tiles: a single-track garden path, a lane or a promenade.
var _heights: Dictionary={}
var _last_mouse:=Vector2.INF
var _last_camera:=Transform3D.IDENTITY
var history: Array[Dictionary]=[]
var future: Array[Dictionary]=[]
var ghost: Node3D
var _shader: ShaderMaterial
var _point:=Vector2.INF
var _previous:=Vector2i.ZERO
var _message_time:=0

func setup(parent: CanvasLayer) -> void:
 editor=parent
 game=editor.game
 name="GardenStudio"
 theme=game.hud.root.theme
 add_theme_stylebox_override("panel",game.hud.style())
 mouse_filter=Control.MOUSE_FILTER_STOP
 catalog.build(self)
 get_viewport().size_changed.connect(_fit)
 get_window().focus_exited.connect(cancel_stroke)
 get_window().focus_exited.connect(_cancel_drag)
 get_window().focus_exited.connect(compare_finish.bind(false))
 _shader=ShaderMaterial.new()
 _shader.shader=Blueprint
 hide()

func _fit() -> void:
 var view:=get_viewport_rect().size
 position=Vector2(22,22)
 size=Vector2(402,minf(878.,view.y-44.))

func start(page: int=ROAD,item: String="") -> void:
 if not visible:
  editor._cancel_preview()
  editor.toolbar.hide()
  game.decorating.active=true
  show()
  _fit()
 if page==FINISH and Yard.FINISHES.has(item):site=item
 switch(page)
 if page==DECOR and Farm.journey.DECOR.has(item):choose(item)
 if page in [ROAD,DECOR]:focus(Vector2(.0,11.8),14.)

func stop() -> void:
 if not visible:return
 clear_tool()
 catalog.theme_key=""
 history.clear()
 future.clear()
 _heights.clear()
 game.decorating.active=false
 hide()
 editor.toolbar.show()

func switch(page: int) -> void:
 clear_tool()
 tab=page
 _message_time=0
 match tab:
  ROAD:
   tool="stone"
   say("先选路宽和材质，再拖动规划；松手施工。")
  DECOR:
   tool="flowers"
   say("选好摆件后，点击空地放置。")
  FINISH:
   pick_site(site)
   return
  VISIT:say("布置庭院，招待来访的邻居。")
  PLANS:
   if stamp.design not in Yard.Plans.DESIGNS and not Farm.yard.state().plans.has(stamp.design):stamp.design="walk"
   if Farm.yard.state().plans.is_empty() and Farm.yard.cells.is_empty() and Farm.progress_data.decor.is_empty():focus(Vector2(.0,16.5),11.)
   say("选择一张图纸，点击空地查看实景。")
  FLOWERS:
   var parcel: Dictionary=Farm.yard.nursery.parcel()
   if parcel.is_empty():
    focus(Vector2(.0,14.),10.)
    say("先选址，再点击空地搭建花台。")
   else:
    focus(Vector2(parcel.x,parcel.z),6.1)
    say("退出工坊后农场时间继续流动。")
 catalog.refresh()
 catalog.scroll.scroll_vertical=0

func clear_tool() -> void:
 cancel_stroke()
 if tab==PLANS:
  deleting=false
  sketch.reset()
  stamp.clear()
 _remove_preview()
 if tab==FINISH:
  skin_page=false
  comparing=false
  game.world.homestead.try_finish()
 if moving>=0 and game.decorating.nodes.has(moving):game.decorating.nodes[moving].show()
 moving=-1
 tool=""
 yaw=0.

func _cancel_drag() -> void:
 if sketch.dragging:cancel_action()

func begin_sketch(slot: String) -> void:
 stamp.clear()
 sketch.reset()
 sketch.slot=slot
 catalog.refresh()
 catalog.scroll.scroll_vertical=0
 say("左键拖动框选，也可以依次点击两个对角。")

func save_sketch() -> void:
 if not sketch.ready or sketch.draft.has("error"):return
 var reason: String=Farm.yard.save_plan(sketch.slot,sketch.start,sketch.end)
 if reason!="":
  say(reason,true,true)
  return
 select_plan(sketch.slot)
 say("已保存 · 选择空地预览，原处保持不变。",false,true)

func request_delete() -> void:
 if tab!=PLANS or stamp.design not in Yard.Plans.SLOTS:return
 stamp.clear()
 deleting=true
 catalog.refresh()
 catalog.scroll.scroll_vertical=0
 say("只删除图纸，建好的庭院不会改变。")

func confirm_delete() -> void:
 if not deleting:return
 var error: String=Farm.yard.delete_plan(stamp.design)
 if error!="":
  say(error,true,true)
  return
 var slots: Dictionary=Farm.yard.state().plans
 select_plan("walk" if slots.is_empty() else slots.keys()[0])
 say("图纸已删除，空位可重新使用。",false,true)

func select_plan(key: String) -> void:
 deleting=false
 sketch.reset()
 stamp.clear()
 stamp.design=key
 stamp.turn=0
 catalog.refresh()
 say("在空地点击选址 · R 旋转图纸")

func turn_plan() -> void:
 if deleting or sketch.slot!="":return
 stamp.cancel_search()
 stamp.turn=(stamp.turn+1)%4
 if stamp.pinned:
  stamp.preview(self,stamp.anchor,true)
  catalog.refresh()
 else:stamp.clear()

func confirm_plan() -> void:
 if tab!=PLANS or not stamp.pinned or stamp.searching:return
 var old: Array=Farm.progress_data.decor.duplicate(true)
 var result: Dictionary=Farm.yard.build_plan(stamp.design,stamp.anchor,stamp.turn)
 if result.has("error"):
  stamp.preview(self,stamp.anchor,true)
  catalog.refresh()
  say(result.error,true,true)
  return
 var name_text: String=Yard.Plans.title(stamp.design)
 _remember(name_text,result.before,old)
 stamp.clear()
 catalog.refresh()
 say("%s已建成 · 支付 %d 金币"%[name_text,result.cost],false,true)

func choose(value: String) -> void:
 clear_tool()
 tool=value
 catalog.refresh()
 _message_time=0
 say("选择地图上的装饰。" if tool in ["move","sell"] else "移动鼠标查看预览。")

func start_house() -> void:
 switch(DECOR)
 choose("glasshouse")
 focus(Vector2(0.,14.3),10.)
 say("选择平坦空地 · R 旋转 · 点击建造",false,true)

func say(note: String,error: bool=false,hold: bool=false) -> void:
 catalog.status.text=note
 catalog.status.add_theme_color_override("font_color",Color("a04138") if error else Color("235e55"))
 _message_time=Time.get_ticks_msec()+1850 if hold else 0

func focus(p: Vector2,zoom: float=8.2) -> void:
 game._camera_size=zoom
 game._camera_target=game.world.walk_position(p)+Vector3.UP*.78
 game._camera_pitch=53. if tab!=FINISH else 37.
 game._camera_yaw=0.
 game._view_mode=0
 game._pan=Vector3(-zoom*(size.x+position.x)*.5/get_viewport_rect().size.y,0,0)
 game._update_camera()

func pick_site(id: String) -> void:
 skin_page=false
 site=id
 var info: Dictionary=Farm.yard.finish(site)
 palette=info.color
 finish_tier=mini(2,info.tier+1)
 var layout: RefCounted=game.world.buildings
 var p: Vector2
 match id:
  "house":p=Layout.HOUSE+Vector2(0,1.6)
  "fields":p=Vector2(10.,Layout.FARM_GATE_Z)
  "coop":p=Layout.SHELTERS.poultry.position+Vector2(0,1.9)
  "barns":p=Layout.SHELTERS.cattle.position+Vector2(0,2.4)
  "kitchen":p=Kitchen.POSITION
  "warehouse":p=Layout.WAREHOUSE+Vector2(0,2.6)
  "mill":p=Layout.MILL
 var building:String=game.world.homestead.building_id(id)
 p=layout.map_point(building,p)
 focus(p,{"barns":10.2,"mill":14.8,"house":10.4,"fields":9.8}.get(id,7.8))
 if id in ["house","mill"]:game._camera_target.y+=1.56
 if id=="fields":game._camera_yaw=-51.
 elif id=="house":game._camera_yaw=22.
 else:game._camera_yaw=-18.
 game._camera_yaw+=layout.turns(building)*90.
 game._pan=Vector3.LEFT.rotated(Vector3.UP,deg_to_rad(game._camera_yaw))*game._pan.length()
 game._update_camera()
 preview_finish()

func open_house_skins() -> void:
 if tab!=FINISH or site!="house":return
 skin_page=true
 # Shop lens: both east casement and front fan share the frame; normal G/exit restores the camera.
 var layout:RefCounted=game.world.buildings
 game._camera_size=8.7
 game._camera_pitch=31.
 game._camera_yaw=54.+layout.turns("farmhouse")*90.
 var centre:Vector2=layout.map_point("farmhouse",Layout.HOUSE+Vector2(.36,.38))
 game._camera_target=game.world.walk_position(centre)+Vector3.UP*2.00
 var shift: float=game._camera_size*(size.x+position.x)*.5/get_viewport_rect().size.y
 game._pan=Vector3.LEFT.rotated(Vector3.UP,deg_to_rad(game._camera_yaw))*shift
 game._update_camera()
 preview_house_outfit(Farm.yard.house_skin())
 catalog.scroll.scroll_vertical=0

func close_house_skins() -> void:
 pick_site("house")
 catalog.scroll.scroll_vertical=0

func preview_house_outfit(id: String) -> void:
 if not skin_page or id not in ["base","firefly"]:return
 comparing=false
 preview_skin=id
 game.world.homestead.preview_house_skin(id)
 catalog.refresh()
 say("只试装，不扣金币。" if Farm.construction.built("house") else "先建成一级杉木小屋，再来试装。")

func buy_house_outfit() -> void:
 if tab!=FINISH or not skin_page or comparing:return
 var error: String=Farm.yard.equip_house_skin(preview_skin)
 if error!="":
  say(error,true,true)
  return
 game.world.homestead.try_finish()
 catalog.refresh()
 say("已保存 · "+("萤铃花窗" if preview_skin=="firefly" else "原有装修"),false,true)

func compare_finish(original: bool) -> void:
 if not visible or tab!=FINISH or comparing==original:return
 comparing=original
 if comparing:
  game.world.homestead.try_finish()
  say("当前实景 · 松开恢复试装。")
 elif skin_page:
  game.world.homestead.preview_house_skin(preview_skin)
  say("实景试装 · 未扣金币。")
 else:_show_finish()

func _show_finish() -> void:
 comparing=false
 game.world.homestead.try_finish(site,finish_tier,palette)
 if Farm.construction.level(site)<finish_tier+1:
  say("预览 "+Farm.construction.stage_name(site,finish_tier+1)+"。按 B 查看施工条件。")
 else:
  say("实景试装中，确认后才会保存。")

func preview_finish() -> void:
 _show_finish()
 catalog.refresh()

func buy_finish() -> void:
 if comparing or tab!=FINISH:return
 var installed: int=Farm.yard.finish(site).tier
 if finish_tier<installed or finish_tier>installed+1:
  say("请按顺序完成精修。",true,true)
  return
 var reason: String=Farm.yard.renovate(site,palette,finish_tier==installed)
 if reason!="":
  say(reason,true,true)
  return
 game.world.homestead.try_finish()
 catalog.refresh()
 say("已保存 · "+Farm.construction.site_name(site)+"的"+Yard.PALETTES[palette].name+"配色",false,true)

func host() -> void:
 var v: Dictionary=Farm.yard.visitor()
 var reason: String=Farm.yard.host()
 catalog.refresh()
 var note: String="收到 %d 金币，木料和石料各 %d 份。"%[v.coins,v.materials]
 for swatch in Yard.PALETTES.values():
  if swatch.get("visits",-1)==Farm.yard.state().visits:note+="\n解锁%s配色，去精修试试吧！"%swatch.name
 say(reason if reason!="" else note,reason!="",true)

func _remove_preview() -> void:
 if is_instance_valid(ghost):
  ghost.hide()
  ghost.queue_free()
 ghost=null
 _point=Vector2.INF
 _last_mouse=Vector2.INF

func brush_width(span:int) -> void:
 if tab!=ROAD:return
 cancel_stroke()
 road_width=clampi(span,1,3)
 _remove_preview()
 catalog.refresh()
 say("路宽 %.2f 米 · 左键拖动预览整条路线。"%(road_width*Yard.TILE))

func cancel_stroke() -> void:
 if not painting:return
 painting=false
 patch.clear()
 _remove_preview()
 say("已取消这次铺路，没有扣款。",false,true)

func _cover(screen: Vector2) -> bool:
 return get_global_rect().has_point(screen) or not get_viewport_rect().has_point(screen)

func _preview(p: Vector2) -> void:
 if not p.is_finite():
  if ghost:ghost.hide()
  return
 if ghost:ghost.show()
 if tab==ROAD:
  var at:=Yard.cell(p)
  if painting:
   if _previous==at and patch.has(at) and ghost and _point.is_finite():return
   extend(at)
  elif ghost and _point==Yard.center(at):return
  _remove_preview()
  _point=Yard.center(at)
  var draw: Dictionary=patch if painting else {}
  if not painting:route.stamp(draw,at,tool,road_width)
  elif route.smart and route.error!="":
   # Failed smart searches return only the destination stamp. Include the
   # origin in display only so a blocked start is never silently hidden.
   draw=draw.duplicate()
   route.stamp(draw,route.start,tool,road_width)
  var blocked:Dictionary={}
  var cache:Dictionary=route.checks if painting else {}
  # The full brush remains atomic. Color only actual new blocked cells,
  # rather than tinting all legal shoulders or a lack-of-funds preview red.
  for tile:Vector2i in draw:
   if draw[tile]=="" or Farm.yard.cells.has(tile):continue
   if not cache.has(tile):cache[tile]=Farm.yard.road_error(tile)
   if cache[tile]!="":blocked[tile]=cache[tile]
  var quote: Dictionary=Farm.yard.quote(draw,cache)
  if painting and route.error!="":quote={"error":route.error}
  var bad:=quote.has("error")
  ghost=Paving.new().preview(game.world,draw,false,_heights,blocked)
  game.world.add_child(ghost)
  if Time.get_ticks_msec()<_message_time:return
  if not blocked.is_empty():say("%d 格冲突 · 整笔不施工\n%s"%[blocked.size(),quote.error],true)
  elif bad:say("整笔不施工 · "+quote.error,true)
  elif quote.before.is_empty():say("这里没有铺过路。" if tool=="" else "已是这种路面。")
  else:say("%d 格  ·  %s %d 金币"%[quote.before.size(),"预计退回" if quote.cost<0 else "预计支付",absi(quote.cost)])
 elif tab==DECOR and Farm.journey.DECOR.has(tool):
  var at:=p.snapped(Vector2.ONE*.125)
  if not ghost:
   ghost=game.decorating.model(tool,true)
   for mesh in ghost.find_children("*","MeshInstance3D",true,false):
    mesh.material_override=_shader
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ghost.rotation.y=yaw
  if at==_point:return
  _point=at
  ghost.position=game.world.walk_position(at)
  var reason: String=Farm.journey.placement_reason(tool,at,moving)
  _shader.set_shader_parameter("tint",editor.BLUE if reason=="" else editor.RED)
  if Time.get_ticks_msec()>=_message_time:
   say(reason if reason!="" else ("免费挪动 · 点击确认" if moving>=0 else "摆放%s · %d 金币"%[Farm.journey.DECOR[tool].name,Farm.journey.DECOR[tool].price]),reason!="")

func _process(_delta: float) -> void:
 if not visible or deleting or tab not in [ROAD,DECOR,PLANS]:return
 var pos:=get_viewport().get_mouse_position()
 if tab==PLANS:
  if sketch.slot!="":
   if get_window().has_focus() and not sketch.dragging:sketch.motion(self,pos)
   return
  if stamp.pinned or stamp.searching:return
  if _cover(pos) or not get_window().has_focus():stamp.display(false);return
  var p: Vector2=editor._cursor_ground(pos)
  if p.is_finite():stamp.preview(self,Yard.cell(p))
  else:stamp.display(false)
  return
 if _cover(pos) or not get_window().has_focus():
  if ghost:ghost.hide()
  _last_mouse=Vector2.INF
  return
 if _message_time>0 and Time.get_ticks_msec()>=_message_time:
  _message_time=0
  _point=Vector2.INF
  _last_mouse=Vector2.INF
 var camera: Transform3D=game.world.camera.global_transform
 if pos==_last_mouse and camera==_last_camera and ghost:
  if tab==DECOR:ghost.rotation.y=yaw
  return
 _last_camera=camera
 _preview(editor._cursor_ground(pos))
 _last_mouse=pos

# Fill intermediate cells when events are sparse. Each step shares an edge.
func extend(at: Vector2i) -> void:
 if route.smart:
  patch=route.connect_to(Farm.yard,at,tool)
  _previous=at
  return
 var here:=_previous
 var distance: Vector2i=(at-here).abs()
 var step: Vector2i=(at-here).sign()
 var advanced:=Vector2i.ZERO
 route.stamp(patch,here,tool,road_width)
 while here!=at:
  if (1+2*advanced.x)*distance.y<(1+2*advanced.y)*distance.x:
   here.x+=step.x
   advanced.x+=1
  else:
   here.y+=step.y
   advanced.y+=1
  route.stamp(patch,here,tool,road_width)
 _previous=at

func press(screen: Vector2) -> void:
 if deleting or _cover(screen):return
 var p: Vector2=editor._cursor_ground(screen)
 if not p.is_finite():return
 _message_time=0
 if tab==PLANS:
  if sketch.slot!="":
   sketch.press(self,Yard.cell(p))
   return
  stamp.cancel_search()
  stamp.pinned=true
  stamp.preview(self,Yard.cell(p),true)
  catalog.refresh()
 elif tab==ROAD:
  painting=true
  _previous=Yard.cell(p)
  route.begin(_previous,tool!="" and automatic,road_width)
  _heights.clear()
  patch.clear()
  _preview(p)
 elif tab==DECOR:
  if tool in ["move","sell"]:
   var id:=_pick_decor(screen,p)
   if id<0:say("请点选自己摆放的装饰。",true,true)
   else:edit_decor(id,tool=="sell")
  elif Farm.journey.DECOR.has(tool):
   var at:=p.snapped(Vector2.ONE*.125)
   var old: Array=Farm.progress_data.decor.duplicate(true)
   var problem: String=Farm.journey.placement_reason(tool,at,moving)
   if problem!="":say(problem,true,true)
   elif Farm.journey.place(tool,at,yaw,moving):
    _remember(("挪动" if moving>=0 else "摆放")+Farm.journey.DECOR[tool].name,{},old)
    if tool=="glasshouse":switch(FLOWERS)
    elif moving>=0:choose("move")
    else:catalog.refresh()
    _remove_preview()
    say("已摆放并保存。",false,true)
   else:say("布置未保存，已还原。",true,true)
 elif tab==FINISH:
  var id: String=editor._pick(screen)
  if id in ["sheep","pigs","rabbits"]:id="cattle"
  for key in Yard.FINISHES:
   if game.world.homestead.building_id(key)==id:pick_site(key);return

func _pick_decor(screen: Vector2,p: Vector2) -> int:
 var camera: Camera3D=game.world.camera
 var origin:=camera.project_ray_origin(screen)
 var ray:=camera.project_ray_normal(screen)
 var best:=INF
 var selected:=-1
 for row in Farm.progress_data.decor:
  var node: Node3D=game.decorating.nodes.get(int(row.id))
  if not is_instance_valid(node):continue
  var bounds: AABB=game.world._geometry_bounds(node)
  var hit: Variant=bounds.grow(.09).intersects_ray(origin,ray)
  var dist:=p.distance_to(Vector2(row.x,row.z))
  if hit==null and dist>Farm.journey.DECOR[row.key].radius+.08:continue
  var depth:=origin.distance_to(hit) if hit!=null else 1000.+dist
  if depth<best:
   best=depth
   selected=int(row.id)
 return selected

func edit_decor(id: int,sell: bool) -> void:
 for row in Farm.progress_data.decor:
  if int(row.id)!=id:continue
  if sell:
   if row.key=="glasshouse" and Farm.yard.nursery.state().flower!="":
    say("请先收花，培育期间可以免费挪动。",true,true)
    return
   var price: int=Farm.journey.DECOR[row.key].price
   var old: Array=Farm.progress_data.decor.duplicate(true)
   if Farm.journey.remove_decor(id):
    _remember("收起"+Farm.journey.DECOR[row.key].name,{},old)
    say("已收起，退回 %d 金币。"%price,false,true)
   else:say("存档失败，装饰仍在原位。",true,true)
  else:
   clear_tool()
   moving=id
   tool=row.key
   yaw=row.yaw
   game.decorating.nodes[id].hide()
   say("点击新位置 · R 旋转 · Esc 取消",false,true)
  catalog.refresh()
  return

func capture(event: InputEvent) -> bool:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
  cancel_action()
  return true
 if sketch.dragging:
  if event is InputEventMouseMotion:sketch.motion(self,event.position)
  elif event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:sketch.release(self,event.position)
  return true
 if not painting:return false
 if event is InputEventMouseMotion:
  if not _cover(event.position):_preview(editor._cursor_ground(event.position))
  return true
 if event is InputEventMouseButton:
  if not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   var p: Vector2=editor._cursor_ground(event.position)
   if _cover(event.position) or not p.is_finite():cancel_stroke()
   else:
    extend(Yard.cell(p))
    painting=false
    if route.error!="":
     _remove_preview()
     say(route.error,true,true)
    else:commit(patch)
    patch.clear()
  return true
 return false

func commit(changes: Dictionary) -> void:
 var result: Dictionary=Farm.yard.pave(changes)
 _remove_preview()
 if result.has("error"):
  say("未施工 · "+result.error,true,true)
  return
 if result.before.is_empty():
  say("路面没有改变。",false,true)
  return
 _remember("铺路 %d 格"%result.before.size(),result.before)
 catalog.refresh()
 say("已施工 %d 格  ·  %s %d 金币"%[result.before.size(),"退回" if result.cost<0 else "支付",absi(result.cost)],false,true)

func _remember(label: String,before: Dictionary,old_rows: Variant=null) -> void:
 var after: Dictionary={}
 for at in before:after[at]=Farm.yard.cells.get(at,"")
 var edit:={"label":label,"before":before,"after":after}
 if old_rows!=null and old_rows!=Farm.progress_data.decor:
  edit.old_rows=old_rows
  edit.new_rows=Farm.progress_data.decor.duplicate(true)
 if before.is_empty() and not edit.has("old_rows"):return
 future.clear()
 history.append(edit)
 if history.size()>30:history.pop_front()

func undo_road() -> void:
 replay(false)

func replay(forward: bool) -> void:
 var stack:=future if forward else history
 if deleting or stack.is_empty() or sketch.slot!="" or painting or tab not in [ROAD,DECOR,PLANS,FLOWERS]:return
 if moving>=0:choose("move")
 if tab==PLANS:stamp.clear()
 _remove_preview()
 var edit: Dictionary=stack.back()
 var result: Dictionary=Farm.yard.replay(edit,forward)
 if result.has("error"):
  catalog.refresh()
  say(result.error,true,true)
  return
 stack.pop_back()
 if forward:history.append(edit)
 else:future.append(edit)
 catalog.refresh()
 var note: String=("已重做" if forward else "已撤销")+edit.label
 if result.cost!=0:note+=" · %s %d 金币"%["退回" if result.cost<0 else "支付",absi(result.cost)]
 say(note,false,true)

func cancel_action() -> void:
 if painting:cancel_stroke()
 elif deleting:
  deleting=false
  catalog.refresh()
  say("已保留原图纸。")
 elif sketch.slot!="":
  sketch.reset()
  catalog.refresh()
  say("已取消框选，图纸保持不变。")
 elif tab==PLANS and (stamp.pinned or stamp.searching):
  stamp.clear()
  catalog.refresh()
  say("已取消选址，没有扣款。")
 elif tab==DECOR and Farm.journey.DECOR.has(tool):choose("move")
 else:editor.close()

func key_event(event: InputEventKey) -> bool:
 var code:=event.physical_keycode if event.physical_keycode!=0 else event.keycode
 if tab==FINISH and code==KEY_SPACE:
  if not event.echo:compare_finish(event.pressed)
  return true
 if not event.pressed or event.echo:return true
 match code:
  KEY_ESCAPE:cancel_action()
  KEY_F9:stop()
  KEY_B:catalog._build_site()
  KEY_G:editor.close()
  KEY_F11:game.toggle_fullscreen()
  KEY_R:
   if tab==DECOR:yaw=wrapf(yaw+PI*.25,-PI,PI)
   elif tab==PLANS:turn_plan()
  KEY_ENTER,KEY_KP_ENTER:
   if tab==PLANS:confirm_plan()
  KEY_Z:
   if event.ctrl_pressed:replay(event.shift_pressed)
  KEY_Y:
   if event.ctrl_pressed:replay(true)
  KEY_Q,KEY_E:
   if not painting:
    game._camera_yaw+=-15. if code==KEY_Q else 15.
    game._camera_dirty=true
 return true
