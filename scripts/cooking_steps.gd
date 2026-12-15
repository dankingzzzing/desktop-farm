extends ColorRect

const Kitchen := preload("res://scripts/farm_kitchen.gd")
const PlatingIdeas := preload("res://scripts/plating_ideas.gd")
const Rules := preload("res://scripts/cooking_methods.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const Craft := preload("res://scripts/craft_icons.gd")
const Art := preload("res://scripts/cartoon_art.gd")
const RECIPES := Kitchen.RECIPES
const GAMES := {"prep":preload("res://scripts/cooking_cut.gd"),"stove":preload("res://scripts/cooking_station.gd"),"plate":preload("res://scripts/cooking_plate.gd")}
const PREP_ITEMS := {
 "beef_stew":"beef","moon_pie":"moonpumpkin","veg_soup":"carrot","pumpkin_soup":"pumpkin",
 "strawberry_milk":"strawberry","pan_fish":"fish","pork_stew":"carrot","chicken_pie":"chicken_meat",
 "duck_stew":"pumpkin","rabbit_pot":"carrot","tomato_eggs":"tomato","baked_pumpkin":"pumpkin",
 "veggie_salad":"cabbage","strawberry_tart":"strawberry","honey_roast_pork":"pork","cabbage_roll":"cabbage",
 "fish_soup":"fish","truffle_omelet":"truffle","rabbit_pie":"rabbit_meat","pepper_steak":"carrot",
 "roast_beef":"carrot","steamed_fish":"fish","crispy_fish":"fish","garden_stir_fry":"carrot",
 "claypot_beef":"tomato","mortar_jam":"strawberry",
}

var hud: CanvasLayer
var ticket: RefCounted
var recipe := ""
var method := ""
var ingredients: Dictionary={}
var free_cook := false
var amount := 1
var stage := 0
var sequence: Array=[]
var marks: Dictionary={}
var cuts_for_plate: Dictionary={}
var cooked_eggs: Dictionary={}
var browning := 0.
var content: VBoxContainer
var card: PanelContainer
var stage_host: Control
var heading: Label
var heading_icon: TextureRect
var progress_label: Label
var result_panel: PanelContainer
var result_label: Label
var pause_button: Button
var paused_here := false
var instructions: Label
var next_button: Button
var game: Control
var ideas: PlatingIdeas
var waiting := false
var _reveal_dish := false

func setup(owner: CanvasLayer) -> void:
 hud=owner
 color=Color(.16,.21,.13,.67)
 mouse_filter=Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 card=hud.panel(self,Vector2(576,0))
 content=VBoxContainer.new()
 content.add_theme_constant_override("separation",9)
 card.add_child(content)
 resized.connect(_fit_card)
 card.minimum_size_changed.connect(_fit_card)
 var tools:=HBoxContainer.new()
 tools.add_theme_constant_override("separation",9)
 content.add_child(tools)
 heading_icon=Craft.picture(tools,Craft.cookware("pan"),38)
 var title_stack:=VBoxContainer.new()
 title_stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 title_stack.add_theme_constant_override("separation",0)
 tools.add_child(title_stack)
 heading=hud.text(title_stack,"",24)
 progress_label=hud.text(title_stack,"",16,hud.GREEN)
 pause_button=hud.button(tools,"暂停",_toggle_pause,"",Vector2(90,34))
 pause_button.focus_mode=Control.FOCUS_NONE
 var exit_button: Button=hud.button(tools,"退出 · Esc",cancel,"",Vector2(108,34))
 exit_button.focus_mode=Control.FOCUS_NONE
 stage_host=VBoxContainer.new()
 content.add_child(stage_host)
 instructions=hud.text(content,"",16)
 result_panel=hud.panel(content,Vector2(0,0))
 result_label=hud.text(result_panel,"",17)
 result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 result_panel.hide()
 next_button=hud.button(content,"",_next,"",Vector2(240,38))
 next_button.name="CookingNextStage"
 next_button.focus_mode=Control.FOCUS_NONE
 hide()

func _fit_card() -> void:
 if not card or not visible:return
 var natural:=card.get_combined_minimum_size()
 var room:=(size-Vector2(64.,44.)).max(Vector2.ONE)
 var ui_scale:=minf(1.73,minf(room.x/natural.x,room.y/natural.y))
 card.size=natural
 card.scale=Vector2.ONE*ui_scale
 card.position=(size-natural*ui_scale)*.5

func begin(key: String,count: int,reveal_dish: bool=false) -> bool:
 if visible or not RECIPES.has(key):return false
 ticket=Farm.kitchen.begin_manual(Farm,key,count)
 if ticket==null:
  hud.show_toast("食材不足或厨房正忙")
  return false
 return _open(key,count,RECIPES[key]["ingredients"],Rules.preferred(key),reveal_dish,false)

func begin_experiment(selection: Dictionary,count: int,selected_method: String) -> bool:
 if visible:return false
 ticket=Farm.kitchen.begin_experiment(Farm,selection,count,selected_method)
 if ticket==null:
  hud.show_toast("食材不足或厨房正忙")
  return false
 return _open(Farm.kitchen.match_recipe(selection,selected_method),count,selection,selected_method,false,true)

func _open(key: String,count: int,selection: Dictionary,choice: String,reveal_dish: bool,experiment: bool) -> bool:
 var focus:=get_viewport().gui_get_focus_owner()
 if focus:focus.release_focus()
 recipe=key
 method=choice
 ingredients=selection.duplicate()
 free_cook=experiment
 sequence=_steps_for(key,ingredients)
 hud.toast.hide()
 _reveal_dish=reveal_dish
 amount=count
 stage=0
 marks.clear()
 cooked_eggs.clear()
 show()
 _show_stage()
 return visible

func _steps_for(key: String,selection: Dictionary={}) -> Array:
 var options: Array[String]=[]
 var favorite: String=PREP_ITEMS.get(key,"")
 if selection.has(favorite):options.append(favorite)
 for item in selection:
  if item!=favorite and Worktop.CUT_ART.has(item):options.append(item)
 var result: Array=[{"kind":"stove"},{"kind":"plate"}]
 if not options.is_empty():result.push_front({"kind":"prep","items":options})
 return result

func _show_stage() -> void:
 _clear_game()
 waiting=false
 next_button.hide()
 result_panel.hide()
 result_panel.modulate.a=1.
 instructions.show()
 var spec: Dictionary=sequence[stage]
 var tool: Dictionary=Rules.TOOLS[method]
 heading_icon.texture=Art.texture(recipe) if _reveal_dish or Farm.kitchen.is_known(Farm,recipe) else Craft.cookware(method)
 var dish: String=Farm.PRODUCTS[recipe]["name"] if _reveal_dish or Farm.kitchen.is_known(Farm,recipe) else "正在试做"
 heading.text="%s · %d 份"%[dish,amount]
 var count:=sequence.size()
 var station_name: String=tool["tool"] if spec.kind=="stove" else ("摆入"+String(tool["dish"]) if spec.kind=="plate" else "切配")
 progress_label.text="%s   %d / %d   %s%s%s"%[station_name,stage+1,count,"● ".repeat(stage),"◉ ","○ ".repeat(count-stage-1)]
 var script: Script=GAMES[spec.kind]
 game=script.new()
 match spec.kind:
  "prep":
   game.choices=spec.items
   game.ingredient=spec.items[0]
   instructions.text="左键划线落刀，右键拖动食材。每块都能再切，点右上可换食材。"
  "stove":
   game.hud=hud
   game.recipe=recipe
   game.method=method
   game.contents=ingredients
   instructions.text=tool["hint"]
  "plate":
   game.recipe=recipe
   game.method=method
   game.browning=browning
   game.cooked_eggs=cooked_eggs
   for item in ingredients:
    if cuts_for_plate.has(item) and recipe!="mortar_jam":
     for piece in cuts_for_plate[item]:
      game.sliced[game.items.size()]=piece
      game.items.append(item)
    else:
     game.items.append(item)
     if int(ingredients[item])>1:game.items.append(item)
   game.items.append("leaf")
   instructions.text="每种主料摆一块，摆盘分就满了。拖动摆放、堆叠或退回备菜板；滚轮旋转，Shift＋滚轮翻面。"
 stage_host.add_child(game)
 game.modulate.a=.6
 game.create_tween().tween_property(game,"modulate:a",1.,.14)
 if spec.kind=="stove":game.finished.connect(_stage_finished)
 else:game.finished.connect(_score_piece.bind(spec.kind))
 if spec.kind=="plate":
  ideas=PlatingIdeas.new()
  stage_host.add_child(ideas)
  ideas.setup(hud,game,Farm.PRODUCTS)
  game.ready_to_confirm.connect(func(ready: bool):next_button.disabled=not ready)
  next_button.text="确认摆盘"
  next_button.disabled=true
  next_button.show()
 call_deferred("_fit_card")

func _score_piece(score: int,dimension: String) -> void:
 if dimension=="prep":cuts_for_plate=game.prepared_portions()
 _stage_finished({dimension:score})

func _stage_finished(added: Dictionary) -> void:
 if waiting or not visible:return
 if sequence[stage].kind=="stove":
  cooked_eggs=game.tools.egg_results()
  browning=clampf(game.state.completion()*.28+game.state.scorch*.42,0.,.85) if game.state.mode!="mix" else 0.
 waiting=true
 if ideas:ideas.hide()
 marks.merge(added,true)
 instructions.hide()
 result_panel.show()
 var parts:=PackedStringArray()
 for key in Rules.POINTS:
  if marks.has(key):parts.append("%s %d"%[Rules.LABELS[key],marks[key]])
 result_label.text="  /  ".join(parts)
 result_label.add_theme_color_override("font_color",hud.GREEN)
 if stage+1==sequence.size():
  heading.text="成品评鉴 · %d 份"%amount
  var total:=Rules.total(marks)
  var rating:="完美" if total>=95 else ("优秀" if total>=80 else ("合格" if total>=60 else "制作失败"))
  result_label.text="综合 %d 分 · %s\n%s"%[total,rating,result_label.text]
  result_label.add_theme_color_override("font_color",hud.GREEN if total>=60 else Color("a7583d"))
  if total<60:result_label.text+="\n"+("本次将得到大杂烩。" if free_cook else "未达菜谱要求，可用原食材重试。")
  next_button.text="确认出品" if free_cook or total>=60 else "返回重试"
  result_panel.modulate.a=0.
  result_panel.create_tween().tween_property(result_panel,"modulate:a",1.,.28)
 else:
  next_button.text="下一道工序"
 next_button.disabled=false
 next_button.show()

func _next() -> void:
 if not visible or Farm.paused or not Farm.kitchen.manual_active(ticket):return
 if not waiting:
  if sequence[stage].kind=="plate":game.confirm()
  return
 if stage+1<sequence.size():
  stage+=1
  _show_stage()
  return
 var summary:=Rules.total(marks)
 if summary<60 and not free_cook:
  cancel()
  hud.show_toast("总成绩 %d 分 · 制作失败"%summary)
  return
 var result: Dictionary=Farm.kitchen.submit_manual_result(Farm,ticket,marks)
 if free_cook and result.accepted:hud.kitchen_ui.selected.clear()
 cancel()
 if result.accepted:
  hud.kitchen_ui.refresh(true)
  hud.show_toast("总成绩 %d 分 · 厨房收尾中"%summary)
 else:hud.show_toast("出品中断，可重新选择食材试做。")

func handle_key(event: InputEventKey) -> void:
 if not event.pressed or event.echo:return
 if event.keycode==KEY_ESCAPE:cancel()
 elif not waiting and game:
  if game.has_method("handle_key"):game.handle_key(event)
  if event.keycode==KEY_SPACE and game.has_method("strike"):game.strike()

func _toggle_pause() -> void:
 if not visible:return
 if paused_here:
  Farm.paused=false
  paused_here=false
 else:
  if Farm.paused:return
  Farm.paused=true
  paused_here=true
 pause_button.text="继续" if paused_here else "暂停"

func cancel() -> void:
 if paused_here:
  Farm.paused=false
  paused_here=false
  pause_button.text="暂停"
 waiting=false
 if ticket!=null:Farm.kitchen.cancel_manual(ticket)
 ticket=null
 marks.clear()
 cuts_for_plate.clear()
 browning=0.
 sequence.clear()
 ingredients.clear()
 recipe=""
 method=""
 free_cook=false
 stage=0
 _clear_game()
 hide()

func _clear_game() -> void:
 if ideas:
  stage_host.remove_child(ideas)
  ideas.queue_free()
  ideas=null
 if not is_instance_valid(game):return
 stage_host.remove_child(game)
 game.queue_free()
 game=null

func _process(_delta: float) -> void:
 if not visible:return
 if not hud.kitchen_ui.panel.is_visible_in_tree() or (ticket!=null and not Farm.kitchen.manual_active(ticket)):
  cancel()
