extends "res://tests/casino_upper_controls_review.gd"
## Same public walking/aiming/button route as the shipping physical controls test.
## The new keys must be visible at entry, survive the nearest-solid raycast, and
## select only a draft. Keep regular red/black/etc. last for the original wrap test.
func fixture_floor() -> bool:
	spec=spec.duplicate(true)
	var quick:Array=[]
	for n:int in [0,9,18,27]:
		quick.append("number:%d"%n)
	quick.append_array(spec.choices)
	spec.choices=quick
	return await super.fixture_floor()
