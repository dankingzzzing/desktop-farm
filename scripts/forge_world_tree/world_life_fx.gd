extends RefCounted
## Per-model forge animation. Local +Y is up and +Z faces the upright gallery.
## Optional inputs: WTLifePath* > WTLifeP_00...., WTLeafEmitter*,
## canopy groups with wt_wind metadata, and existing FruitSocket## nodes.
## This module never creates light nodes, touches the environment or changes forging meshes.
const FLOW := """
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float flow_time=0.0;
uniform float offset=0.0;
void fragment(){
 float t=UV.y;
 float u=t*2.17-flow_time*0.77+offset;
 float front=pow(max(cos(TAU*u),0.0),14.0);
 float echo=pow(max(cos(TAU*(u+0.26)),0.0),7.0)*0.31;
 float fine=0.76+0.24*cos(TAU*(UV.x-0.34));
 vec3 amber=vec3(0.47,0.23,0.044)*fine;
 vec3 gold=vec3(0.98,0.72,0.26);
 vec3 pale=vec3(1.0,0.88,0.50);
 ALBEDO=mix(amber,gold,clamp(front+echo,0.0,1.0));
 EMISSION=pale*(0.52*front+0.13*echo);
}
"""

class LifeClock extends Node3D:
 var elapsed := 0.0
 var phase := 0.0
 var flows: Array[ShaderMaterial] = []
 var leaves: Array[Node3D] = []
 var leaf_origins: Array[Vector3] = []
 var leaf_dirs: Array[float] = []
 var wind: Array[Node3D] = []
 var wind_bases: Array[Vector3] = []
 var fruit: Array[Node3D] = []
 var fruit_bases: Array[Vector3] = []
 var glints: Array[Node3D] = []
 var glint_bases: Array[Vector3] = []

 func pose(t: float) -> void:
  elapsed = t
  phase = fposmod(t,6.0)/6.0
  for m: ShaderMaterial in flows:
   m.set_shader_parameter("flow_time",t)
  for i in wind.size():
   wind[i].rotation = wind_bases[i]+Vector3(0.012*cos(t*1.15+i*1.29),0.014*sin(t*0.91+i),0.038*sin(t*1.18+i*1.47))
  for i in leaves.size():
   var leaf := leaves[i]
   var age := fposmod((t+0.57*i+0.47)/(3.75+0.53*i),1.0)
   var wobble := sin(age*TAU*1.30+i*1.83)
   var shift := leaf_dirs[i]*(0.14*age+0.035*wobble*sin(age*PI))
   leaf.position = leaf_origins[i]+Vector3(shift,-0.31*age-0.14*age*age,0.018+0.083*age+0.026*cos(age*TAU))
   leaf.rotation = Vector3(0.40*sin(age*TAU*2.05+i),0.47+i*0.87+age*TAU*0.80,-i*0.82+age*4.0)
   var life := smoothstep(0.0,0.14,age)*(1.0-smoothstep(0.79,1.0,age))
   leaf.scale=Vector3.ONE*maxf(0.010,life)*(.81+.10*(i%3))
  for i in fruit.size():
   var w := t*1.66+i*2.13
   fruit[i].rotation=fruit_bases[i]+Vector3(0.027*sin(w+0.30),0.025*cos(w),0.040*sin(w))
   glints[i].position=glint_bases[i]+Vector3(0.016*sin(w*.57),0.010*cos(w*.83),0.0)
   glints[i].rotation.z=0.23*sin(w*.63)
   glints[i].scale=Vector3.ONE*(0.14+0.91*pow(maxf(cos(w),0.0),8.0))

 func _process(delta: float) -> void:
  pose(elapsed+delta)

static func build(root: Node3D,level: int) -> void:
 if level < 15 or level > 30 or root.has_node("WorldTreeLifeFX"):
  return
 var clock := LifeClock.new()
 clock.name="WorldTreeLifeFX"
 root.add_child(clock)
 var path_anchors := root.find_children("WTLifePath*","Node3D",true,false)
 path_anchors.sort_custom(func(a:Node,b:Node) -> bool:return String(a.name).naturalnocasecmp_to(String(b.name))<0)
 var sh := Shader.new()
 sh.code=FLOW
 for i in path_anchors.size():
  var anchor := path_anchors[i] as Node3D
  var markers := anchor.find_children("WTLifeP_*","Node3D",false,false)
  markers.sort_custom(func(a:Node,b:Node)->bool:return String(a.name).naturalnocasecmp_to(String(b.name))<0)
  if markers.size()<2:
   continue
  var control: Array[Vector3]=[]
  for marker:Node3D in markers:
   control.append(marker.position)
  var width := clampf(float(anchor.get_meta("wt_life_width",.006 if level>=24 else .005)),.0025,.015)
  _flow_track(clock,anchor,control,i,sh,width)
 if level>=18:
  for g:Node3D in root.find_children("*","Node3D",true,false):
   if bool(g.get_meta("wt_wind",false)):
    clock.wind.append(g)
    clock.wind_bases.append(g.rotation)
  var emitters := root.find_children("WTLeafEmitter*","Node3D",true,false)
  for i in mini(emitters.size(),5):
   var hook := emitters[i] as Node3D
   var origin := _local_origin(root,hook)
   var span := .047 if level>=24 else .038
   var leaf := _leaf(clock,i,span)
   clock.leaves.append(leaf)
   clock.leaf_origins.append(origin)
   clock.leaf_dirs.append(-1.0 if origin.x<0.0 else 1.0)
 if level>=27:
  var sockets := root.find_children("FruitSocket*","Node3D",true,false)
  sockets.append_array(root.find_children("WTFruitSocket*","Node3D",true,false))
  sockets.sort_custom(func(a:Node,b:Node)->bool:return String(a.name).naturalnocasecmp_to(String(b.name))<0)
  for i in mini(8,sockets.size()):
   var hook := sockets[i] as Node3D
   var center: Vector3=hook.get_meta("wt_fruit_center",Vector3(0.0,-0.50*float(hook.get_meta("wt_fruit_length",.086)),0.0))
   var glint := _glint(hook)
   clock.fruit.append(hook)
   clock.fruit_bases.append(hook.rotation)
   clock.glints.append(glint)
   clock.glint_bases.append(center+Vector3(.007,.012,.043))
 clock.pose(0.0)

