extends SceneTree

const Entry = preload("res://combat/integration/expedition_preparation.tscn")
const Ledger = preload("res://combat/integration/test_ledger.gd")
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, note: String) -> void:
	print("CHECK ", note, " ", "PASS" if ok else "FAIL")
	failed += int(not ok)

func run() -> void:
	var app = Entry.instantiate()
	root.add_child(app)
	current_scene = app
	var farm = root.get_node("Farm")
	var path: String = farm.save_dir.path_join("fixture.dat")
	check(farm.test_mode and app.ledger.open(path), "isolated ledger")
	var slots := [{"dish": 0,"count": 2,"stars": 1},{"dish": 0,"count": 3,"stars": 1},{"dish": 2,"count": 1,"stars": 3}]
	check(app.ledger.begin(1,"free",["long"],slots).is_empty(), "locked map")
	check(app.ledger.begin(0,"free",["forged_record"],slots).is_empty(), "reject unowned weapon")
	var invalid := slots.duplicate(true)
	invalid[1].count = 4
	check(app.ledger.begin(0,"free",["long"],invalid).is_empty(), "reject slot overflow")
	invalid[1].count = 3
	invalid[0].stars = 5
	check(app.ledger.begin(0,"free",["long"],invalid).is_empty(), "reject unavailable quality")
	invalid[0].dish = 3
	check(app.ledger.begin(0,"free",["long"],invalid).is_empty(), "reject delivery in food slots")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(farm.save_dir.path_join("preparation.png")) == OK, "preparation capture")
	check(app.launch(0,"story",["long","short"],slots), "launch and reserve")
	check(not app.launch(0,"story",["long"],slots), "duplicate launch blocked")
	var age: float = app.farm_clock
	for frame in 5: await process_frame
	check(age == app.farm_clock and app.battle.player.health == 5 and app.battle.player.dodge_charges == 2, "clock and character state")
	var id: String = app.run_id
	check(app.ledger.consume(id,0), "persist completed consumption")
	app.battle.finish(&"success")
	await process_frame
	await process_frame
	check(app.last.map_reward == 30 and app.last.order_reward == 20 and app.ledger.data.unlocked == 2, "test order and first unlock")
	check(app.ledger.data.stock[0] == 4 and app.ledger.data.coins == 50 and not app.farm_held, "only unused portions refunded")
	check(app.last.consumed_counts == [1, 0, 0] and app.last.returned_counts == [4, 0, 1], "settlement reports per-recipe consumption and refunds")
	check(app.ledger.settle(id,"defeated").outcome == "success" and app.ledger.data.coins == 50, "idempotent durable settlement")
	app._show_result()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(farm.save_dir.path_join("settlement.png")) == OK, "settlement capture")
	slots[0].count = 1
	var broken := PackedScene.new()
	var dummy := Node.new()
	broken.pack(dummy)
	dummy.free()
	check(app.launch(0,"free",["long"],slots,broken) and app.last.outcome == "load_failed" and not app.farm_held, "failed loading releases reservation")
	for outcome in ["retreated","abandoned","defeated"]:
		var run: String = app.ledger.begin(0,"daily",["short"],slots)
		var before: int = app.ledger.data.delivery
		var result: Dictionary = app.ledger.settle(run,outcome)
		check(result.map_reward == 0 and app.ledger.data.delivery == before + int(outcome != "defeated"), "reward and delivery " + outcome)
	var pending: String = app.ledger.begin(0,"free",["long"],slots)
	app.ledger.consume(pending,0)
	var restored := Ledger.new()
	var opened := restored.open(path)
	print("JOURNAL ", pending, " ", restored.data, " opened ", opened)
	check(opened and restored.data.active.is_empty() and restored.data.completed[pending].outcome == "interrupted" and restored.data.stock[0] == 3, "interrupted journal restores only unused")
	print("STAGE11 errors ", failed)
	quit(int(failed > 0))
