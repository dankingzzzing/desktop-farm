extends "res://combat/topdown_prototype/expedition_hub/managed_expedition.gd"

signal return_requested

const FarmMeals := preload("res://combat/topdown_prototype/expedition_hub/farm_meal_service.gd")
const ForgeAdapter := preload("res://combat/smithy_combat_adapter.gd")
const Cartoon := preload("res://scripts/cartoon_art.gd")

class StoryService extends "res://combat/topdown_prototype/expedition_hub/farm_meal_service.gd":
 var route := ""
 var owned_weapon_source: Callable
 const GOALS := {"bridge":"调查异常运输", "ruins":"追查古代封印", "escort":"恢复溪谷运输"}

 func equipment() -> Array[Weapon]:
  var options: Array[Weapon] = [Weapon.new()]
  if not owned_weapon_source.is_valid():
   return options
  var approved: Variant = owned_weapon_source.call()
  if approved is Array:
   for profile in approved:
    if profile is Weapon and profile.is_valid_profile():
     options.append(profile)
  return options

 func mission_for(index: int) -> Dictionary:
  return {"id":route,"label":GOALS[route],"map_index":index}

const MAPS := {"bridge":0,"escort":1,"ruins":2}
const TASKS := {
 "bridge":[
  [Vector3(-1.4,0,25.3),"已扣货单","月亮邮戳和封签还在。货单记着这批食物被古代防御系统暂扣。"],
  [Vector3(21.4,0,-14.9),"防御系统日志","封锁指令来自月影遗迹。日志里的古印与货箱封签一致，可以沿旧渠找到遗迹。"],
 ],
 "ruins":[
  [Vector3(-27,0,9.45),"西侧第一块石碑","四百年前，守护者将月蚀兽·饕影封在月亮体内。"],
  [Vector3(-23.7,0,-9.75),"西侧第二块石碑","饕影借月亮的饥饿汲取送餐能量。古代防御傀儡截货，是为了切断这股能量。"],
  [Vector3(25.7,0,-21.55),"东侧石碑","供餐回路有两条支路。守护者曾用古印区分送给月亮的能量与流向裂隙的能量。"],
  [Vector3(0,0,-4.4),"守护者 · 中央祭庭","守护者：带样本回实验台，找出能绕过裂隙的支路。我们合力把月亮的晚饭送到正确的地方。"],
 ],
 "escort":[
  [Vector3(-8,0,-5),"废弃水车","清出卡住水轮的碎木，复位闸门。运木道旁的旧供餐线路重新有了动力。"],
  [Vector3(-19,0,-20),"旧堆木场 · 运输节点","检查了堆木场闸口和线路。皮卡可沿恢复的路线配送月牙蜜派，古印将能量导给月亮。"],
 ],
}

var route := ""
# The formal equipment host may supply profiles for weapons it has already verified.
var owned_weapon_source: Callable
var inspected: Dictionary = {}
var markers: Array[Label3D] = []
var plot_hud: PanelContainer
var plot_text: Label
var clue_text: Label
const GOLD := Color("#ffda86")
const JADE := Color("#a0ebc8")
var progress_badge: Label
var objective_detail: Label
var guide_time := 0.0
var guide: Control
var guided_index := -2
var trail := PackedVector3Array()
var path_timer := 0.0
var note := ""
var note_left := 0.0
var meals_hud: PanelContainer
var meal_badges: Array[Label] = []

func _ready() -> void:
 selected = MAPS[route]
 service = StoryService.new()
 service.farm = Farm
 service.owned_weapon_source = owned_weapon_source
 service.route = route
 service.unlocked = PackedInt32Array([selected])
 chosen_counts = PackedInt32Array([0,0,0])
 super._ready()
 add_action("返回农场",func():return_requested.emit())

func show_farm() -> void:
 if stage == Stage.RESULT:
  FarmMeals.recover(Farm)
  return_requested.emit()
 else:
  super.show_farm()

