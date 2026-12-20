extends Node

const Rules := preload("res://scripts/pickup_service.gd")
const Truck := preload("res://scripts/pickup_visual.gd")
const INK := Color("384e43")
const QUIET := Color("627769")

var hud: CanvasLayer
var panel: PanelContainer
var title_hint: Label
var price_label: Label
var supply_label: Label
var time_label: Label
var fuel_label: Label
var fleet_buttons: Array[Button]=[]
var buy_button: Button
var paint_button: Button
var paint_info: Label
var paint_buttons: Dictionary={}
var parts: Dictionary={}
var viewport_host: SubViewportContainer
var viewport: SubViewport
var preview_camera: Camera3D
var sample: Truck
var paint_preview := Rules.DEFAULT
var _dragging := false
var _preview_stamp := ""
var _feedback := ""

func build(owner: CanvasLayer) -> void:
 hud=owner
 panel=hud.panel(hud.root,Vector2(1040,635))
 panel.name="PickupGarage"
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.offset_left=-520.
 panel.offset_right=520.
 panel.offset_top=-318.
 panel.offset_bottom=317.
 var shell:=VBoxContainer.new()
 shell.add_theme_constant_override("separation",14)
 panel.add_child(shell)
 var header:=HBoxContainer.new()
 header.add_theme_constant_override("separation",12)
 shell.add_child(header)
 var header_text:=VBoxContainer.new()
 header_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 header.add_child(header_text)
 hud.text(header_text,"运货车库",30,INK)
 title_hint=hud.text(header_text,"",16,QUIET)
 var casino_button:Button=hud.button(header,"开车去会馆",func():hud.casino_requested.emit(),"coin",Vector2(168,45))
 casino_button.name="DriveToCasino"
 casino_button.tooltip_text="金穗会馆 · 仅使用游戏金币，未购车可搭接驳车"
 var bicycle:Button=hud.button(header,"骑单车去会馆",func():hud.casino_cycle_requested.emit(),"",Vector2(166,45))
 bicycle.name="CycleToCasino"
 bicycle.tooltip_text="用自家单车去金穗会馆 · 不扣路费，不更换货运车型"
 hud.button(header,"货仓",_warehouse,"warehouse",Vector2(112,45)).name="GarageStock"
 hud.button(header,"",hud.close_modals,"close",Vector2(44,45)).name="ClosePickupGarage"
 var fleet:=HBoxContainer.new()
 fleet.add_theme_constant_override("separation",8)
 shell.add_child(fleet)
 for tier in Rules.FLEET.size():
  var choice:=tier
  var spec: Dictionary=Rules.FLEET[choice]
  var button: Button=hud.button(fleet,spec["name"],func():Farm.pickup.select_vehicle(choice),"",Vector2(0,41))
  button.name="SelectTransport_"+str(choice)
  button.toggle_mode=true
  button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  button.tooltip_text=spec["detail"]
  fleet_buttons.append(button)

 var body:=HBoxContainer.new()
 body.add_theme_constant_override("separation",20)
 body.size_flags_vertical=Control.SIZE_EXPAND_FILL
 shell.add_child(body)
 var left:=VBoxContainer.new()
 left.custom_minimum_size.x=454
 left.add_theme_constant_override("separation",9)
 body.add_child(left)
 viewport_host=SubViewportContainer.new()
 viewport_host.name="PickupPreview"
 viewport_host.stretch=true
 viewport_host.clip_contents=true
 viewport_host.custom_minimum_size=Vector2(454,296)
 viewport_host.size_flags_vertical=Control.SIZE_EXPAND_FILL
 viewport_host.gui_input.connect(_look_input)
 viewport_host.resized.connect(_redraw_preview)
 viewport_host.mouse_default_cursor_shape=Control.CURSOR_DRAG
 left.add_child(viewport_host)
 var stats:=HBoxContainer.new()
 stats.add_theme_constant_override("separation",8)
 left.add_child(stats)
 supply_label=_stat(stats,"单趟装货")
 time_label=_stat(stats,"送达时间")
 fuel_label=_stat(stats,"满载油费")
 price_label=hud.text(left,"",16,QUIET)
 price_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 price_label.custom_minimum_size.y=26.
 buy_button=hud.button(left,"",Farm.pickup.purchase,"coin",Vector2(0,45))
 buy_button.name="PurchasePickup"

 var right:=VBoxContainer.new()
 right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 right.add_theme_constant_override("separation",8)
 body.add_child(right)
 hud.text(right,"性能改装",23,INK)
 for key in Rules.PARTS:_part_card(right,key)
 hud.text(right,"车身涂装",23,INK)
 var swatches:=GridContainer.new()
 swatches.columns=2
 swatches.add_theme_constant_override("h_separation",7)
 swatches.add_theme_constant_override("v_separation",7)
 right.add_child(swatches)
 for id in Rules.PAINTS:
  var skin: Dictionary=Rules.PAINTS[id]
  var button: Button=hud.button(swatches,skin["name"],_show_paint.bind(id),"",Vector2(176,42))
  button.name="PreviewPickupPaint_"+id
  button.icon=_swatch(skin)
  button.add_theme_constant_override("icon_max_width",27)
  button.add_theme_constant_override("h_separation",7)
  button.toggle_mode=true
  button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  button.alignment=HORIZONTAL_ALIGNMENT_LEFT
  paint_buttons[id]=button
 paint_info=hud.text(right,"",14,QUIET)
 paint_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 paint_info.custom_minimum_size.y=25.
 paint_button=hud.button(right,"",_apply_paint,"",Vector2(0,42))
 paint_button.name="ApplyPickupPaint"
 panel.hide()
 Farm.changed.connect(refresh)

