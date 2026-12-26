extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
var world: Node3D
var school: MultiMeshInstance3D
var river:=false
var species_schools: Array[MultiMeshInstance3D]=[]
var fish: Array[Dictionary]=[]
var rng:=RandomNumberGenerator.new()
var previous_time:=0.0

func setup(land: Node3D,instances: MultiMeshInstance3D,in_stream: bool) -> void:
 world=land;school=instances;river=in_stream;rng.seed=180731 if river else 39027
 var count:=school.multimesh.instance_count
 species_schools.append(school)
 for asset in ["river_crucian","river_dace"]:
  var source: Node3D=load("res://assets/environment/%s.glb"%asset).instantiate()
  var mesh: Mesh=world._bake_mesh(source);source.free()
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh
  var node:=MultiMeshInstance3D.new();node.name=asset;node.multimesh=mm;node.material_override=world.fish_material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;school.get_parent().add_child(node);species_schools.append(node)
 # Store each fish only in its own species mesh. Zero-scale copies in the
 # other two meshes used to submit their vertices and widen culling bounds.
 for species in species_schools.size():
  species_schools[species].multimesh.instance_count=ceili((count-species)/3.)
 for i in count:
  var p: Vector2
  if river:
   var row: Dictionary=Stream.data()["samples"][18+i*9]
   p=Vector2(row["x"],row["z"])
  else:p=Layout.POND_CENTRE+Vector2.from_angle(i*2.399)*(.45+i*.26)
  var a: Dictionary={"p":p,"y":_surface(p)-.26,"heading":rng.randf()*TAU,"angular_speed":0.,"speed":0.,"timer":0.,"goal":p,"mode":"cruise","scale":rng.randf_range(.64,.86) if river else rng.randf_range(.88,1.12),"depth":rng.randf_range(.22,.40),"turns":0,"stops":0,"goals":0,"travel":0.,"avoid_time":0.,"avoid_goal":p}
  a["y"]=clampf(float(a["y"]),world.height_at(p.x,p.y)+.105,_surface(p)-.115)
  fish.append(a);_new_goal(a)
  var bounds: AABB=species_schools[i%3].multimesh.mesh.get_aabb()
  a["body_above"]=maxf(.115,bounds.end.y*float(a["scale"])+.026)
  a["body_below"]=maxf(.105,-bounds.position.y*float(a["scale"])+.026)
  a["y"]=clampf(float(a["y"]),world.height_at(p.x,p.y)+float(a["body_below"]),_surface(p)-float(a["body_above"]))
  var paint:=Color(i*.137,rng.randf(),float(i%3)/2.,1)
  species_schools[i%3].multimesh.set_instance_custom_data(floori(i/3.),paint)
 _draw()

func _surface(p: Vector2) -> float:
 return Stream.sample(p).y if river else Layout.POND_WATER_Y

# Query the channel only once for shore, surface and bed. Keep the bed in
# float precision for the vertical clamp; INF means the probe was rejected.
func _clear_bed(p: Vector2,margin: float,channel: Vector2=Vector2.INF,pond_distance: float=INF) -> float:
 var surface:=Layout.POND_WATER_Y
 if river:
  if channel==Vector2.INF:channel=Stream.sample(p)
  if channel.x>=-margin:return INF
  surface=channel.y
 else:
  if pond_distance==INF:pond_distance=Layout.pond_distance(p)
  if pond_distance>=-margin:return INF
 var bed: float=world.height_at(p.x,p.y,channel,pond_distance)
 return bed if surface-bed>.35 else INF

func _clear(p: Vector2,margin: float=.28) -> bool:
 return _clear_bed(p,margin)!=INF

