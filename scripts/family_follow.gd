extends RefCounted

var actor: Node3D
var timer:=0.0
var following_seconds:=0.0

func setup(animal: Node3D) -> void:actor=animal;timer=float(animal.animal_id%5)*.18

func parent_actor() -> Node3D:
 var wanted:=int(actor.data.get("parent_id",-1))
 var fallback: Node3D=null
 for other in actor.get_parent().get_children():
  if other==actor or Farm.is_baby(other.data):continue
  if other.animal_id==wanted:return other
  if other.data["type"]==("chicken" if actor.data["type"]=="chick" else "duck"):fallback=other
 return fallback

func tick(delta: float) -> void:
 if not Farm.is_baby(actor.data) or actor.state not in ["walk","idle"] or Farm.is_night() or Farm.weather=="rain":return
 var parent:=parent_actor()
 if not parent:return
 if float(actor.data["hunger"])<65. or float(actor.data["thirst"])<65.:return
 var ordinal:=0
 for other in actor.get_parent().get_children():
  if other==actor:break
  if Farm.is_baby(other.data) and other.data["type"]==actor.data["type"]:ordinal+=1
 var forward:=Vector2(sin(parent.visual.rotation.y),cos(parent.visual.rotation.y))
 var lateral:=Vector2(forward.y,-forward.x)
 var gap:=.66+floorf(ordinal/2.)*.34
 var goal:=Vector2(parent.position.x,parent.position.z)-forward*gap+lateral*(.27 if ordinal%2 else -.27)
 goal=actor.world.animal_free_point(actor.data["type"],goal,actor.radius)
 var distance:=Vector2(actor.position.x,actor.position.z).distance_to(goal)
 if distance<.40:
  if actor.state=="walk":actor.state="idle";actor._route.clear();actor._velocity=Vector3.ZERO;actor._play("Idle")
  actor.state_time=maxf(actor.state_time,1.8)
  return
 timer-=delta
 if timer>0:return
 timer=.85+float(ordinal%3)*.12
 if actor.state=="idle" or Vector2(actor._goal.x,actor._goal.z).distance_to(goal)>.45:
  actor._set_target(actor.world.ground_position(goal));actor.state="walk";actor.state_time=15.
  following_seconds+=timer
