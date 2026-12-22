extends SceneTree
## Comparable structural cost only, not a GPU timestep. Same script on J8/J9.
## Use with --headless --script ... -- --test --save-dir=<private slot>.
const Hall=preload("res://scripts/lapidary_craft_hall.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var farm=root.get_node("Farm");var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot):quit(2);return
 print("J9_HALL_COST project=",ProjectSettings.globalize_path("res://"))
 for tier in range(1,6):
  var h:=Node3D.new();root.add_child(h);Hall.build(h,tier,null)
  var faces:=0;var surfaces:=0;var nodes:=0
  for inst:MeshInstance3D in h.find_children("*","MeshInstance3D",true,false):
   if inst.mesh==null or not inst.is_visible_in_tree():continue
   faces+=inst.mesh.get_faces().size()/3;surfaces+=inst.mesh.get_surface_count();nodes+=1
  print("J9_HALL_COST tier=",tier," triangles=",faces," surfaces=",surfaces," mesh_instances=",nodes)
  if faces==0 or surfaces==0:quit(3);return
  h.free()
 quit(0)