func _new_goal(a: Dictionary) -> void:
 var p: Vector2=a["p"]
 a["mode"]="forage" if rng.randf()<.22 else ("drift" if rng.randf()<.20 else "cruise")
 a["timer"]=rng.randf_range(1.8,4.8) if a["mode"]!="cruise" else rng.randf_range(6.,13.)
 a["depth"]=rng.randf_range(.24,.40);a["goals"]+=1
 if a["mode"]!="cruise":a["stops"]+=1
 var best:=p;var best_score:=-INF
 var forward:=Vector2(sin(a["heading"]),cos(a["heading"]))
 # All 24 candidates have the same starting point and nearest stream row.
 var closest:=0
 var rows: Array=[]
 if river:
  rows=Stream.data()["samples"]
  var distance:=INF
  for j in range(8,rows.size()-10,3):
   var d:=p.distance_squared_to(Vector2(rows[j]["x"],rows[j]["z"]))
   if d<distance:distance=d;closest=j
 for attempt in 24:
  var q: Vector2
  if river:
   var row: Dictionary=rows[clampi(closest+rng.randi_range(-30,30),10,rows.size()-12)]
   q=Vector2(row["x"],row["z"])+Vector2(rng.randf_range(-.22,.22),rng.randf_range(-.18,.18))
  else:q=Layout.POND_CENTRE+Vector2(rng.randf_range(-2.7,2.7),rng.randf_range(-2.6,2.8))
  if q.distance_to(p)<.65 or not _clear(q,.40):continue
  var score:=q.distance_to(p)*.35+forward.dot((q-p).normalized())*.6+rng.randf()*.6
  if score>best_score:best=q;best_score=score
 a["goal"]=best

# A well-placed bait draws nearby fish. A rough entry or a hook sends
# them away. Steering and bank avoidance remain in the normal swim loop.
func react(at: Vector2,feeding: bool) -> void:
 for a in fish:
  var p: Vector2=a.p
  var distance:=p.distance_to(at)
  if distance>(2.8 if feeding else 1.45):continue
  var heading:=p.direction_to(at)
  if heading.is_zero_approx():heading=Vector2.from_angle(a.heading)
  var goal:=at-heading*.28 if feeding else p-heading*.95
  for angle in [0.,.65,-.65,1.2,-1.2]:
   var candidate:=p+(goal-p).rotated(angle)
   if not _clear(candidate,.27):continue
   a.goal=candidate
   a.mode="cruise"
   a.timer=5. if feeding else 2.
   a.pursuit=0.
   a.surge=0. if feeding else 1.1
   break

func follow(at: Vector2,twitch: bool) -> void:
 # A moving lure leads nearby fish. A frightened school still flees first.
 for a in fish:
  var p: Vector2=a.p
  if a.get("surge",0.)>0. or p.distance_squared_to(at)>4.:continue
  var goal:=at+p.direction_to(at).orthogonal()*.15
  if not _clear(goal,.24):continue
  a.mode="cruise"
  a.goal=goal
  a.timer=.62
  a.pursuit=.45
  a.sprint=twitch

func advance_to(time: float) -> void:
 var elapsed:=maxf(0.,time-previous_time);previous_time=time
 if elapsed<=0.:
  _draw();return
 # Fixed small integration steps make a low frame rate change neither the route
 # nor the turn rate. No position snapping and no sign(cos()) direction flips.
 var steps:=maxi(1,ceili(elapsed/.04));var dt:=elapsed/steps
 for step in steps:
  for a in fish:_step(a,dt)
 _draw()

