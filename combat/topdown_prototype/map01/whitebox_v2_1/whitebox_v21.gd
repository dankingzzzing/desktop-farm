extends "res://combat/topdown_prototype/map01/whitebox_v2/whitebox_v2.gd"

const DetailedCampus := preload("res://combat/topdown_prototype/map01/whitebox_v2_1/layout_v21.gd")
const SECTORS := [
	[Rect2(-21,24,42,14),"皮卡停车场"],
	[Rect2(-13,-16,25,37),"中央装卸广场"],
	[Rect2(-32,-9,20,25),"集装箱迷宫"],
	[Rect2(-30,-26,18,17),"维修车间"],
	[Rect2(12,-9,19,26),"废弃仓库"],
	[Rect2(12,-26,19,17),"工业控制站"],
	[Rect2(-13,-38,26,12),"传送门能源设施"]
]
var sector := ""
var banner: PanelContainer
var title: Label
var remaining := 0.0

func _ready() -> void:
	super._ready()
	process_priority = 10
	banner = PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_theme_stylebox_override("panel", hud.card(Color("#21443e"),Color("#e4c681"),9))
	hud.add_child(banner)
	title = hud.add_line(banner,"",22)
	title.add_theme_color_override("font_color",Color("#fff2c7"))
	banner.hide()

func build_map() -> void:
	spawn = Vector3(0,.04,32)
	site.build("industrial")
	site.follow_bounds = Rect2(-37,-38,74,73)
	site.camera.far = 220
	site.add_child(DetailedCampus.new())

func _process(delta: float) -> void:
	var position_xz := Vector2(player.position.x,player.position.z)
	var current := ""
	for entry in SECTORS:
		if entry[0].has_point(position_xz):
			current = entry[1]
			break
	if current != sector:
		sector = current
		if not current.is_empty():
			title.text = current
			remaining = 2.6
	if not run.in_portal_range() and run.phase != run.Phase.CHARGING:
		hud.charge_panel.hide()
	remaining = maxf(0,remaining-delta)
	banner.visible = remaining > 0 and run.active() and not hud.charge_panel.visible
	if banner.visible:
		banner.reset_size()
		banner.position = Vector2((get_viewport().get_visible_rect().size.x-banner.size.x)*.5,16)
		if banner.get_rect().intersects(hud.panel.get_global_rect().grow(8)):
			banner.position.y = hud.panel.get_global_rect().end.y+8
		if hud.gate_tip.visible and banner.get_rect().intersects(hud.gate_tip.get_global_rect().grow(8)):
			banner.position.y = hud.gate_tip.get_global_rect().end.y+8
		banner.modulate.a = minf(1,remaining/.72)
