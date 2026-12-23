extends RefCounted

const Rules := preload("res://scripts/forge_progress.gd")
const Forms := preload("res://scripts/forge_form_icons.gd")
const Blade := preload("res://scripts/forge_blade.gd")

const LABELS := {"iron":"基础剑","carrot_rapier":"胡萝卜","ember_pepper_blade":"辣椒","pumpkin_blade":"南瓜","milk_tea_blade":"奶茶","egg_blade":"鸡蛋","wool_blade":"羊毛","milk_blade":"牛奶","world_tree_blade":"世界树","streamfish_blade":"溪鱼"}

var catalog_id := "iron"
var milestone := 0
var selected_uid := ""
var confirm_uid := ""

var stage:Node3D
var cam:Camera3D
var item:Blade
var title:Label
var info:Label
var extra:Label
var highlight:Panel
var chosen:Button
var sell:Button
var cancel:Button
var stats:Array[ProgressBar]=[]
var numbers:Array[Label]=[]

func release()->void:

 stage=null
 cam=null
 item=null
 highlight=null
 chosen=null
 stats.clear()
 numbers.clear()
 confirm_uid=""

func _label(parent:Control,copy:String,points:int=16,color:=Color("eee5cb"))->Label:
 var text:=Label.new()
 text.text=copy
 text.add_theme_color_override("font_color",color)
 text.add_theme_font_size_override("font_size",points)
 text.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(text)
 return text

func _card(parent:Control,width:int)->VBoxContainer:
 var panel:=PanelContainer.new()
 panel.custom_minimum_size.x=width
 panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var style:=StyleBoxFlat.new()
 style.bg_color=Color("192f29")
 style.set_corner_radius_all(12)
 style.set_content_margin_all(14)
 panel.add_theme_stylebox_override("panel",style)
 parent.add_child(panel)
 var box:=VBoxContainer.new()
 box.add_theme_constant_override("separation",9)
 panel.add_child(box)
 return box

func _split(ledger,width:int)->Array:
 var row:=HBoxContainer.new()
 row.custom_minimum_size.y=558
 row.add_theme_constant_override("separation",16)
 ledger.body.add_child(row)
 var left:=_card(row,width)
 var right:=_card(row,0)
 right.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
 title=_label(right,"",21,ledger.GOLD)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 info=_label(right,"",16,ledger.SOFT)
 info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _preview(right)
 extra=_label(right,"",16,ledger.SOFT)
 extra.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 extra.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return [left,right]

func _tile(parent:Control,job:Dictionary,known:bool)->Button:
 var b:=Button.new()
 parent.add_child(b)
 b.focus_mode=Control.FOCUS_NONE
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 b.toggle_mode=true
 b.icon=Forms.texture(job)
 b.expand_icon=true
 b.tooltip_text=Farm.smithy.title(job)+("" if known else " · 未解锁，仅预览")
 b.add_theme_color_override("icon_normal_color",Color.WHITE if known else Color("96aaa2aa"))
 b.add_theme_font_size_override("font_size",15)
 for state in ["normal","hover","pressed","hover_pressed"]:
  var on:bool=state.contains("pressed")
  var style:=StyleBoxFlat.new()
  style.set_corner_radius_all(8)
  style.set_border_width_all(2 if on else 1)
  style.border_color=Color("f5c679") if on else Color("586e5d" if known else "344e43")
  style.bg_color=Color("665334") if on else Color("526959" if state=="hover" else ("345247" if known else "233a32"))
  b.add_theme_stylebox_override(state,style)
  b.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color("ffe4ae" if on else ("f4e7cc" if known else "95ad9e")))
 return b

func _select(button:Button)->void:
 if is_instance_valid(chosen):chosen.set_pressed_no_signal(false)
 chosen=button
 button.set_pressed_no_signal(true)
 confirm_uid=""

func _link(parent:Control,x:int,y:int,w:int,h:int)->void:
 var line:=ColorRect.new()
 line.mouse_filter=Control.MOUSE_FILTER_IGNORE
 line.color=Color("967d51")
 line.position=Vector2(x,y)
 line.size=Vector2(w,h)
 parent.add_child(line)

