extends ColorRect

const Kitchen := preload("res://scripts/farm_kitchen.gd")
const Remix := preload("res://scripts/cooking_remix.gd")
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
var practice := false
var stage_actions: HBoxContainer
var skip_button: Button
var retry_button: Button
var reheat_button: Button
var done_note:=""
var slow_practice:=false
var taste_note:=""
var amount := 1
var stage := 0
var sequence: Array=[]
var marks: Dictionary={}
var cuts_for_plate: Dictionary={}
var cooked_eggs: Dictionary={}
var visual_finish: Dictionary={}
var browning := 0.
var content: VBoxContainer
var card: PanelContainer
var stage_host: Control
var heading: Label
var heading_icon: TextureRect
var progress_label: Label
var chapters: HBoxContainer
var shortcuts: Label
var directions: HBoxContainer
var result_panel: PanelContainer
var result_label: Label
var remix_button: Button
var remix: Remix
var pause_button: Button
var paused_here := false
var instructions: Label
var next_button: Button
var game: Control
var ideas: PlatingIdeas
var waiting := false
var _reveal_dish := false

func setup(host: CanvasLayer) -> void:
 hud=host
 color=Color.TRANSPARENT
 # The HUD has safe margins. The overlay must also dim the margins around it.
 var scrim:=ColorRect.new()
 scrim.color=Color(.12,.18,.13,.74)
 scrim.mouse_filter=Control.MOUSE_FILTER_STOP
 add_child(scrim)
 scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 scrim.offset_left=-64.
 scrim.offset_top=-64.
 scrim.offset_right=64.
 scrim.offset_bottom=64.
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
 progress_label=hud.text(title_stack,"",16,Color("55735c"))
 chapters=HBoxContainer.new()
 chapters.add_theme_constant_override("separation",5)
 chapters.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 tools.add_child(chapters)
 remix_button=hud.button(tools,"加菜换锅 · M",_open_remix,"",Vector2(142,34))
 remix_button.name="CookingRemix"
 remix_button.tooltip_text="加菜保留火候，换锅重新烹调。选择期间灶台暂停。"
 pause_button=hud.button(tools,"暂停 · P",_toggle_pause,"",Vector2(90,34))
 pause_button.focus_mode=Control.FOCUS_NONE
 var exit_button: Button=hud.button(tools,"退出 · Esc",cancel,"",Vector2(108,34))
 exit_button.focus_mode=Control.FOCUS_NONE
 stage_host=VBoxContainer.new()
 content.add_child(stage_host)
 directions=HBoxContainer.new()
 directions.add_theme_constant_override("separation",14)
 content.add_child(directions)
 instructions=hud.text(directions,"",17)
 instructions.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 instructions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 shortcuts=hud.text(directions,"",16,Color("4b614e"))
 shortcuts.custom_minimum_size.x=380
 shortcuts.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 shortcuts.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 result_panel=hud.panel(content,Vector2(0,0))
 result_label=hud.text(result_panel,"",17)
 result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 result_panel.hide()
 stage_actions=HBoxContainer.new()
 stage_actions.add_theme_constant_override("separation",10)
 content.add_child(stage_actions)
 skip_button=hud.button(stage_actions,"跳过切配 · S",_skip_prep,"",Vector2(168,38))
 skip_button.name="CookingSkipPrep"
 skip_button.tooltip_text="仅创意练习可跳过；跳过后不计刀工分。"
 skip_button.size_flags_horizontal=Control.SIZE_SHRINK_END|Control.SIZE_EXPAND
 retry_button=hud.button(stage_actions,"重做这一步 · R",_retry,"",Vector2(182,38))
 retry_button.name="CookingRetryStage"
 retry_button.tooltip_text="重新操作当前步骤，已完成的上一步会保留，不重复扣料。"
 reheat_button=hud.button(stage_actions,"回到灶台 · H",_retry.bind(true),"",Vector2(168,38))
 reheat_button.name="CookingReturnStove"
 reheat_button.tooltip_text="保留原料和切配，从灶台重新烹调和摆盘。"
 next_button=hud.button(stage_actions,"",_next,"",Vector2(240,38))
 next_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 next_button.name="CookingNextStage"
 next_button.focus_mode=Control.FOCUS_NONE
 for state in ["normal","hover","pressed"]:
  var surface: StyleBoxFlat=hud.style(Color("365d49") if state=="normal" else Color("467558") if state=="hover" else Color("2c4a3b"),11,Color("345440"))
  surface.shadow_size=0
  surface.content_margin_top=8.
  surface.content_margin_bottom=8.
  next_button.add_theme_stylebox_override(state,surface)
  next_button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("fff7e7"))
 hide()