func _stat(parent: HBoxContainer,caption: String) -> Label:
 var card: PanelContainer=_card(parent)
 card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var column:=VBoxContainer.new()
 column.add_theme_constant_override("separation",0)
 card.add_child(column)
 hud.text(column,caption,14,QUIET)
 return hud.text(column,"",21,INK)

func _card(parent: Node) -> PanelContainer:
 var frame: PanelContainer=hud.panel(parent)
 var sheet: StyleBoxFlat=hud.style(Color("edeede"),10,Color("d7dfc8"))
 sheet.shadow_size=0
 sheet.content_margin_top=7.
 sheet.content_margin_bottom=7.
 sheet.content_margin_left=12.
 sheet.content_margin_right=12.
 frame.add_theme_stylebox_override("panel",sheet)
 return frame

func _part_card(parent: VBoxContainer,key: String) -> void:
 var card:=_card(parent)
 var line:=HBoxContainer.new()
 line.add_theme_constant_override("separation",8)
 card.add_child(line)
 var column:=VBoxContainer.new()
 column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 column.add_theme_constant_override("separation",3)
 line.add_child(column)
 var name_label: Label=hud.text(column,"",18,INK)
 var effect: Label=hud.text(column,"",15,QUIET)
 var button: Button=hud.button(line,"",Farm.pickup.upgrade.bind(key),"coin",Vector2(136,42))
 button.name="UpgradePickup_"+key
 parts[key]={"name":name_label,"effect":effect,"button":button}

func _swatch(skin: Dictionary) -> Texture2D:
 var chip:=Image.create(56,40,false,Image.FORMAT_RGBA8)
 chip.fill(Color.TRANSPARENT)
 chip.fill_rect(Rect2i(4,4,48,32),Color("45584a"))
 chip.fill_rect(Rect2i(6,6,44,28),Color(skin["body"]))
 chip.fill_rect(Rect2i(6,6,44,9),Color(skin["roof"]))
 return ImageTexture.create_from_image(chip)

func open() -> void:
 hud.close_modals()
 hud.toast.hide()
 paint_preview=Farm.pickup.data()["paint"]
 _feedback=""
 panel.show()
 if not viewport:_setup_preview()
 _redraw_preview()
 _dragging=false
 hud._modal_backdrop.show()
 hud.present_panel(panel)
 refresh()
 hud.call_deferred("_fit_layout")

func _warehouse() -> void:
 hud._shop_tab=2
 hud.toggle_shop()

func _show_paint(id: String) -> void:
 paint_preview=id
 refresh()

func _apply_paint() -> void:
 Farm.pickup.paint(paint_preview)

func notice(copy: String) -> void:
 _feedback=copy
 refresh()

