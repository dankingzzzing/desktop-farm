extends "res://tests/casino_cup_receipt_review.gd"
## Re-sample the real, already-settled local fixture under its shipping camera.
## Two renders differ only in whether the flower mesh is drawn. No rerolls.
func _frame() -> Image:
	await RenderingServer.frame_post_draw
	return visit.room.get_texture().get_image()

func _delta(a: Color,b: Color) -> float:
	return maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))

func _flower_pixels(flower: MeshInstance3D) -> int:
	var a := await _frame()
	var was_visible := flower.visible
	flower.visible=false
	var b := await _frame()
	flower.visible=was_visible
	var c := await _frame()
	var clip := Rect2i(Vector2i(visit.view.unproject_position(flower.global_position))-Vector2i(48,48),Vector2i(96,96)).intersection(Rect2i(Vector2i.ZERO,a.get_size()))
	var count:=0
	for y in range(clip.position.y,clip.end.y):
		for x in range(clip.position.x,clip.end.x):
			var delta:=_delta(a.get_pixel(x,y),b.get_pixel(x,y))
			if delta>.045 and _delta(a.get_pixel(x,y),c.get_pixel(x,y))<delta*.35:count+=1
	return count

func assert_record(values:Array) -> bool:
	if not await super.assert_record(values):return false
	var paid:Dictionary=visit.screen._record.duplicate(true)
	var disk:=FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))
	var history:Variant=visit.screen._history.duplicate(true)
	var rng_state:int=visit._rng.state
	var flower:=actor.get_node("ObservationFlower") as MeshInstance3D
	var camera_pose:Transform3D=visit.view.global_transform
	var legacy:=OS.get_cmdline_user_args().has("--baseline-cup")
	var before_pause:=paused
	paused=true
	for t:float in [.16,.64,1.0]:
		actor.call("present",paid,t)
		var changed:=await _flower_pixels(flower)
		print("CUP_CLEARANCE t=",t," pixels=",changed," flower=",flower.visible," eye=",visit.view.global_position," at=",flower.global_position," view=",visit.room.size)
		if t==.16:
			verify(changed<=2,"opening rim still occludes the flower without a premature side leak")
		else:
			verify(changed>=12 if t>=1. or not legacy else changed<=2,"visible petals follow the raised rim at t "+str(t))
		if t==.64 and OS.get_cmdline_user_args().has("--shots"):
			var img:=await _frame()
			verify(img.save_png(OS.get_environment("FARM_QA_IMAGE_DIR").path_join("cup-mid.png"))==OK,"record same-moment real standing camera")
	paused=before_pause
	actor.call("present",paid,1.)
	return verify(visit.view.global_transform.is_equal_approx(camera_pose) and visit.screen._record==paid and visit.screen._history==history and visit._rng.state==rng_state and FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))==disk,"sampling never changed paid receipt, RNG, history, saved state or camera")