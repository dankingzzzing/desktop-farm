extends SceneTree
# --script res://tests/grass_spatial_lod.gd -- --test --save-dir=<empty directory>
var checks:=0
var failed:=0

func _initialize() -> void:
 print("GRASS_LOD_PID ",OS.get_process_id())
 create_timer(110.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:return
 failed+=1
 push_error(label)

func triangles(m: Mesh) -> int:
 var arrays:=m.surface_get_arrays(0)
 return arrays[Mesh.ARRAY_INDEX].size()/3 if arrays[Mesh.ARRAY_INDEX]!=null else arrays[Mesh.ARRAY_VERTEX].size()/3

func render_pass() -> Vector2i:
 for i in 8:await RenderingServer.frame_post_draw
 return Vector2i(
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
  RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func compare_native(game: Node3D,land: Node3D,tiles: Array[Dictionary]) -> void:
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900)
 for i in 4:await process_frame
 game.set_view(4)
 var farm:Node=root.get_node("Farm")
 farm.paused=true
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game._update_camera()
 land._update_grass_mesh_detail()
 var exact:Array[Mesh]=[]
 var old:=1 if land._distant_grass else 0
 var tiers:=[0,0,0]
 for tile in tiles:tiers[tile.tier]+=1
 print("GRASS_TIER_DIAGNOSTIC ",tiers," previous=",old," camera=",land.camera.position," size=",land.camera.size)
 for tile in tiles:
  exact.append(tile.chunk.multimesh.mesh)
  tile.chunk.multimesh.mesh=tile.meshes[old]
 var before:=await render_pass()
 for i in tiles.size():tiles[i].chunk.multimesh.mesh=exact[i]
 var after:=await render_pass()
 print("GRASS_DRAW pixels=",root.get_texture().get_image().get_size()," calls=",before.x,"->",after.x," primitives=",before.y,"->",after.y)
 check(before.y>0 and after.y<before.y and after.x==before.x,"same camera sends fewer primitives without adding draws")

func run() -> void:
 var farm: Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var land:Node3D=game.world
 var cam:Camera3D=land.camera
 var tiles:Array[Dictionary]=land._grass_lod_tiles
 check(tiles.size()>=50,"real scene contains fine-grade farm and forest tiles")
 if tiles.is_empty():
  quit(3)
  return
 var keep:Array[Dictionary]=[]
 var ids:Dictionary={}
 for tile in tiles:
  var mm:MultiMesh=tile.chunk.multimesh
  var origin:Vector3=tile.center
  check(origin.is_finite() and tile.half.x<5.0 and tile.half.z<4.0,"spatially bounded grass tile")
  if not ids.has(tile.meshes[0]):
   ids[tile.meshes[0]]=true
   var a:Mesh=tile.meshes[0]
   var b:Mesh=tile.meshes[1]
   var c:Mesh=tile.meshes[2]
   check(triangles(a)>triangles(b) and triangles(b)>triangles(c),"ordered curvature detail")
   check(a.get_aabb().is_equal_approx(b.get_aabb()) and c.get_aabb().is_equal_approx(a.get_aabb()),"identical leaf tip/root envelope")
  keep.append({"n":mm.instance_count,"shown":mm.visible_instance_count,"tr":mm.get_instance_transform(mm.instance_count/2),"mat":tile.chunk.material_override})
 var one:Dictionary=tiles[tiles.size()/3]
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 cam.fov=63.
 cam.size=5.8
 var pose:=Basis.IDENTITY
 cam.global_transform=Transform3D(pose,Vector3(one.center)+Vector3(0.,1.2,2.))
 land._update_grass_mesh_detail()
 check(one.tier==0,"near tile keeps the fine mesh")
 cam.global_transform=Transform3D(pose,Vector3(one.center)+Vector3(0.,1.2,95.))
 land._update_grass_mesh_detail()
 check(one.tier==2 and one.chunk.multimesh.mesh==one.meshes[2],"far tile takes the silhouette mesh")
 var scale:float=land._grass_lod_scale
 var switch_depth:=maxf(24.,scale*.019/.62)
 var boundary:=Vector3(one.center)+Vector3(0.,1.2,switch_depth+float(one.half.z))
 cam.global_transform=Transform3D(pose,boundary+Vector3(0.,0.,1.))
 land._update_grass_mesh_detail()
 check(one.tier==2,"approaching holds far tier until lower boundary")
 cam.global_transform=Transform3D(pose,boundary-Vector3(0.,0.,1.))
 land._update_grass_mesh_detail()
 check(one.tier==1,"near side of hysteresis restores curved edges")
 cam.global_transform=Transform3D(pose,boundary+Vector3(0.,0.,1.))
 land._update_grass_mesh_detail()
 check(one.tier==1,"same path moving backward doesn't flicker")
 cam.global_transform=Transform3D(pose,boundary+Vector3(0.,0.,4.))
 land._update_grass_mesh_detail()
 check(one.tier==2,"crossing outer buffer simplifies again")
 for i in tiles.size():
  var mm:MultiMesh=tiles[i].chunk.multimesh
  check(mm.instance_count==keep[i].n and mm.visible_instance_count==keep[i].shown and mm.get_instance_transform(mm.instance_count/2).is_equal_approx(keep[i].tr) and tiles[i].chunk.material_override==keep[i].mat,"same visible count, original positions and material")
 game.toggle_desktop()
 land.tick(0.)
 var exact_ortho:=true
 for tile in tiles:
  if tile.tier!=(1 if land._distant_grass else 0):exact_ortho=false
 check(game.desktop_mode and cam.projection==Camera3D.PROJECTION_ORTHOGONAL and exact_ortho,"desktop keeps the original orthographic zoom LOD")
 game.toggle_desktop()
 land.tick(0.)
 check(not game.desktop_mode and cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"desktop exit restores perspective selection")
 if "--grass-render" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  await compare_native(game,land,tiles)
 print("GRASS_LOD ",checks-failed,"/",checks," tiles=",tiles.size())
 quit(int(failed>0))
