extends SceneTree

const Methods := preload("res://scripts/cooking_methods.gd")
const Forge := preload("res://scripts/forge_progress.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)

func run() -> void:
	var farm = root.get_node("Farm")
	farm.paused = true
	var kitchen = farm.kitchen
	var used_methods := {}
	check(kitchen.RECIPES.size() == 33, "recipe count")
	for key: String in kitchen.RECIPES:
		var ingredients: Dictionary = kitchen.RECIPES[key].ingredients
		var method := Methods.preferred(key)
		var amount: int = [1, 5, 10][used_methods.size() % 3]
		used_methods[method] = true
		check(kitchen.match_recipe(ingredients, method) == key, key + " cookware-specific recipe")
		var start_counts := {}
		for item: String in ingredients:
			farm.lots.add(item, int(ingredients[item]) * amount, {"stars": 5})
			start_counts[item] = int(farm.inventory[item])
		var ticket = kitchen.begin_experiment(farm, ingredients, amount, method)
		check(ticket != null, key + " opens manual workflow")
		var before := int(farm.inventory.get(key, 0))
		var marks := {"prep": 100, "heat": 100, "done": 100, "handling": 100, "flavor": 100, "plate": 100}
		var result: Dictionary = kitchen.submit_manual_result(farm, ticket, marks)
		check(result.get("accepted", false) and result.get("recipe", "") == key, key + " result")
		check(not kitchen.submit_manual_result(farm, ticket, marks).accepted, key + " no repeat")
		for item: String in ingredients:
			check(int(farm.inventory.get(item, 0)) == start_counts[item] - int(ingredients[item]) * amount, key + " exact quantity")
		kitchen.tick(farm, 999.0)
		kitchen.tick(farm, 999.0)
		check(kitchen.is_known(farm, key) and kitchen.mastery(farm, key) == 45, key + " discovery and mastery")
		check(int(farm.inventory.get(key, 0)) == before + amount and farm.recipe_book.get(key, {}).get("best_stars", 0) == 5, key + " one output batch")
	check(used_methods.size() == 7, "all methods selected")

	for mode: String in Methods.ORDER:
		var test := Methods.new(mode, "", {"fish": 2, "carrot": 1})
		test.power = clampf((test.band.x + 2.0 - 20.0) / 91.0, 0.0, 1.0)
		if mode == "oven":
			test.action()
		for tick in 100:
			test.update(0.05)
		check(test.load_food() and not test.load_food(), mode + " ingredients can load once")
		check(test.action(), mode + " cookware action")
		for tick in 300:
			if mode == "pan" and test.cooked[test.side] >= 0.99 and test.completion() < 0.85:
				test.action()
			if mode in ["mix", "pot", "wok"] and tick % 30 == 0:
				test.action()
			if mode in ["pot", "steam"] and test.water < 0.50:
				test.replenish()
			if mode == "fry" and test.dipped and test.completion() >= 0.99:
				test.action()
			test.update(0.05)
			if mode != "fry" and test.completion() >= 0.99:
				break
		var grade := test.grade()
		check(test.completion() > 0.85 and grade.done >= 65, mode + " cookware doneness")
		check(grade.has_all(["done", "handling", "flavor"]), mode + " cookware grade")

	var forge := Forge.new()
	var job := forge._new_job("iron")
	job.heat = 70
	job.strain = 45
	for id: String in Forge.QUENCH_ORDER:
		var band: Vector2 = Forge.QUENCH_PROFILES[id].band
		var quenched := forge.quench(job, (band.x + band.y) * 0.5)
		check(quenched.good and quenched.job.quench == id and quenched.job.quench_left == 2, id + " quench profile")
	check(int(job.strain) == 45, "quench leaves draft unchanged until applied")
	var firing := forge.start_firing(job)
	for tick in 45:
		forge.fan_fire(firing, true, 0.016)
	check(firing.faces.x > firing.faces.y, "exposed sword face heats faster")
	firing.exposed = 1
	for tick in 100:
		forge.fan_fire(firing, true, 0.016)
	check(firing.faces.y > firing.faces.x, "flipping reverses sword heating")
	if failures == 0:
		print("MERGED_KITCHEN_FORGE_PASS 33 recipes, 7 methods, 3 quench profiles")
	quit(int(failures > 0))
