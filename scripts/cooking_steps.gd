extends ColorRect

const GAMES={
 "cut":preload("res://scripts/cooking_cut.gd"),
 "stir":preload("res://scripts/cooking_stir.gd"),
 "heat":preload("res://scripts/cooking_heat.gd"),
 "season":preload("res://scripts/cooking_season.gd"),
 "flip":preload("res://scripts/cooking_flip.gd"),
 "plate":preload("res://scripts/cooking_plate.gd"),
}
const TITLES={"cut":"三维切配","stir":"搅拌","heat":"火候控制","flip":"翻炒","season":"调味","plate":"三维摆盘"}
const PROMPTS={
 "cut":"对准砧板上的切线按左键，切好的食材会放到旁边的碗里",
 "stir":"按 A / D 或按住左键沿碗边拖动",
 "heat":"按空格开始 · 按住空格或鼠标左键升温",
 "flip":"指针到达绿区时点击锅面或按空格",
 "season":"点击调料瓶或按 1 / 2 / 3，按瓶上方标出的目标份量撒料",
 "plate":"把食材拖进餐盘，滚轮旋转。留出间距后点击确认或按回车",
}
const RECIPES={
 "beef_stew":[{"kind":"cut","item":"beef"},{"kind":"flip","item":"beef"},{"kind":"heat","ideal":Vector2(48,68)}],
 "star_milk":[{"kind":"stir","item":"starberry","direction":-1},{"kind":"plate"}],
 "moon_pie":[{"kind":"cut","item":"moonpumpkin"},{"kind":"heat","ideal":Vector2(52,72)},{"kind":"plate"}],
 "bread_pudding":[{"kind":"stir","item":"egg"},{"kind":"heat","ideal":Vector2(42,62)},{"kind":"plate"}],
 "veg_soup":[{"kind":"cut","item":"carrot"},{"kind":"stir","item":"cabbage","direction":1},{"kind":"heat"}],
 "pumpkin_soup":[{"kind":"cut","item":"pumpkin"},{"kind":"stir","item":"pumpkin","direction":-1},{"kind":"heat","ideal":Vector2(42,62)}],
 "strawberry_milk":[{"kind":"cut","item":"strawberry"},{"kind":"stir","item":"strawberry","direction":-1},{"kind":"plate"}],
 "corn_pancake":[{"kind":"stir","item":"corn","direction":1},{"kind":"heat"},{"kind":"flip","item":"corn"}],
 "pan_fish":[{"kind":"cut","item":"fish"},{"kind":"heat","ideal":Vector2(50,70)},{"kind":"flip","item":"fish"}],
 "pork_stew":[{"kind":"cut","item":"carrot"},{"kind":"flip","item":"pork"},{"kind":"heat"}],
 "chicken_pie":[{"kind":"cut","item":"chicken_meat"},{"kind":"heat","ideal":Vector2(50,70)},{"kind":"plate"}],
 "duck_stew":[{"kind":"cut","item":"pumpkin"},{"kind":"stir","item":"duck_meat","direction":1},{"kind":"heat"}],
 "rabbit_pot":[{"kind":"cut","item":"carrot"},{"kind":"flip","item":"rabbit_meat"},{"kind":"heat"}],
 "tomato_eggs":[{"kind":"cut","item":"tomato"},{"kind":"stir","item":"egg","direction":1},{"kind":"flip","item":"egg"}],
 "baked_pumpkin":[{"kind":"cut","item":"pumpkin"},{"kind":"heat","ideal":Vector2(50,70)},{"kind":"plate"}],
 "veggie_salad":[{"kind":"cut","item":"cabbage"},{"kind":"stir","item":"tomato","direction":1},{"kind":"plate"}],
 "corn_chowder":[{"kind":"stir","item":"corn","direction":-1},{"kind":"heat","ideal":Vector2(42,62)}],
 "egg_custard":[{"kind":"stir","item":"egg","direction":1},{"kind":"heat","ideal":Vector2(40,60)},{"kind":"plate"}],
 "wheat_bread":[{"kind":"stir","item":"wheat","direction":1},{"kind":"heat","ideal":Vector2(50,70)}],
 "strawberry_tart":[{"kind":"cut","item":"strawberry"},{"kind":"heat","ideal":Vector2(48,68)},{"kind":"plate"}],
 "honey_milk":[{"kind":"stir","item":"honey","direction":-1},{"kind":"heat","ideal":Vector2(40,60)}],
 "honey_pancake":[{"kind":"stir","item":"wheat","direction":-1},{"kind":"heat"},{"kind":"flip","item":"egg"}],
 "honey_roast_pork":[{"kind":"cut","item":"pork"},{"kind":"heat","ideal":Vector2(52,72)},{"kind":"plate"}],
 "cabbage_roll":[{"kind":"cut","item":"cabbage"},{"kind":"heat"},{"kind":"plate"}],
 "fish_soup":[{"kind":"cut","item":"fish"},{"kind":"stir","item":"tomato","direction":1},{"kind":"heat"}],
 "tomato_pasta":[{"kind":"stir","item":"wheat","direction":1},{"kind":"heat"},{"kind":"plate"}],
 "truffle_omelet":[{"kind":"cut","item":"truffle"},{"kind":"stir","item":"egg","direction":-1},{"kind":"flip","item":"egg"}],
 "rabbit_pie":[{"kind":"cut","item":"rabbit_meat"},{"kind":"heat","ideal":Vector2(50,70)},{"kind":"plate"}],
}
var hud: CanvasLayer
var ticket: RefCounted
var recipe := ""
var amount := 1
var stage := 0
var sequence: Array=[]
var scores: Array[int]=[]
var content: VBoxContainer
var card: PanelContainer
var stage_host: Control
var heading: Label
var progress_label: Label
var result_panel: PanelContainer
var result_label: Label
var pause_button: Button
var paused_here := false
var instructions: Label
var next_button: Button
var game: Control
var waiting := false
var _reveal_dish := false

