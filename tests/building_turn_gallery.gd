extends "res://tests/building_turns.gd"
## Native Vulkan evidence on an isolated Windows desktop. The fixed world
## camera and clock stay the same for both rotations of each real building.

func _snap(name:String)->void:
 for i in 7:await process_frame
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 check(frame!=null and not frame.is_empty() and frame.save_webp(farm.save_dir.path_join(name+".webp"),true,.92)==OK,"save real rendered frame: "+name)

func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or DisplayServer.get_name()=="headless":
  push_error("Native test desktop and an empty, explicit test save are required.");quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.construction.data().levels.warehouse=3;farm.construction.data().levels.house=3
 farm.weather="sun";farm.minute=648
 await _load_scene()
 var e:CanvasLayer=game.building_editor
 _key(KEY_F9);check(e.active,"real F9")
 game.hud.root.hide();e.toolbar.hide()
 var lens:=Camera3D.new();game.add_child(lens)
 for id:String in ["warehouse","farmhouse"]:
  var center:Vector2=layout.sites[id].rect.get_center()
  var site:=Vector2.INF
  for zz in range(17,-24,-2):
   for xx in range(26,-20,-2):
    var at:Vector2=(Vector2(xx,zz)-center).snapped(Vector2.ONE*.5)
    if layout.check(id,at,game.residents,0).has("shift") and layout.check(id,at,game.residents,1).has("shift"):
     site=at;break
   if site.is_finite():break
  check(site.is_finite(),"clear site for both orientations "+id)
  if not site.is_finite():continue
  e._select(id);e._move_to(site);_key(KEY_ENTER)
  check(layout.horizontal(id).is_equal_approx(site),"placed via real F9 editor "+id)
  var target:=Vector3((center+site).x,0,(center+site).y)
  target.y=game.world.walk_height_at(target.x,target.z)+1.55
  lens.projection=Camera3D.PROJECTION_ORTHOGONAL;lens.size=8.4
  lens.look_at_from_position(target+Vector3(7.9,6.8,10.1),target,Vector3.UP);lens.make_current()
  var locked:=lens.global_transform
  await _snap(id+"-0")
  _key(KEY_R);_key(KEY_ENTER)
  check(layout.turns(id)==1 and lens.global_transform==locked,"real quarter-turn without camera drift "+id)
  await _snap(id+"-90")
 print("BUILDING TURN GALLERY checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
