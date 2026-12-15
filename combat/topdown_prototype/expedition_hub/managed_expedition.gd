extends "res://combat/topdown_prototype/expedition_hub/expedition_hub.gd"

enum Stage { FARM, SELECT, PREPARE, TRAVEL, ACTIVE, PAUSED, RESULT }
const Service := preload("res://combat/topdown_prototype/expedition_hub/test_expedition_service.gd")
const PICKUP := preload("res://assets/environment/farm_pickup.glb")
const Food := preload("res://combat/maps/expedition_supplies.gd")
const BEHAVIOR := [
	"石钳蟹和圆头异客贴地追击，高颈异客的攻击接触范围较远。",
	"小野猪快速接近，蘑菇怪耐打，林角鹿会侧向切入。",
	"幽灵快速近身，小恶魔前摇较长。可利用祭庭和双回廊绕行。",
]
const OUTCOMES := {
	&"success":"成功撤离", &"retreated":"皮卡主动撤离",
	&"defeated":"战败", &"abandoned":"已放弃远征", &"launch_failed":"地图加载失败",
}

# A host may inject a compatible provider before adding this scene to the tree.
var service = Service.new()
var supplies := Food.new()
var stage := Stage.FARM
var run_id := ""
var result: Dictionary = {}
var page: Control
var content: VBoxContainer
var actions: HBoxContainer
var pause_button: Button
var supplies_text: Label
var weapon_choice: OptionButton
var counts: Array[SpinBox] = []
var chosen_weapon := 0
var chosen_counts := PackedInt32Array([1,0,0])
var departure_left := 0.0

func _ready() -> void:
	super._ready()
	return_button.queue_free()
	build_field_controls()
	show_farm()

func _process(delta: float) -> void:
	if stage==Stage.TRAVEL:
		departure_left -= delta
		if departure_left<=0.0:
			enter_battle()
	if stage==Stage.ACTIVE:
		supplies_text.text = "Esc 暂停    4 暖汤 ×%d    5 炖菜 ×%d    6 果饮 ×%d" % [
			supplies.quantities[0],supplies.quantities[1],supplies.quantities[2]]
		if supplies.slot>=0:
			supplies_text.text += "    使用中 %.1f 秒" % maxf(supplies.remaining,0.0)

func _physics_process(delta: float) -> void:
	if stage==Stage.ACTIVE and arena.run.active():
		supplies.tick(delta,arena.player)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if stage in [Stage.ACTIVE,Stage.PAUSED] and key==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		toggle_pause()
	elif stage==Stage.ACTIVE and key in [KEY_4,KEY_5,KEY_6]:
		get_viewport().set_input_as_handled()
		use_supply(key-KEY_4)

func open_map(index: int) -> void:
	if stage!=Stage.SELECT or index<0 or index>=ENTRIES.size() or not service.can_depart(index):
		return
	selected = index
	show_preparation()

func show_farm() -> void:
	if stage in [Stage.TRAVEL,Stage.ACTIVE,Stage.PAUSED]:
		return
	dispose_arena()
	stage = Stage.FARM
	show_page("农场 · 皮卡出发点")
	show_picture(PREVIEW_DIR+"farm_departure.jpg")
	if not result.is_empty():
		content.add_child(label("上次远征 · %s · %s" % [ENTRIES[result["map_index"]]["title"],OUTCOMES[result["outcome"]]],22,CREAM))
	add_action("选择远征地图",show_selection)

func show_selection() -> void:
	if stage not in [Stage.FARM,Stage.PREPARE,Stage.SELECT]:
		return
	stage = Stage.SELECT
	for i in map_buttons.size():
		var available: bool = service.can_depart(i)
		map_buttons[i].disabled = not available
		map_buttons[i].text = ("已解锁 · 查看准备  %d" % (i+1)) if available else "尚未解锁"
	close_page()
	menu.show()
	if not map_buttons[selected].disabled:
		map_buttons[selected].grab_focus()