# A route follows the actual ticket: recipes without a cuttable ingredient skip the board.
func _route() -> void:
 for old in chapters.get_children():
  chapters.remove_child(old)
  old.queue_free()
 for i in sequence.size():
  var active:=i==stage and not waiting
  var complete:=i<stage or (i==stage and waiting)
  var caption: String={"prep":"切配","stove":"烹调","plate":"摆盘"}[sequence[i].kind]
  var label: Label=hud.text(chapters,"%02d  %s"%[i+1,caption],16,Color("fff5db") if active else Color("365b43") if complete else Color("676754"))
  var back: StyleBoxFlat=hud.style(Color("355644") if active else Color("dbe7cd") if complete else Color("f3ecda"),9,Color("355644") if active else Color("dddcc4"))
  back.shadow_size=0
  back.set_content_margin_all(8.)
  back.content_margin_left=13.
  back.content_margin_right=13.
  label.add_theme_stylebox_override("normal",back)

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

func begin_practice(selection: Dictionary,selected_method: String) -> bool:
 if visible:return false
 ticket=Farm.kitchen.begin_practice(Farm,selection,selected_method)
 if ticket==null:
  hud.show_toast("请先选好练习食材，并确认灶台空闲。")
  return false
 return _open(Farm.kitchen.match_recipe(selection,selected_method),1,selection,selected_method,false,true,true)