func show_preparation() -> void:
 super.show_preparation()
 var details := label("",19,CREAM)
 content.add_child(details)
 content.move_child(details,weapon_choice.get_index()+1)
 var options: Array = service.equipment()
 weapon_choice.disabled = options.size()<=1
 if weapon_choice.disabled:
  var hint := label("目前只有训练剑可用。工坊图鉴里的预览不会自动装备。",17,CREAM)
  hint.name = "TrainingWeaponHint"
  hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  content.add_child(hint)
  content.move_child(hint,details.get_index()+1)
 weapon_choice.item_selected.connect(func(index: int):describe_weapon(details,options[index]))
 describe_weapon(details,options[weapon_choice.selected])
 content.add_child(label("调查目标 · %s" % task_names(),19,CREAM))
 add_action("返回农场",func():return_requested.emit())

func describe_weapon(details: Label,weapon: Resource) -> void:
 var kind := "剑 · 训练装备"
 var effect := ""
 if weapon is ForgeAdapter.ForgedProfile:
  kind = "%s · %s 级 · 工坊装备" % [weapon.weapon_type,weapon.finish_grade]
  if weapon.record.id == "moon":effect = "\n封印剑的切线用途保留在月心剧情。"
  elif int(weapon.record.mutation)>0:effect = "\n异变纹样随手持武器显示。"
 details.text = "%s\n挥速 ×%.2f · 轻击弧 %.0f°\n基础韧性伤害 %.1f · 轻/重击硬直参数 %.2f / %.2f%s" % [
  kind,weapon.swing_speed,weapon.swing_arc,weapon.poise_damage,
  weapon.light_stagger,weapon.heavy_stagger,effect]

func meal_name(index: int) -> String:
 return Farm.PRODUCTS[FarmMeals.DISHES[index]]["name"]

func meal_effect(index: int) -> String:
 var dish: Dictionary = Food.Recipes[index]
 if dish.heal > 0:return "恢复 %d 生命" % dish.heal
 var attribute := "攻击力" if dish.key == "attack" else "移动速度"
 return "%s +%d%% · %d 秒" % [attribute, roundi(dish.strength * 100.0), int(dish.duration)]

func build_supply_picker() -> void:
 counts.clear()
 var carry := label("",20,CREAM)
 content.add_child(carry)
 for index in FarmMeals.DISHES.size():
  var row := HBoxContainer.new()
  row.alignment = BoxContainer.ALIGNMENT_CENTER
  add_meal_icon(row,index,28)
  var stock: int = service.available(index)
  row.add_child(label("%s　库存 %d　·　%s" % [meal_name(index),stock,meal_effect(index)],20,CREAM))
  var count := SpinBox.new()
  count.min_value = 0
  count.max_value = mini(2,stock)
  count.value = 0
  count.editable = stock > 0
  row.add_child(count)
  content.add_child(row)
  counts.append(count)
 for count in counts:
  count.value_changed.connect(func(_value: float):update_carry(carry))
 update_carry(carry)

func update_carry(carry: Label) -> void:
 var total := 0
 for count in counts:total += int(count.value)
 for index in counts.size():
  var count := counts[index]
  var stock: int = service.available(index)
  count.max_value = maxi(int(count.value),mini(2,mini(stock,FarmMeals.LIMIT-total+int(count.value))))
 carry.text = "携带 %d / %d 份 · 消耗后记账，剩余料理归仓" % [total,FarmMeals.LIMIT]

func add_meal_icon(row: Control,index: int,size: int) -> void:
 var icon := TextureRect.new()
 icon.texture = Cartoon.texture(FarmMeals.DISHES[index])
 icon.custom_minimum_size = Vector2(size,size)
 icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
 row.add_child(icon)

func task_names() -> String:
 var names := PackedStringArray()
 for task: Array in TASKS[route]:
  names.append(task[1])
 return "、".join(names)

