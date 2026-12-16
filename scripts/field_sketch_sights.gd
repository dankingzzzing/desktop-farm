extends RefCounted

# Called only on N, never from the game loop. The visible instances provide
# both the subject and its colour, including butterflies on player bouquets.
const LEAVES:={
 "wings":["花间蝶","长出翅膀的花","花瓣飞走了，花还在。笔尖停了一会儿，它又落了回来。","在院子里种一丛花，退开两步，看看谁会来访。"],
 "boat":["雨中泊舟","两支搁下的桨","一滴雨先到船舷，另一滴落在水里。我给它们各画了一个圈。","沿屋后的林间小路往北，湖边的木栈桥一直通到水上。"],
 "glow":["林间萤火","漏下来的星星","最初只点了一笔。等墨水干了，草丛里又亮了一笔。","不下雨的夜里，沿屋后的林缘慢慢走，别只顾着抬头。"]
}

static func clue() -> String:
 if Farm.weather=="rain":return "雨里，往北湖的栈桥上走几步，看看停着的小船。"
 if Farm.minute>=1200. or Farm.minute<360.:return "屋后的林子亮起了小灯，试着把萤火画下来。"
 if Farm.minute>=450. and Farm.minute<1080.:return "花间有翅膀一闪？退开一步，也许能看清蝴蝶。"
 return "晴天看花间的蝶，雨天去北湖，入夜再回到林缘。"

static func rank(field: Node3D,point: Vector3,reach: float,best: float) -> float:
 var camera: Camera3D=field.world.camera
 if not field.can_reach(point,reach) or not camera.is_position_in_frustum(point):return INF
 var distance:=field.global_position.distance_to(point)
 var score:=distance
 if field.first_person.active:
  var view:=camera.get_viewport().get_visible_rect()
  var offset:=camera.unproject_position(point).distance_to(view.get_center())/view.size.y
  if offset>.19:return INF
  score=offset+distance*.006
 if score>=best:return INF
 if not field.first_person.target.reachable({"kind":"sketch","point":point,"reach":reach}):return INF
 var eye: Vector3=field.global_position+Vector3.UP*field.first_person.EYE_HEIGHT
 for i in range(1,12):
  var p: Vector3=eye.lerp(point,i/12.)
  if field.world.height_at(p.x,p.z)>p.y:return INF
 return score

static func look(field: Node3D,cutoff: float=INF) -> Dictionary:
 if Farm.weather=="rain":
  var pier: Node3D=field.world.lake_harbor
  var here:=Vector2(field.position.x,field.position.z)
  if not pier.is_visible_in_tree() or not is_finite(pier.deck_height(here)):return {}
  var seats: MeshInstance3D=pier.boat.get_node_or_null("CarvedSeats")
  if not seats or not seats.mesh or not seats.is_visible_in_tree():return {}
  var point:=seats.to_global(seats.get_aabb().get_center())
  return {"scene":"boat"} if is_finite(rank(field,point,4.8,cutoff)) else {}
 # Dusk and dawn are fades. Follow the actual rendered subjects rather
 # than hard-coding cutoffs that would miss fireflies in the half-light.
 var butterfly:=_observe(field,field.game.decorating.wings,false,cutoff)
 return butterfly if not butterfly.is_empty() else _observe(field,field.world.details.woodland.fireflies,true,cutoff)

static func _observe(field: Node3D,swarm: MultiMeshInstance3D,night: bool,best: float) -> Dictionary:
 if not swarm.is_visible_in_tree() or not swarm.multimesh or not swarm.multimesh.mesh:return {}
 var mesh:=swarm.multimesh
 var count:=mesh.visible_instance_count if mesh.visible_instance_count>=0 else mesh.instance_count
 var time:=0.
 var brightness:=1.
 if night:
  time=swarm.material_override.get_shader_parameter("forest_time")
  brightness=swarm.material_override.get_shader_parameter("night_amount")
 var grove: Node3D=field.world.details.woodland
 var radius:=3.6 if night else 2.8
 var sight: Dictionary={}
 for i in count:
  var point:=swarm.to_global(grove.fly_points[i] if night else swarm.subjects[i].position)
  if not field.can_reach(point,radius):continue
  if night:
   # firefly.gdshader: dark quads aren't glowing insects.
   var phase: float=grove.fly_seeds[i]*39.7
   var wave:=sin(time*(1.1+fposmod(phase,1.)*1.4)+phase)
   if brightness*pow(.5+.5*wave,3.)<.16:continue
  elif swarm.subjects[i].scale_on_screen<.25:continue
  var score:=rank(field,point,radius,best)
  if not is_finite(score):continue
  best=score
  sight={"scene":"glow"} if night else {"scene":"wings","blue":swarm.subjects[i].phase/TAU<.43}
 return sight
