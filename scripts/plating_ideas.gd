extends HBoxContainer

# Purely optional composition prompts. Only the existing plate game assigns marks.
const SPROUT := "点翠"
const MOONS := "双月"
const FREE := "任选一种试试，再点可取消"
const LEAF := "leaf"
var coverage: Label
var hint: Label
var choices:=ButtonGroup.new()
var _plate: Control
var _names: Dictionary={}

func setup(hud: CanvasLayer,plate: Control,products: Dictionary) -> void:
 name="PlatingIdeas"
 _plate=plate
 for key in plate.items:
  if key!=LEAF:_names[key]=products[key]["name"]
 add_theme_constant_override("separation",10)
 coverage=hud.text(self,"",16)
 coverage.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 coverage.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 coverage.mouse_filter=Control.MOUSE_FILTER_PASS
 hud.text(self,"构图 · 不计分",15)
 choices.allow_unpress=true
 for style in [SPROUT,MOONS]:
  var b: Button=hud.button(self,style,_refresh,"",Vector2(90,38))
  b.toggle_mode=true
  b.button_group=choices
  b.alignment=HORIZONTAL_ALIGNMENT_RIGHT
  for state in ["normal","hover","pressed","disabled"]:
   var frame:=b.get_theme_stylebox(state).duplicate() as StyleBox
   frame.set_content_margin_all(6.)
   frame.content_margin_left=40.
   frame.content_margin_right=12.
   if state=="pressed" and frame is StyleBoxFlat:
    frame.bg_color=Color("3e634d")
    frame.border_color=Color("32543f")
    b.add_theme_stylebox_override("hover_pressed",frame)
   b.add_theme_stylebox_override(state,frame)
  b.add_theme_color_override("font_pressed_color",Color("fffaf0"))
  b.add_theme_color_override("font_hover_pressed_color",Color("fffaf0"))
  b.draw.connect(_draw_example.bind(b,style))
 hint=hud.text(self,"",16)
 hint.custom_minimum_size.x=224
 hint.clip_text=true
 plate.ready_to_confirm.connect(_refresh)
 _refresh()

func _draw_example(b: Button,style: String) -> void:
 var center:=Vector2(22.,b.size.y*.5)
 b.draw_circle(center,13.,Color("fffaf0"),true,-1.,true)
 b.draw_circle(center,13.,Color("789882"),false,1.4,true)
 if style==SPROUT:
  b.draw_circle(center,5.8,Color("d77c4b"),true,-1.,true)
  b.draw_line(center+Vector2(3,-3),center+Vector2(8,-8),Color("53885b"),4.,true)
 else:
  for x in [-6,6]:b.draw_circle(center+Vector2(x,0),4.6,Color("d77c4b"),true,-1.,true)

func _refresh(_ready_to_confirm: bool=true) -> void:
 # Picking a piece briefly removes it. Hold the last settled hint until drop/cancel.
 if _plate.held>=0:return
 if _plate._closeup:
  for b in choices.get_buttons():b.disabled=true
  return
 var missing:=_names.duplicate()
 var center_food:=false
 var outer_leaf:=false
 var left:=false
 var right:=false
 var middle:=false
 for i in _plate.landed:
  var key: String=_plate.items[i]
  # Use the settled footprint, not an animated origin or a rotated mesh pivot.
  var delta: Vector3=_plate.landed[i]+_plate.posed_bounds[i].get_center()-_plate.DISH
  var offset: Vector2=Vector2(delta.x,delta.z)/_plate.serving_area()
  if key==LEAF:
   outer_leaf=offset.length()>=.40
   continue
  missing.erase(key)
  center_food=center_food or offset.length()<=.29
  if offset.x<=-.24:left=true
  elif offset.x>=.24:right=true
  else:middle=true
 var names: Array=missing.values()
 var detail:="已摆齐"
 if not names.is_empty():
  detail="还差"+"、".join(names.slice(0,2))
  if names.size()>2:detail+="等 %d 种"%names.size()
 coverage.text="主料 %d/%d 种 · %s"%[_names.size()-missing.size(),_names.size(),detail]
 coverage.tooltip_text="" if names.is_empty() else "还差："+"、".join(names)
 var choice:=choices.get_pressed_button()
 if not choice:hint.text=FREE
 elif choice.text==SPROUT:
  if not center_food:hint.text="把一块主料放到盘心"
  elif not outer_leaf:hint.text="把绿叶点在盘心外侧"
  else:hint.text="点翠完成 · 一抹新绿"
 else:
  if not left or not right:hint.text="左右两边各放一块主料"
  elif middle:hint.text="中间的主料再往两边挪挪"
  else:hint.text="双月完成 · 两边相映"
