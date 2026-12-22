extends SceneTree
## Actual rendering triangles, not physics rays through a station with only
## movement rectangles. Run against K35 using --prior to pin the baseline.
var checked := 0
var failed := 0
var geometry: Array = []

func _initialize() -> void:
 print("K36_DAYLIGHT_PID ",OS.get_process_id())
 create_timer(40.).timeout.connect(func():quit(88))
 call_deferred("run")

func check(value: bool, label_: String) -> void:
 checked += 1
 if not value:
  failed += 1
  push_error(label_)

func first_hit(a: Vector3, b: Vector3) -> String:
 var nearest := INF
 var hit_pos:=Vector3.ZERO
 var hit_name := ""
 for part in geometry:
  var points: PackedVector3Array = part.points
  var bb: AABB = part.box
  if not bb.grow(.0001).intersects_segment(a,b):continue
  for i in range(0,points.size(),3):
   var hit = Geometry3D.segment_intersects_triangle(a,b,points[i],points[i+1],points[i+2])
   if hit is Vector3:
    var dist := a.distance_squared_to(hit)
    if dist < nearest:
     nearest = dist; hit_name = part.label; hit_pos = hit
 if "--probe" in OS.get_cmdline_user_args() and hit_name!="":print("FIRST ",b," ",hit_name," ",hit_pos)
 return hit_name

func run() -> void:
 var prior := "--prior" in OS.get_cmdline_user_args()
 var workshop := Node3D.new(); root.add_child(workshop)
 preload("res://scripts/lapidary_carpentry.gd").build(workshop)
 for obj:MeshInstance3D in workshop.find_children("*","MeshInstance3D",true,false):
  var pts := obj.mesh.get_faces()
  var local := workshop.global_transform.affine_inverse()*obj.global_transform
  for i in pts.size():pts[i]=local*pts[i]
  geometry.append({"points":pts, "box":local*obj.get_aabb(), "label":obj.name})
 var pad:=Vector3(.98,1.095,.26)
 for key in ["rear","upper"]:
  var clear:=0
  var paths:=0
  var blockers:={}
  for ix in 12:
   for iy in 12:
    var point:=Vector3(.65+ix*.085,1.34+iy*.043,-.77) if key=="rear" else Vector3(.32+ix*.084,2.16+iy*.043,.76)
    var obstruction:=first_hit(pad,pad+1.70*(point-pad))
    paths+=1
    if obstruction.is_empty():clear+=1
    else:blockers[obstruction]=int(blockers.get(obstruction,0))+1
  print("K36_APERTURE ",key," ",clear,"/",paths," rays clear, obstructions ",blockers)
  check(clear==0 if prior else clear>=12,"daylight path from actual workface "+key)
 for x:float in [-1.43,-.77]:
  check(not first_hit(Vector3(x,1.57,.2),Vector3(x,3.43,.2)).is_empty(),"intact roof beside cutting side")
 check(not first_hit(Vector3(-.47,1.76,.52),Vector3(-.47,1.76,-1.42)).is_empty(),"rear plaster beside window still solid")
 if not prior:
  check(not first_hit(Vector3(.7815,2.51,1.2),Vector3(.7815,2.51,.39)).is_empty(),"physical upper window mullion")
  check(not first_hit(Vector3(1.11,1.74,-.54),Vector3(1.11,1.74,-1.15)).is_empty(),"physical rear window mullion")
 check(workshop.find_children("*","CollisionObject3D",true,false).is_empty(),"visual carpentry adds no colliders")
 check(workshop.find_children("*","Light3D",true,false).is_empty(),"daylight does not add an illumination source")
 var station:=Node3D.new();station.set_script(load("res://scripts/lapidary_workshop.gd"));root.add_child(station)
 for site:Vector2 in station.CANDIDATES:
  station.position=Vector3(site.x,0,site.y);station.rotation.y=PI;station.placed=true
  check(station.reservation(site)==Rect2(site-Vector2(2.17,1.96),Vector2(4.34,3.10)),"site reservation did not grow")
  check(station.solid_rects()==[Rect2(site-Vector2(1.97,.44),Vector2(3.94,1.36))] or station.solid_rects()[0].is_equal_approx(Rect2(site-Vector2(1.97,.44),Vector2(3.94,1.36))),"only original counter blocks at each candidate")
  check(station.is_near(station.to_global(Vector3(0,0,1.48))) and not station.is_near(station.to_global(Vector3(0,0,-1.25))),"front approach/back rejection")
 print("K36_DAYLIGHT_RESULT ",checked-failed,"/",checked," prior=",prior)
 quit(1 if failed else 0)
