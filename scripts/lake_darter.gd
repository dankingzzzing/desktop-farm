extends MeshInstance3D

# A single visitor to the last post across from the boat. The pole, flight
# and landing are in pier coordinates, the ripple is in lake coordinates.
const Wilds=preload("res://scripts/wilds_terrain.gd")
const PERIOD:=14.6
const TOUCH_1:=7.5
const TOUCH_2:=9.6
const FOOT:=.023
const TAIL:=.117

var dock: Node3D
var water: ShaderMaterial
var paint:=ShaderMaterial.new()
var elapsed:=0.
var alarm:=0.
var lift:=0.
var last_step:=Vector2.INF
var ring:=Vector4.ZERO

func setup(land: Node3D) -> void:
 name="ScarletDarter"
 dock=land.lake_harbor
 dock.add_child(self)
 water=land.lake_water_material
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh=_portrait()
 paint.shader=preload("res://shaders/lake_darter.gdshader")
 paint.set_shader_parameter("water_flow",water.get_shader_parameter("water_flow"))
 material_override=paint
 extra_cull_margin=.07
 hide()

func tick(delta: float,game: Node3D) -> void:
 var hour:=Farm.minute/60.
 var sun:=smoothstep(7.,8.,hour)*(1.-smoothstep(17.,18.,hour))
 var cap: Vector3=dock.darter_roost
 var eye: Vector3=game.world.camera.global_position
 var distance:=eye.distance_to(dock.to_global(cap))
 var size:=sun*(1.-smoothstep(12.,18.,distance))
 if (size<=.01 or Farm.weather=="rain" or not dock.is_visible_in_tree()
  or game.fishing.stage!=game.fishing.Stage.IDLE or game.building_editor.active
  or game.forge_station.active or game.moon_expedition.active):
  if visible:
   hide()
   if sun<=.01 or Farm.weather=="rain":
    elapsed=0.
    lift=0.
    alarm=0.
   last_step=Vector2.INF
   ring=Vector4.ZERO
   water.set_shader_parameter("darter_ring",ring)
  return
 show()
 var dt:=0. if Farm.paused else clampf(delta,0.,.10)
 var field: Node3D=game.field_control
 var walker:=Vector2.INF
 if field.active:
  var local:=dock.to_local(field.global_position)
  walker=Vector2(local.x,local.z)
 var d:=walker.distance_to(Vector2(cap.x,cap.z))
 # Never react to a camera pan, only a moving visitor or a hull near the run.
 var foot:=last_step.is_finite() and d<1.04 and last_step.distance_squared_to(walker)>.000001
 var afloat:=dock.field!=null
 var disturb:=d<.43 or foot or (afloat and d<3.75)
 last_step=walker
 if dt>0.:
  alarm=1.1 if disturb else maxf(0.,alarm-dt)
  lift=move_toward(lift,1. if alarm>0. else 0.,dt*(4.9 if alarm>0. else .83))
 var before:=fposmod(elapsed,PERIOD)
 elapsed+=dt
 var t:=fposmod(elapsed,PERIOD)
 var escape:=smoothstep(0.,1.,lift)
 var side:=signf(cap.x)
 var shift:=.17*sin(floorf(elapsed/PERIOD)*2.4)
 var change:=smoothstep(TOUCH_1+.35,TOUCH_2-.53,t)
 var dip_at:=Vector3((1.22+change*.74+shift)*side,Wilds.LAKE_Y,7.28-change*.74+shift)
 var touch:=TOUCH_1 if t<TOUCH_2-.5 else TOUCH_2
 var dip:=1.-smoothstep(.05,.46,absf(t-touch))
 var away:=smoothstep(4.35,5.55,t)*(1.-smoothstep(11.5,12.95,t))
 var fly:=smoothstep(4.,4.55,t)*(1.-smoothstep(12.87,13.31,t))
 var turn:=-1.18*side+side*(2.03-.85*change)*smoothstep(3.94,4.73,t)*(1.-smoothstep(10.29,11.06,t))
 var yaw:=turn+sin(elapsed*2.2)*.078
 var tilt:=dip*.80*(1.-escape)
 var at_rest:=cap+Vector3.UP*FOOT*size
 var over_water:=dip_at+Vector3(side*.105*sin(elapsed*3.2),.34+.054*cos(elapsed*5.8),.092*cos(elapsed*2.9))
 # Yaw and pitch rotate around the chest: target the tip, not the wing roots.
 var axis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-tilt)
 var at_water:=over_water.lerp(dip_at+axis.z*TAIL*size,dip)
 var spot:=at_rest.lerp(at_water,away)+Vector3.UP*(fly-away)*.19
 spot.y+=.29*sin(away*PI)
 var refuge:=cap+Vector3(side*(1.14+.21*sin(elapsed*3.2)),.53+.074*cos(elapsed*5.),1.02+.3*cos(elapsed*2.3))
 transform=Transform3D(axis.scaled(Vector3.ONE*size),spot.lerp(refuge,escape))
 var beat:=elapsed*43.+.9*sin(elapsed*6.)
 var flap:=Vector2(sin(beat),sin(beat-1.95))*.38+Vector2(.13,.045)
 var rest:=Vector2(.24,.12)+Vector2.ONE*.042*sin(elapsed*3.)
 paint.set_shader_parameter("fold",rest.lerp(flap,maxf(fly,escape)))
 var wet:=dock.to_global(dip_at)
 paint.set_shader_parameter("surface_tip",Vector4(wet.x,wet.z,game.world._clock,dip*(1.-escape)))
 var had_ring:=ring.w>0.
 if had_ring:
  ring.z+=dt
  if ring.z>=1.28:ring=Vector4.ZERO
 # No ring follows a flying insect or a missed touch. This also skips
 # contacts that would have occurred during rain, fishing or an alarm.
 if before<touch and t>=touch and lift<=0. and size>.2:
  ring=Vector4(wet.x,wet.z,t-touch,size)
 if had_ring or ring.w>0.:water.set_shader_parameter("darter_ring",ring)

