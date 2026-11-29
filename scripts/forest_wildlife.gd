extends Node3D

const Stream=preload("res://scripts/valley_stream.gd")
const Land=preload("res://scripts/compact_land.gd")
var world: Node3D
var animals: Array[Dictionary]=[]
var blockers: Array[Vector3]=[]
var stations: Array[Dictionary]=[]
var navigation: AStarGrid2D
var motion: RefCounted
var drink_visits:=0
var forage_visits:=0
var visited_actors: Dictionary={}
var _rng:=RandomNumberGenerator.new()
var _water_schedule:=0.0
var _water_route_budget=0

func setup(land: Node3D,obstacles: Array[Vector3]=[]) -> void:
 world=land;name="ForestWildlife";_rng.seed=73165;blockers=obstacles
 motion=preload("res://scripts/forest_navigation.gd").new();motion.setup(world,blockers,animals);navigation=motion.grid
 _drinking_places()
 var specs: Array=[
  ["deer_forest",1.36,Vector4(-14.7,-13.0,1.0,.65),.2,""],
  ["deer_forest",1.16,Vector4(7.4,-12.9,.9,.60),2.0,""],
  ["deer_forest",1.27,Vector4(-6.7,-15.3,1.2,.9),4.3,""],
  ["deer_forest",1.12,Vector4(-12.6,-18.3,.9,.6),.9,""],
  ["horse",1.60,Vector4(-12,-14.0,1.1,.65),2.1,""],
  ["horse",1.52,Vector4(-4.8,-14.4,1.2,.7),.7,"brown"],
  ["goata",1.12,Vector4(3,-17.1,.9,.65),3.3,""],
  ["goata",1.08,Vector4(12,-18.8,.8,.6),5.2,"dark"]]
 # This goat belongs to the valley, with natural forage and stream water.
 var wild_goats: Array=Farm.wild_residents if not Farm.wild_residents.is_empty() else [{"name":"野生山羊","variant":"dark"}]
 var valley_start:=specs.size()
 for j in wild_goats.size():
  specs.append(["goata",1.04,Vector4(-16.3+j*1.1,-19.4-j*.8,.86,.72),1.4+j*.7,wild_goats[j].get("variant","dark")])
 for i in specs.size():
  var data: Array=specs[i];var actor:=Node3D.new();actor.name="Forest_%s_%d"%[data[0],i];add_child(actor)
  var visual: Node3D=load("res://assets/animals/%s.glb"%data[0]).instantiate();actor.add_child(visual)
  world.adapt_animal_materials(visual,data[0],data[4])
  var box:=_bounds(visual);var scale_value: float=data[1]/maxf(.01,box.size.y)
  visual.scale*=scale_value;visual.position.y=-box.position.y*scale_value
  # Imported rigs are rooted behind the centre of their silhouette. Centre the
  # presentation inside the navigation body so two facing muzzles cannot overlap.
  visual.position.x=-box.get_center().x*scale_value;visual.position.z=-box.get_center().z*scale_value
  for mesh in visual.find_children("*","MeshInstance3D",true,false):
   mesh.set_instance_shader_parameter("woodland_coat",1.0 if data[4]=="dark" else .0)
  var animation: AnimationPlayer=visual.find_child("AnimationPlayer",true,false)
  for clip in animation.get_animation_list():
   if clip!="RESET":animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
  animation.play("Idle",0.);animation.seek(i*.23,true);animation.advance(0.)
  var skeleton: Skeleton3D=visual.find_child("*Skeleton*",true,false)
  var drink_pose=preload("res://scripts/forest_drink_pose.gd").new();skeleton.add_child(drink_pose)
  var route: Vector4=data[2];var home: Vector2=motion.free_point(Vector2(route.x,route.y))
  var p: Vector2=motion.free_point(home+Vector2(sin(data[3])*route.z,cos(data[3])*route.w))
  actor.position=world.ground_position(p)+Vector3(0,.008,0)
  var turn_radius:=Vector2(box.size.x,box.size.z).length()*scale_value*.50+.055
  var radius:=box.size.x*scale_value*.50+.055
  var half_length:=maxf(.06,turn_radius-radius)
  var animal: Dictionary={"node":actor,"visual":visual,"animation":animation,"type":data[0],"variant":data[4],"height":data[1],"route":route,"home":home,"phase":data[3],"timer":0.,"thirst":3.+i*13.,"mode":"roam","clip":"Idle","path":[],"station":-1,"quiet":false,"index":i,
   "radius":radius,"half_length":half_length,"facing":float(data[3]),"walk_speed":.55+float(data[1])*.16,"run_speed":float(data[1])*1.45,"velocity":Vector2.ZERO,"actual_speed":0.,"running":false,"canter":false,"blocked":0.,"progress":0.,"best_distance":INF,"replans":0,"wait":0.,"run_time":0.}
  animals.append(animal);animal["drink_pose"]=drink_pose
  if i>=valley_start:animal["wild_resident"]=wild_goats[i-valley_start].duplicate(true);animal["mountain_goat"]=true
  animal["turn_radius"]=turn_radius
  animal["motion_margin"]=0.
  animal["base_visual_position"]=visual.position
  var support: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/animals/rest_profiles.json"))[data[0]]
  animal["rest_offset"]=-float(support["low"][1])*float(data[1])-.002
  animal["water_diagnostic"]={"requests":0,"shore_reject":0,"reserved_reject":0,"body_reject":0,"route_reject":0,"booked":0}
  p=motion.free_point(p,animal);actor.position=world.ground_position(p)+Vector3(0,.008,0);visual.rotation.y=animal["facing"]
  animal["home"]=motion.free_point(home,animal)
  var grounding=preload("res://scripts/forest_grounding.gd").new();grounding.world=world;grounding.animal=animal;skeleton.add_child(grounding);animal["grounding"]=grounding
  skeleton.move_child(grounding,drink_pose.get_index())
  drink_pose.nose_local=grounding.nose_local
  var mood:=preload("res://scripts/animal_mood.gd").new();mood.setup(actor,float(data[1])+.20,100+i);animal["mood"]=mood
  _forage(animal)
 var contacts=preload("res://scripts/forest_contact_shadows.gd").new();add_child(contacts);contacts.setup(world,animals)

