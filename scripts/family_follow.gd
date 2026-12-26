extends RefCounted

var actor: Node3D
var timer:=0.0
var following_seconds:=0.0

func setup(animal: Node3D) -> void:actor=animal;timer=float(animal.animal_id%5)*.18

func parent_actor() -> Node3D:
 var wanted:=int(actor.data.get("parent_id",-1))
 var fallback: Node3D=null
 for other in actor.get_parent().get_children():
  if other==actor or not other is Node3D or not is_instance_valid(other):continue
  if not other.get("data") is Dictionary or Farm.is_baby(other.data):continue
  var wanted_type: String="chicken" if actor.data["type"]=="chick" else str(actor.data["type"])
  if other.data["type"]!=wanted_type or actor.world.animal_zone(other.habitat_key)!=actor.world.animal_zone(actor.habitat_key):continue
  if other.field_handled or other.field_attending or (other.adventure and other.adventure.phase!="home"):continue
  if other.animal_id==wanted:return other
  if fallback==null or other.animal_id<fallback.animal_id:fallback=other
 return fallback

func tick(delta: float) -> void:
 if not Farm.is_baby(actor.data) or actor.state not in ["walk","idle"] or Farm.is_night() or Farm.weather=="rain":return
 var parent:=parent_actor()
 if not parent:return
 if float(actor.data["hunger"])<65. or float(actor.data["thirst"])<65.:return
 var ordinal:=0
 for other in actor.get_parent().get_children():
  if other==actor:break
  if other.get("data") is Dictionary and Farm.is_baby(other.data) and other.data["type"]==actor.data["type"] and actor.world.animal_zone(other.habitat_key)==actor.world.animal_zone(actor.habitat_key):ordinal+=1
 var forward:=Vector2(sin(parent.visual.rotation.y),cos(parent.visual.rotation.y))
 var lateral:=Vector2(forward.y,-forward.x)
 var gap:=.66+floorf(ordinal/2.)*.34
 var goal:=Vector2(parent.position.x,parent.position.z)-forward*gap+lateral*(.27 if ordinal%2 else -.27)
 goal=actor.world.animal_free_point(actor.habitat_key,goal,actor.radius)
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