func enter_battle() -> void:
 super.enter_battle()
 if stage != Stage.ACTIVE:return
 inspected.clear()
 markers.clear()
 note = ""
 note_left = 0
 for task: Array in TASKS[route]:
  var marker := Label3D.new()
  marker.text = "◇ "+task[1]
  marker.font_size = 60
  marker.pixel_size = 0.005
  marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
  marker.modulate = CREAM
  marker.position = task[0] + Vector3.UP * 1.65
  arena.add_child(marker)
  markers.append(marker)
 guided_index = -2
 trail.clear()
 guide = Control.new()
 guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
 arena.hud.add_child(guide)
 arena.hud.move_child(guide,0)
 guide.draw.connect(draw_trail)
 build_objective_card(supplies_text.get_parent())
 build_meals_hud()

func build_objective_card(parent: Node) -> void:
 plot_hud = PanelContainer.new()
 var paper := panel_style(Color("#193b36f2"),Color("#c4d3a7"),18,16)
 paper.shadow_size = 6
 paper.shadow_offset = Vector2(0,3)
 paper.shadow_color = Color("#142a2844")
 plot_hud.add_theme_stylebox_override("panel",paper)
 plot_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(plot_hud)
 plot_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
 plot_hud.grow_vertical = Control.GROW_DIRECTION_BEGIN
 plot_hud.offset_left = 22
 plot_hud.offset_right = 482
 plot_hud.offset_top = -24
 plot_hud.offset_bottom = -24
 var stack := VBoxContainer.new()
 stack.add_theme_constant_override("separation",7)
 plot_hud.add_child(stack)
 var row := HBoxContainer.new()
 stack.add_child(row)
 progress_badge = label("",17,GOLD)
 progress_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 progress_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_child(progress_badge)
 objective_detail = label("",17,INK)
 objective_detail.add_theme_stylebox_override("normal",panel_style(JADE,JADE,14,5))
 row.add_child(objective_detail)
 plot_text = label("",23,CREAM)
 plot_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 plot_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 stack.add_child(plot_text)
 clue_text = label("",17,Color("#c1d9ce"))
 clue_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 clue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 stack.add_child(clue_text)

func build_meals_hud() -> void:
 meals_hud = PanelContainer.new()
 meals_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
 meals_hud.add_theme_stylebox_override("panel",panel_style(INK,CREAM,9,8))
 supplies_text.get_parent().add_child(meals_hud)
 meals_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 meals_hud.offset_left = -315
 meals_hud.offset_right = -20
 meals_hud.offset_top = -185
 meals_hud.offset_bottom = -84
 meal_badges.clear()
 var list := VBoxContainer.new()
 list.mouse_filter = Control.MOUSE_FILTER_IGNORE
 meals_hud.add_child(list)
 for index in FarmMeals.DISHES.size():
  var row := HBoxContainer.new()
  row.mouse_filter = Control.MOUSE_FILTER_IGNORE
  list.add_child(row)
  add_meal_icon(row,index,23)
  var badge := label("",18,CREAM)
  badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
  row.add_child(badge)
  meal_badges.append(badge)

func refresh_meals_hud() -> void:
 for index in meal_badges.size():
  var dish: Dictionary = Food.Recipes[index]
  var timer: float = supplies.buffs.get(dish.key,{}).get("left",0.0)
  var meal_status := ""
  if supplies.slot == index:meal_status = " · 食用 %.1f 秒" % supplies.remaining
  elif timer > 0.0:meal_status = " · %.1f 秒" % timer
  meal_badges[index].text = "%d  %s ×%d%s" % [index+4,meal_name(index),supplies.quantities[index],meal_status]

func field_controls(visible_controls: bool) -> void:
 super.field_controls(visible_controls)
 supplies_text.hide()
 if is_instance_valid(meals_hud):meals_hud.visible = visible_controls
 if is_instance_valid(guide):guide.visible = visible_controls
 if is_instance_valid(plot_hud):plot_hud.visible = visible_controls

func _process(delta: float) -> void:
 super._process(delta)
 if stage != Stage.ACTIVE or not is_instance_valid(plot_text):return
 refresh_meals_hud()
 note_left = maxf(0,note_left-delta)
 refresh_objective(delta)