func _open(key: String,count: int,selection: Dictionary,choice: String,reveal_dish: bool,experiment: bool,lesson:=false) -> bool:
 var focus:=get_viewport().gui_get_focus_owner()
 if focus:focus.release_focus()
 recipe=key
 method=choice
 ingredients=selection.duplicate()
 free_cook=experiment
 practice=lesson
 slow_practice=false
 done_note=""
 taste_note=""
 sequence=_steps_for(key,ingredients)
 hud.toast.hide()
 _reveal_dish=reveal_dish
 amount=count
 stage=0
 marks.clear()
 cooked_eggs.clear()
 visual_finish={}
 cuts_for_plate={}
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
 directions.show()
 var spec: Dictionary=sequence[stage]
 retry_button.hide()
 reheat_button.hide()
 remix_button.visible=practice and spec.kind=="stove"
 skip_button.visible=practice and spec.kind=="prep"
 stage_actions.visible=skip_button.visible or spec.kind=="plate"
 var tool: Dictionary=Rules.TOOLS[method]
 heading_icon.texture=Art.texture(recipe) if _reveal_dish or Farm.kitchen.is_known(Farm,recipe) else Craft.cookware(method)
 var dish: String=Farm.PRODUCTS[recipe]["name"] if _reveal_dish or Farm.kitchen.is_known(Farm,recipe) else "正在试做"
 heading.text="练习 · "+_practice_dish() if practice else "%s · %d 份"%[dish,amount]
 var count:=sequence.size()
 var station_name: String=tool["tool"] if spec.kind=="stove" else ("摆入"+String(tool["dish"]) if spec.kind=="plate" else "切配")
 progress_label.text="%s   ·   第 %d / %d 道工序"%[station_name,stage+1,count]
 _route()
 var script: Script=GAMES[spec.kind]
 game=script.new()
 match spec.kind:
  "prep":
   game.choices=spec.items
   game.ingredient=spec.items[0]
   instructions.text="左键划过食材，右键移动。切开一块即可继续，累计切开四块得满分。"
   shortcuts.text="方向键移动 · 空格切 · Tab 换料 · 回车完成"
  "stove":
   game.hud=hud
   game.recipe=recipe
   game.method=method
   game.contents=ingredients
   game.prepared=cuts_for_plate
   game.practice=practice
   game.slow_practice=slow_practice
   game.speed_changed.connect(func(slow: bool):slow_practice=slow)
   instructions.text=tool["hint"]
   shortcuts.text="A 下料 · 空格操作 · 1～%d 调味 · 回车出锅"%tool["spices"].size()
   if Rules.family(method)!="mix":
    shortcuts.text+="\n← → 调火"+(" · W 补水" if Rules.family(method) in ["pot","steam"] else "")
   else:shortcuts.text=shortcuts.text.replace("出锅","装盘")
  "plate":
   game.recipe=recipe
   game.method=method
   game.browning=browning
   game.cooked_eggs=cooked_eggs
   game.visual_finish=visual_finish
   for item in ingredients:
    if cuts_for_plate.has(item) and recipe!="mortar_jam" and float(visual_finish.get(item,{}).get("mash",0.))<.34:
     for piece in cuts_for_plate[item]:
      game.sliced[game.items.size()]=piece
      game.items.append(item)
    else:
     game.items.append(item)
     if int(ingredients[item])>1:game.items.append(item)
   game.items.append("leaf")
   instructions.text="每种主料各摆一块就能拿满摆盘分。拖动摆放或退回，滚轮旋转，按住 Shift 翻面。"
   shortcuts.text="Tab 选料 · 空格拿放 · 方向键移动\nQ / E 旋转 · 退格撤回 · 回车确认"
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
  next_button.text="确认摆盘   ·   Enter"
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
  visual_finish=game.tools.finish_states(game.state)
  taste_note=game.taste()
  done_note=game.state.done_review()
  browning=clampf(game.state.completion()*.28+game.state.scorch*.42,0.,.85) if game.state.mode!="mix" else 0.
 waiting=true
 remix_button.hide()
 if ideas:ideas.hide()
 marks.merge(added,true)
 directions.hide()
 _route()
 result_panel.show()
 var parts:=PackedStringArray()
 for key in Rules.POINTS:
  if marks.has(key):parts.append("%s %d"%[Rules.LABELS[key],marks[key]])
 result_label.text="  /  ".join(parts)
 result_label.add_theme_color_override("font_color",Color("305b42"))
 if stage+1==sequence.size():
  heading.text="练习品评 · "+_practice_dish() if practice else "成品评鉴 · %d 份"%amount
  var total:=Rules.total(marks)
  var rating:="完美" if total>=95 else ("优秀" if total>=80 else ("合格" if total>=60 else "制作失败"))
  result_label.text="综合 %d 分 · %s\n%s"%[total,rating,result_label.text]
  result_label.add_theme_color_override("font_color",Color("305b42") if total>=60 else Color("964326"))
  result_label.text+="\n"+_advice()
  var accent:String=Farm.kitchen.accent_for(recipe,ingredients)
  if not accent.is_empty() and total>=60:
   heading.text=("练习品评 · " if practice else "成品评鉴 · ")+Farm.kitchen.dish_name(Farm,recipe,accent)
  if practice:
   result_label.text+="  ·  不扣库存，不入仓"
  elif total<60:result_label.text+=("  ·  会得到大杂烩。" if free_cook else "  ·  未扣食材，可重新试做。")
  elif free_cook and recipe=="hodgepodge":result_label.text+="  ·  配方未匹配，成品仍是大杂烩。"
  next_button.text="确认出品" if free_cook or total>=60 else "返回重试"
  if practice:next_button.text="保留搭配，结束练习"
  result_panel.modulate.a=0.
  result_panel.create_tween().tween_property(result_panel,"modulate:a",1.,.28)
 else:
  if sequence[stage].kind=="stove" and marks.get("done",100)<95 and not done_note.is_empty():
   result_label.text+="\n"+done_note
  next_button.text="开始摆盘" if sequence[stage+1].kind=="plate" else "前往"+String(Rules.TOOLS[method]["tool"])
 stage_actions.show()
 skip_button.hide()
 retry_button.show()
 reheat_button.visible=sequence[stage].kind=="plate"
 next_button.text+="   ·   Enter"
 next_button.disabled=false
 next_button.show()
 call_deferred("_fit_card")

