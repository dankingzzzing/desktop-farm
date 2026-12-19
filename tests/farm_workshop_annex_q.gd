extends SceneTree
## Focused annex envelope regression, on the shipping world and an isolated slot.
var tested:=0
var failed:=0

func _initialize() -> void:
 print("WORKSHOP_ANNEX_Q_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,note:String) -> void:
 tested+=1
 if not ok:
  failed+=1
  push_error(note)
 print("WORKSHOP_ANNEX_Q ",ok," ",note)

func box(parent:Node3D) -> AABB:
 var result:=AABB()
 var first:=true
 for part:MeshInstance3D in parent.find_children("*","MeshInstance3D",true,false):
  var mesh_bounds: AABB=parent.global_transform.affine_inverse()*part.global_transform*part.get_aabb()
  result=mesh_bounds if first else result.merge(mesh_bounds)
  first=false
 return result

func run() -> void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not ("--save-dir="+slot in OS.get_cmdline_user_args()) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2)
  return
 farm.construction.data().levels.house=1
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game:=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var sites:Node3D=game.world.homestead
 var old_forge:Node3D=game.world.forge_workshop
 var old_blocks:Array=old_forge.solid_rects(.22)
 var variants:Node3D=sites.sites.house.variants
 check(variants.find_child("QCoveredWorkPorch",true,false)==null and variants.find_child("WorkshopAnnex",true,false)==null,"house I stays an ordinary home with untouched forge access")
 var pick:Vector3=sites.point("house")
 var cash:int=farm.coins
 farm.construction.data().levels.house=2
 sites.refresh()
 var porch:=variants.find_child("FrontCanopy",true,false) as Node3D
 var addon:=variants.find_child("QCoveredWorkPorch",true,false) as MeshInstance3D
 check(is_instance_valid(porch) and is_instance_valid(addon) and variants.find_child("WorkshopAnnex",true,false)==null,"grade II dresses only the existing covered porch")
 if is_instance_valid(addon):
  var furniture:=addon.get_aabb()
  check(furniture.end.x<-.20 and furniture.position.x>=-1.49,"tools stay on outer post, away from the cleared doorway")
  check(addon.mesh.get_surface_count()==1,"porch details have one material batch")
 farm.construction.data().levels.house=3
 sites.refresh()
 var annex:=variants.find_child("WorkshopAnnex",true,false) as Node3D
 check(is_instance_valid(annex),"grade III dedicated production annex")
 if is_instance_valid(annex):
  var limits:=box(annex)
  check(annex.position.is_equal_approx(game.world.ground_position(sites.HOUSE_WING)) and limits.position.x>=-.675 and limits.position.z>=-1.06 and limits.end.x<=.675 and limits.end.z<=1.06 and limits.end.y<=2.35,"new exterior keeps authored 1.32 × 2.12m envelope, with tiny fold rounding: "+str(limits))
  check(annex.find_children("*","CollisionObject3D",true,false).is_empty(),"no new collision bodies or equipment interactions")
  var bench:=annex.get_node_or_null("QAnnexWorkbench") as MeshInstance3D
  check(is_instance_valid(bench) and bench.mesh.get_surface_count()==4,"published CC0 low-cost workbench reuses original adapter")
  var footprint:=Rect2(sites.HOUSE_WING-Vector2(.61,.97),Vector2(1.22,1.94))
  var blocks:=0
  for info:Dictionary in sites.sites.house.blockers:
   if info.rect.is_equal_approx(footprint) and is_equal_approx(info.top_y,annex.position.y+2.34):blocks+=1
  check(blocks==1,"single original annex walking blocker, unchanged height")
  var roof:=annex.get_node_or_null("QWorkshopBuiltRoof") as MeshInstance3D
  var distinct:=roof.get_aabb().size.y>.27 and roof.mesh.get_surface_count()==1 if is_instance_valid(roof) else false
  check(distinct,"true raised curved roof silhouette, drawn with one surface")
 check(sites.point("house")==pick and game.world.forge_workshop==old_forge and old_forge.solid_rects(.22)==old_blocks and farm.coins==cash,"entry anchor, cash and independent forge stay unchanged for all art states")
 print("WORKSHOP_ANNEX_Q_RESULT ",tested-failed,"/",tested)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failed>0))
