extends "res://tests/kitchen_shell_tiers.gd"
const Rail:=preload("res://scripts/cooking_worktop_rail.gd")

func worktops(tier:int) -> void:
	await super.worktops(tier)
	var ui=game.hud.kitchen_ui
	var steps=ui.steps
	ui.open()
	var before:Dictionary=farm.inventory.duplicate(true)
	if not check(steps.begin_practice(SOUP,"pot"),"real free practice for visible worktop"):return
	for i in steps.sequence.size():
		if i>0:
			steps.stage=i
			steps._show_stage()
		await process_frame
		await process_frame
		var stage:Dictionary=steps.sequence[i]
		var worktop=steps.game.worktop
		var rail:Node3D=worktop.world.get_node_or_null(NodePath(Rail.NAMES[tier-1]))
		if not check(is_instance_valid(rail) and rail.get_meta("worktop_tier",0)==tier,"actual "+str(stage.kind)+" shows expected build tier"):
			continue
		var batch:=rail.get_node("WorkbenchRearRail") as MeshInstance3D
		var shape:=batch.get_aabb()
		check(shape.end.z<=-2.35 and shape.position.y>=worktop.TABLE_Y-.001 and batch.mesh.get_surface_count()==1 and rail.find_children("*","CollisionObject3D",true,false).is_empty(),"one batch behind interactive pan, knife, tray and seasonings: "+str(shape))
		for target:Vector3 in [Vector3(0.,worktop.TABLE_Y,-1.67),Vector3(-.64,worktop.TABLE_Y,.22),Vector3(2.60,worktop.TABLE_Y,.58)]:
			check(worktop.surface(worktop.screen(target),worktop.TABLE_Y).distance_to(target)<.0001,"real input inverse map unchanged")
		if stage.kind=="stove":
			var a:=InputEventKey.new()
			a.keycode=KEY_A
			a.pressed=true
			steps.handle_key(a)
			for j in 10:await process_frame
			check(steps.game.tools.installed.size()>0,"real kitchen input put food in the pot")
			if "--kitchen-worktop-photos" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
				var dir:=OS.get_environment("FARM_QA_IMAGE_DIR")
				if check(DirAccess.dir_exists_absolute(dir),"isolated image directory"):
					await RenderingServer.frame_post_draw
					var frame:=root.get_texture().get_image()
					check(frame!=null and not frame.is_empty() and frame.save_jpg(dir.path_join("kitchen-worktop-%d.jpg"%tier),.94)==OK,"real same-stage kitchen "+str(tier))
	steps.cancel()
	game.hud.close_modals()
	check(farm.inventory==before and farm.kitchen_data.is_empty(),"practice did not reserve any dish or change stock")