func _practice_dish() -> String:
 if Farm.kitchen.is_known(Farm,recipe):
  return Farm.kitchen.dish_name(Farm,recipe,Farm.kitchen.accent_for(recipe,ingredients))
 var primary: String=ingredients.keys()[0]
 for item in ingredients:
  if int(ingredients[item])>int(ingredients[primary]):primary=item
 var label: String=Farm.PRODUCTS[primary]["name"]
 var suffix: String={"mix":"拌碗","mortar":"研泥","oven":"焗盘","pot":"清汤","claypot":"砂锅","steam":"蒸屉","pan":"小煎","griddle":"铁板","fry":"酥炸","wok":"小炒"}[method]
 return label+suffix

func _skip_prep() -> void:
 if not practice or not visible or waiting or Farm.paused or not Farm.kitchen.manual_active(ticket):return
 if stage!=0 or sequence[0].kind!="prep" or game.busy:return
 sequence.pop_front()
 cuts_for_plate.clear()
 _show_stage()

# The ticket is still open. Discard only marks at and after the chosen checkpoint.
func _retry(back_to_stove:=false) -> void:
 if not waiting or not visible or Farm.paused or not Farm.kitchen.manual_active(ticket):return
 if back_to_stove:
  if sequence[stage].kind!="plate":return
  stage-=1
 var kind: String=sequence[stage].kind
 marks.erase("plate")
 if kind!="plate":
  var prep: int=marks.get("prep",-1)
  marks.clear()
  if kind=="prep":cuts_for_plate.clear()
  elif prep>=0:marks["prep"]=prep
  cooked_eggs.clear()
  visual_finish={}
  browning=0.
  taste_note=""
  done_note=""
 _show_stage()

func _advice() -> String:
 # Tell the cook about the real caps before suggesting a lower-weight improvement.
 if marks.get("done",100)<65:return "熟度未到 65 分，综合最高 59 分。"+_done_hint()
 if marks.get("flavor",100)<45:return "调味未到 45 分，综合最高 74 分。下次对照每瓶的建议份量。"
 if marks.get("plate",100)<45:return "摆盘未到 45 分，综合最高 74 分。每种主料至少放一块，绿叶不计分。"
 var loss:=0.
 var weakest:=""
 for key in marks:
  var delta: float=(100.-float(marks[key]))*Rules.POINTS.get(key,0.)
  if delta>loss:
   weakest=key
   loss=delta
 match weakest:
  "prep":return "下次把食材再切细些，累计切开四块就能拿满刀工分。"
  "heat":return "等温度进入绿色区间再下料，保持稳定。"
  "done":return _done_hint()
  "handling":return Rules.TOOLS[method]["hint"]
  "flavor":return "对照调味瓶的建议份量，留意提示里的调味时机。"
  "plate":return "同一种主料不重复计分，别忘了备菜板上的其他食材。"
  _:return "各道工序都拿了满分。"

func _done_hint() -> String:
 if not done_note.is_empty():return done_note
 match Rules.family(method):
  "mix":return "拌匀或捣细到 100% 再盛出。"
  "pan":return "两面都要煎进绿色区间。"
  _:return "尽早下齐食材，熟度进入绿色区间时出锅。"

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
 if practice:
  var review:="上次练习 · %s  %d 分    %s\n%s"%[_practice_dish(),summary,taste_note,_advice()]
  cancel()
  hud.kitchen_ui.finish_practice(review)
  return
 if summary<60 and not free_cook:
  cancel()
  hud.show_toast("总成绩 %d 分 · 制作失败"%summary)
  return
 var result: Dictionary=Farm.kitchen.submit_manual_result(Farm,ticket,marks)
 if result.get("retry",false):
  heading.text="保存失败 · 食材已退回"
  next_button.text="保留成绩重试   ·   Enter"
  call_deferred("_fit_card")
  return
 if free_cook and result.accepted:hud.kitchen_ui.selected.clear()
 cancel()
 if result.accepted:
  hud.kitchen_ui.refresh(true)
  hud.show_toast("总成绩 %d 分 · 厨房收尾中"%summary)
 elif Farm.save_blocked():hud.show_toast(Farm.save_status_text()+"，未扣食材。")
 else:hud.show_toast("出品中断，可重新选择食材试做。")

