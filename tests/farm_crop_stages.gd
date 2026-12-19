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
	var tested:=0
	# Actual three tapered hooks turn the local aperture off the world Y
	# axis. The same hollow corolla must survive the distant LOD.
	for stalk:int in 2:
		var d:=Vector3(cos(stalk*2.399+.57),0,sin(stalk*2.399+.57))
		var lower:=d*.048+Vector3.UP*.36
		var arch:=d*.131+Vector3.UP*(.66-stalk*.13)
		for branch:int in (2 if stalk==0 else 1):
			var dir:=d.rotated(Vector3.UP,-.47 if branch==0 else 1.66)
			var crown:=arch if branch==0 else arch.lerp(lower,.34)
			var start:=crown+dir*(.093 if branch==0 else .115)-Vector3.UP*.033
			var down:=(Vector3.DOWN+dir*.52).normalized()
			var wing:=Vector3(-dir.z,0,dir.x)
			var other:=wing.cross(down).normalized()
			var scale:=1.0 if stalk==0 and branch==0 else .80
			var inner:=false
			var outer:=false
			var rim:=false
			var blocked:=false
			for i in range(0,indices.size(),3):
				var tri:Array[Vector3]=[]
				for v:int in range(3):
					var a:=vertices[indices[i+v]]-start
					tri.append(Vector3(a.dot(wing),a.dot(other),a.dot(down)))
				var m:=(tri[0]+tri[1]+tri[2])/3.
				var radial:=Vector2(m.x,m.y)
				if radial.length()>.075*scale+.011 or m.z<-.008 or m.z>.124*scale+.01:continue
				if m.z>.082*scale:rim=true
				if m.z>.019*scale and m.z<.072*scale:
					var n:=normals[indices[i]]
					var facing:=Vector2(n.dot(wing),n.dot(other)).dot(radial.normalized())
					inner=inner or facing<-.37
					outer=outer or facing>.37
				if tri.all(func(t:Vector3):return t.z>.073*scale and t.z<=.12*scale+.01):
					var poly:=PackedVector2Array(tri.map(func(t:Vector3):return Vector2(t.x,t.y)))
					if Geometry2D.is_point_in_polygon(Vector2.ZERO,poly):blocked=true
			tested+=1
			check(inner and outer and rim and not blocked,"bell opening has inner and outer walls, no cap near=%s stalk=%s branch=%s (%s %s %s %s)"%[near_view,stalk,branch,inner,outer,rim,blocked])
	check(tested==3,"three distinct drooping mouths at both distances")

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
