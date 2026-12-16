extends "res://tests/farm_immersion_integration.gd"

# Original launcher: --script res://tests/ranch_roundtrip.gd -- --test --save-dir=<fresh dir>
# Viewport events, scripted look and movement axes. No teleport between waypoints.
const Layout=preload("res://scripts/ranch_layout.gd")

func _dashboard() -> bool:
 return hud.dashboard.is_visible_in_tree() and not hud.navigation_open() and not hud.modal_open() and not hud._modal_backdrop.visible

func _switches(size: Vector2i) -> void:
 root.size=size
 await settle()
 tap(KEY_F3)
 await settle(2)
 click(hud.view_toggle)
 await settle(1)
 click(hud.management_toggle)
 await settle(1)
 check(hud.management_scroll.is_visible_in_tree() and not hud.view_strip.visible,"ledger replaces camera choices: "+str(size))
 tap(KEY_F8)
 await settle(12)
 check(game.desktop_mode and root.transparent_bg and _dashboard(),"desktop drops in-flight ledger: "+str(size))
 if hud.navigation_open():tap(KEY_ESCAPE)
 click(hud.management_toggle)
 await settle(12)
 var move: Button=hud.management.get_node("OpenBuildingEditor")
 if not check(bounds(hud.management_scroll).encloses(bounds(move)),"desktop action visible without scrolling"):return
 click(move)
 await settle(6)
 var editor: CanvasLayer=game.building_editor
 if not check(editor.active and editor.toolbar.is_visible_in_tree() and not hud.root.visible and not game.desktop_mode and farm.paused,"one editor, no hidden desktop input"):return
 tap(KEY_F9)
 await settle(12)
 check(not editor.active and game.desktop_mode and _dashboard() and not farm.paused and root.transparent_bg,"close editor back to clean desktop")
 tap(KEY_F7)
 await settle(12)
 check(field.active and mobile_again() and not game.desktop_mode and not root.transparent_bg and _dashboard(),"desktop back to field")
 if DisplayServer.get_name()!="headless":
  check(root.size==size,"original window dimensions after desktop and editor: "+str(root.size))
 check(bounds(hud.root).encloses(bounds(hud.management_toggle)) and not bounds(hud.management_toggle).intersects(bounds(hud.view_toggle)),"restored menu bounds")

func _walk(to: Vector2) -> bool:
 var start:=Vector2(field.position.x,field.position.z)
 var heading: Vector2=start.direction_to(to)
 aim(field.position+Vector3(heading.x,field.first_person.EYE_HEIGHT-.15,heading.y))
 for i in 280:
  var at:=Vector2(field.position.x,field.position.z)
  if (to-at).dot(heading)<=.15:break
  field.step(Vector2(0,1),1./60.)
 for i in 9:field.step(Vector2.ZERO,1./60.)
 var stop:=Vector2(field.position.x,field.position.z)
 return check(stop.distance_to(to)<.07 and field.first_person.active and not field.airborne,"walk from %s to %s; reached %s"%[start,to,stop])

func _prop_clearance() -> void:
 # There should be a visible crate and barrel, not just an empty collision-free lane.
 var found: Array[String]=[]
 var verge:=Rect2(8.2,-4.95,2.25,1.45)
 for p in game.world.get_children():
  if not p is Node3D or not p.is_visible_in_tree() or not verge.has_point(Vector2(p.position.x,p.position.z)):continue
  var asset: String=p.get_meta("source_asset","")
  if asset not in ["ranch_barrel","farm_crate"]:continue
  var box: AABB=game.world._geometry_bounds(p)
  var centre:=Vector2(box.get_center().x,box.get_center().z)
  var obstacles: Array=field._ground_obstacles(centre)
  check(obstacles.any(func(row):return row.rect.has_point(centre) and row.height>field.STEP_HEIGHT),"solid verge prop: "+asset)
  found.append(asset)
 check(found.size()==2 and "farm_crate" in found and "ranch_barrel" in found,"both working props survive kitchen clearance")

