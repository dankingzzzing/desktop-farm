extends RefCounted

# The remote feature tests start on a developed farm, before the camp tutorial.
# Exercise the same fallback as player saves that have no homestead key.
static func prepare(farm: Node) -> void:
 assert(farm.test_mode)
 farm.progress_data.erase(farm.construction.SAVE_KEY)
 farm.construction.setup(farm)
 farm.coins=260
 for species in ["cow","sheep","chicken"]:
  var animal: Dictionary=farm.make_animal(species)
  animal.ready=1
  animal.produced_today=1
  animal.last_produced=farm.active_seconds
  farm.animals.append(animal)
 farm._upgrade_garden()
 farm.fields.setup(farm)