func refresh() -> void:
 if not panel.visible:return
 var service=Farm.pickup
 var active: int=service.selected()
 var current: Dictionary=service.data()
 var moving: bool=not Farm.delivery.is_empty()
 title_hint.text="%s  ·  %s     %d 金币"%[service.vehicle()["name"],"送货中" if moving else "已停在农场",Farm.coins]
 supply_label.text="%d 份"%service.capacity()
 time_label.text="%.1f 秒"%service.seconds()
 fuel_label.text="%d 金币"%(service.fuel_units(service.capacity())*Rules.FUEL_PRICE)
 for i in fleet_buttons.size():
  var tab:=fleet_buttons[i]
  tab.set_pressed_no_signal(i==active)
  tab.disabled=moving or i>int(current["unlocked"])
 var lock: String=service.purchase_reason()
 var next_vehicle: Dictionary=service.next_vehicle()
 price_label.text=String(service.vehicle()["detail"])+"。每趟加油从货款扣除。"
 if not lock.is_empty() and not next_vehicle.is_empty():price_label.text=lock
 if not _feedback.is_empty():price_label.text=_feedback
 buy_button.visible=not next_vehicle.is_empty()
 buy_button.disabled=not lock.is_empty()
 if buy_button.visible:buy_button.text="升级至%s · %d 金币"%[next_vehicle["name"],next_vehicle["cost"]]
 for key in parts:
  var row: Dictionary=parts[key]
  var tier: int=current[key]
  var steps: Array=Rules.PARTS[key]["stages"]
  var maximum:=tier>=steps.size()
  var pending: Dictionary={} if maximum else steps[tier]
  var reason: String=service.part_reason(key)
  row["name"].text="%s  ·  %s"%[Rules.PARTS[key]["name"],"Lv.%d / 2"%tier if active==2 else "皮卡专用"]
  var ratings: Array=[8.6,7.25,5.90] if key=="engine" else [22,30,40]
  var unit: String="秒" if key=="engine" else "份"
  var base: String=str(ratings[tier])+" "+unit
  row["effect"].text="当前 "+base+("" if maximum else "  →  %s %s"%[ratings[tier+1],unit])
  row["button"].disabled=not reason.is_empty()
  row["button"].text="已满级" if maximum else "%d 金币"%pending["cost"]
  row["button"].tooltip_text=reason if not reason.is_empty() else pending["name"]
 for id in paint_buttons:paint_buttons[id].set_pressed_no_signal(id==paint_preview)
 var selected: Dictionary=Rules.PAINTS[paint_preview]
 var owned_skin: bool=paint_preview in current["paints"]
 var reason: String=service.paint_reason(paint_preview)
 paint_info.text="%s · %s"%[selected["name"],reason if not reason.is_empty() else ("已购，可免费换装" if owned_skin else "购买后可反复更换")]
 paint_button.disabled=not reason.is_empty()
 paint_button.text="免费换装" if owned_skin else "购买并喷涂 · %d 金币"%selected["cost"]
 var stamp:=str([active,paint_preview,current["engine"],current["rack"]])
 if sample and stamp!=_preview_stamp:
  _preview_stamp=stamp
  sample.configure(selected,current["engine"],current["rack"],active)
  preview_camera.size=[2.65,2.82,3.50,4.42][active]
  preview_camera.look_at_from_position(Vector3(4.5,3.10,5.12),Vector3(0,[.43,.48,.68,1.02][active],0))
  viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

# UPDATE_ONCE may otherwise fire before a newly shown container reaches
# its final size, leaving the first visible texture black until re-paint.
func _redraw_preview() -> void:
 await get_tree().process_frame
 if is_instance_valid(viewport) and panel.is_visible_in_tree():
  viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _setup_preview() -> void:
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.gui_disable_input=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport_host.add_child(viewport)
 var stage:=Node3D.new()
 viewport.add_child(stage)
 var environment:=WorldEnvironment.new()
 environment.environment=Environment.new()
 environment.environment.background_mode=Environment.BG_COLOR
 environment.environment.background_color=Color("33483f")
 environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_color=Color("e4e9d4")
 environment.environment.ambient_light_energy=.61
 stage.add_child(environment)
 var light:=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-56.,-34.,0.)
 light.light_energy=1.16
 light.shadow_enabled=true
 stage.add_child(light)
 var base:=MeshInstance3D.new()
 var tile:=CylinderMesh.new()
 tile.top_radius=2.27
 tile.bottom_radius=2.28
 tile.height=.16
 base.mesh=tile
 var paint:=StandardMaterial3D.new()
 paint.albedo_color=Color("a69979")
 paint.roughness=.88
 base.material_override=paint
 base.position.y=-.092
 stage.add_child(base)
 sample=Truck.new()
 stage.add_child(sample)
 sample.position.y=-.075
 preview_camera=Camera3D.new()
 stage.add_child(preview_camera)
 preview_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 preview_camera.size=3.13
 preview_camera.look_at_from_position(Vector3(4.5,3.10,5.12),Vector3(0,.63,0))
 preview_camera.make_current()

func _look_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  _dragging=event.pressed
 elif event is InputEventMouseMotion and _dragging:
  if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
   _dragging=false
   return
  sample.rotation.y+=event.relative.x*.013
  viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