func _bounds(node: Node3D) -> AABB:
 var box:=AABB();var first:=true
 for child in node.find_children("*","MeshInstance3D",true,false):
  if child.skin==null:continue
  var found: AABB=child.mesh.get_aabb();box=found if first else box.merge(found);first=false
 return box

func _clear(p: Vector2) -> bool:return motion.point_clear(p)
func _free_point(p: Vector2) -> Vector2:return motion.free_point(p)

func _drinking_places() -> void:
 var rows: Array=Stream.data()["samples"]
 for i in [36,62,77,91,103]:
  var row: Dictionary=rows[i];var next: Dictionary=rows[i+1]
  var tangent:=Vector2(next["x"]-row["x"],next["z"]-row["z"]).normalized()
  var water:=Vector2(row["x"],row["z"])
  var shore:=_free_point(water+Vector2(tangent.y,-tangent.x)*(row["width"]+.62))
  var inward: Vector2=(shore-water).normalized()
  var sip: Vector2=water+inward*maxf(.05,row["width"]-.035)
  stations.append({"bank":shore,"water":water,"sip":sip,"occupant":-1,"row":i})

func _route(a: Dictionary,goal: Vector2,mode: String,goal_facing: float=INF) -> bool:
 if not motion.route(a,goal,mode,false,goal_facing):return false
 var p:=Vector2(a["node"].position.x,a["node"].position.z)
 a["canter"]=not a["quiet"] and p.distance_to(a["goal"])>3.3 and (mode=="to_water" or _rng.randf()<.35)
 return true

func _play(a: Dictionary,clip: String) -> void:
 if a["clip"]!=clip:a["clip"]=clip;a["animation"].play(clip,.30 if clip=="Eat" else .20)

