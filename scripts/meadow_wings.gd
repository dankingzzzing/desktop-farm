extends MultiMeshInstance3D

# A single, non-pickable detail pass. Every visit belongs to a real flower,
# never to the preview ghost, a saved coordinate or an extra gameplay entity.
const YARD_LIMIT:=6
const BLOSSOM:=Vector3(.036,.405,.18) # top ivory head in woodland_flowers.glb
const DAISY:=Vector3(.07,.48,-.01) # highest yellow heart in flowers.glb

class Visit:
 var plant: Node3D
 var bloom: Vector3
 var phase: float
 var lift:=0.
 var alarm:=0.
 var away:=Vector2.ZERO
 var yaw:=0.
 var position:=Vector3.ZERO
 var flap:=0.
 var scale_on_screen:=0.

 func _init(host: Node3D,head: Vector3,seed_value: int) -> void:
  plant=host
  bloom=head
  phase=fposmod(seed_value*2.399963,TAU)
  yaw=phase
  position=plant.transform*bloom

var meadow: Array[Visit]=[]
var planted: Array[Visit]=[]
# Same order as visible_instance_count; no GPU readback when pressing N.
var subjects: Array[Visit]=[]
var _last_eye:=Vector3.INF
var _time:=0.
var _walker:=Vector2.INF

func setup(world: Node3D) -> void:
 name="MeadowVisitors"
 world.add_child(self)
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hide()
 # Static batching keeps the root transforms. Avoid the south trail: its
 # loose flower heads are regenerated, so the original GLB anchors are wrong.
 var stream_count:=0
 for prop in world.get_children():
  if not prop is Node3D or prop.position.z>=7. or prop.has_meta("cleared_harbor"):continue
  match prop.get_meta("source_asset",""):
   "flowers":
    if prop.scale.x>.55:meadow.append(Visit.new(prop,DAISY,meadow.size()+1))
   "woodland_flowers":
    if stream_count>=3 or prop.scale.x<.80:continue
    if meadow.any(func(v: Visit):return v.position.distance_squared_to(prop.position)<9.):continue
    meadow.append(Visit.new(prop,BLOSSOM,meadow.size()+1))
    stream_count+=1
 var border: Node3D=world.decoration_nodes.garden
 for i in range(0,border.get_child_count(),5):
  meadow.append(Visit.new(border.get_child(i),DAISY,meadow.size()+1))
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.use_custom_data=true
 multimesh.mesh=_silhouette()
 multimesh.instance_count=meadow.size()+YARD_LIMIT
 subjects.resize(multimesh.instance_count)
 multimesh.visible_instance_count=0
 # The vertex shader folds the two lobes upward about the thorax.
 extra_cull_margin=.11

func sync(nodes: Dictionary) -> void:
 var previous: Dictionary={}
 for visit in planted:
  if is_instance_valid(visit.plant):previous[visit.plant]=visit
 planted.clear()
 for id in nodes:
  var host: Node3D=nodes[id]
  var kind: String=host.get_meta("kind","")
  if kind not in ["flowers","garland"]:continue
  if previous.has(host):planted.append(previous[host])
  else:
   # Player flowers are scaled inside their root; the rose cart is 1:1.
   var head: Vector3=BLOSSOM*Farm.journey.DECOR.flowers.scale if kind=="flowers" else Vector3(-.091,.765,.17)
   planted.append(Visit.new(host,head,13+int(id)))
 _last_eye=Vector3.INF

func tick(delta: float,field: Node3D,camera: Camera3D,enabled: bool) -> void:
 var hour:=Farm.minute/60.
 var warmth:=smoothstep(6.5,8.,hour)*(1.-smoothstep(17.,18.75,hour))
 if not enabled or Farm.weather=="rain" or warmth<=.01:
  hide()
  _walker=Vector2.INF
  return
 var dt:=0. if Farm.paused else minf(delta,.1)
 _time+=dt
 var eye:=camera.global_position
 var point:=Vector2(field.position.x,field.position.z) if field.active else Vector2.INF
 var moving:=dt>0. and point.is_finite() and _walker.is_finite() and point.distance_squared_to(_walker)>.00001
 _walker=point
 # At the 48-decoration cap favour nearby flowers. Moving the camera never
 # resets a visit and cannot trigger a startle in observation mode.
 if planted.size()>YARD_LIMIT and _last_eye.distance_squared_to(eye)>2.25:
  _last_eye=eye
  planted.sort_custom(func(a: Visit,b: Visit):return a.plant.position.distance_squared_to(eye)<b.plant.position.distance_squared_to(eye))
 var count:=0
 for i in meadow.size()+mini(planted.size(),YARD_LIMIT):
  var visit:=meadow[i] if i<meadow.size() else planted[i-meadow.size()]
  if not visit.plant.is_visible_in_tree():continue
  var head:=visit.plant.transform*visit.bloom+Vector3.UP*.008
  if head.distance_squared_to(eye)>26.*26.:continue
  _pose(visit,head,point,moving,dt)
  var distance:=visit.position.distance_to(eye)
  var size: float=warmth*smoothstep(.24,.50,distance)*(1.-smoothstep(17.,26.,distance))*(.94+.13*sin(visit.phase*3.))
  if size<.01:continue
  var basis:=Basis(Vector3.UP,visit.yaw).scaled(Vector3.ONE*size)
  visit.scale_on_screen=size
  subjects[count]=visit
  multimesh.set_instance_transform(count,Transform3D(basis,visit.position))
  multimesh.set_instance_custom_data(count,Color(visit.flap,visit.phase/TAU,0.,1.))
  count+=1
 multimesh.visible_instance_count=count
 visible=count>0