func show_preparation() -> void:
	stage = Stage.PREPARE
	var entry: Dictionary = ENTRIES[selected]
	show_page(entry["title"])
	show_picture(PREVIEW_DIR+entry["image"])
	content.add_child(label(entry["roster"],24,CREAM))
	content.add_child(label(BEHAVIOR[selected],20,Color("#c4ceab")))
	var goal: Dictionary = service.mission_for(selected)
	content.add_child(label("任务 · "+goal["label"],24,CREAM))
	content.add_child(label("进入 4 米范围按 E，充能 15 秒后再次按 E 撤离",19,CREAM))
	weapon_choice = OptionButton.new()
	weapon_choice.add_theme_font_size_override("font_size",22)
	for weapon in service.equipment():
		weapon_choice.add_item("%s · 伤害 %d · 距离 %.2f" % [weapon.weapon_name,weapon.damage,weapon.reach])
	weapon_choice.select(clampi(chosen_weapon,0,weapon_choice.item_count-1))
	content.add_child(weapon_choice)
	build_supply_picker()
	add_action("返回选图",show_selection)
	add_action("确认装备并乘皮卡出发",depart)

func build_supply_picker() -> void:
	counts.clear()
	for index in Food.Recipes.size():
		var recipe: Dictionary = Food.Recipes[index]
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var effect: String = ["恢复 2 生命","临时提升攻击","临时提升移速"][index]
		row.add_child(label("%s · %s" % [recipe["name"],effect],20,CREAM))
		var count := SpinBox.new()
		count.min_value = 0
		count.max_value = 2
		count.value = chosen_counts[index]
		row.add_child(count)
		content.add_child(row)
		counts.append(count)

func depart() -> void:
	if stage!=Stage.PREPARE:
		return
	chosen_weapon = weapon_choice.selected
	for i in counts.size():
		chosen_counts[i] = int(counts[i].value)
	run_id = service.begin(selected,chosen_weapon,chosen_counts)
	if run_id.is_empty():
		content.add_child(label("无法预留装备或补给，请检查出发条件。",21,CREAM))
		return
	result = {}
	stage = Stage.TRAVEL
	departure_left = .85
	show_page("皮卡驶往 "+ENTRIES[selected]["title"])
	show_pickup()

func enter_battle() -> void:
	if stage!=Stage.TRAVEL or is_instance_valid(arena):
		return
	var scene := load(ENTRIES[selected]["path"]) as PackedScene
	if scene==null:
		finish(&"launch_failed")
		return
	close_page()
	arena = scene.instantiate() as Node3D
	arena.managed_expedition = true
	arena.expedition_finished.connect(finish)
	add_child(arena)
	var loadout: Dictionary = service.departure_loadout(run_id)
	if loadout.is_empty() or not arena.player.equip(loadout["profile"]):
		arena.finish_battle(&"launch_failed")
		return
	supplies.reset(loadout["counts"])
	var id := run_id
	supplies.authorize = func(slot: int) -> bool: return service.consume(id,slot)
	stage = Stage.ACTIVE
	field_controls(true)

func use_supply(index: int) -> bool:
	if stage!=Stage.ACTIVE or not arena.player._can_attack() or not supplies.start(index):
		return false
	arena.player.consuming_supply = true
	return true

func toggle_pause() -> void:
	if stage==Stage.ACTIVE:
		stage = Stage.PAUSED
		arena.player.release_controls(false)
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		field_controls(false)
		show_page("远征暂停",true)
		add_action("继续远征",toggle_pause)
		add_action("放弃本次远征",confirm_abandon)
	elif stage==Stage.PAUSED:
		close_page()
		arena.process_mode = Node.PROCESS_MODE_INHERIT
		arena.player.input_armed = false
		stage = Stage.ACTIVE
		field_controls(true)

func confirm_abandon() -> void:
	if stage!=Stage.PAUSED:
		return
	show_page("放弃本次远征？",true)
	content.add_child(label("本次远征将结束，已经使用的补给仍会记入结算。",21,CREAM))
	add_action("继续远征",toggle_pause)
	add_action("确认放弃",abandon)

func abandon() -> void:
	if stage==Stage.PAUSED:
		arena.finish_battle(&"abandoned")

