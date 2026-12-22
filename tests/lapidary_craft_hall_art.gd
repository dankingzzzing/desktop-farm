extends SceneTree
const Hall=preload("res://scripts/lapidary_craft_hall.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Foot=preload("res://scripts/lapidary_workshop_footprint.gd")
var n:=0
var bad:=0
func _initialize()->void:
 print("J8_HALL_MODEL_PID ",OS.get_process_id())
 call_deferred("run")
func test_(ok:bool,label:String)->void:
 n+=1
 if not ok:bad+=1;printerr("J8_FAIL ",label)
func run()->void:
 var r:=Hall.DECK
 test_(r.size.is_equal_approx(Layout.FORGE_DECK.size),"new finished floor 6.60m x5.42m like forge")
 test_(Hall.DOOR_HALF*2.>2.4 and r.size.x-Foot.COUNTER.size.x>2.6,"walkable opening and two separate side aisles")
 for p:Vector2 in [Vector2(0.,1.73),Vector2(-2.61,.24),Vector2(2.61,.24),Vector2(0.,-1.86)]:
  var blocked:=false
  for b:Rect2 in Hall.wall_rects()+[Foot.COUNTER]:
   if b.grow(.245).has_point(p):blocked=true
  test_(not blocked,"clear true collision at %s"%p)
 var hashes:Array[int]=[]
 for i in range(1,6):
  var house:=Node3D.new();root.add_child(house)
  Hall.build(house,i,null)
  var roof:MeshInstance3D=house.get_node("Roof")
  var real_tris:=0;var count:=0
  for m:MeshInstance3D in house.find_children("*","MeshInstance3D",true,false):
   real_tris+=m.mesh.get_faces().size()/3
   count+=1
  var data:=roof.mesh.get_faces()
  var h:=hash(data)
  test_(not hashes.has(h),"structurally different real roof profile")
  hashes.append(h)
  test_(count>=8 and count<=22 and real_tris>300 and real_tris<7800,"bounded static geometry")
  test_(house.has_node("Limestone") and house.has_node("Plaster") and house.has_node("RawSamples") and house.has_node("Wheel"),"visible actual furnishings and walls, not a shell")
  test_(house.has_node("Glass")== (i>=2),"glazing matches physical upgrade")
  print("J8_HALL tier=",i," roof_bounds=",roof.get_aabb()," triangles=",real_tris," materials=",count)
  house.free()
 print("J8_HALL_MODEL_RESULT ",n-bad,"/",n)
 quit(int(bad>0))