func _pose(v: Visit,head: Vector3,walker: Vector2,moving: bool,dt: float) -> void:
 var p:=v.phase
 var t:=_time*(.92+.09*cos(p))+p*2.
 var relative:=Vector2(head.x,head.z)-walker
 var distance:=relative.length_squared()
 # A foot passing the flower sends the visitor up and away. A still
 # observer can wait for it to settle; a camera pan alone has no effect.
 if dt>0. and ((moving and distance<1.15) or distance<.14):
  if v.alarm<=0.:
   v.away=relative.normalized() if distance>.001 else Vector2.from_angle(p)
  v.alarm=.72
 v.alarm=maxf(0.,v.alarm-dt)
 v.lift=move_toward(v.lift,1. if v.alarm>0. else 0.,dt*(4.1 if v.alarm>0. else .64))
 var escape:=smoothstep(0.,1.,v.lift)
 var flight:=smoothstep(-.49,.42,sin(t*.84))
 var turn:=t*1.97+.53*sin(t*1.48)
 var drift:=Vector2(.32*sin(turn),.19*sin(2.*turn+.32)).rotated(p)*flight
 drift=drift.lerp(v.away*.46+v.away.orthogonal()*.16*sin(t*3.5),escape)
 var height:=lerpf(flight*(.29+.08*cos(t*3.5)+.045*sin(t*6.2)),.69+.08*sin(t*4.7),escape)
 var at:=head+Vector3(drift.x,height,drift.y)
 var change:=at-v.position
 if change.x*change.x+change.z*change.z>.0000001:
  v.yaw=rotate_toward(v.yaw,atan2(-change.x,-change.z),dt*6.)
 v.position=at
 var beat:=.47+.49*sin(t*27.+1.9*sin(t*4.))
 v.flap=lerpf(.72+.21*sin(t*2.),beat,maxf(flight,escape))

# Both lobes are a single scalloped cutout per side, with a pin-thin dark
# hem and large coloured tips. No texture or alpha cards at grazing angles.
func _silhouette() -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var outline: Array[Vector2]=[
  Vector2(2,-12),Vector2(36,-38),Vector2(58,-43),Vector2(69,-41),
  Vector2(72,-32),Vector2(66,-16),Vector2(53,-1),Vector2(40,5),
  Vector2(49,11),Vector2(47,22),Vector2(38,31),Vector2(26,34),
  Vector2(14,30),Vector2(3,14)]
 for side in [-1.,1.]:
  var centre:=Vector3(side*.021,0.,0.)
  for i in outline.size():
   var a: Vector2=outline[i]
   var b: Vector2=outline[(i+1)%outline.size()]
   var u:=Vector3(side*a.x,0.,a.y)*.001
   var v:=Vector3(side*b.x,0.,b.y)*.001
   var inner:=u.lerp(centre,.11)
   var outer:=v.lerp(centre,.11)
   _face(st,u,v,inner,0)
   _face(st,v,inner,outer,0)
   var tone:=2 if i in [1,2,3,4,5,9,10] else 1
   var band: float=.44 if tone==2 else .20
   var left:=inner.lerp(centre,band)
   var right:=outer.lerp(centre,band)
   _face(st,inner,outer,left,tone)
   _face(st,left,outer,right,tone)
   _face(st,left,right,centre,1)
  var brow:=Vector3(side*.002,0.,-.015)
  _face(st,brow,brow+Vector3(side*.0015,0,0),Vector3(side*.013,.005,-.034),0,false)
 for i in 6:
  var a:=Vector3.RIGHT.rotated(Vector3.FORWARD,i*TAU/6.)*.0045
  var b:=Vector3.RIGHT.rotated(Vector3.FORWARD,(i+1)*TAU/6.)*.0045
  _face(st,a,b,Vector3.FORWARD*.021,0,false)
  _face(st,b,a,Vector3.BACK*.025,0,false)
 st.index()
 var paint:=ShaderMaterial.new()
 paint.shader=preload("res://shaders/meadow_wings.gdshader")
 st.set_material(paint)
 return st.commit()

func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tone: int,wing: bool=true) -> void:
 st.set_uv(Vector2(tone,float(wing)))
 st.set_normal(Vector3.UP)
 st.add_vertex(a)
 st.add_vertex(b)
 st.add_vertex(c)