# Mouse positions on the canvas move with the scroll offset. Track the gesture
# in the fixed viewport so dragging over a card never changes the selection.
class CatalogCanvas:
 extends Control
 var pan:ScrollContainer
 var rail:=ColorRect.new()
 var branches:=ColorRect.new()
 var root_y:int
 var branch_x:int
 var held:=false
 var moved:=false
 var origin:Vector2
 var offset:Vector2
 var target:Button

 func pin_labels()->void:
  for strip in [rail,branches]:
   strip.color=Color("192f29")
   strip.mouse_filter=Control.MOUSE_FILTER_PASS
   strip.mouse_default_cursor_shape=Control.CURSOR_DRAG
   add_child(strip)
  _pin(0)
  pan.get_h_scroll_bar().value_changed.connect(_pin)

 func _pin(value:float)->void:
  rail.position.x=value
  branches.position.x=maxf(branch_x-branches.size.x,value)

 func reveal(button:Button)->void:
  if button.position.x<branch_x and button.position.y<rail.position.y:
   pan.scroll_horizontal=0
   pan.scroll_vertical=roundi(root_y-pan.size.y*0.5)
   return
  pan.ensure_control_visible(button)
  pan.scroll_horizontal=mini(pan.scroll_horizontal,int(button.position.x-rail.size.x-6))

 func _gui_input(event:InputEvent)->void:
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
   held=event.pressed
   if held:
    origin=event.position+position
    offset=Vector2(pan.scroll_horizontal,pan.scroll_vertical)
    moved=false
    target=null
    if rail.get_rect().has_point(event.position) or branches.get_rect().has_point(event.position):
     accept_event()
     return
    for node in get_children():
     if node is Button and node.get_rect().has_point(event.position):
      target=node
      break
   else:
    if not moved and target and target.get_rect().has_point(event.position):
     target.pressed.emit()
    target=null
   accept_event()
  elif event is InputEventMouseMotion and held:
   var delta:Vector2=event.position+position-origin
   if moved or delta.length_squared()>25:
    moved=true
    pan.scroll_horizontal=roundi(offset.x-delta.x)
    pan.scroll_vertical=roundi(offset.y-delta.y)
   accept_event()

func catalog(ledger)->void:
 var cols:=_split(ledger,895)
 var left:VBoxContainer=cols[0]
 _label(left,"按住左键拖动查看分支  ·  点击武器预览",15,ledger.SOFT)
 var pan:=ScrollContainer.new()
 pan.name="ForgeCatalogPan"
 pan.size_flags_vertical=Control.SIZE_EXPAND_FILL
 left.add_child(pan)
 var tree:=CatalogCanvas.new()
 tree.pan=pan
 tree.mouse_default_cursor_shape=Control.CURSOR_DRAG
 pan.add_child(tree)
 tree.name="ForgeCatalogFamilies"
 const STEP:=134
 const ROW:=114
 const X:=96
 const BRANCH_X:=590
 const CENTER:=50
 var split_y:=ROW*(Rules.FORMAL_SERIES.size()-Rules.INDEPENDENT.size()-1)
 tree.root_y=roundi((split_y-ROW)*0.5)+CENTER
 tree.branch_x=BRANCH_X
 var width:=BRANCH_X+STEP*8
 tree.custom_minimum_size=Vector2(width,split_y+ROW*Rules.INDEPENDENT.size()+40)
 var discovered:Dictionary=Farm.smithy.state(Farm).discovered
 if catalog_id in Rules.INDEPENDENT and not discovered.has(catalog_id):catalog_id="iron"
 highlight=Panel.new()
 highlight.size=Vector2(width-30,106)
 highlight.mouse_filter=Control.MOUSE_FILTER_IGNORE
 highlight.add_theme_stylebox_override("panel",ledger.station._flat(Color("efc98416"),8))
 tree.add_child(highlight)
 var rail:=tree.rail
 rail.position.y=split_y
 rail.size=Vector2(X-6,tree.custom_minimum_size.y-split_y)
 tree.branches.size=Vector2(X-6,split_y)
 var fork:=Vector2(410,tree.root_y)
 _label(tree,"基础剑",18,ledger.GOLD).position=Vector2(6,tree.root_y-86)
 _label(tree,"+9 入库后转铸",16,ledger.SOFT).position=Vector2(268,tree.root_y-84)
 _link(tree,390,tree.root_y,20,2)
 _label(rail,"独立锻造",17,ledger.GOLD).position=Vector2(8,0)
 _link(tree,X,split_y+13,width-X-14,1)
 var index:=0
 var independent:=0
 for id:String in Rules.FORMAL_SERIES:
  var branch:=Rules.is_branch(id)
  var x:=6
  var y:=tree.root_y-CENTER
  if branch:
   y=index*ROW
   index+=1
   x=BRANCH_X
   var path:=Line2D.new()
   path.points=PackedVector2Array([fork,Vector2(x-tree.branches.size.x,y+CENTER)])
   path.width=2
   path.antialiased=true
   path.default_color=Color("bb9a60")
   tree.add_child(path)
   var caption:=_label(tree.branches,LABELS[id],17)
   caption.size.x=tree.branches.size.x
   caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   caption.position.y=y+37
  elif id in Rules.INDEPENDENT:
   x=X
   y=split_y+40+independent*ROW
   independent+=1
   if not discovered.has(id):
    var mystery:=_label(tree,"？   尚未发现的独立系列",16,ledger.SOFT)
    mystery.position=Vector2(X,y+37)
    continue
   _label(rail,LABELS[id],17).position=Vector2(8,y+37-split_y)
  var levels:Array=[] if branch else [0]
  for level in Farm.smithy.visual_levels({"id":id}):
   if not branch or level>=Rules.IRON_MAX:levels.append(level)
  var seen:Array=Farm.smithy.unlocked_levels(Farm,id)
  if id==catalog_id and milestone not in levels:milestone=levels[0]
  _link(tree,x,y+CENTER,STEP*(levels.size()-1),2)
  for level:int in levels:
   var job:={"id":id,"hits":level,"giant":""}
   var button:=_tile(tree,job,level in seen)
   button.name="Stage_"+id+"_"+str(level)
   button.position=Vector2(x,y+2)
   button.size=Vector2(116,96)
   button.button_mask=0
   button.mouse_filter=Control.MOUSE_FILTER_PASS
   button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
   button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
   button.add_theme_constant_override("icon_max_width",68)
   button.add_theme_font_size_override("font_size",16)
   button.add_theme_constant_override("v_separation",0)
   button.text="+%d"%level
   button.pressed.connect(_show_stage.bind(button,job,seen,levels.size()))
   if id==catalog_id and milestone==level:
    _show_stage(button,job,seen,levels.size())
    # Center after the nested containers have received their final sizes.
    RenderingServer.frame_pre_draw.connect(tree.reveal.bind(button),CONNECT_ONE_SHOT)
   x+=STEP
 tree.pin_labels()