func setup(owner: CanvasLayer) -> void:
 hud=owner
 color=Color(.16,.21,.13,.67)
 mouse_filter=Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 card=hud.panel(self,Vector2(576,0))
 content=VBoxContainer.new()
 content.add_theme_constant_override("separation",11)
 card.add_child(content)
 resized.connect(_fit_card)
 card.minimum_size_changed.connect(_fit_card)
 var tools:=HBoxContainer.new()
 content.add_child(tools)
 pause_button=hud.button(tools,"暂停",_toggle_pause,"",Vector2(90,34))
 pause_button.focus_mode=Control.FOCUS_NONE
 var exit_button: Button=hud.button(tools,"退出 · Esc",cancel,"",Vector2(108,34))
 exit_button.focus_mode=Control.FOCUS_NONE
 heading=hud.text(content,"",24)
 progress_label=hud.text(content,"",17,hud.GREEN)
 stage_host=VBoxContainer.new()
 content.add_child(stage_host)
 instructions=hud.text(content,"",16)
 result_panel=hud.panel(content,Vector2(0,0))
 result_label=hud.text(result_panel,"",17)
 result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 result_panel.hide()
 next_button=hud.button(content,"",_next,"",Vector2(240,38))
 next_button.focus_mode=Control.FOCUS_NONE
 hide()

func _fit_card() -> void:
 if not card or not visible:return
 var natural:=card.get_combined_minimum_size()
 var room:=(size-Vector2(64.,44.)).max(Vector2.ONE)
 var amount_to_fit:=minf(room.x/natural.x,room.y/natural.y)
 var ui_scale:=minf(1.73,amount_to_fit)
 card.size=natural
 card.scale=Vector2.ONE*ui_scale
 card.position=(size-natural*ui_scale)*.5

func begin(key: String,count: int,reveal_dish: bool=false) -> bool:
 if visible or not RECIPES.has(key):return false
 ticket=Farm.kitchen.begin_manual(Farm,key,count)
 if ticket==null:
  hud.show_toast("食材不足或厨房正忙")
  return false
 var focus=get_viewport().gui_get_focus_owner()
 if focus:focus.release_focus()
 recipe=key
 sequence=_steps_for(key)
 hud.toast.hide()
 _reveal_dish=reveal_dish
 amount=count
 stage=0
 scores.clear()
 show()
 _show_stage()
 return visible

func _steps_for(key: String) -> Array:
 var result: Array=RECIPES[key].duplicate()
 var seasoning:=result.size()
 for index in result.size():
  if result[index].kind in ["heat","flip","plate"]:
   seasoning=index
   break
 result.insert(seasoning,{"kind":"season"})
 if not result.any(func(spec):return spec.kind=="plate"):result.append({"kind":"plate"})
 return result