func _forage(a: Dictionary) -> void:
 a["timer"]=_rng.randf_range(1.4,2.5)
 if a["mode"]=="yield_wait" and a.has("yield_goal"):
  if _route(a,a["yield_goal"],a["yield_mode"],a.get("yield_goal_facing",INF)):return
  a["timer"]=1.5;return
 if a["thirst"]<=0 and not a["quiet"]:
  # Wait in the home clearing until a bank position is reserved. Sending the
  # whole thirsty herd toward the same narrow river approach blocks the queue.
  var current:=Vector2(a["node"].position.x,a["node"].position.z)
  if current.distance_to(a["home"])>.65 and _route(a,a["home"],"waiting_water"):return
  a["mode"]="idle";a["path"]=[];a["timer"]=2.;_play(a,"Idle");return
 var route: Vector4=a["route"]
 for attempt in 2:
  a["phase"]+=_rng.randf_range(.8,1.7)
  var excursion:=2.8 if _rng.randf()<.32 else .0
  var goal: Vector2=a["home"]+Vector2(sin(a["phase"])*(route.z+excursion),cos(a["phase"])*(route.w+excursion))
  if _route(a,goal,"roam"):return
 a["mode"]="idle";a["path"]=[];a["timer"]=1.;_play(a,"Idle")

func _seek_water(a: Dictionary) -> bool:
 var p:=Vector2(a["node"].position.x,a["node"].position.z);var available: Array=[]
 a["water_diagnostic"]["requests"]+=1
 for i in stations.size():
  if stations[i]["occupant"]<0:available.append(i)
 available.sort_custom(func(i,j):return p.distance_squared_to(stations[i]["bank"])<p.distance_squared_to(stations[j]["bank"]))
 for i in available:
  for offset in [0,-3,3,-6,6]:
   var closest:=maxf(.50,float(a["height"])*.27+.15)
   for stand in [closest,.72,.88]:
    if _water_route_budget<=0:return false
    if _reserve_water(a,i,int(stations[i]["row"])+offset,stand):return true
 return false

func _reserve_water(a: Dictionary,slot: int,row_index: int,stand: float) -> bool:
 var rows: Array=Stream.data()["samples"];var row: Dictionary=rows[row_index];var next: Dictionary=rows[row_index+1]
 var tangent:=Vector2(next["x"]-row["x"],next["z"]-row["z"]).normalized()
 var outward:=Vector2(tangent.y,-tangent.x);var center:=Vector2(row["x"],row["z"])
 var facing:=atan2(-outward.x,-outward.y)
 var point: Vector2=motion.free_point(center+outward*(row["width"]+stand),a,facing,7)
 var shore:=Stream.sample(point).x;var metrics: Dictionary=a["water_diagnostic"]
 # Keep forest visitors on their own bank, rather than choosing a clear point
 # across the stream and sending a horse on a long detour around its source.
 if shore<.49 or shore>.95 or (point-center).dot(outward)<float(row["width"])+.30:metrics["shore_reject"]+=1;return false
 for other in animals:
  if other==a or other["station"]<0:continue
  var span: float=motion.envelope(a)+motion.envelope(other)+.40
  if point.distance_to(stations[other["station"]]["bank"])<span:metrics["reserved_reject"]+=1;return false
 var e:=.06
 var normal:=Vector2(Stream.sample(point+Vector2(e,0)).x-Stream.sample(point-Vector2(e,0)).x,Stream.sample(point+Vector2(0,e)).x-Stream.sample(point-Vector2(0,e)).x).normalized()
 facing=atan2(-normal.x,-normal.y)
 if not motion.body_clear(a,point,facing):metrics["body_reject"]+=1;return false
 _water_route_budget-=1
 if not _route(a,point,"to_water",facing):metrics["route_reject"]+=1;return false
 stations[slot]["bank"]=point;stations[slot]["sip"]=point-normal*(shore+.025);stations[slot]["water"]=point-normal*(shore+row["width"])
 stations[slot]["occupant"]=a["index"];a["station"]=slot;a["water_deadline"]=180.;metrics["booked"]+=1;return true

func _release(a: Dictionary) -> void:
 if a["station"]>=0:stations[a["station"]]["occupant"]=-1;a["station"]=-1