func _show_stage(button:Button,job:Dictionary,seen:Array,total:int)->void:
 _select(button)
 var canvas:CatalogCanvas=button.get_parent()
 var start:=canvas.branch_x if Rules.is_branch(job.id) else (6 if job.id=="iron" else 96)
 highlight.position=Vector2(start-5,maxf(0,button.position.y-5))
 highlight.size.x=134*total-8
 catalog_id=job.id
 milestone=job.hits
 title.text=Farm.smithy.title(job)
 info.text="%s  ·  已发现 %d / %d 档"%[LABELS[catalog_id],seen.size(),total]
 var note:="基础剑 +7 至 +9 沿用 +6 外观"
 if Rules.is_branch(catalog_id):note="+9 基础剑  ＋  "+str(Farm.PRODUCTS[Rules.STOCK[catalog_id].item].name)
 elif catalog_id in Rules.INDEPENDENT:note="独立开炉，无需基础剑"
 extra.text=("已解锁" if milestone in seen else "未解锁 · 仅预览外观")+"\n"+note
 _display(job)

func inventory(ledger)->void:
 var source:Array=Farm.smithy.owned_weapons(Farm)
 var active:Dictionary=Farm.smithy.guild.active(Farm)
 var owned:Array=[]
 for weapon:Dictionary in source:
  if not ledger.delivery_filter or Farm.smithy.guild.eligible(Farm,weapon):owned.append(weapon)
 if owned.is_empty():
  selected_uid=""
  ledger._line("暂无符合本次要求的武器。" if ledger.delivery_filter else "武器库还没有成品。完成锻造后，作品会自动收入这里。",17)
  if ledger.delivery_filter:ledger.station._key(ledger.body,"查看全部武器","ForgeOwnedShowAll",ledger._switch.bind("inventory"),Vector2(145,38))
  return
 var cols:=_split(ledger,508)
 var left:VBoxContainer=cols[0]
 var right:VBoxContainer=cols[1]
 var top:=HBoxContainer.new()
 left.add_child(top)
 _label(top,("可交付的武器" if ledger.delivery_filter else "我的武器")+"  ·  %d 件"%owned.size(),20,ledger.GOLD).name="ForgeOwnedCount"
 if ledger.delivery_filter:
  ledger.station._key(top,"全部武器","ForgeOwnedShowAll",ledger._switch.bind("inventory"),Vector2(98,31))
 var list:=ScrollContainer.new()
 list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 list.size_flags_vertical=Control.SIZE_EXPAND_FILL
 left.add_child(list)
 var grid:=GridContainer.new()
 grid.columns=3
 grid.add_theme_constant_override("h_separation",9)
 grid.add_theme_constant_override("v_separation",9)
 list.add_child(grid)
 var actions:=HBoxContainer.new()
 actions.alignment=BoxContainer.ALIGNMENT_CENTER
 right.add_child(actions)
 sell=ledger.station._key(actions,"出售","ForgeOwnedSell",_ask_sell.bind(ledger),Vector2(163,42))
 cancel=ledger.station._key(actions,"取消","ForgeOwnedSellCancel",_cancel_sale,Vector2(70,42))
 deliver=ledger.station._key(actions,"交付考核" if int(active.get("exam",-1))>=0 else "交付委托","ForgeOwnedDeliver",_deliver.bind(ledger),Vector2(130,42))
 branch=ledger.station._key(actions,"材料转铸","ForgeOwnedBranch",_branch.bind(ledger),Vector2(125,42))
 var selected:=0
 for i in owned.size():
  var piece:Dictionary=owned[i]
  if piece.uid==selected_uid:selected=i
  var tile:=_tile(grid,piece,true)
  tile.name="ForgeOwnedPick_"+str(i)
  tile.set_meta("weapon_uid",str(piece.uid))
  tile.custom_minimum_size=Vector2(146,118)
  tile.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
  tile.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
  tile.text=Farm.smithy.title(piece).get_slice(" +",0)+"\n+%d  ·  #%d"%[int(piece.hits),int(piece.uid.trim_prefix("forge-"))]
  tile.clip_text=true
  tile.pressed.connect(_show_owned.bind(tile,piece))
 var chosen_tile:=grid.get_child(selected) as Button
 _show_owned(chosen_tile,owned[selected])
 list.ensure_control_visible.call_deferred(chosen_tile)