func _show_stage() -> void:
 _clear_game()
 waiting=false
 next_button.hide()
 result_panel.hide()
 instructions.show()
 var spec: Dictionary=sequence[stage]
 var dish: String=Farm.PRODUCTS[recipe]["name"] if _reveal_dish or Farm.kitchen.is_known(Farm,recipe) else "神秘的一锅"
 heading.text="%s · %d 份"%[dish,amount]
 var count:=sequence.size()
 progress_label.text="%s  %d / %d   %s%s%s"%[TITLES[spec.kind],stage+1,count,"● ".repeat(stage),"◉ ","○ ".repeat(count-stage-1)]
 instructions.text=PROMPTS[spec.kind]
 if spec.has("item"):
  instructions.text=Farm.PRODUCTS[spec.item]["name"]+" · "+instructions.text
 var game_script: Script=GAMES.get(spec.kind)
 if game_script==null:
  cancel()
  hud.show_toast("该工序尚未开放")
  return
 game=game_script.new()
 if spec.has("item"):game.ingredient=spec.item
 match spec.kind:
  "stir":game.direction=spec.get("direction",1)
  "heat":game.ideal=spec.get("ideal",Vector2(45,65))
  "flip":
   game.speed=spec.get("speed",1.15)
   game.width=spec.get("width",.06)
  "season","plate":
   var ingredients: Dictionary=Farm.kitchen.RECIPES[recipe]["ingredients"]
   game.recipe=recipe
   if spec.kind=="season":game.ingredients=ingredients.keys()
   else:
    game.items=ingredients.keys()
    if game.items.size()<3:game.items.append("leaf")
 stage_host.add_child(game)
 game.modulate.a=.6
 game.create_tween().tween_property(game,"modulate:a",1.,.14)
 game.finished.connect(_stage_finished)
 call_deferred("_fit_card")

func _stage_finished(score: int) -> void:
 if waiting or not visible:return
 waiting=true
 scores.append(score)
 instructions.hide()
 result_panel.show()
 var average:=_average_score()
 var rating:="完美" if score>=95 else ("优秀" if score>=80 else ("合格" if score>=60 else "未达标"))
 result_label.add_theme_color_override("font_color",hud.GREEN if score>=60 else Color("a7583d"))
 result_label.text="%s · %d 分    当前平均 %d 分"%[rating,score,average]
 var last:=stage+1==sequence.size()
 if last:
  var final_rating:="完美" if average>=95 else ("优秀" if average>=80 else ("合格" if average>=60 else "制作失败"))
  var parts:=PackedStringArray()
  for i in scores.size():parts.append("%s %d 分"%[TITLES[sequence[i].kind],scores[i]])
  result_label.text="工序总结 · %d 分 · %s\n%s"%[average,final_rating,"  /  ".join(parts)]
 if last:
  result_label.add_theme_color_override("font_color",hud.GREEN if average>=60 else Color("a7583d"))
  next_button.text="开始烹饪" if average>=60 else "结束本锅"
 else:
  next_button.text="下一道工序"
 next_button.show()

func _average_score() -> int:
 var total:=0
 for score in scores:total+=score
 return roundi(float(total)/scores.size())

func _next() -> void:
 if not visible or not waiting or Farm.paused or not Farm.kitchen.manual_active(ticket):return
 if scores.size()!=stage+1:return
 if stage+1<sequence.size():
  stage+=1
  _show_stage()
  return
 var summary:=_average_score()
 if summary<60:
  cancel()
  hud.show_toast("总成绩 %d 分 · 制作失败"%summary)
  return
 var result: Dictionary=Farm.kitchen.submit_manual_score(Farm,ticket,summary)
 cancel()
 if result.accepted:hud.show_toast("总成绩 %d 分 · 已开始烹饪"%summary)

func handle_key(event: InputEventKey) -> void:
 if not event.pressed or event.echo:return
 if event.keycode==KEY_ESCAPE:cancel()
 elif not waiting and game:
  if game.has_method("handle_key"):game.handle_key(event)
  if event.keycode==KEY_SPACE:
   if sequence[stage].kind=="heat":game.start()
   elif game.has_method("strike"):game.strike()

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
 scores.clear()
 sequence.clear()
 recipe=""
 stage=0
 _clear_game()
 hide()

func _clear_game() -> void:
 if not is_instance_valid(game):return
 stage_host.remove_child(game)
 game.queue_free()
 game=null

func _process(_delta: float) -> void:
 if not visible:return
 if not hud.kitchen_ui.panel.is_visible_in_tree() or (ticket!=null and not Farm.kitchen.manual_active(ticket)):
  cancel()