static func _local_origin(root:Node3D,node:Node3D)->Vector3:
 var x := node.transform
 var p := node.get_parent()
 while p!=null and p!=root:
  if p is Node3D:
   x=(p as Node3D).transform*x
  p=p.get_parent()
 return x.origin

static func _interp(points:Array[Vector3], k:int, t:float)->Vector3:
 var a := points[maxi(k-1,0)]
 var b := points[k]
 var c := points[k+1]
 var d := points[mini(k+2,points.size()-1)]
 return 0.5*(2.0*b+(c-a)*t+(2.0*a-5.0*b+4.0*c-d)*t*t+(-a+3.0*b-3.0*c+d)*t*t*t)

static func _track_pt(path:Array[Vector3],i:int,j:int,width:float)->Vector3:
 var v := path[i]
 var tangent := (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
 var b := tangent.cross(Vector3.BACK).normalized()
 if b.length_squared()<0.0001:
  b=tangent.cross(Vector3.RIGHT).normalized()
 var n := b.cross(tangent).normalized()
 var theta := TAU*float(j)/5.0
 var t := float(i)/float(path.size()-1)
 var taper := .28+.72*pow(maxf(0.0,sin(PI*t)),.38)
 return v+(b*cos(theta)+n*sin(theta))*width*taper

static func _flow_track(clock:LifeClock,parent:Node3D,points:Array[Vector3],i:int,shader:Shader,width:float)->void:
 var path: Array[Vector3]=[]
 for k in points.size()-1:
  if points[k].distance_squared_to(points[k+1])<.000001:
   continue
  for j in 5:
   path.append(_interp(points,k,float(j)/5.0))
 if path.size()<2:
  return
 path.append(points.back())
 var chain: Array[float]=[0.0]
 for j in range(1,path.size()):
  chain.append(chain[j-1]+path[j].distance_to(path[j-1]))
 var mat := ShaderMaterial.new()
 mat.shader=shader
 mat.set_shader_parameter("offset",0.229*i)
 clock.flows.append(mat)
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(mat)
 for k in path.size()-1:
  for j in 5:
   for pair:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
    var a:=k+pair.x
    var b:=j+pair.y
    st.set_uv(Vector2(float(b)/5.0,chain[a]/maxf(chain.back(),0.001)))
    st.add_vertex(_track_pt(path,a,b,width))
 _emit_mesh(parent,"WTLifeTrack%02d"%i,st)

static func _colored(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
 for v:Vector3 in [a,b,c]:
  st.set_color(col)
  st.add_vertex(v)

static func _flat_material()->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 return m

static func _emit_mesh(parent:Node3D,label:String,st:SurfaceTool)->MeshInstance3D:
 var out:=MeshInstance3D.new()
 out.name=label
 out.mesh=st.commit()
 out.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 out.set_meta("forge_decoration",true)
 out.set_meta("forge_visual_only",true)
 parent.add_child(out)
 return out

static func _leaf(parent:Node3D,i:int,r:float)->MeshInstance3D:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(_flat_material())
 var veins:=PackedVector3Array([Vector3(0.0,-.50,0.01),Vector3(.011,-.09,.16),Vector3(.095,.21,.13),Vector3(.17,.55,0.0)])
 var l:=PackedVector3Array([veins[0],Vector3(-.24,-.13,0.0),Vector3(-.17,.22,-.025),veins[3]])
 var rside:=PackedVector3Array([veins[0],Vector3(.26,-.115,-.04),Vector3(.29,.21,0.02),veins[3]])
 var green := Color("a1b849") if i%3==0 else (Color("5c9f64") if i%3==1 else Color("d4aa58"))
 for side:PackedVector3Array in [l,rside]:
  var tint:=green.lightened(.19) if side==l else green.darkened(.23)
  for j in 3:
   if j>0:
    _colored(st,r*veins[j],r*side[j],r*veins[j+1],tint)
   if j<2:
    _colored(st,r*veins[j+1],r*side[j],r*side[j+1],tint.darkened(.05))
 return _emit_mesh(parent,"WTLeafDrifter%02d"%i,st)

static func _glint(parent:Node3D)->MeshInstance3D:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_material(_flat_material())
 var points:=PackedVector2Array([Vector2(0,.016),Vector2(.004,.004),Vector2(.011,0),Vector2(.004,-.004),Vector2(0,-.016),Vector2(-.004,-.004),Vector2(-.011,0),Vector2(-.004,.004)])
 for i in points.size():
  var a:=points[i]
  var b:=points[(i+1)%points.size()]
  _colored(st,Vector3(0,0,.003),Vector3(a.x,a.y,0),Vector3(b.x,b.y,0),Color("fff0af") if i%2==0 else Color("ffd779"))
 return _emit_mesh(parent,"WTFruitGlint",st)