var quote:int
var deliver:Button
var branch:Button
var expected_contract:=""
var reward_note:=""

func _show_owned(button:Button,piece:Dictionary)->void:
 _select(button)
 selected_uid=piece.uid
 title.name="ForgeOwnedName"
 title.text=Farm.smithy.title(piece).get_slice(" +",0)
 info.name="ForgeOwnedIdentity"
 var p:Dictionary=Farm.smithy.appraisal(piece)
 info.text="%s系列  ·  +%d  ·  编号 #%d  ·  估价 %d 金币"%[LABELS.get(piece.id,"工坊"),int(piece.hits),int(selected_uid.trim_prefix("forge-")),int(p.value)]
 quote=Farm.smithy.guild.buyer_quote(Farm,p)
 var active:Dictionary=Farm.smithy.guild.active(Farm)
 var eligible:bool=not active.is_empty() and Farm.smithy.guild.eligible(Farm,piece)
 expected_contract=str(active.get("contract_id","")) if eligible else ""
 reward_note=""
 deliver.visible=eligible and not expected_contract.is_empty()
 if deliver.visible:
  var reward:Dictionary=Farm.smithy.guild.reward_preview(Farm,active,piece)
  reward_note="交付本件可得  %d 金币  ·  %d 经验"%[int(reward.coins),int(reward.experience)]
  extra.name="ForgeOwnedFinalReward"
 var convertible:=false
 if piece.id=="iron" and int(piece.hits)==Rules.IRON_MAX:
  for id:String in Rules.FORMAL_SERIES:
   if Farm.smithy.can_branch(Farm,id,selected_uid):
    convertible=true
    break
 branch.visible=convertible
 branch.tooltip_text="使用此编号的 +9 基础剑，在工位选择材料。"
 _cancel_sale()
 _display(piece)

func _cancel_sale()->void:
 confirm_uid=""
 cancel.hide()
 sell.text="出售 · %d 金币"%quote
 extra.text=reward_note
 deliver.disabled=false
 branch.disabled=false

