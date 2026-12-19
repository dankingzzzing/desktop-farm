extends SceneTree
## Headless: --script res://tests/farm_crop_stages.gd -- --test --save-dir=<empty temp dir>
## The ten new stage-specific silhouettes. Existing tests/crop_geometry.gd covers
## corn/tomato phases, mature triangle budgets, foliage normals and authored GLBs.
const Crops=preload("res://scripts/crop_meshes.gd")
const Catalog=preload("res://scripts/crop_catalog.gd")
const LANDMARKS:={
 "wheat":["MAT_Wheat_flag_leaf","MAT_Wheat_green_head","MAT_Produce_Wheat_grain"],
 "pumpkin":["MAT_Squash_pumpkin_blossom","MAT_Produce_Pumpkin_set","MAT_Produce_Pumpkin_ribs"],
 "moonpumpkin":["MAT_Squash_moonpumpkin_blossom","MAT_Produce_MoonPumpkin_set","MAT_Produce_MoonPumpkin"],
 "strawberry":["MAT_Strawberry_flower","MAT_Produce_Strawberry_set","MAT_Produce_Strawberry_flesh"],
 "milk_tea_tree":["MAT_Flower_milk_tea_tree","MAT_Produce_MilkTea_set","MAT_Produce_MilkTea_cup"],
 "bread_tree":["MAT_Flower_bread_tree","MAT_Produce_Bread_set","MAT_Produce_Bread_roll"],
 "starberry":["MAT_Flower_starberry","MAT_Produce_StarBerry_set","MAT_Produce_StarBerry"],
 "ember_pepper":["MAT_Pepper_flower","MAT_Produce_Pepper_set","MAT_Produce_ember_pepper"],
 "dew_mint":["MAT_Element_dew_mint_leaf","MAT_Produce_Mint_set","MAT_Produce_dew_mint"],
 "wind_bell":["MAT_Element_wind_bell_leaf","MAT_WindBell_closed_bud","MAT_Produce_wind_bell"]}

var checks:=0
var failures:=0

func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize() -> void:
	print("FARM_CROP_STAGES_PID ",OS.get_process_id())
	create_timer(100.).timeout.connect(func():quit(90))
	call_deferred("run")

func bell_mouth(mesh:Mesh,near_view:bool) -> void:
	var data:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	for stalk:int in 2:
		var axis:=Vector3(cos(stalk*2.399),0,sin(stalk*2.399))*.241+Vector3.UP*(.66-.048*stalk-.049)
		var inward:=false
		var outward:=false
		var rim:=false
		var blocked:=false
		for i in range(0,indices.size(),3):
			var a:=vertices[indices[i]]-axis
			if Vector2(a.x,a.z).length()>.080:continue
			if a.y<-.057:rim=true
			var b:=vertices[indices[i+1]]-axis
			var c:=vertices[indices[i+2]]-axis
			var middle:=(a+b+c)/3.
			if middle.y<-.014 and middle.y>-.062:
				var radial:=Vector3(middle.x,0,middle.z).normalized()
				var facing:=normals[indices[i]].dot(radial)
				inward=inward or facing<-.35
				outward=outward or facing>.35
			if maxf(a.y,maxf(b.y,c.y))<-.055:
				var polygon:=PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])
				if Geometry2D.is_point_in_polygon(Vector2.ZERO,polygon):blocked=true
		check(inward and outward and rim and not blocked,"bell has a visible inner wall and no capped mouth near=%s stalk=%s"%[near_view,stalk])

func run() -> void:
	var farm:=root.get_node("Farm")
	var slot:String=farm.save_dir
	if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2);return
	check(LANDMARKS.size()+4==Catalog.DATA.size(),"new cases plus existing corn/tomato and two authored crops cover the catalogue")
	for crop:String in LANDMARKS:
		for near_view:bool in [false,true]:
			for giant:bool in [false,true]:
				for stage:int in range(1,4):
					var parts:=Crops.parts(crop,near_view,giant,stage)
					var keys:=parts.map(func(part:Dictionary):return part.key)
					var label:="%s near=%s giant=%s stage=%s "%[crop,near_view,giant,stage]
					check(keys.has(LANDMARKS[crop][stage-1]),label+"correct landmark")
					check(stage==3 or not keys.has(LANDMARKS[crop][2]),label+"no early mature landmark")
					check(stage!=1 or not keys.any(func(k:String):return k.begins_with("MAT_Produce_")),label+"leaf/blossom stage is not a ripe or mutant fruit")
					if stage<3:
						check(is_same(parts,Crops.parts(crop,near_view,not giant,stage)),label+"giant flag does not disclose the outcome through a juvenile mesh")
					if crop=="wind_bell" and stage==3 and not giant:
						for part:Dictionary in parts:
							if part.key=="MAT_Produce_wind_bell":bell_mouth(part.mesh,near_view)
	print("FARM_CROP_STAGES_RESULT ",checks-failures,"/",checks)
	quit(int(failures>0))