func refresh_objective(delta: float) -> void:
 var index := nearby_task()
 var target := next_investigation()
 var destination: Vector3 = arena.run.portal if target < 0 else TASKS[route][target][0]
 var close: bool = arena.run.in_portal_range() if target < 0 else index == target
 guide_time += delta
 progress_badge.text = "◆  调查进度   %d / %d" % [inspected.size(),markers.size()]
 var title: String = "传送门 · 提交调查" if target < 0 else TASKS[route][target][1]
 plot_text.text = title
 if close:
  objective_detail.text = "  已抵达  " if target < 0 else "  E  调查  "
  if target < 0:plot_text.text = arena.run.portal_status()
 else:
  objective_detail.text = "  %.1f 米  " % arena.run.distance_to(destination)
 clue_text.visible = note_left > 0
 clue_text.text = note if clue_text.visible else ""
 update_trail(target,destination,close,delta)

func next_investigation() -> int:
 for i in TASKS[route].size():
  if not inspected.has(i) and task_available(i):
   return i
 return -1

func task_available(i: int) -> bool:
 if route == "ruins" and i == 3:return inspected.size() >= 3
 if route == "escort" and i == 1:return inspected.has(0)
 return true

func update_trail(target: int, destination: Vector3, close: bool, delta: float) -> void:
 if target != guided_index:
  guided_index = target
  path_timer = 0.0
  for i in markers.size():
   var active := i == target
   markers[i].visible = not inspected.has(i) and task_available(i)
   markers[i].no_depth_test = active
   markers[i].modulate = GOLD if active else CREAM
   markers[i].text = TASKS[route][i][1]
 if close:
  trail.clear()
  path_timer = 0.0
 else:
  path_timer -= delta
  if path_timer <= 0.0:
   var nav: RID = arena.region.get_navigation_map()
   if NavigationServer3D.map_get_iteration_id(nav) > 0:
    trail = NavigationServer3D.map_get_path(nav,arena.player.global_position,destination,true)
    path_timer = .18
 guide.queue_redraw()

func draw_trail() -> void:
 if stage != Stage.ACTIVE or not is_instance_valid(arena):return
 var camera := arena.get_viewport().get_camera_3d()
 if not camera:return
 if guided_index >= 0:
  var anchor: Vector3 = TASKS[route][guided_index][0]
  var center := camera.unproject_position(anchor + Vector3.UP*.08)
  var radius := center.distance_to(camera.unproject_position(anchor + Vector3.RIGHT*.85))
  var ring := PackedVector2Array()
  for j in 49:
   var angle := TAU*j/48.0
   ring.append(center+Vector2(cos(angle),sin(angle)*.7)*radius)
  guide.draw_polyline(ring,Color(INK,.42),5,true)
  guide.draw_polyline(ring,Color(GOLD,.88),2.5,true)
  var pin := camera.unproject_position(anchor+Vector3.UP*1.03)
  pin.y += sin(guide_time*3.0)*3.0
  guide.draw_circle(pin,16,Color(GOLD,.21),true,-1,true)
  guide.draw_circle(pin,12,INK,true,-1,true)
  guide.draw_circle(pin,11,GOLD,false,2,true)
  guide.draw_colored_polygon(PackedVector2Array([pin+Vector2(0,-8),pin+Vector2(5,0),pin+Vector2(0,8),pin-Vector2(5,0)]),GOLD)
 if trail.size()<2:return
 var start: Vector3 = arena.player.global_position
 var distance := 0.0
 var sample := 1.65
 for i in range(1,trail.size()):
  var end := trail[i]
  end.y = start.y
  var length := start.distance_to(end)
  while sample <= distance+length and length > .001:
   var point := start.lerp(end,(sample-distance)/length)+Vector3.UP*.10
   var pixel := camera.unproject_position(point)
   var direction := pixel.direction_to(camera.unproject_position(point+end-start))
   if sample < 1.7:
    draw_compass(pixel,direction)
   else:
    var wave := pow(maxf(0,cos(sample*2.2-guide_time*4.2)),4)
    var opacity := 1.0-smoothstep(4.2,7.5,sample)
    var size := 3.4+wave*1.9
    guide.draw_circle(pixel,size*2.2,Color(GOLD,.23*opacity),true,-1,true)
    guide.draw_circle(pixel,size+1.4,Color(INK,.68*opacity),true,-1,true)
    guide.draw_circle(pixel,size,Color(GOLD.lerp(Color.WHITE,wave),opacity),true,-1,true)
   sample += .82 if sample < 1.7 else .52
   if sample > 7.4:return
  distance += length
  start = end

