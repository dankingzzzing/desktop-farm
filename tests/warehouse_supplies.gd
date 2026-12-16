extends SceneTree

var game: Node3D
var field: Node3D
var sites: Node3D
var farm: Node
var checks:=0
var errors:=0

func _initialize() -> void:
 create_timer(105.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(value: bool,label: String) -> void:
 checks+=1
 if not value:
  errors+=1
  push_error(label)

func walk_lane(shift: Vector3) -> void:
 var start:=Vector2(10.32+shift.x,-5.12+shift.z)
 field.position=Vector3(start.x,field.floor_height(start),start.y)
 field.velocity=Vector2.ZERO
 field.airborne=false
 for step in 60:field._move_on_foot(Vector2(.056,0.),1./60.)
 check(field.position.x>start.x+3.34,"clear lane by the packing desk: "+str(field.position))

func inspect(id: String,shift: Vector3) -> void:
 var source: Dictionary=farm.construction.GATHER_NODES[id]
 var p: Vector3=sites.point(id)
 var center:=Vector2(p.x,p.z)
 var row: Dictionary=sites.gather_sites[id]
 var block: Array=sites.obstacles.filter(func(b):return b.rect.has_point(center))
 check(p.is_equal_approx(game.world.ground_position(source.point)+shift),"placed once "+id)
 check(block.size()==1 and is_equal_approx(block[0].top_y,p.y+row.loaded),"solid matches load "+id+" "+str(block))
 check(game.world.buildings.clearance_rects().any(func(r):return r.has_point(center)),"reserve "+id)
 check(sites.hit(p+Vector3.UP*3.,Vector3.DOWN).get("id")==id,"overhead pick "+id)
 var target:=center+Vector2(0,-.88)
 field.position=Vector3(target.x,field.floor_height(target),target.y)
 check(field._clear(target,target+Vector2.RIGHT*1.3),"can stand at "+id)
 field._face(p)
 check(field._nearest_interaction().get("id")==id,"E prompt "+id+" "+str(field._nearest_interaction()))
 field.interact()
 check(field.resource_work._source==id,"E starts "+id)
 field.resource_work.cancel()
 var eye=field.first_person
 game._camera_yaw=180.
 eye.toggle()
 # Aim at the visible stack, not the old 0.70 m camera's fixed 20° ray.
 var height: float=field.global_position.y+eye.EYE_HEIGHT-(p.y+row.loaded*.5)
 eye.pitch=rad_to_deg(atan2(height,target.distance_to(center)))
 eye.sync_camera()
 field._update_prompt()
 check(eye.active and eye.target.find().get("id")==id,"eye-height centre ray "+id+" "+str(eye.target.find()))
 eye.leave()

func batch(part: MeshInstance3D,limit: int) -> void:
 var vertices:=part.mesh.get_faces()
 var collapsed:=0
 for j in range(0,vertices.size(),3):
  var a:=vertices[j]
  if (vertices[j+1]-a).cross(vertices[j+2]-a).length_squared()<1e-16:collapsed+=1
 print("DISPATCH ",part.name," tris=",vertices.size()/3," collapsed=",collapsed," box=",part.get_aabb())
 check(collapsed==0 and vertices.size()>0,"solid faces "+str(part.name))
 check(part.mesh.get_surface_count()==1 and vertices.size()<=limit*3,"single affordable batch "+str(part.name))

func apron(depot: Node3D) -> void:
 var slab:=depot.get_node("ShippingSlab") as MeshInstance3D
 batch(slab,2200)
 var box:=slab.get_aabb()
 var outside:=0
 var center:=depot.global_position
 var block: Dictionary=sites.sites.warehouse.blockers[0]
 check(block.rect.size.is_equal_approx(Vector2(1.20,.72)) and box.size.x<=2.221 and box.size.z<=1.551,"unchanged apron and cargo envelope")
 for vertex in slab.mesh.get_faces():
  var point: Vector3=center+vertex
  if vertex.y>.1111 and (not block.rect.has_point(Vector2(point.x,point.z)) or point.y>block.top_y):outside+=1
 check(outside==0,"all high cargo inside the existing walk blocker")
 var lifted:=0
 for x in range(-5,6):
  for z in range(-4,5):
   var p:=Vector2(center.x+x*.22,center.z+z*.19)
   if field.floor_height(p)<center.y+box.position.y:lifted+=1
 check(lifted==0,"the pad meets the slope")
 check(sites.hit(center+Vector3.UP*3.,Vector3.DOWN).is_empty(),"cargo does not create an interaction")

func photo(label: String,size: float,yaw: float,pitch: float,target: Vector3) -> void:
 if not "--captures" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
 if field.active:game.toggle_field_mode()
 game.hud.root.hide()
 game._camera_target=target
 game._camera_size=size
 game._camera_yaw=yaw
 game._camera_pitch=pitch
 game._pan=Vector3.ZERO
 game._update_camera()
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 if frame.get_width()>1440:frame.resize(1440,roundi(1440.*frame.get_height()/frame.get_width()),Image.INTERPOLATE_LANCZOS)
 check(frame.save_png(farm.save_dir.path_join(label+".png"))==OK,"write "+label)
 game.hud.root.show()

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 print("SUPPLIES_PID ",OS.get_process_id())
 farm.new_farm(false)
 farm.minute=955.
 farm.weather="sun"
 farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control
 sites=game.world.homestead
 if not field.active:game.toggle_field_mode()
 var layout=game.world.buildings
 var original: Dictionary={}
 for id in sites.gather_sites:
  original[id]=sites.point(id)
  var meshes: Array=sites.gather_sites[id].node.find_children("*","MeshInstance3D",true,false)
  var count:=0
  var bad:=0
  for mesh in meshes:
   check(mesh.mesh.get_surface_count()==1,"one surface per part: "+id)
   var arrays: Array=mesh.mesh.surface_get_arrays(0)
   var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
   for i in range(0,indices.size(),3):
    var a:=vertices[indices[i]]
    if (vertices[indices[i+1]]-a).cross(vertices[indices[i+2]]-a).length_squared()<1e-16:bad+=1
    count+=1
  print("YARD ",id," n=",meshes.size()," tris=",count," collapsed=",bad," point=",original[id])
  check(bad==0 and meshes.size()==2,"no collapsed loads or duplicate geometry "+id)
 var depot: Node3D=sites.sites.warehouse.variants.get_node("OpenStockyard")
 var center:=depot.global_position
 apron(depot)
 await photo("first_dispatch",3.03,15.,27.,center+Vector3.UP*.35)
 await photo("open_yard",7.2,-14.,39.,center+Vector3(0,.41,1.45))
 if not field.active:game.toggle_field_mode()
 walk_lane(Vector3.ZERO)
 for id in ["wood","stone"]:
  inspect(id,Vector3.ZERO)
  var point:=Vector2(original[id].x,-3.1)
  field.position=Vector3(point.x,field.floor_height(point),point.y)
  field._face(original[id])
  check(field._nearest_interaction().get("kind")!="material","no prompt across the garden fence "+id)
  field.resource_work.start(id)
  check(not field.resource_work.active(),"cannot collect through fence "+id)
  field.resource_work.cancel()
 var build=farm.construction
 var levels: Dictionary=build.data().levels
 levels.warehouse=1
 sites.refresh()
 var stations: Node3D=sites.workstations
 var bench: Node3D=stations.models.packing
 var desk:=bench.global_position
 batch(bench.get_node("PackingBench"),1300)
 batch(stations.loading_rack.get_node("WrappingShelf"),540)
 var banner: MeshInstance3D=sites.sites.warehouse.variants.get_node("DispatchBay/FreightPennants")
 check(banner.get_aabb().position.x>1.5,"only the free side of the doorway carries a banner")
 check(not stations.loading_rack.visible and not stations.reserve_stock.visible,"empty first grade")
 check(sites.hit(desk+Vector3(-.277,2.,0),Vector3.DOWN).get("id")=="packing","scale opens packing")
 await photo("new_store",5.8,12.,24.,center+Vector3(0,1.25,1.49))
 await photo("bench",2.32,18.,32.,sites.point("packing")+Vector3(0,.54,.11))
 if not field.active:game.toggle_field_mode()
 levels.warehouse=2
 sites.refresh()
 check(stations.loading_rack.is_visible_in_tree() and not stations.reserve_stock.visible,"rack appears without fake goods")
 farm.lots.add("carrot",1)
 check(build.operations.store_goods("carrot",1),"reserve a real carrot")
 sites.refresh()
 check(stations.reserve_stock.is_visible_in_tree(),"reserved goods enter crate")
 levels.warehouse=3
 levels.fields=3
 sites.refresh()
 field.refresh_homestead_bounds()
 walk_lane(Vector3.ZERO)
 for id in ["wood","stone"]:inspect(id,Vector3.ZERO)
 var mid: Vector3=(original.wood+original.stone)*.5
 await photo("yard",8.45,12.,40.,mid+Vector3(.15,.9,-2.56))
 await photo("loads",4.2,-12.,48.,mid+Vector3(0,.38,-.52))
 if not field.active:game.toggle_field_mode()
 var delta:=Vector2.INF
 for x in range(-24,33,2):
  for z in range(-26,29,2):
   if layout.check("warehouse",Vector2(x,z),game.residents).has("shift"):
    delta=Vector2(x,z)
    break
  if delta.is_finite():break
 check(delta.is_finite() and layout.commit("warehouse",delta,game).has("shift"),"F9 move")
 var shift: Vector3=layout.displacement("warehouse")
 print("YARD SHIFT ",shift)
 check(bench.global_position.is_equal_approx(desk+shift) and stations.reserve_stock.is_visible_in_tree(),"F9 bench with cargo")
 check(sites.hit(desk+shift+Vector3.UP*2.,Vector3.DOWN).get("id")=="packing","moved scale remains usable")
 check(build.operations.store_goods("carrot",-1),"release goods")
 sites.refresh()
 check(not stations.reserve_stock.visible,"empty crate after release")
 walk_lane(shift)
 for id in ["wood","stone"]:
  inspect(id,shift)
  check(sites.hit(original[id]+Vector3.UP*3.,Vector3.DOWN).get("kind")!="material","no stale pick "+id)
  check(not sites.obstacles.any(func(b):return b.rect.has_point(Vector2(original[id].x,original[id].z))),"no ghost block "+id)
  check(build.finish_gather(id,1),"accept load "+id)
  sites.refresh()
  check(not sites.gather_sites[id].stock.visible and sites.gather_sites[id].node.visible,"keep empty support "+id)
 for id in ["grove_wood","bank_stone"]:
  check(sites.point(id)==original[id] and build.ready_in(id)==0.,"remote unaffected "+id)
 check(farm.save_game() and farm.load_game(false) and build.ready_in("wood")>0. and build.ready_in("stone")>0.,"cooldown roundtrip")
 check(layout.commit("warehouse",Vector2.ZERO,game).has("shift"),"return home")
 for id in ["wood","stone"]:
  build.data().ready_at[id]=0.
  sites.refresh()
  check(sites.point(id)==original[id] and sites.gather_sites[id].stock.visible,"restock at home "+id)
 game.queue_free()
 await process_frame
 await create_timer(.15).timeout
 print("WAREHOUSE_SUPPLIES ",checks-errors,"/",checks)
 quit(int(errors>0))
