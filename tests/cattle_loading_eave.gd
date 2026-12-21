extends "res://tests/farm_building_q_visual.gd"
## Native same-lens cattle shell comparison through the real construction drawer.
func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=flags.has("--building-tier-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 farm.new_farm(false);farm.coins=5000;farm.minute=670.;farm.weather="sun";farm.weather_mode="sun"
 farm.campaign.state().chapter=2;farm.construction.operations.grant_materials(500,500)
 if not farm.save_game():quit(4);return
 root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 var deadline:=Time.get_ticks_msec()+47000
 while not game._world_ready and Time.get_ticks_msec()<deadline:await process_frame
 if not game._world_ready:quit(5);return
 hud=game.hud;garden=game.world.garden
 if game.field_control.active:game.toggle_field_mode()
 game.set_process(false);_sites=game.world.homestead
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;lens.near=.05;game.add_child(lens)
 var shell:Node3D=game.world.shelter_nodes.cattle
 var before:Transform3D=shell.global_transform
 var anchor:Vector2=Layout.SHELTERS.cattle.position
 var slots:Array=Layout.REST_SLOTS.cattle.duplicate(true)
 var walls:Array=Layout.SHELTERS.cattle.blocked.duplicate(true)
 for tier in range(1,4):
  for id:String in ["fields","house","warehouse","barns","coop"]:
   if id=="fields" and tier>2:continue
   if not await build(id,tier):quit(1);return
  var art:Node3D=_sites.upgrade_model("cattle").get_node("QExterior_cattle")
  check(art.global_position.is_equal_approx(shell.global_position) and before==shell.global_transform,"surveyed shell unchanged")
  check(art.get_child_count()==tier and art.find_children("*","CollisionObject3D",true,false).is_empty(),"tiers add visuals, no blocking bodies")
  check(slots.size()==6 and slots==Layout.REST_SLOTS.cattle and walls==Layout.SHELTERS.cattle.blocked and Layout.HABITAT_CAPACITY.cattle==6,"six original sleep spaces and their blocking boundaries")
  var hood:=art.get_node_or_null("SoftCanopy") as MeshInstance3D
  check((hood!=null)==(tier>=2),"only earned tier has loading eave")
  if hood:
   var b:=hood.get_aabb()
   print("CATTLE_EAVE_AABB ",b," triangles ",hood.mesh.get_faces().size()/3)
   check(hood.mesh.get_surface_count()==1 and b.position.x>=-2.705 and b.end.x<=2.705 and b.end.z<=4.77 and b.position.y>1.72,"one batch, surveyed enclosure and head clearance")
   if not flags.has("--historical-baseline"):
    check(b.size.z>=1.05 and b.size.x>=4.8 and b.size.y>=.95,"deep structural loading front, not a narrow colored lip")
    check(hood.mesh.get_faces().size()/3<=1600,"tier II triangle budget")
   _sites.trades.set_cutaway("cattle",true)
   check(not hood.visible,"roof removed while inspecting animal")
   _sites.trades.set_cutaway("cattle",false)
   check(hood.visible,"roof restored")
  if photos:
   hud.hide()
   for view:String in ["front","workface"]:
    if view=="front":_rig(anchor,Vector3(2.7,4.65,8.62),Vector3(0,1.55,2.55),5.85,view)
    else:_rig(anchor,Vector3(-2.60,2.21,7.83),Vector3(0,2.24,4.11),3.1,view)
    await settle(8)
    var im:=await shoot_frame()
    var dest:=OS.get_environment("FARM_QA_IMAGE_DIR")
    check(valid_frame(im) and dest.is_absolute_path() and im.save_webp(dest.path_join("cattle-t%d-%s.webp"%[tier,view]),false,.92)==OK,"native geometry image "+view+str(tier))
   hud.show()
 check(farm.load_game(false,false) and farm.construction.level("barns")==3,"actual purchase persists")
 main_view.make_current()
 print("CATTLE_LOADING_RESULT ",checks-failures,"/",checks," PID ",OS.get_process_id())
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
