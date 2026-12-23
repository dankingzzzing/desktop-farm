extends RefCounted
## Mesh-built milk filaments and the sapphire heart of the middle four forge evolutions.
## Mesh coordinates remain assayable by the forge. Only millimetric surface ripples move.
const FLOW := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 shade : source_color;
uniform vec4 ivory : source_color;
uniform vec4 crest : source_color;
uniform float phase = 0.0;
uniform float flow_time = 0.0;
uniform bool cosmic = false;
void vertex(){
 float v=UV.y;
 float travel=6.28318*(v*2.25-flow_time*0.45+phase);
 VERTEX+=NORMAL*(0.0025*sin(travel)*sin(3.14159*v));
}
void fragment(){
 float u=UV.x*6.28318;
 float t=UV.y;
 float bend=sin(u+t*6.1)*0.11;
 float run=6.28318*(2.25*t-flow_time*0.45+phase+bend);
 float sheen=pow(max(cos(run),0.0),7.0);
 float silk=0.5+0.5*cos(u-0.85+1.25*sin(6.0*t)+0.25*sin(run));
 float streak=pow(silk,3.0);
 vec3 body=mix(shade.rgb,ivory.rgb,0.24+0.56*silk);
 body=mix(body,crest.rgb,0.32*streak+0.27*sheen*silk);
 if(cosmic){
  float star=pow(max(0.0,cos(u*7.0+t*31.0)*cos(t*98.0-u*2.0)),30.0);
  body+=crest.rgb*star*0.58;
 }
 // Keep the lightest milk facets below the forge rig's highlight clip.
 ALBEDO=body*(cosmic?0.96:0.74);
 ROUGHNESS=cosmic?0.39:0.46;
 SPECULAR=cosmic?0.35:0.22;
 EMISSION=crest.rgb*sheen*silk*(cosmic?0.12:0.018);
}
"""

class RibbonClock extends Node:
 var flow_time := 0.0
 var materials: Array[ShaderMaterial]=[]
 func _process(delta: float) -> void:
  flow_time=fmod(flow_time+delta,400.)
  for mat: ShaderMaterial in materials:
   mat.set_shader_parameter("flow_time",flow_time)

static func _flow(sh: Shader, blue: bool, phase_offset: float) -> ShaderMaterial:
 var m := ShaderMaterial.new()
 m.shader=sh
 m.set_shader_parameter("shade",Color("172d82") if blue else Color("c2956f"))
 m.set_shader_parameter("ivory",Color("438ef1") if blue else Color("f2e3c9"))
 m.set_shader_parameter("crest",Color("bbdfff") if blue else Color("fdf4e5"))
 m.set_shader_parameter("phase",phase_offset)
 m.set_shader_parameter("cosmic",blue)
 return m

# Sample the longitudinal rings of each closed mesh; fractional u runs around each facet.
static func _point(level: int, kind: int, phase: float, t: float, u: float) -> Vector3:
 var wave := sin(t*PI)
 var y := .026 + t*(1.47 if level < 21 else 1.50)
 var a := u*TAU
 var arc := TAU*((1.02 if level == 18 else 1.18)*(t-.27))+phase
 var radius := .139*pow(maxf(wave,0.),.72)*(1.-.35*t)
 var width := (.062+.043*wave)*pow(maxf(1.-t,0.),.55)
 var depth := width*.39
 var radial := Vector3(cos(arc),0.,sin(arc))
 var tangent := Vector3(-sin(arc),0.,cos(arc))
 var pos := Vector3(0.,y,0.)
 if kind == 0:
  # One asymmetric unbroken silhouette; no hole or second helix at +15.
  var sweep := .097*sin(TAU*(t-.04))*wave + .118*pow(t,2.)
  pos+=Vector3(sweep,0.,.032*sin(t*PI*1.6))
  var tilt := -.44+.75*sin(t*TAU+.05)
  tangent=Vector3(cos(tilt),0.,sin(tilt))
  radial=Vector3(-sin(tilt),0.,cos(tilt))
  width=(.05+.12*pow(maxf(wave,0.),.83))*pow(maxf(1.-t,0.),.62)
  depth=width*.37
 elif kind == 2:
  # The blue blade shares the twist axis, but fills the body where +21 is hollow.
  var tilt := .19+3.9*t
  tangent=Vector3(cos(tilt),0.,sin(tilt))
  radial=Vector3(-sin(tilt),0.,cos(tilt))
  pos+=Vector3(.044*sin(TAU*t)*wave+.06*pow(t,2.),0.,.012*wave)
  width=(.055+.152*pow(maxf(wave,0.),.68))*pow(maxf(1.-t,0.),.59)
  depth=width*.65
 else:
  if level == 21:
   radius=.061*wave + .174*exp(-pow((t-.275)/.165,2.)) + .041*wave*(1.-t)
   width*=.94
  elif level == 24:
   radius=.05*wave+.117*pow(maxf(wave,0.),.70)*(1.-.68*t)
   width*=.92 if phase == 0. else .63
  else:
   radius*=1.35
  radius*=smoothstep(0.,.11,t)*(1.-smoothstep(.86,1.,t))
  pos+=radial*radius+Vector3(.06*pow(t,2.)+.036*sin(TAU*t)*wave,0.,0.)
 return pos+tangent*maxf(.00065,width)*cos(a)+radial*maxf(.00055,depth)*sin(a)

static func _section(root: Node3D, level: int, kind: int, phase: float, label: String, material: Material) -> void:
 var surf := SurfaceTool.new()
 surf.begin(Mesh.PRIMITIVE_TRIANGLES)
 const N := 44
 const M := 8
 var points := PackedVector3Array()
 points.resize((N+1)*(M+1))
 for i in range(N+1):
  for j in range(M+1):
   points[i*(M+1)+j]=_point(level,kind,phase,float(i)/N,float(j)/M)
 for i in N:
  for j in M:
   var k := i*(M+1)+j
   var p := points[k]
   var q := points[k+M+1]
   var s := points[k+1]
   var nrm := (q-p).cross(s-p).normalized()
   # Local normals must point outwards for Godot lighting, independently of basis handedness.
   var midpoint := _point(level,kind,phase,(float(i)+.5)/N,float(j)/M)
   var opposite := _point(level,kind,phase,(float(i)+.5)/N,float(j)/M+.5)
   var winding: Array[int]=[k,k+M+2,k+M+1,k,k+1,k+M+2]
   if nrm.dot(midpoint-opposite)<0.:
    nrm=-nrm
    winding=[k,k+M+1,k+M+2,k,k+M+2,k+1]
   for idx: int in winding:
    surf.set_normal(nrm)
    surf.set_uv(Vector2(float(idx%(M+1))/M, floorf(float(idx)/(M+1))/N))
    surf.add_vertex(points[idx])
 surf.index()
 var mesh := MeshInstance3D.new()
 mesh.name=label
 mesh.mesh=surf.commit()
 mesh.material_override=material
 root.add_child(mesh)

static func _splash(root: Node3D, mat: Material) -> void:
 var s := SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for finger in 6:
  var az := TAU*float(finger)/6.+.17
  var out := Vector3(cos(az),0.,sin(az))
  var across := Vector3(-sin(az),0.,cos(az))
  var length := .20+.032*sin(finger*1.75)
  var height := .143+.025*cos(finger*2.)
  for seg in 10:
   for face in 7:
    for pair: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
     var t := float(seg+pair.x)/10.
     var f := TAU*float(face+pair.y)/7.
     var along := Vector2(length,height*(1.7-2.25*t)).normalized()
     var normal := (across*cos(f)+(Vector3.UP*along.x-out*along.y)*sin(f)).normalized()
     var mid := out*(.025+length*t)+Vector3.UP*(.024+height*(1.7*t-1.125*t*t))
     var rr := maxf(.0005,(.039*pow(1.-t,.84)+.018*exp(-pow((t-.84)/.14,2.)))*(1.-smoothstep(.88,1.,t)))
     s.set_normal(normal)
     s.set_uv(Vector2(float(face+pair.y)/7.,t))
     s.add_vertex(mid+normal*rr)
 var mesh := MeshInstance3D.new()
 mesh.name="MilkImpactCorolla"
 s.index()
 mesh.mesh=s.commit()
 mesh.material_override=mat
 root.add_child(mesh)

static func _pearl_drops(root: Node3D, material: Material) -> void:
 var pearl := SphereMesh.new()
 pearl.radius=.023
 pearl.height=.046
 pearl.radial_segments=12
 pearl.rings=6
 var positions: Array[Vector3]=[
  Vector3(-.197,.223,.047),Vector3(.187,.198,.044),
  Vector3(.139,.280,.072),Vector3(-.147,.302,-.040)]
 var scales: Array[Vector3]=[
  Vector3(.82,1.02,.83),Vector3(.87,.82,.82),
  Vector3(.61,.75,.63),Vector3(.54,.58,.54)]
 for i in positions.size():
  var node := MeshInstance3D.new()
  node.name="SplashPearl%d" % (i+1)
  node.mesh=pearl
  node.material_override=material
  node.position=positions[i]
  node.scale=scales[i]
  root.add_child(node)

static func build(root: Node3D, level: int) -> void:
 if not level in [15,18,21,24]:
  return
 var shader := Shader.new()
 shader.code=FLOW
 var cream := _flow(shader,false,0.)
 var clock := RibbonClock.new()
 clock.name="MilkRibbonFlowDriver"
 clock.materials.append(cream)
 root.add_child(clock)
 _splash(root,cream)
 _pearl_drops(root,cream)
 if level==15:
  _section(root,level,0,0.,"SinglePourBlade",cream)
  return
 if level==24:
  var sky := _flow(shader,true,.17)
  clock.materials.append(sky)
  _section(root,level,2,0.,"SapphireMilkHeart",sky)
 _section(root,level,1,0.,"MilkHelixIvory",cream)
 var pearl := _flow(shader,false,.42)
 clock.materials.append(pearl)
 _section(root,level,1,PI,"MilkHelixPearl",pearl)