func _step(a: Dictionary,dt: float) -> void:
 var p: Vector2=a["p"];var goal: Vector2=a["goal"]
 a["timer"]-=dt
 var following: bool=a.get("pursuit",0.)>0. and a.get("surge",0.)<=0.
 if following:a.pursuit-=dt
 if a["timer"]<=0. or (not following and p.distance_to(goal)<.25 and a["mode"]=="cruise"):_new_goal(a);goal=a["goal"]
 var desired:=(goal-p).normalized()
 if desired.length_squared()<.01:desired=Vector2(sin(a["heading"]),cos(a["heading"]))
 var forward:=Vector2(sin(a["heading"]),cos(a["heading"]))
 var look:=.38+float(a["speed"])*.8
 a["avoid_time"]=maxf(0.,float(a["avoid_time"])-dt)
 # Look ahead before reaching a bank. Pick a clear corridor while there is
 # still space for an arc, rather than clamping the fish back into the pond.
 if a["avoid_time"]<=0. and not _clear(p+forward*look,.32):
  var best_score:=-INF
  var escape_point:=p+desired*.45
  for j in 24:
   var direction:=Vector2.from_angle(j*TAU/24.)
   for distance in [.45,.75,1.05]:
    var probe_point: Vector2=p+direction*distance
    var channel:=Stream.sample(probe_point) if river else Vector2.INF
    var pond_distance:=INF if river else Layout.pond_distance(probe_point)
    if _clear_bed(probe_point,.34,channel,pond_distance)==INF:continue
    var shore:=channel.x if river else pond_distance
    var score: float=direction.dot(desired)*.30-shore*1.7+direction.dot(forward)*.12
    if score>best_score:best_score=score;escape_point=probe_point
  a["avoid_goal"]=escape_point;a["avoid_time"]=4.5
 if a["avoid_time"]>0.:
  desired=(Vector2(a["avoid_goal"])-p).normalized()
  if p.distance_to(a["avoid_goal"])<.16:a["avoid_time"]=0.
 # A small separation force keeps a loose group without synchronised orbits.
 if a["avoid_time"]<=0.:
  for other in fish:
   if is_same(a,other):continue
   var away: Vector2=p-Vector2(other["p"]);var distance:=away.length()
   if distance>.01 and distance<.34:desired+=away/distance*(.34-distance)*.70
 var target_heading:=atan2(desired.x,desired.y)
 var angle:=wrapf(target_heading-float(a["heading"]),-PI,PI)
 var fleeing: bool=a.get("surge",0.)>0.
 if fleeing:a.surge-=dt
 var max_turn:=2.7 if fleeing or following else (1.05 if river else .92)
 var turn:=clampf(angle*1.8,-max_turn,max_turn)
 if a["mode"]!="cruise" and _clear(p+forward*.5,.35):turn*=.16
 a["angular_speed"]=move_toward(float(a["angular_speed"]),turn,dt*1.8)
 a["heading"]+=float(a["angular_speed"])*dt
 forward=Vector2(sin(a["heading"]),cos(a["heading"]))
 var target_speed:=(.19 if river else .24)*float(a["scale"])
 if a["mode"]=="drift":target_speed=.025
 elif a["mode"]=="forage":target_speed=.045
 if fleeing:target_speed*=2.4
 elif following:target_speed*=(3. if a.sprint else 1.85)*smoothstep(.12,.46,p.distance_to(goal))
 target_speed*=lerpf(1.,.28,smoothstep(.4,2.3,absf(angle)))
 if not _clear(p+forward*.30,.24):target_speed=0.
 a["speed"]=move_toward(float(a["speed"]),target_speed,dt*(1.1 if following or fleeing else .22))
 var q:=p+forward*float(a["speed"])*dt
 var water:=Stream.sample(q) if river else Vector2.INF
 var bed:=_clear_bed(q,.20,water)
 var surface:=water.y if river else Layout.POND_WATER_Y
 if bed!=INF:
  a["travel"]+=p.distance_to(q);a["p"]=q;p=q
 else:
  a["speed"]=move_toward(float(a["speed"]),0.,dt*.9)
  surface=_surface(p)
  bed=world.height_at(p.x,p.y)
 var depth:=float(a["depth"])
 if a["mode"]=="forage":depth=surface-bed-.12
 var y:=clampf(surface-depth,bed+float(a["body_below"]),surface-float(a["body_above"]))
 a["y"]=move_toward(float(a["y"]),y,dt*.055)
 # Bed clearance is checked ahead, so this correction only follows sloping
 # terrain by millimetres, rather than visibly popping at the water margin.
 a["y"]=clampf(a["y"],bed+float(a["body_below"]),surface-float(a["body_above"]))

func _draw() -> void:
 for i in fish.size():
  var a: Dictionary=fish[i];var p: Vector2=a["p"]
  var scale_value: float=a["scale"]
  if river and not world.background_land.visible and (p.x< -16.5 or p.y< -13.2):scale_value=0.
  var basis:=Basis(Vector3.UP,float(a["heading"])).scaled(Vector3.ONE*scale_value)
  species_schools[i%3].multimesh.set_instance_transform(floori(i/3.),Transform3D(basis,Vector3(p.x,a["y"],p.y)))
