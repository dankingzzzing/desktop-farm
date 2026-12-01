extends RefCounted

var field: Node3D
var node: Node3D
var mounted: Dictionary={}
var balance:=0.
var time:=0.
var buck:=0.
var origin:=Vector3.ZERO
var landing:=Vector3.ZERO
var takeoff:=Vector3.ZERO
var movement_speed:=0.

func busy() -> bool:
 return not mounted.is_empty() or buck>0.

func nearby() -> Dictionary:
 if not field.active or field.airborne or busy() or is_instance_valid(field.held) or field._pending.is_valid():return {}
 var found: Dictionary={}
 var foot:=Vector2(field.position.x,field.position.z)
 var nearest:=1.75
 for actor in field.game.residents.get_children():
  var kind: String=actor.data["type"]
  if kind not in ["cow","sheep"] or actor.field_handled or Farm.is_baby(actor.data) or actor.state in ["sleep","rain_rest"]:continue
  var zone: String=field.world.animal_zone(kind)
  if field.pens.has(zone) and not Rect2(field.pens[zone]).has_point(foot):continue
  var distance: float=field.position.distance_to(actor.position)
  if distance>=nearest:continue
  found={"node":actor,"visual":actor.visual,"height":actor.height,"kind":kind,"name":Farm.CATALOG[kind]["name"]}
  nearest=distance
 var forest=field.world.details.wildlife
 for animal in forest.animals:
  if animal["type"]!="horse" or animal.get("quiet",false):continue
  var distance: float=field.position.distance_to(animal["node"].position)
  if distance>=nearest:continue
  found={"node":animal["node"],"visual":animal["visual"],"height":animal["height"],"kind":"horse","name":"马","wild":animal}
  nearest=distance
 return found

func toggle() -> void:
 if not field.active or Farm.paused or field.game.hud.modal_open() or field.game.decorating.active:return
 if busy():
  if buck<=0.:finish(false)
  return
 var candidate:=nearby()
 if candidate.is_empty():return
 mounted=candidate
 node=mounted["node"]
 origin=field.position
 time=0.;movement_speed=0.;balance=0.
 field.velocity=Vector2.ZERO
 field.last_action="mount"
 field.game._select(null)
 if mounted.has("wild"):
  var animal: Dictionary=mounted["wild"]
  var forest=field.world.details.wildlife
  forest._release(animal)
  animal["mounted"]=true
  animal["path"]=[]
  animal["drink_pose"].influence=0.
  forest._play(animal,"Idle")
 else:
  node.begin_field_action()
 field.game.hud.show_toast("WASD 骑行 · R 下来。留意坐骑的反应")