func _travel(a: Dictionary,delta: float) -> bool:
 if float(a["wait"])>0:
  a["wait"]=maxf(0.,float(a["wait"])-delta);a["actual_speed"]=0.;_play(a,"Idle");return false
 var arrived: bool=motion.move(a,delta)
 if arrived:a["actual_speed"]=0.;a["velocity"]=Vector2.ZERO;return true
 if not motion.recover(a):_release(a);_play(a,"Idle");return false
 _play(a,"Run" if a["running"] else ("Walk" if a["actual_speed"]>.045 else "Idle"))
 if a["running"]:a["run_time"]+=delta
 return arrived

func tick(delta: float) -> void:
 visible=world.background_land.visible
 if Farm.paused:
  for a in animals:a["animation"].speed_scale=0
  return
 var remaining:=minf(delta,.5)
 while remaining>.00001:
  var step:=minf(.05,remaining);_step(step);remaining-=step

func _step(delta: float) -> void:
 _water_schedule-=delta
 if _water_schedule<=0 and Farm.weather!="rain":
  _water_schedule=.7
  var queue: Array=animals.filter(func(a):return a["thirst"]<=0 and a["station"]<0 and not a.get("mounted",false) and not _resting_now(a))
  # Finish the herd's first visits before allowing repeat drinkers to reserve
  # the bank again. A distant, larger animal otherwise loses every opening.
  if queue.any(func(a):return not visited_actors.has(a["index"])):
   queue=queue.filter(func(a):return not visited_actors.has(a["index"]))
  queue.sort_custom(func(a,b):
   if visited_actors.has(a["index"])!=visited_actors.has(b["index"]):return not visited_actors.has(a["index"])
   return a["thirst"]<b["thirst"])
  # A single fair request per turn avoids dozens of path searches in one
  # render frame. Every thirsty animal retains its place in the queue.
  queue.sort_custom(func(a,b):
   if visited_actors.has(a["index"])!=visited_actors.has(b["index"]):return not visited_actors.has(a["index"])
   return int(a["water_diagnostic"]["requests"])<int(b["water_diagnostic"]["requests"]))
  if not queue.is_empty() and not stations.all(func(s):return s["occupant"]>=0):
   _water_route_budget=2;_seek_water(queue[0])
 for a in animals:
  if a.get("mounted",false):continue
  a["water_priority"]=1000 if not visited_actors.has(a["index"]) and a["thirst"]<=0 else 0
  # A detour may finish in idle after giving way. It must not keep a drinking
  # place reserved forever while waiting at home instead of travelling to water.
  if a["station"]>=0 and a["mode"] not in ["to_water","drink","yield","yield_wait"]:_release(a)
  if a["path"].is_empty():a["running"]=false
  a["motion_margin"]=move_toward(float(a["motion_margin"]),float(a["height"])*.24 if a["running"] else .0,delta*float(a["height"])*.8)
  var pose: SkeletonModifier3D=a["drink_pose"]
  var quiet:=_resting_now(a)
  if quiet and not a["quiet"]:
   _release(a);a["canter"]=false
   if Vector2(a["node"].position.x,a["node"].position.z).distance_to(a["home"])<=.45:
    a["path"]=[];a["mode"]="idle";a["timer"]=99.
   elif not _route(a,a["home"],"return"):a["path"]=[];a["mode"]="idle";a["timer"]=1.;_play(a,"Idle")
  a["quiet"]=quiet
  if not quiet:a["thirst"]-=delta
  if a["mode"] in ["to_water","yield","yield_wait"] and a["station"]>=0:
   a["water_deadline"]-=delta
   if a["water_deadline"]<=0:_release(a);a["thirst"]=6.;a["mode"]="idle";a["path"]=[];a["timer"]=1.;_play(a,"Idle")
  if a["station"]>=0:
   var sip: Vector2=stations[a["station"]]["sip"]
   pose.water_point=Vector3(sip.x,Stream.sample(sip).y+.012,sip.y)
  if a["mode"]=="graze":
   var ahead:=Vector3(sin(a["facing"]),0,cos(a["facing"]))*float(a["height"])*.44
   var p: Vector3=a["node"].position+ahead
   pose.water_point=Vector3(p.x,world.height_at(p.x,p.z)+.03,p.z)
  pose.influence=move_toward(pose.influence,1.0 if a["mode"]=="drink" else (.72 if a["mode"]=="graze" else .0),delta*1.25)
  a["mood"].tick(delta,a["mode"] in ["idle","graze"],quiet)
  if a["mode"]=="graze":
   a["timer"]-=delta;a["velocity"]=Vector2.ZERO;a["actual_speed"]=0.
   if a["timer"]<=0:_forage(a)
  elif a["mode"]=="drink":
   a["timer"]-=delta;a["actual_speed"]=0.;a["velocity"]=Vector2.ZERO
   var point: Vector2=stations[a["station"]]["water"]-Vector2(a["node"].position.x,a["node"].position.z)
   var yaw:=rotate_toward(float(a["facing"]),atan2(point.x,point.y),delta*2.0)
   if motion.body_clear(a,Vector2(a["node"].position.x,a["node"].position.z),yaw):a["facing"]=yaw;a["visual"].rotation.y=yaw
   if a["timer"]<=0:
    _release(a);a["thirst"]=_rng.randf_range(160,280)
    if not _route(a,a["home"],"return"):a["mode"]="idle";a["timer"]=1.;_play(a,"Idle")
  else:
   if not a["path"].is_empty() or a["mode"]=="to_water":
    if _travel(a,delta):
     if a["mode"]=="to_water":
      a["mode"]="drink";a["timer"]=_rng.randf_range(7,11);_play(a,"Eat")
      drink_visits+=1;visited_actors[a["index"]]=true
     elif a["mode"]=="yield":a["mode"]="yield_wait";a["timer"]=3.5;_play(a,"Idle")
     elif not quiet and a["thirst"]>12. and _rng.randf()<.70:
      a["mode"]="graze";a["timer"]=_rng.randf_range(5.,9.);_play(a,"Eat");forage_visits+=1
     else:a["mode"]="idle";a["timer"]=_rng.randf_range(1.5,4.5);_play(a,"Idle")
   elif not quiet:
    a["timer"]-=delta
    if a["timer"]<=0:_forage(a)
   elif Vector2(a["node"].position.x,a["node"].position.z).distance_to(a["home"])>.35:
    a["timer"]-=delta
    if a["timer"]<=0 and not _route(a,a["home"],"return"):a["timer"]=1.
  if quiet and a["path"].is_empty() and Vector2(a["node"].position.x,a["node"].position.z).distance_to(a["home"])<.45:
   a["mode"]="idle";_play(a,"RanchSleep")
  elif a["clip"]=="RanchSleep":_play(a,"Idle")
  var resting: bool=a["clip"]=="RanchSleep"
  a["rest_blend"]=move_toward(float(a.get("rest_blend",0.)),1. if resting else 0.,delta*4.)
  var base: Vector3=a["base_visual_position"]
  a["visual"].position.x=base.x*(1.-a["rest_blend"])
  a["visual"].position.z=base.z*(1.-a["rest_blend"])
  a["visual"].position.y=base.y+float(a["rest_offset"])*a["rest_blend"]
  if not is_equal_approx(float(a.get("eye_closure",-1.)),float(a["rest_blend"])):
   a["eye_closure"]=a["rest_blend"]
   for mesh in a["visual"].find_children("*","MeshInstance3D",true,false):mesh.set_instance_shader_parameter("eye_closure",float(a["rest_blend"]))
  var animation: AnimationPlayer=a["animation"]
  if a["clip"] in ["Walk","Run"]:
   var cycle:=float(a["height"])*(.96 if a["clip"]=="Run" else .52)
   animation.speed_scale=clampf(float(a["actual_speed"])*animation.get_animation(a["clip"]).length/cycle,.18,1.6)*(-1. if a.get("backing",false) else 1.)
  else:animation.speed_scale=.78 if a["clip"]=="Eat" else .85
 motion.separate()

func _resting_now(a: Dictionary) -> bool:
 # Three staggered groups trade short night watches. Deer, horses and goats
 # can still browse or visit water while their neighbours rest.
 return Farm.weather=="rain" or Farm.is_night() and posmod(int(a["index"])+floori(Farm.minute/80.),3)!=0

func contact_records() -> Array:
 var records: Array=[]
 for a in animals:records.append({"position":a["node"].position,"animal_id":1000+int(a["index"]),"radius":float(a["radius"])+float(a["half_length"])*.3})
 return records

