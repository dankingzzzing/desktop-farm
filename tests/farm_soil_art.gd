extends SceneTree
# Production placement and non-invasive crop contact checks.
const Art:=preload("res://scripts/farm_soil_art.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")
var checks:=0
var failed:=0

func _initialize() -> void:
 print("FARM_SOIL_ART_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String) -> void:
 checks+=1
 if not ok:
  failed+=1
  push_error(label)
 print("SOIL_ART ",ok," ",label)

func hit_height(mesh_arrays:Array,x:float,z:float) -> float:
 var verts:PackedVector3Array=mesh_arrays[Mesh.ARRAY_VERTEX]
 var idx:PackedInt32Array=mesh_arrays[Mesh.ARRAY_INDEX]
 var best:=-INF
 for i in range(0,idx.size(),3):
  var a:=verts[idx[i]]
  var b:=verts[idx[i+1]]
  var c:=verts[idx[i+2]]
  var hit:Variant=Geometry3D.ray_intersects_triangle(Vector3(x,1.,z),Vector3.DOWN,a,b,c)
  if hit!=null:best=maxf(best,hit.y)
 return best

func run() -> void:
 var farm:=root.get_node("Farm")
 var save:String=farm.save_dir
 if not farm.test_mode or not save.is_absolute_path() or save==OS.get_user_data_dir() or not ("--save-dir="+save in OS.get_cmdline_user_args()) or not DirAccess.get_files_at(save).is_empty() or not DirAccess.get_directories_at(save).is_empty():
  quit(2)
  return
 var mesh:=Art.mesh()
 if mesh==null:
  check(false,"terrain mesh initializes")
  quit(1)
  return
 var data:=mesh.surface_get_arrays(0)
 var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var norms:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var box:=mesh.get_aabb()
 check(mesh.get_surface_count()==1 and idx.size()/3.0<=3500 and verts.size()==norms.size(),"single shared surface below 3500 triangles: %d"%(idx.size()/3.0))
 var finite:=true
 var winding:=true
 for v in verts.size():finite=finite and verts[v].is_finite() and is_equal_approx(norms[v].length_squared(),1.)
 for t in range(0,idx.size(),3):
  var a:=idx[t];var b:=idx[t+1];var c:=idx[t+2]
  var face:Vector3=(verts[c]-verts[a]).cross(verts[b]-verts[a])
  if face.length_squared()>1e-11 and face.dot(norms[a]+norms[b]+norms[c])<=0.:winding=false
 check(finite and winding,"mesh normals finite, unit length and front-facing")
 check(absf(box.size.x-1.70)<.0001 and absf(box.size.z-1.80)<.0001,"J15 trimmed shoulder: 1.70 x 1.80 m local soil, original roots and scale")
 check(is_equal_approx(box.position.y,-.054) and box.end.y<=.118 and box.end.y>=.116,"original grade and overlapping buried contact skirt")
 var err:=0.
 var samples:=0
 for x in [-.70,-.53,-.465,-.39,-.27,-.135,0.,.14,.27,.39,.48,.53,.70]:
  for z in [-.77,-.58,-.36,-.1,0.,.21,.45,.71,.77]:
   err=maxf(err,absf(hit_height(data,x,z)-Art.surface_height(x,z)))
   samples+=1
 check(err<.0012,"at %d compatible root positions rendered soil differs by %.2f mm"%([samples,err*1000.]))
 check(hit_height(data,.844,.89)==-INF,"rounded edge really removes the outer corner")
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var garden:Node3D=game.world.garden
 var same:=true
 for i in Layout.MAX_PLOTS:
  var bed:MeshInstance3D=garden._soil_beds[i]
  var centre:Vector2=Layout.plot_center(i)
  var scale:Vector2=Layout.plot_scale(i)
  same=same and bed.mesh==mesh and bed.position.is_equal_approx(game.world.ground_position(centre)) and bed.scale.is_equal_approx(Vector3(scale.x,1,scale.y)) and is_equal_approx(bed.rotation.y,Layout.plot_yaw(i))
 check(same,"all production beds share the mesh but retain their original transforms")
 check(garden._soil_beds[0].visible and not garden._soil_beds[-1].visible,"prepared land separate from unobtained land")
 var mat:ShaderMaterial=garden.soil_materials[0]
 var neighbor:ShaderMaterial=garden.soil_materials[1]
 check(mat!=neighbor and mat.get_shader_parameter("bed_seed")!=neighbor.get_shader_parameter("bed_seed"),"independent natural material variation")
 farm.plots[0].crop=""
 garden.refresh()
 check(not mat.get_shader_parameter("prepared") and not mat.get_shader_parameter("planted"),"open empty bed reads as empty, not a locked preview")
 farm.coins=500
 farm.seeds=30
 check(farm.plant_plot(0,"carrot"),"existing planting still enters actual cultivation")
 garden.refresh()
 check(bool(mat.get_shader_parameter("planted")) and not mat.get_shader_parameter("prepared"),"material follows real rooted planting")
 farm.plots[0].moisture=18.
 garden.refresh()
 check(is_equal_approx(float(mat.get_shader_parameter("moisture")),.18),"actual dry state, no synthetic wet cue")
 check(farm.water_field(0)>0,"unchanged actual watering")
 garden.refresh()
 check(float(mat.get_shader_parameter("moisture"))>.9,"wet only after authoritative water state")
 var next:=0
 for i in Layout.STARTING_PLOTS:
  if not farm.construction.plot_open(i):next=i;break
 if next>0:
  garden.preview_soil(next+1)
  check(garden._soil_beds[next].visible and bool(garden.soil_materials[next].get_shader_parameter("prepared")) and not garden.beds[next].visible,"construction preview has soil only, not a crop or open field")
 check(is_equal_approx(garden.surface_height(.53,.51),Art.surface_height(.53,.51)),"the public crop and irrigation API uses the same surface")
 print("FARM_SOIL_ART_RESULT ",checks-failed,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(0 if failed==0 else 1)