func finish(outcome: StringName) -> void:
	if run_id.is_empty() or stage==Stage.RESULT:
		return
	var facts := {"outcome":outcome}
	if is_instance_valid(arena):
		facts["elapsed_seconds"] = arena.run.elapsed
		facts["kills"] = arena.run.kills
		facts["damage_taken"] = arena.run.damage
		arena.player.consuming_supply = false
		arena.player.supply_attack = 1.0
		arena.player.supply_speed = 1.0
		arena.set_deferred("process_mode",Node.PROCESS_MODE_DISABLED)
	supplies.reset(PackedInt32Array([0,0,0]))
	supplies.authorize = Callable()
	result = service.settle(run_id,facts)
	run_id = ""
	stage = Stage.RESULT
	field_controls(false)
	show_page(OUTCOMES[outcome],is_instance_valid(arena))
	content.add_child(label(ENTRIES[selected]["title"]+"  ·  "+result["mission_title"],24,CREAM))
	content.add_child(label("用时 %.1f 秒    击杀 %d    受伤 %d" % [result["elapsed_seconds"],result["kills"],result["damage_taken"]],24,CREAM))
	content.add_child(label("装备 · "+result["equipment"],22,CREAM))
	show_supply_result()
	content.add_child(label("奖励待定",19,Color("#c4ceab")))
	add_action("返回农场",show_farm)
	add_action("再次准备",retry)

func show_supply_result() -> void:
	var spent: PackedInt32Array = result["supplies_consumed"]
	content.add_child(label("补给消耗 · 暖汤 %d / 炖菜 %d / 果饮 %d" % [spent[0],spent[1],spent[2]],22,CREAM))

func retry() -> void:
	if stage==Stage.RESULT:
		dispose_arena()
		show_preparation()

func dispose_arena() -> void:
	if is_instance_valid(arena):
		var old := arena
		arena = null
		remove_child(old)
		old.queue_free()

func build_field_controls() -> void:
	var ui := menu.get_parent()
	pause_button = Button.new()
	pause_button.text = "暂停 Esc"
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -165
	pause_button.offset_right = -16
	pause_button.offset_top = 88
	pause_button.offset_bottom = 132
	style_button(pause_button,Color("#d4bc7f"))
	pause_button.pressed.connect(toggle_pause)
	ui.add_child(pause_button)
	supplies_text = label("",20,CREAM)
	supplies_text.add_theme_stylebox_override("normal",panel_style(INK,CREAM,9,9))
	supplies_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	supplies_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	supplies_text.offset_left = -390
	supplies_text.offset_right = 390
	supplies_text.offset_top = -68
	supplies_text.offset_bottom = -18
	ui.add_child(supplies_text)
	field_controls(false)

func field_controls(show_controls: bool) -> void:
	pause_button.visible = show_controls
	supplies_text.visible = show_controls

func close_page() -> void:
	if is_instance_valid(page):
		page.hide()
		page.queue_free()
		page = null

func show_page(title: String, translucent := false) -> void:
	menu.hide()
	close_page()
	var shade := ColorRect.new()
	shade.color = Color("#192d2a") if not translucent else Color(0.07,.14,.13,.70)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.get_parent().add_child(shade)
	page = shade
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",panel_style(INK,Color("#778975"),14,24))
	center.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation",12)
	panel.add_child(content)
	content.add_child(label(title,39,CREAM))
	actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",14)
	content.add_child(actions)

func show_picture(path: String) -> void:
	var picture := TextureRect.new()
	picture.texture = load(path) as Texture2D
	picture.custom_minimum_size = Vector2(580,244)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	content.add_child(picture)
	content.move_child(picture,1)

func add_action(title: String, callback: Callable) -> void:
	content.move_child(actions,content.get_child_count()-1)
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 50
	style_button(button,Color("#d4bc7f"))
	button.pressed.connect(callback)
	actions.add_child(button)
	if actions.get_child_count()==1:
		button.grab_focus()



func show_pickup() -> void:
	if DisplayServer.get_name()=="headless":
		return
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(650,205)
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(holder)
	var preview := SubViewport.new()
	preview.own_world_3d = true
	preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	holder.add_child(preview)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 4.2
	lens.environment = Environment.new()
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color("#304b41")
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color("#ffefd4")
	lens.environment.ambient_light_energy = .72
	preview.add_child(lens)
	lens.look_at_from_position(Vector3(0,5.5,8),Vector3(0,.65,0))
	lens.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,-35,0)
	preview.add_child(sun)
	var road := MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(30,4.6)
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color("#677265")
	strip.material = asphalt
	road.mesh = strip
	preview.add_child(road)
	var pickup := PICKUP.instantiate() as Node3D
	preview.add_child(pickup)
	pickup.rotation.y = PI*.5
	pickup.position = Vector3(-4,0,0)
	pickup.create_tween().tween_property(pickup,"position:x",4.8,.78)
