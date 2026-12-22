extends "res://tests/lapidary_j7_native_route.gd"
# Independent user-route verification; no production hooks or test-only teleports.
func _face(k:String,point:Vector3,stand:Vector2)->bool:
 if not checked(await aisle_walk(stand),"collision solver reaches "+k+" on foot"):return false
 await aim_world(point)
 return checked(str(field._interactable.get("kind",""))==k,"physical crosshair selects "+k+" not an adjacent index")

func _measured_top(point:Vector2)->float:
 # Actual rendered, broad, horizontal board triangles only, not a station constant.
 var hits:Array[float]=[]
 var origin:=bench.to_global(Vector3(point.x,1.5,point.y))
 for inst:MeshInstance3D in bench.find_children("*","MeshInstance3D",true,false):
  if inst.mesh==null or not inst.is_visible_in_tree() or str(inst.mesh.resource_name)!="HoneyOak":continue
  var bounds:=inst.global_transform*inst.get_aabb()
  if origin.x<bounds.position.x-.001 or origin.x>bounds.end.x+.001 or origin.z<bounds.position.z-.001 or origin.z>bounds.end.z+.001:continue
  var tr:=inst.global_transform
  var v:=inst.mesh.get_faces()
  for i in range(0,v.size(),3):
   var a:Vector3=tr*v[i];var b:Vector3=tr*v[i+1];var c:Vector3=tr*v[i+2]
   var norm:Vector3=(b-a).cross(c-a)
   if norm.length()<.12 or absf(norm.normalized().y)<.999 or absf(a.y-b.y)>.002:continue
   var hit:Variant=Geometry3D.ray_intersects_triangle(origin,Vector3.DOWN,a,b,c)
   if hit==null:continue
   var top:float=(hit as Vector3).y-bench.global_position.y
   if top>.64 and top<.98:hits.append(top)
 return hits.max() if not hits.is_empty() else -1.

func finish_it()->bool:
 if not checked(bench.large_hall,"expanded hall mounted for real user route"):return false
 for pt:Vector2 in [Vector2(-.41,.02),Vector2(.41,.02),Vector2(-1.50,-3.03),Vector2(1.50,-3.03)]:
  var height:=_measured_top(pt)
  print("J86_QA_BOARD ",pt," height_m=",height)
  if not checked(height>=.800-.0005 and height<=.850+.0005,"rendered worktop above finished deck at "+str(pt)):return false
 var held:=ledger();var funds:int=farm.coins
 if not await _face("lapidary_storage",bench.storage_entry_point(),Vector2(-2.39,-1.78)):return false
 key(KEY_E);await settle(4)
 var note:String=game.hud.toast_label.text
 print("J86_QA_STORAGE text=",note," expected_seed=",offered.seed," descendants=",expected_children," unchanged=",same_json(held,ledger()))
 if not checked(note==bench.storage_note() and note.contains(str(offered.seed)) and note.ends_with(str(expected_children)) and same_json(held,ledger()) and farm.coins==funds,"F opens real custody receipt with this exact seed + all children, no debit or mutation"):return false
 await record("j86-storage-player")
 if not await _appraise(false):return false
 return await super.finish_it()

func _appraise(certified:bool)->bool:
 if not await _face("lapidary_appraisal",bench.appraisal_entry_point(),Vector2(1.99,-1.78)):return false
 var funds:int=farm.coins;var before:=finish_view()
 key(KEY_E);await settle(7)
 var station:Node3D=bench.finishing
 if not checked(station.is_open() and station.viewing and station.lamp and root.get_camera_3d()==station.eye,"D opens inspection camera and actual backlight"):return false
 var sample:MeshInstance3D=station.piece
 var center:Vector3=sample.to_global(sample.get_aabb().get_center())
 var center_x:float=bench.to_local(center).x
 var dx:float=bench.to_local(bench.appraisal_entry_point()).x
 var cx:float=bench.to_local(bench.finish_entry_point()).x
 var cam:Camera3D=station.eye
 var screen:=cam.unproject_position(center)
 print("J86_QA_D stone_x=",center_x," actual_D=",dx," actual_C=",cx," camera_range_m=",cam.global_position.distance_to(center)," pixel=",screen)
 if not checked(absf(center_x-dx)+.15<absf(center_x-cx) and not cam.is_position_behind(center) and root.get_visible_rect().has_point(screen) and cam.global_position.distance_to(center)<1.6,"D physically displays the real cut piece locally, not at the polishing wheel"):return false
 var viewport_rect:=root.get_visible_rect()
 var rel:Vector2=(screen-viewport_rect.position)/viewport_rect.size
 var silhouette:=Rect2(rel,Vector2.ZERO)
 for v:Vector3 in sample.mesh.get_faces():
  var w:Vector3=sample.to_global(v)
  if cam.is_position_behind(w):return checked(false,"appraisal cut geometry remains in front of the lens")
  silhouette=silhouette.expand((cam.unproject_position(w)-viewport_rect.position)/viewport_rect.size)
 print("J86_QA_FRAMING logical_size=",viewport_rect.size," render_size=",root.size," center=",rel," extent=",silhouette)
 if not checked(Rect2(.20,.18,.60,.60).has_point(rel) and Rect2(.035,.06,.93,.84).encloses(silhouette) and maxf(silhouette.size.x,silhouette.size.y)>=.09,"entire actual cut workpiece is visible at usable size using normalized viewport coordinates"):return false
 var shown:=finish_view()
 if not checked(shown.certificate.is_empty()!=certified and same_piece_geometry(before.active,shown.active) and farm.coins==funds,"D inspection does not issue unearned certificate, deform the piece or pay out"):return false
 await record("j86-appraisal-certified" if certified else "j86-appraisal-raw")
 key(KEY_ESCAPE);await settle(5)
 return checked(root.get_camera_3d()==game.world.camera and field.first_person.active,"Esc restores actual field camera")

func archive_it()->bool:
 if not await _appraise(true):return false
 return await super.archive_it()