func _arrival() -> void:
 _prop_clearance()
 var editor: CanvasLayer=game.building_editor
 var gate: Dictionary=game.world.gates.entries.filter(func(g):return g.zone=="farm")[0]
 var original: Vector3=gate.centre
 tap(KEY_F9)
 editor._locate(editor.layout.sites.keys().find("farm")+1)
 tap(KEY_D)
 tap(KEY_ENTER)
 tap(KEY_F9)
 await settle()
 if not check(_dashboard() and field.active and not editor.active and is_equal_approx(gate.centre.x,original.x+.5),"returned from a committed garden move"):return
 tap(KEY_C)
 if not check(field.first_person.active and Vector2(field.position.x,field.position.z).is_equal_approx(field.SPAWN),"start at the real farm entrance"):return
 for point in [Layout.CROSS_ROAD[2],Layout.CROSS_ROAD[-1],Vector2(Layout.GARDEN_ROAD[0].x,gate.centre.z)]:
  if not _walk(point):return
 aim(gate.centre)
 check(field._interactable.get("kind")=="gate" and field.prompt.is_visible_in_tree(),"actual shifted gate, not an old target")
 tap(KEY_E)
 check(farm.gates.get("farm",false),"E opens garden from the lane")
 var plans: Vector3=game.world.homestead.point("warehouse")
 var aisle:=Vector2(plans.x+.56,-5.12)
 # Walk both the marked crossing and the old snag line beside the supply piles.
 var lane: float=Layout.GARDEN_ROAD[0].x
 for point in [Vector2(lane,-8.45),Vector2(lane,-5.55),Vector2(aisle.x,-5.55),aisle,Vector2(lane,aisle.y),aisle]:
  if not _walk(point):return
 aim(plans+Vector3.UP*.42)
 if not check(field._interactable.get("id")=="warehouse" and field._interactable.get("kind")=="construction","look at warehouse plans from the aisle"):return
 tap(KEY_E)
 await settle()
 check(hud.buildings.panel.is_visible_in_tree() and hud.buildings.selected=="warehouse" and not hud.dashboard.is_visible_in_tree() and mobile_again(),"plans open the matching worksite and release pointer")
 tap(KEY_ESCAPE)
 tap(KEY_C)
 check(field.first_person.active and _dashboard(),"return to the same aisle without a stray menu")
 for id in ["wood","stone"]:
  var source: Vector3=game.world.homestead.point(id)
  if not _walk(Vector2(source.x,aisle.y)):return
  aim(source+Vector3.UP*.25)
  check(field._interactable.get("id")==id and field.prompt.is_visible_in_tree(),"distinct material target: "+id)
  tap(KEY_E)
  check(field.resource_work._source==id,"start gathering: "+id)
  tap(KEY_ESCAPE)
  check(not field.resource_work.active() and mobile_again(),"cancel gathering without leaving a work overlay")
  tap(KEY_C)
 check(game.world.apiary.hives.size()==2,"both working hives are present")
 for hive in game.world.apiary.hives:
  var front: Vector3=hive.global_position+hive.global_basis.z*.42
  if not _walk(Vector2(front.x,aisle.y)):return
  aim(front+Vector3.UP*.51)
  check(field._interactable.get("kind")=="hive" and field._interactable.get("id")==hive.get_meta("apiary_index"),"distinct hive from the lane: "+str(hive.name))
 tap(KEY_ESCAPE)
 check(mobile_again() and _dashboard(),"end in third person with clean HUD")

func run() -> void:
 farm=root.get_node("Farm")
 var dir: String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or not OS.get_cmdline_user_args().has("--save-dir="+dir) or not DirAccess.dir_exists_absolute(dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():
  push_error("Use --test and a fresh absolute --save-dir.")
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 farm.muted=true
 if change_scene_to_file("res://scenes/main.tscn")!=OK:
  quit(3)
  return
 await scene_changed
 game=current_scene
 for i in 60:
  if game._world_ready:break
  await process_frame
 if not game._world_ready:
  push_error("Farm initialization incomplete.")
  quit(4)
  return
 hud=game.hud
 camera=game.world.camera
 field=game.field_control
 for size in [Vector2i(900,600),Vector2i(1440,900)]:await _switches(size)
 await _arrival()
 print("RANCH_ROUNDTRIP ",checks-failures,"/",checks)
 quit(int(failures>0))
