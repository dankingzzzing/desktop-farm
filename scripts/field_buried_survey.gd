extends MeshInstance3D
## Ink laid on the ground only in the pipe editor. Declares a physical buried
## backbone, not an open valve or receipt. Never draw a gap as a pipe.
const Grid=preload("res://scripts/farm_pipe_grid.gd")
const Graph=preload("res://scripts/farm_pipe_network.gd")
var _last:Array=[]
var _ink:StandardMaterial3D
func _ready()->void:
 name="BuriedMainSurvey"
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _ink=StandardMaterial3D.new()
 _ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _ink.vertex_color_use_as_albedo=true
 _ink.no_depth_test=true
 _ink.cull_mode=BaseMaterial3D.CULL_DISABLED
 _ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 _ink.render_priority=0
 set_meta("built_runs",0);hide()

func refresh(world:Node3D,field:int,net:Dictionary)->void:
 var paid:Array=net.get("pipes",[])
 var center:=Grid.point(world,field,Grid.SOURCE)
 var key:=[center,paid.duplicate(),net.get("connected",[]).duplicate()]
 if key==_last:return
 _last=key
 var runs:Array=[]
 for y in 4:
  var a:=Vector2i(6,y);var b:=a+Vector2i.DOWN
  var ka:="%d:%d"%[a.x,a.y];var kb:="%d:%d"%[b.x,b.y]
  if (ka==Graph.SOURCE or ka in paid) and (kb==Graph.SOURCE or kb in paid):
   var reach:bool=(ka==Graph.SOURCE or ka in net.connected) and (kb==Graph.SOURCE or kb in net.connected)
   runs.append([Grid.point(world,field,a),Grid.point(world,field,b),reach])
 set_meta("built_runs",runs.size())
 if runs.is_empty():mesh=null;hide();return
 var draw:=ImmediateMesh.new();draw.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_ink)
 for run:Array in runs:
  var a:Vector3=to_local(run[0])+Vector3.UP*.123;var b:Vector3=to_local(run[1])+Vector3.UP*.123
  var count:=maxi(2,roundi(a.distance_to(b)/.22))
  var tint:=Color("97b4a3d6") if run[2] else Color("bd9d7ad6")
  var perp:Vector3=a.direction_to(b).cross(Vector3.UP).normalized()*.022
  for i in count:
   var start:=a.lerp(b,(i+.08)/count);var end:=a.lerp(b,(i+.7)/count)
   for p:Vector3 in [start-perp,start+perp,end+perp,end+perp,end-perp,start-perp]:
    draw.surface_set_color(tint);draw.surface_add_vertex(p)
 draw.surface_end();mesh=draw;show()
