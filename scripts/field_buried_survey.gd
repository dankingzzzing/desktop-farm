extends MeshInstance3D
## Editor-only ground plan of actual paid buried pipe and installed headworks.
## These dashed traces never assert flowing water.
const Grid=preload("res://scripts/farm_pipe_grid.gd")
const Graph=preload("res://scripts/farm_pipe_network.gd")
const Service=preload("res://scripts/field_service_route.gd")
var _last:Array=[]
var _ink:StandardMaterial3D
var _enabled:=true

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
 set_meta("built_runs",0)
 set_meta("service_marks",[])
 hide()

func set_enabled(value:bool)->void:
 _enabled=value
 visible=_enabled and mesh!=null

func refresh(world:Node3D,field:int,net:Dictionary)->void:
 var paid:Array=net.get("pipes",[])
 var center:=Grid.point(world,field,Grid.SOURCE)
 var has_station:bool=bool(net.get("active",false)) and not net.get("supply",{}).is_empty()
 var service:Dictionary=Service.describe(world,field) if has_station else {}
 var marks:Array=service.get("marks",[])
 var key:=[center,paid.duplicate(),net.get("connected",[]).duplicate(),marks]
 if key==_last:return
 _last=key
 var runs:Array=[]
 for y in 4:
  var a:=Vector2i(6,y);var b:=a+Vector2i.DOWN
  var ka:="%d:%d"%[a.x,a.y];var kb:="%d:%d"%[b.x,b.y]
  if (ka==Graph.SOURCE or ka in paid) and (kb==Graph.SOURCE or kb in paid):
   var reach:bool=(ka==Graph.SOURCE or ka in net.connected) and (kb==Graph.SOURCE or kb in net.connected)
   runs.append([Grid.point(world,field,a)+Vector3.UP*.123,Grid.point(world,field,b)+Vector3.UP*.123,reach])
 set_meta("built_runs",runs.size())
 set_meta("service_marks",marks.duplicate())
 if runs.is_empty() and marks.size()<2:mesh=null;hide();return
 var draw:=ImmediateMesh.new()
 draw.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_ink)
 for run:Array in runs:
  _dash_line(draw,[run[0],run[1]],Color("97b4a3e8") if run[2] else Color("bd9d7ae8"),.027)
 # The external segment is derived from the exact installed buried pipe
 # between the physical valve outlet and the grid inlet. Distinct ochre ink
 # means a buried service line, never a pressure or flowing-water indicator.
 if marks.size()>=2:_dash_line(draw,marks,Color("f6ce83"),.034)
 draw.surface_end()
 mesh=draw
 visible=_enabled

func _dash_line(draw:ImmediateMesh,points:Array,tint:Color,width:float)->void:
 var phase:=0.
 for i in range(1,points.size()):
  var a:=to_local(points[i-1]);var b:=to_local(points[i])
  var length:=a.distance_to(b)
  if length<.0001:continue
  var perp:=a.direction_to(b).cross(Vector3.UP).normalized()*width
  var pos:=0.
  while pos<length-.00001:
   var in_dash:=phase<.16
   var span:=minf(length-pos,(.16 if in_dash else .255)-phase)
   if span<.000001:phase=0. if not in_dash else .16;continue
   if in_dash:
    var start:=a.lerp(b,pos/length)
    var finish:=a.lerp(b,(pos+span)/length)
    for p:Vector3 in [start-perp,start+perp,finish+perp,finish+perp,finish-perp,start-perp]:
     draw.surface_set_color(tint);draw.surface_add_vertex(p)
   pos+=span
   phase=fposmod(phase+span,.255)