func _ask_sell(ledger)->void:
 if confirm_uid!=selected_uid:
  confirm_uid=selected_uid
  cancel.show()
  sell.text="确认出售 · %d 金币"%quote
  extra.text="出售后，本件武器将从武器库移除。"
  deliver.disabled=true
  branch.disabled=true
  return
 var before:int=Farm.coins
 var ok:bool=Farm.smithy.sell_owned_weapon(Farm,selected_uid)
 confirm_uid=""
 ledger.refresh()
 if ok:ledger.station._notice("已出售 · +%d 金币"%(Farm.coins-before))
 else:ledger._line("出售未完成，武器库未变更。",16,ledger.GOLD)

func _deliver(ledger)->void:
 if selected_uid.is_empty() or expected_contract.is_empty():return
 var uid:=selected_uid
 var contract:=expected_contract
 expected_contract="" # Never send a second click for this view.
 var before:int=Farm.coins
 var xp:=int(Farm.smithy.guild.data(Farm).experience)
 var ok:bool=Farm.smithy.deliver_owned_weapon(Farm,uid,contract)
 if ok:
  var summary:="已交付  ·  +%d 金币  ·  +%d 经验"%[Farm.coins-before,int(Farm.smithy.guild.data(Farm).experience)-xp]
  selected_uid=""
  ledger._switch("guild")
  ledger.station._notice(summary)
 else:
  ledger.refresh()
  ledger._line("交付未完成，请重新核对当前委托与作品。",16,ledger.GOLD)

func _branch(ledger)->void:
 if selected_uid.is_empty():return
 if not ledger.station.pick_branch_base(selected_uid):
  ledger.refresh()
  ledger._line("工位或材料状态已变化，未消耗武器。",16,ledger.GOLD)

func _preview(parent:Control)->void:
 var host:=SubViewportContainer.new()
 host.name="ForgeLiveWeaponPreview"
 host.stretch=true
 host.mouse_filter=Control.MOUSE_FILTER_IGNORE
 host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 host.custom_minimum_size=Vector2(200,270)
 host.size_flags_vertical=Control.SIZE_EXPAND_FILL
 parent.add_child(host)
 var viewport:=SubViewport.new()
 viewport.name="ModelView"
 viewport.own_world_3d=true
 viewport.size=Vector2i(560,210)
 viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
 host.add_child(viewport)
 stage=Node3D.new()
 viewport.add_child(stage)
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("28453d")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e0e4ef")
 env.ambient_light_energy=1.0
 var world:=WorldEnvironment.new()
 world.environment=env
 stage.add_child(world)
 var key:=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-50,-25,0)
 key.light_energy=1.28
 stage.add_child(key)
 var fill:=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-23,118,0)
 fill.light_energy=.55
 stage.add_child(fill)
 cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 stage.add_child(cam)
 cam.make_current()
 viewport.size_changed.connect(_fit_model)

func _display(job:Dictionary)->void:
 # Replace the model in one frame, keeping the viewport and its texture alive.
 if is_instance_valid(item):
  stage.remove_child(item)
  item.queue_free()
 item=Blade.new()
 item.name="OfficialModel"
 stage.add_child(item)
 item.display_record(job)
 # Undo the workbench presentation mount without changing any approved meshes or bones.
 item.basis=(Basis(Vector3.RIGHT,-.82)*Basis(Vector3.FORWARD,PI*.5)).inverse()
 var dir:=Vector3(.045,.035,1.).normalized()
 var view:=Basis.looking_at(-dir,Vector3.UP).inverse()
 var projected:=AABB()
 var any_mesh:=false
 for part:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
  if part.mesh==null or not part.is_visible_in_tree() or part.has_meta("forge_fit_ignore"):continue
  var rect:AABB=(Transform3D(view,Vector3.ZERO)*part.global_transform)*part.mesh.get_aabb()
  projected=projected.merge(rect) if any_mesh else rect
  any_mesh=true
 if not any_mesh:projected=Transform3D(view,Vector3.ZERO)*item.model_bounds()
 var aim:=view.inverse()*projected.get_center()
 projected_size=Vector2(projected.size.x,projected.size.y)
 _fit_model()
 cam.look_at_from_position(aim+dir*6,aim)

var projected_size:Vector2

func _fit_model()->void:
 if not is_instance_valid(cam):return
 var extent:Vector2i=cam.get_viewport().size
 var aspect:=float(extent.x)/maxf(1.,float(extent.y))
 cam.size=maxf(.12,maxf(projected_size.y,projected_size.x/aspect)*1.15)