func step(axis: Vector2,delta: float) -> void:
 if buck>0.:
  buck=maxf(0.,buck-delta)
  var t:=1.-buck/.58
  field.position=takeoff.lerp(landing,smoothstep(0.,1.,t))+Vector3.UP*sin(t*PI)*.24
  field.avatar.rotation.z=sin(t*PI)*.29
  field.avatar.animate(delta,Vector3.ZERO,false,"buck",1.-t,field.world)
  if buck<=0.:field.avatar.rotation.z=0.;field.avatar.reset_feet()
  _follow()
  return
 if not is_instance_valid(node):
  finish(false)
  return
 time+=delta
 var visual: Node3D=mounted["visual"]
 var kind: String=mounted["kind"]
 var stamina: float=7.5 if kind=="horse" else 4.2 if kind=="cow" else 3.0
 if kind!="horse":stamina+=float(node.data.get("bond",0))*.043
 balance+=delta*(1.18 if axis.length_squared()>.1 else .52)
 if balance>=stamina:
  finish(true)
  return
 if balance>=stamina-1.4 and balance-delta*1.18<stamina-1.4:
  field.game.hud.show_toast(mounted["name"]+"开始甩身 · 按 R 下来")
 var camera: Camera3D=field.world.camera
 var direction:=Vector2(camera.global_basis.x.x,camera.global_basis.x.z)*axis.x-Vector2(camera.global_basis.z.x,camera.global_basis.z.z).normalized()*axis.y
 var current:=Vector2(node.position.x,node.position.z)
 var moving:=false
 if direction.length_squared()>.01:
  var yaw:=rotate_toward(visual.rotation.y,atan2(direction.x,direction.y),delta*3.5)
  var speed: float=2.25 if kind=="horse" else 1.24 if kind=="cow" else .94
  var next:=current+Vector2(sin(yaw),cos(yaw))*speed*minf(delta,.05)
  if direction.normalized().dot(Vector2(sin(yaw),cos(yaw)))>.20 and _can_move(next,yaw):
   var at: Vector3=field.world.ground_position(next)
   if not mounted.has("wild"):
    at.y=field.world.animal_floor_height(kind,next.x,next.y,node.life_scale)+.025
   node.position=at
   moving=true
  elif _can_move(current,yaw):
   visual.rotation.y=yaw
  if moving:visual.rotation.y=yaw
 var animation: AnimationPlayer=mounted["wild"]["animation"] if mounted.has("wild") else node.animation
 var clip: String="Walk" if moving else "Idle"
 if animation.has_animation(clip) and animation.current_animation!=clip:animation.play(clip,.20)
 animation.speed_scale=1.
 if mounted.has("wild"):
  mounted["wild"]["facing"]=visual.rotation.y
 else:
  node._facing=visual.rotation.y
 movement_speed=move_toward(movement_speed,1. if moving else 0.,delta*4.)
 var seat: float=mounted["height"]*(.68 if kind=="horse" else .71)
 var sway:=sin(time*8.)*.025*movement_speed
 field.position=node.position+Vector3.UP*(seat+sway)
 field.rotation.y=visual.rotation.y
 field.heading=visual.rotation.y
 field.avatar.animate(delta,Vector3.ZERO,false,"ride",movement_speed,field.world)
 _follow()

func _can_move(point: Vector2,yaw: float) -> bool:
 if mounted.has("wild"):
  var forest=field.world.details.wildlife
  return forest.motion.body_clear(mounted["wild"],point,yaw)
 var floor_point: Vector3=field.world.ground_position(point)
 return field.world.animal_point_clear(mounted["kind"],point,node.radius) and node.spacing.allows(floor_point,yaw)

func finish(thrown: bool) -> void:
 if mounted.is_empty():
  if buck>0.:
   field.position=landing
   field.avatar.rotation.z=0.
   buck=0.
  return
 var old:=mounted
 var actor:=node
 mounted={}
 var target:=origin
 if is_instance_valid(actor):
  var centre:=Vector2(actor.position.x,actor.position.z)
  var yaw: float=old["visual"].rotation.y
  var margin: float=.72 if old.has("wild") else actor.spacing.extent+field.RADIUS+.09
  for offset in [PI*.5,-PI*.5,PI,0.,PI*.75,-PI*.75]:
   var point:=centre+Vector2(sin(yaw+offset),cos(yaw+offset))*margin
   if not _landing_clear(centre,point):continue
   target=field.world.ground_position(point)
   break
  if old.has("wild"):
   var animal: Dictionary=old["wild"]
   animal["mounted"]=false
   animal["mode"]="idle";animal["timer"]=1.2;animal["velocity"]=Vector2.ZERO
   if thrown:field.world.details.wildlife._play(animal,"Jump")
  else:
   actor.end_field_action(actor.position)
   if thrown:actor._play("Jump")
 node=null
 field.velocity=Vector2.ZERO
 if thrown:
  takeoff=field.position;landing=target;buck=.58
  field.last_action="bucked"
  field.game.hud.show_toast(old["name"]+"甩了甩身，把小人颠了下来")
 else:
  field.position=target
  field.avatar.reset_feet()
 _follow()

func _landing_clear(start: Vector2,end: Vector2) -> bool:
 var count:=maxi(1,ceili(start.distance_to(end)/.065))
 var previous:=start
 for i in range(1,count+1):
  var point:=start.lerp(end,float(i)/count)
  if not field._clear(point,previous):return false
  previous=point
 return true

func _follow() -> void:
 field.game._camera_target=field.position+Vector3.UP*.48
 field.game._camera_dirty=true
