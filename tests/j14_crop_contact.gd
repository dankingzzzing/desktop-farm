extends SceneTree
const Catalog:=preload("res://scripts/crop_catalog.gd")
const Art:=preload("res://scripts/crop_meshes.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("J14_CONTACT_CHECK ",ok," ",label)

func _initialize()->void:
 print("J14_CONTACT_PID ",OS.get_process_id())
 create_timer(130.).timeout.connect(func():quit(90))
 call_deferred("run")

func old_geometry(args:Array)->void:
 var path:=""
 for arg:String in args:
  if arg.begins_with("--old-art="):path=arg.trim_prefix("--old-art=")
 if path.is_empty():return
 var original:=GDScript.new()
 original.source_code=FileAccess.get_file_as_string(path)
 if original.reload()!=OK:
  check(false,"exact pre-change source compiles")
  return
 var changed_normals:=0
 for crop:String in ["carrot","cabbage","pumpkin","wheat","strawberry"]:
  for stage in [1,2,3]:
   for near:bool in [false,true]:
    var previous:Array=original.call("build",crop,near,false,stage)
    var next:Array=Art.parts(crop,near,false,stage)
    var equal:bool=previous.size()==next.size()
    for i in mini(previous.size(),next.size()):
     var a:Dictionary=previous[i]
     var b:Dictionary=next[i]
     equal=equal and a.key==b.key and a.transform==b.transform and a.mesh.get_faces()==b.mesh.get_faces()
     var before:PackedVector3Array=a.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
     var after:PackedVector3Array=b.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
     if crop=="cabbage" and before!=after:changed_normals+=1
    check(equal,crop+" stage "+str(stage)+" detail "+str(near)+" exact triangle positions and transforms preserved")
 check(changed_normals>0,"continuous cabbage normals changed without moving any crop triangles")

func run()->void:
 var farm:=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 old_geometry(args)
 preload("res://tests/established_farm.gd").prepare(farm)
 var old_money:int=farm.coins
 var old_seeds:int=farm.seeds
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var garden:Node3D=game.world.garden
 var index:=4
 var plot:Dictionary=farm.plots[index]
 var original:=plot.duplicate(true)
 var center:=Layout.plot_center(index)
 for crop:String in Catalog.DATA:
  var growth:=.82
  plot.merge({"crop":crop,"progress":growth,"giant":false,"weeds":false,"pests":false,"weed_mask":0,"pest_mask":0,"variant":"plain","moisture":58.},true)
  garden.refresh()
  var mat:ShaderMaterial=garden.soil_materials[index]
  var points:Array[Transform3D]=garden._planting(index,crop,growth,false)
  var count:int=mat.get_shader_parameter("root_contact_count")
  check(count==(points.size() if points.size()<=9 else 0),crop+" render-space root count; dense drill excludes fragment samples")
  if count>0:
   var samples:PackedVector4Array=mat.get_shader_parameter("root_contacts")
   var exact:bool=samples.size()==9
   for i in count:
    var pos:Vector3=points[i].origin
    var uv:Vector2=(Vector2(pos.x,pos.z)-center).rotated(Layout.plot_yaw(index))/Layout.plot_scale(index)
    exact=exact and Vector2(samples[i].x,samples[i].y).is_equal_approx(uv) and samples[i].z>=.06 and samples[i].z<=.167
   check(exact,crop+" projected contact positions and bounded radius match actual roots")
  check(is_equal_approx(float(mat.get_shader_parameter("moisture")),.58),crop+" original soil wetness remains authoritative")
 plot.crop=""
 plot.progress=0.
 garden.refresh()
 check(garden.soil_materials[index].get_shader_parameter("root_contact_count")==0,"harvested bed contains no stale pockets")
 farm.plots[index]=original
 garden.refresh()
 check(farm.coins==old_money and farm.seeds==old_seeds,"visual-only updates do not change resources")
 print("J14_CONTACT_RESULT ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
