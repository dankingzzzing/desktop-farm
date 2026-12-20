extends SceneTree
## Direct asset oracle, no settings or farms altered; require an isolated test save.
const Art=preload("res://scripts/crop_elemental_art.gd")
const CROPS:=["ember_pepper","dew_mint","wind_bell"]
const DETAIL_MESHES:=["MAT_Produce_ember_pepper","MAT_Produce_ember_pepper_dark",
	"MAT_Produce_Pepper_set","MAT_Element_dew_mint_leaf","MAT_DewMint_rim_leaves",
	"MAT_Produce_wind_bell","MAT_WindBell_green_bud","MAT_WindBell_closed_bud"]
const LANDMARKS:={
	"ember_pepper":["MAT_Pepper_flower","MAT_Produce_Pepper_set","MAT_Produce_ember_pepper"],
	"dew_mint":["MAT_Element_dew_mint_leaf","MAT_Produce_Mint_set","MAT_Produce_dew_mint"],
	"wind_bell":["MAT_WindBell_green_bud","MAT_WindBell_closed_bud","MAT_Produce_wind_bell"]}
var checks:=0
var fails:=0

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		fails+=1
		push_error(what)

func valid_winding(data:Array)->bool:
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		var a:=indices[i]
		var b:=indices[i+1]
		var c:=indices[i+2]
		var n:=(points[c]-points[a]).cross(points[b]-points[a])
		if not n.is_finite() or n.length_squared()<1e-16:return false
		for corner:int in [a,b,c]:
			if not normals[corner].is_normalized() or normals[corner].dot(n)<=0.:return false
	return not indices.is_empty()

func geometry(parts:Array,label:String)->Dictionary:
	var started:=false
	var bounds:=AABB()
	var tris:=0
	var keys:={}
	var signatures:=[]
	for part:Dictionary in parts:
		var box:AABB=part.mesh.get_aabb()
		var data:Array=part.mesh.surface_get_arrays(0)
		var faces:=floori(data[Mesh.ARRAY_INDEX].size()/3.)
		var key:String=part.key
		verify(box.is_finite() and faces>0 and not keys.has(key),label+" mesh with unique material "+key)
		if key in DETAIL_MESHES:verify(valid_winding(data),label+" no inverted or collapsed custom faces "+key)
		bounds=bounds.merge(box) if started else box
		started=true
		keys[key]=true
		tris+=faces
		signatures.append([key,box,faces])
	return {"bounds":bounds,"tris":tris,"keys":keys,"signature":signatures}

func run()->void:
	var farm:=root.get_node("Farm")
	var slot:String=farm.save_dir
	if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not ("--save-dir="+slot in OS.get_cmdline_user_args()) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2)
		return
	print("FARM_ELEMENTAL_GEOMETRY_PID ",OS.get_process_id())
	for key:String in CROPS:
		var previous:Array=[]
		for stage:int in range(1,4):
			var tag:="%s stage %d"%[key,stage]
			var near:=geometry(Art.build(key,true,false,stage),tag+" near")
			var far:=geometry(Art.build(key,false,false,stage),tag+" far")
			var box:AABB=near.bounds
			verify(near.keys.has_all(far.keys.keys()) and far.keys.has(LANDMARKS[key][stage-1]),tag+" both LODs keep silhouette markers")
			verify(stage==3 or not near.keys.has(LANDMARKS[key][2]),tag+" no early mature fruit")
			verify(near.signature!=previous,tag+" shape changes rather than just pigment")
			previous=near.signature
			verify(box.position.y>=-.025 and box.end.y<.75 and box.size.x<.68 and box.size.z<.68,tag+" remains rooted within the row")
			verify((box.size-far.bounds.size).abs().length()<.037,tag+" no silhouette jump between LODs")
			verify(near.tris<=8500 and far.tris<=3400 and far.tris<near.tris,tag+" bounded triangles "+str([near.tris,far.tris]))
			print("ELEMENTAL_STUDY ",tag," ",[near.tris,far.tris]," ",box.size)
	print("FARM_ELEMENTAL_GEOMETRY_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