func _open_remix() -> void:
 if remix or not visible or waiting or not practice or sequence[stage].kind!="stove":return
 if Farm.paused or not Farm.kitchen.manual_active(ticket):return
 if not game.can_remix():
  hud.show_toast("先放下手里的食材，等动作结束再加菜换锅。")
  return
 game.set_process(false)
 game.sizzle.stop()
 content.hide()
 remix=Remix.new()
 remix.name="CookingRemixPanel"
 card.add_child(remix)
 remix.setup(hud,ingredients,method)
 remix.dismissed.connect(_close_remix)
 remix.applied.connect(_commit_remix)
 call_deferred("_fit_card")

func _close_remix() -> void:
 if not remix:return
 card.remove_child(remix)
 remix.queue_free()
 remix=null
 content.show()
 if is_instance_valid(game):game.set_process(true)
 call_deferred("_fit_card")

func _commit_remix(selection: Dictionary,choice: String) -> void:
 if not remix or not practice or Farm.paused or not visible or waiting:return
 if not Farm.kitchen.revise_practice(ticket,selection,choice):return
 _close_remix()
 var switching:=choice!=method
 method=choice
 ingredients=selection.duplicate()
 recipe=Farm.kitchen.match_recipe(ingredients,method)
 hud.kitchen_ui.selected=ingredients.duplicate()
 hud.kitchen_ui.method=method
 hud.kitchen_ui.refresh(true)
 if switching:
  _show_stage()
 else:
  game.add_practice_food(ingredients,recipe)
  heading.text="练习 · "+_practice_dish()
  heading_icon.texture=Art.texture(recipe) if Farm.kitchen.is_known(Farm,recipe) else Craft.cookware(method)

var supper: Control

func play_round(key: String,count: int,foods: Dictionary,choice: String,period: int=-1,custom: bool=false,practice_round: bool=false,repeat: bool=false) -> bool:
 if visible or Farm.paused:return false
 ticket=Farm.kitchen.begin_round(Farm,key,foods,count,choice,period,custom,practice_round,repeat)
 if ticket==null:
  hud.kitchen_ui.notice("请核对库存和炉火状态。")
  return false
 free_cook=custom
 practice=practice_round
 content.hide()
 supper=preload("res://scripts/kitchen_round.gd").new()
 card.add_child(supper)
 supper.setup(self,key,foods,choice,period,practice_round)
 show()
 call_deferred("_fit_card")
 return true

func handle_key(event: InputEventKey) -> void:
 if supper:
  if event.echo:return
  if event.keycode==KEY_SPACE:
   if event.pressed:supper.press()
   else:supper.release()
  elif event.pressed and event.keycode==KEY_ESCAPE:cancel()
  elif event.pressed and event.keycode==KEY_P:supper.toggle()
  elif event.pressed:supper.arrow_key(event.keycode)
  return
 if not visible or not event.pressed or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return
 if event.echo and event.keycode not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return
 if remix:
  if event.keycode in [KEY_M,KEY_ESCAPE]:_close_remix()
  elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:remix.apply()
  return
 if event.keycode==KEY_ESCAPE:cancel()
 elif event.keycode==KEY_M:_open_remix()
 elif event.keycode==KEY_P:_toggle_pause()
 elif Farm.paused:return
 elif waiting and event.keycode==KEY_R:_retry()
 elif waiting and event.keycode==KEY_H:_retry(true)
 elif practice and event.keycode==KEY_S:_skip_prep()
 elif waiting and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:_next()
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
 pause_button.text="继续 · P" if paused_here else "暂停 · P"

func cancel() -> void:
 if supper:
  card.remove_child(supper)
  supper.queue_free()
  supper=null
  content.show()
 if paused_here:
  Farm.paused=false
  paused_here=false
  pause_button.text="暂停 · P"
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
 practice=false
 taste_note=""
 stage=0
 _clear_game()
 hide()

func _clear_game() -> void:
 _close_remix()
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
