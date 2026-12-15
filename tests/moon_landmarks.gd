extends SceneTree

# --headless --script res://tests/moon_landmarks.gd -- --test --save-dir=<isolated>
const TARGETS := {
 "bridge":{},
 "ruins":{"tablet_0":Vector2(-2.65,2.),"tablet_1":Vector2(2.7,-.7),"tablet_2":Vector2(-2.25,-3.4),"guardian":Vector2(.55,-5.75)},
 "escort":{"receiver":Vector2(0,-5.7)},
 "core":{"stabilizer":Vector2(0,3.9),"link_0":Vector2(-4.2,-.6),"link_1":Vector2(4.2,-.6),"link_2":Vector2(0,-5.55)}
}
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(40.).timeout.connect(func():quit(3))
 call_deferred("_run")

func check(ok: bool,message: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(message)

func _run() -> void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")):
  push_error("Use --test --save-dir=<isolated>");quit(2);return
 print("MOON TEST PID ",OS.get_process_id())
 var site_type=load("res://scripts/moon_route_site.gd")
 for route in TARGETS:
  var site=site_type.new()
  root.add_child(site)
  site.build(route)
  var trim:=site.get_node_or_null("MoonRelief") as MeshInstance3D
  check(trim!=null and trim.mesh!=null and trim.mesh.get_surface_count()==1,route+" single static surface")
  if trim and trim.mesh:
   var faces:=trim.mesh.get_faces()
   check(faces.size()>0 and faces.size()<=3200*3,route+" low-poly budget")
   var valid:=true
   for i in range(0,faces.size(),3):
    var cross:=(faces[i+2]-faces[i]).cross(faces[i+1]-faces[i])
    if not cross.is_finite() or cross.length_squared()<1e-15:valid=false;break
   check(valid,route+" finite non-degenerate triangles")
  if route=="bridge":
   for side: float in [-1.,1.]:
    check(site.walkable(Vector2(side*2.39,0)) and not site.walkable(Vector2(side*2.41,0)),"bridge edges")
    check(site.walkable(Vector2(side*2.41,1.4)),"bridge opens at bank")
  if route=="ruins":
   for side: float in [-1.,1.]:
    for i in 4:
     var pillar:=Vector2(side*5.,-6.27+i*3.75)
     check(not site.walkable(pillar) and site.walkable(pillar+Vector2.RIGHT*.5),"pillar footprint")
  check(site.landmarks==TARGETS[route],route+" interaction IDs and anchors")
  for id in TARGETS[route]:
   check(site.walkable(TARGETS[route][id]),id+" accessible")
   var linked: bool=id.begins_with("link_")
   check(site.tethers.has(id)==linked and (not linked or site.tethers[id].visible),id+" initial link state")
   check(site.beacons[id].visible and site.circles[id].visible,id+" initial marker state")
   site.turn_off(id)
   check(not site.beacons[id].visible and not site.circles[id].visible and (not linked or not site.tethers[id].visible),id+" extinguish")
   check(trim!=null and trim.visible,id+" trim stays visible")
  site.free()
 print("MOON LANDMARKS checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