# Ink and coloured-paper facets share one opaque surface. Each pair of
# tapered wings hinges independently; pale enamel stripes catch the light.
const INK:=Color("3b2d3e")
const RUST:=Color("a63029")
const RED:=Color("f24628")
const HONEY:=Color("ffb62f")
const CREAM:=Color("fff5c4")

func _portrait() -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var body: Array[Vector2]=[
  Vector2(-117,0),Vector2(-114,4),Vector2(-104,6),Vector2(-101,6),
  Vector2(-76,5),Vector2(-73,5),Vector2(-49,6),Vector2(-46,6),
  Vector2(-22,8),Vector2(-18,7),Vector2(-12,14),Vector2(6,16),
  Vector2(15,12),Vector2(18,8),Vector2(25,12),Vector2(34,8),Vector2(36,0)]
 var colours: Array[Color]=[INK,RUST,INK,RED,RUST,RED,RUST,RED,INK,HONEY,RED,HONEY,RUST,INK,HONEY,INK]
 for i in colours.size():
  _band(st,Vector3.ZERO,body[i],body[i+1],colours[i])
 for sign_x: float in [-1.,1.]:
  var centre:=Vector3(sign_x*.010,.004,.025)
  _band(st,centre,Vector2(-11,0),Vector2(-7,10),INK)
  _band(st,centre,Vector2(-7,10),Vector2(4,11),Color("452f30"))
  _band(st,centre,Vector2(4,11),Vector2(10,0),Color("305355"))
  _band(st,centre+Vector3(sign_x*.004,.008,.004),Vector2(-3,0),Vector2(0,4),CREAM)
  _band(st,centre+Vector3(sign_x*.004,.008,.004),Vector2(0,4),Vector2(3,0),CREAM)
  for pair in 2:_foil(st,sign_x,pair)
  for leg in [-1.,0.,1.]:
   var hip:=Vector3(.006*sign_x,-.005,leg*.009)
   var knee:=Vector3(.017*sign_x,-.009,leg*.014)
   var toe:=Vector3(.024*sign_x,-FOOT,leg*.023)
   _tri(st,hip,knee,knee+Vector3.DOWN*.004,INK)
   _tri(st,knee,knee+Vector3.BACK*.003,toe,INK)
 st.index()
 return st.commit()

func _band(st: SurfaceTool,centre: Vector3,front: Vector2,back: Vector2,tint: Color) -> void:
 for j in 8:
  var a:=Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/8.)
  var b:=Vector3.RIGHT.rotated(Vector3.BACK,(j+1)*TAU/8.)
  var u:=centre+(Vector3.BACK*front.x+a*front.y)*.001
  var v:=centre+(Vector3.BACK*front.x+b*front.y)*.001
  var w:=centre+(Vector3.BACK*back.x+b*back.y)*.001
  var q:=centre+(Vector3.BACK*back.x+a*back.y)*.001
  var wash:=tint.darkened(.21 if a.y+b.y<0. else .0)
  if front.y>0.:_tri(st,u,v,w,wash)
  if back.y>0.:_tri(st,w,q,u,wash)

func _foil(st: SurfaceTool,side: float,pair: int) -> void:
 var front:=pair==0
 var border:=PackedVector2Array([
  Vector2(9,16),Vector2(75,36),Vector2(99,39),Vector2(120,38),Vector2(128,30),
  Vector2(125,24),Vector2(98,15),Vector2(60,10),Vector2(11,6)] if front else [
  Vector2(9,3),Vector2(57,3),Vector2(98,6),Vector2(116,3),Vector2(122,-3),
  Vector2(109,-14),Vector2(78,-25),Vector2(43,-25),Vector2(9,-9)])
 var centre:=Vector3(side*.050,.011,.019 if front else -.009)
 for i in border.size():
  var a:=border[i]
  var b:=border[(i+1)%border.size()]
  var u:=Vector3(side*a.x,7.,a.y)*.001
  var v:=Vector3(side*b.x,7.,b.y)*.001
  var p:=u.lerp(centre,.14)
  var q:=v.lerp(centre,.14)
  var edge:=RUST if i==2 else Color("544256")
  _tri(st,u,v,p,edge,pair+1)
  _tri(st,p,v,q,edge,pair+1)
  var tint:=Color("fff6cd") if i<4 else Color("96d7da")
  if i in [0,7,8]:tint=HONEY if front else Color("e89337")
  _tri(st,p,q,centre,tint,pair+1)

func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color,wing: int=0) -> void:
 st.set_color(tint.srgb_to_linear())
 st.set_uv(Vector2(wing,0.))
 st.set_normal(Vector3.UP)
 st.add_vertex(a)
 st.add_vertex(b)
 st.add_vertex(c)