func draw_compass(at: Vector2, forward: Vector2) -> void:
 var side := forward.orthogonal()
 var tip := at+forward*15
 var notch := at-forward*4
 var left := at-forward*11+side*10
 var right := at-forward*11-side*10
 var outline := PackedVector2Array([tip,left,notch,right,tip])
 guide.draw_circle(at+Vector2.DOWN*2,23,Color(INK,.25),true,-1,true)
 guide.draw_circle(at,21,Color(INK,.94),true,-1,true)
 guide.draw_circle(at,21,GOLD,false,2,true)
 guide.draw_polyline(outline,INK,5,true)
 guide.draw_colored_polygon(PackedVector2Array([tip,left,notch]),Color("#fff2bc"))
 guide.draw_colored_polygon(PackedVector2Array([tip,notch,right]),GOLD)

func nearby_task() -> int:
 var nearest := -1
 var distance := 2.2
 for index in markers.size():
  var next: float = arena.run.distance_to(TASKS[route][index][0])
  if next < distance:
   nearest = index
   distance = next
 return nearest

func _input(event: InputEvent) -> void:
 if stage == Stage.ACTIVE and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E and not arena.run.in_portal_range() and arena.run.distance_to(arena.run.entrance) > arena.run.INTERACT_RADIUS:
  var index := nearby_task()
  if index >= 0:
   get_viewport().set_input_as_handled()
   inspect_task(index)
   return
 super._input(event)

func inspect_task(index: int) -> void:
 if route == "ruins" and not task_available(index):
  note = "守护者：先读完东西回廊的三块石碑，再来找我。"
 elif route == "escort" and not task_available(index):
  note = "线路没有动力。先到水车旁清理水轮并复位闸门。"
 else:
  inspected[index] = true
  markers[index].modulate = Color("#a4d4ad")
  note = TASKS[route][index][2]
 note_left = 8.0

func show_supply_result() -> void:
 var lines := PackedStringArray()
 for index in FarmMeals.DISHES.size():
  if result["supplies_packed"][index] > 0:
   lines.append("%s  用 %d · 余 %d" % [meal_name(index),result["supplies_consumed"][index],result["supplies_unused"][index]])
 var refund_status := "剩余料理已归仓"
 if result["supplies_refund_pending"]:refund_status = "存档暂时不可写，归仓将在返回或重启后重试"
 content.add_child(label("本次未携带料理" if lines.is_empty() else "\n".join(lines)+"\n"+refund_status,20,CREAM))

func finish(outcome: StringName) -> void:
 if stage == Stage.RESULT:return
 super.finish(outcome)
 if stage != Stage.RESULT:return
 if is_instance_valid(plot_hud):plot_hud.queue_free()
 if is_instance_valid(meals_hud):meals_hud.queue_free()
 if outcome != &"success":
  content.add_child(label("本次调查未提交。再次出发可重新调查。",20,CREAM))
 elif inspected.size() != TASKS[route].size():
  content.add_child(label("调查尚未完成。再次准备并查完所有目标后，可提交报告。",20,CREAM))
 else:
  var report := label("",20,CREAM)
  content.add_child(report)
  if not submit_report(report):
   add_action("重试保存调查报告",func():submit_report(report))

func submit_report(report: Label) -> bool:
 if result.get("story_committed",false):return true
 if not Farm.moon_story.finish_story_expedition(Farm,route):
  report.text = "调查报告未能保存。可在此重试。"
  return false
 result["story_committed"] = true
 report.text = "调查已归档。回农场查看月亮信箱。"
 for button in actions.get_children():
  if button.text == "再次准备" or button.text == "重试保存调查报告":
   button.disabled = true
 return true
