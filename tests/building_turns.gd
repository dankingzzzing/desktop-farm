extends "res://tests/building_moves.gd"
## Uses real farm scene, F9/R/Enter and actual file persistence in a disposable test slot.

func _destination(id:String,q:int)->Vector2:
 var center:Vector2=layout.sites[id].rect.get_center()
 for world_z in range(21,-27,-2):
  for world_x in range(36,-27,-2):
   var d:Vector2=(Vector2(world_x,world_z)-center).snapped(Vector2.ONE*.5)
   if layout.check(id,d,game.residents,q).has("shift"):return d
 return Vector2.INF

func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Pass --test and an empty --save-dir.");quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 # No orientations in legacy data, including if a malformed field is encountered.
 farm.progress_data["building_turns"]={"warehouse":"east","poultry":1}
 farm.construction.data().levels.warehouse=3
 farm.construction.data().levels.house=3
 await _load_scene()
 var e:CanvasLayer=game.building_editor
 _key(KEY_F9)
 check(e.active and farm.paused,"F9 opens real editor")
 check(layout.turns("farmhouse")==0 and layout.turns("warehouse")==0 and layout.turns("poultry")==0,"invalid and missing old orientations do not rotate live buildings")
 e._select("farm")
 check(e.turn_button.disabled,"fields intentionally stay aligned to crops/irrigation")
 _key(KEY_R)
 check(not e._dirty() and layout.check("farm",Vector2.ZERO,null,1).has("error"),"unsupported rotation never changes work-grid pose")
 var snapshots:Dictionary={}
 for id:String in ["warehouse","farmhouse"]:
  var node:Node3D=game.world.get_node("Farmhouse" if id=="farmhouse" else "FarmWarehouse")
  var marker:Node3D=game.world.homestead.sites["house" if id=="farmhouse" else "warehouse"].marker
  var base:Transform3D=node.global_transform
  var mark:Vector3=marker.global_position
  var built:Node3D=game.world.homestead.upgrade_model(id)
  var fit:Node3D=built.get_child(0)
  var fitted_at:Vector3=fit.global_position
  e._select(id)
  check(not e.turn_button.disabled and e.candidate_turn==0,"eligible selected building exposes turn action: "+id)
  for step in range(1,5):
   _key(KEY_R)
   check(e.candidate_turn==step%4,"R cycles real four cardinals "+id+" "+str(step))
  _key(KEY_R)
  _key(KEY_ESCAPE)
  check(e.active and e.ghost==null and layout.turns(id)==0,"Escape cancels a rotation without leaving editor: "+id)
  _key(KEY_R)
  var target:=_destination(id,1)
  check(target.is_finite(),"actual buildable rotated land exists: "+id)
  if not target.is_finite():continue
  e._move_to(target)
  var ok:Dictionary=e.placement
  if not ok.has("shift"):push_error("no destination: "+str(ok));continue
  check(not e.apply_button.disabled,"placement button becomes usable at valid destination: "+id)
  var tx:Transform3D=layout.pose(id,ok.shift,1)
  check(e.ghost.transform.is_equal_approx(tx),"ghost uses actual committed pose: "+id)
  var previous:Dictionary=farm.progress_data.building_turns.duplicate(true)
  var slot:String=farm.save_dir
  farm.save_dir=slot.path_join("deliberately-missing/child")
  _key(KEY_ENTER)
  check(layout.turns(id)==0 and farm.progress_data.building_turns==previous and node.global_transform.is_equal_approx(base),"write failure fully rolls pose back: "+id)
  farm.save_dir=slot
  _key(KEY_R);e._move_to(target);_key(KEY_ENTER)
  check(layout.turns(id)==1 and node.global_transform.is_equal_approx(tx*base),"R/Enter rotates the actual building mesh and moves it: "+id)
  check(marker.global_position.is_equal_approx(tx*mark),"construction point rotates around same pivot: "+id)
  var after_fit:Node3D=game.world.homestead.upgrade_model(id).get_child(0)
  check(after_fit.global_position.is_equal_approx(tx*fitted_at),"real upgrade fittings rotate: "+id)
  var source:Rect2=layout.sites[id].footprint
  var dest:Rect2=layout.footprint(id)
  check(dest.size.is_equal_approx(Vector2(source.size.y,source.size.x)) and not layout.yard_space(dest.get_center(),.2,true).is_empty(),"road planner protects new rotated footprint: "+id)
  var bounds:AABB=game.world._geometry_bounds(node)
  var mid:=Vector2(bounds.get_center().x,bounds.get_center().z)
  var found:=false
  for solid:Dictionary in game.field_control.solids:
   if Rect2(solid.rect).has_point(mid):found=true;break
  check(found,"collision at the visible building: "+id)
  var denial:Vector2=Layout.POND_CENTRE-layout.sites[id].rect.get_center()
  check(layout.commit(id,denial,game,3).has("error") and node.global_transform.is_equal_approx(tx*base),"rotated lake placement cannot overwrite the last safe pose: "+id)
  if id=="farmhouse":
   var door:Node3D=game.world.homestead.farmhouse_door
   door.sync()
   check(door.is_visible_in_tree() and door.point().is_equal_approx(node.to_global(door.PICK)) and door.approach(door.landing()),"first-person handle, doorstep and return point match the rotated entrance")
   game.field_control.position=door.landing()
   var interaction:Dictionary=game.world.homestead.interaction("farmhouse_entry")
   check(interaction.get("id")=="farmhouse_entry" and interaction.half.x<interaction.half.z,"real door interaction and oriented pick volume")
  else:
   var world_ops:Node3D=game.world.homestead.workstations
   var station:Dictionary=world_ops.interaction("packing")
   check(not station.is_empty() and is_equal_approx(station.half.z,world_ops.STATIONS.packing.half.x),"packing desk pick box rotates along with actual station")
  snapshots[id]=node.global_transform
 _key(KEY_F9)
 check(not e.active and game.field_control.active,"F9 returns field control")
 check(farm.load_game(false),"save actually decodes before rebuilding")
 await _load_scene()
 for id:String in snapshots:
  var node:Node3D=game.world.get_node("Farmhouse" if id=="farmhouse" else "FarmWarehouse")
  check(layout.turns(id)==1 and node.global_transform.is_equal_approx(snapshots[id]),"same committed transform after file load and fresh scene "+id)
 print("BUILDING TURNS checks=",checks," failures=",failures)
 await create_timer(.3).timeout
 quit(0 if failures==0 else 1)
