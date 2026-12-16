extends RefCounted
const Layout=preload("res://scripts/ranch_layout.gd")
var world: Node3D
var animals: Array[Dictionary]=[]
var last_time=0.
var bask_visits=0
var swim_visits=0
var grid=AStarGrid2D.new()
var shore_obstacles: Array[Rect2]=[]
var _rng=RandomNumberGenerator.new()
func setup(land: Node3D):
 world=land;_rng.seed=26741
 for prop in world.get_children():
  if not prop is Node3D:continue
  var asset: String=prop.get_meta("source_asset","")
  if not asset.begins_with("rock_") and asset!="night_lantern":continue
  var bounds: AABB=world._geometry_bounds(prop)
  shore_obstacles.append(Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)).grow(.44))
 shore_obstacles.append_array(world.shrub_obstacles.map(func(r):return r.grow(.23)))
 for site in [Vector2(-14.40,7.30),Vector2(-15.45,2.75)]:
  var direction=(site-Layout.POND_CENTRE).normalized()
  for i in 28:
   if Layout.pond_distance(site)>.18:break
   site+=direction*.045
  site=_safe_site(site)
  var index=world.basking_stones.size()
  var stone={"centre":site,"radii":[Vector2(.65,.43),Vector2(.61,.41)][index],"base":maxf(Layout.POND_WATER_Y-.09,world.height_at(site.x,site.y))}
  world.basking_stones.append(stone);_rock(stone)
  world.dressing_clearance.append(Rect2(site-stone["radii"]-Vector2(.1,.1),stone["radii"]*2.+Vector2(.2,.2)))
 _water_lilies()
 grid.region=Rect2i(-58,-1,30,35);grid.cell_size=Vector2(.3,.3);grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 for y in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var point=Vector2(x,y)*.3;var safe=clear(point)
   for offset in [Vector2(-.15,-.15),Vector2(.15,-.15),Vector2(-.15,.15),Vector2(.15,.15)]:safe=safe and clear(point+offset)
   if not safe:grid.set_point_solid(Vector2i(x,y))
 for i in 3:
  var stone: Dictionary=world.basking_stones[1 if i==1 else 0]
  var shore: Vector2=stone["centre"];var water=[Vector2(-13.5,4.8),Vector2(-11.4,3.8),Vector2(-13.0,3.3)][i]
  var node=world.model("river_turtle",Vector3.ZERO,.48+i*.02);node.name="CreekTurtle_%d"%i;node.set_meta("batchable",false)
  var a={"node":node,"water":water,"shore":shore,"stone":stone,"p":water,"heading":i*1.7,"state":"swim","timer":6.+i*13.,"walk_phase":0.,"basks":0,"travel":0.,"blocked":0.,"path":PackedVector2Array(),"limbs":node.find_children("Flipper*","MeshInstance3D",true,false)}
  a["gait"]=preload("res://scripts/turtle_gait.gd").new();a["gait"].setup(node,self);a["moved"]=false
  a["returns"]=0;a["roam_goal"]=water;a["roam_delay"]=0.;animals.append(a);_new_roam(a);_draw(a)
func _rock(stone: Dictionary):
 var centre: Vector2=stone["centre"];var radii: Vector2=stone["radii"];var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for band in 5:
  var a=[0.,.32,.60,.82,1.04][band];var b=[.32,.60,.82,1.04,1.08][band]
  for i in 28:
   var points=[]
   for row in [[a,i],[a,i+1],[b,i+1],[b,i]]:
    var angle=float(row[1])*TAU/28.;var irregular=1.+.06*sin(angle*3.)+.025*cos(angle*5.);var p=centre+Vector2(cos(angle),sin(angle))*radii*row[0]*irregular
    points.append(Vector3(p.x,rock_height(p,stone) if row[0]<=1.04 else float(stone["base"])-.07,p.y))
   for j in ([0,3,2] if band==0 else [0,2,1,0,3,2]):
    var p=Vector2(points[j].x,points[j].z);var e=.01
    st.set_normal(Vector3(rock_height(p-Vector2(e,0),stone)-rock_height(p+Vector2(e,0),stone),e*2.,rock_height(p-Vector2(0,e),stone)-rock_height(p+Vector2(0,e),stone)).normalized())
    st.set_color(Color("b5b09a").lerp(Color("939b7c"),clampf(.18+.14*sin(p.x*8.+p.y*3.)+band*.045,0.,.5)));st.add_vertex(points[j])
 var rock=MeshInstance3D.new();rock.name="TurtleBaskingRock_%d"%world.basking_stones.size();rock.mesh=st.commit();var mat=ShaderMaterial.new();mat.shader=load("res://shaders/river_stone.gdshader");rock.material_override=mat;world.add_child(rock);rock.create_trimesh_collision()

func _water_lilies():
 # Water lilies float in open water, outside the entire basking stone footprint.
 var used: Array[Vector2]=[]
 for plant in world.get_children():
  if not plant is Node3D or plant.get_meta("source_asset","")!="lotus_cluster":continue
  var original=Vector2(plant.position.x,plant.position.z);var chosen=original
  for i in 90:
   var candidate=Layout.POND_CENTRE+Vector2.from_angle(i*2.399)*(.35+float(i%7)*.22)
   if Layout.pond_distance(candidate)>-.85:continue
   if world.basking_stones.any(func(s):return ((candidate-s["centre"])/(s["radii"]+Vector2(.82,.82))).length()<1.1):continue
   if used.any(func(q):return candidate.distance_to(q)<1.14):continue
   chosen=candidate;break
  plant.position=Vector3(chosen.x,Layout.POND_WATER_Y+.015,chosen.y);used.append(chosen)
func _safe_site(origin: Vector2) -> Vector2:
 for distance in [0.,.30,.60,.90,1.20,1.5]:
  for j in 20:
   var p=origin+Vector2.from_angle(j*TAU/20.)*float(distance)
   var _shore=Layout.pond_distance(p)
   if not _site_clear(p):continue
   if world.basking_stones.any(func(s):return p.distance_to(s["centre"])<1.65):continue
   return p
 var choices: Array[Vector2]=[]
 for x in range(-165,-87):
  for y in range(24,87):
   var p=Vector2(x,y)*.1
   if _site_clear(p) and not world.basking_stones.any(func(s):return p.distance_to(s["centre"])<1.65):choices.append(p)
 choices.sort_custom(func(a,b):return a.distance_squared_to(origin)<b.distance_squared_to(origin))
 if not choices.is_empty():return choices[0]
 return origin
func _site_clear(p: Vector2) -> bool:
 var shore=Layout.pond_distance(p)
 if shore<-.40 or shore>.35 or p.y<2.5 or Rect2(-13.55,7.45,2.7,2.2).grow(1.05).has_point(p):return false
 for zone in ["cattle","sheep","pigs","poultry"]:
  if Layout.ZONES[zone]["rect"].grow(1.05).has_point(p):return false
 if p.distance_to(Layout.ZONES["pond"]["feed"])<1.30:return false
 if shore_obstacles.any(func(r):return r.grow(.16).has_point(p)):return false
 for i in 13:
  var q=p.move_toward(Layout.POND_CENTRE,i*.08)
  if shore_obstacles.any(func(r):return r.has_point(q)):return false
  if Layout.pond_distance(q)>.20 and q.distance_to(p)>.58:return false
 return true
func rock_height(p: Vector2,stone: Dictionary) -> float:
 var q=(p-stone["centre"])/stone["radii"];var angle=atan2(q.y,q.x)
 var radius=q.length()/(1.+.06*sin(angle*3.)+.025*cos(angle*5.))
 return float(stone["base"])+.13*(1.-smoothstep(.40,1.08,radius))+.007*sin(p.x*8.+p.y*3.)*(1.-smoothstep(.65,1.04,radius))
func floor_height(p: Vector2) -> float:
 var value=world.height_at(p.x,p.y)
 for stone in world.basking_stones:
  if ((p-stone["centre"])/stone["radii"]).length()<1.04:value=maxf(value,rock_height(p,stone))
 return value
func clear(p: Vector2) -> bool:
 for zone in ["cattle","sheep","pigs","poultry"]:
  if Layout.ZONES[zone]["rect"].grow(.30).has_point(p):return false
 for rect in shore_obstacles:
  if rect.has_point(p):return false
 var a: Vector2=Layout.DUCK_HOME["position"]
 if Rect2(a+Vector2(-1.8,-.3),Vector2(3.6,3.9)).grow(.35).has_point(p):return false
 for rect in world.aquatic_obstacles:
  if rect.grow(.40).has_point(p):return false
 var on_rock=false
 for stone in world.basking_stones:
  if ((p-stone["centre"])/(stone["radii"]+Vector2(.14,.14))).length()<1.1:on_rock=true
 return preload("res://scripts/compact_land.gd").contains(p) and (Layout.pond_distance(p)<.24 or on_rock)
func _route(a: Dictionary,goal: Vector2):
 var to=_cell(goal)
 if not grid.is_in_boundsv(to):return
 var temporary: Array[Vector2i]=[]
 var residents=world.get_parent().get("residents")
 if residents:
  for duck in residents.get_children():
   if duck.data["type"]!="duck":continue
   var p=Vector2(duck.position.x,duck.position.z);var radius=duck.spacing.extent+.47;var centre=Vector2i(roundi(p.x/.3),roundi(p.y/.3));var span=ceili(radius/.3)
   for y in range(-span,span+1):
    for x in range(-span,span+1):
     var id=centre+Vector2i(x,y)
     if id==to or not grid.is_in_boundsv(id) or grid.is_point_solid(id):continue
     var q=Vector2(id)*.3
     if q.distance_to(p)>radius or floor_height(q)+.42<duck.position.y-.04:continue
     grid.set_point_solid(id);temporary.append(id)
 if float(a["blocked"])>1.:
  for other in animals:
   if other==a:continue
   var centre=Vector2i(roundi(other["p"].x/.3),roundi(other["p"].y/.3))
   for y in range(-2,3):
    for x in range(-2,3):
     var id=centre+Vector2i(x,y)
     if id==to or not grid.is_in_boundsv(id) or grid.is_point_solid(id):continue
     if (Vector2(id)*.3).distance_to(other["p"])<.69:grid.set_point_solid(id);temporary.append(id)
 # A rounded start cell can lie inside a neighbour even when the actual
 # turtle is still outside it. Reserve peers first, then choose a connected
 # start with a continuous, non-penetrating exit segment.
 var from=_cell(a["p"],a);var points=PackedVector2Array()
 if grid.is_in_boundsv(from):points=grid.get_point_path(from,to)
 for id in temporary:grid.set_point_solid(id,false)
 if not points.is_empty():points.append(goal)
 a["path"]=points
func _cell(p: Vector2,actor: Dictionary={}) -> Vector2i:
 var origin=Vector2i(roundi(p.x/.3),roundi(p.y/.3))
 for ring in range(0,7):
  for y in range(-ring,ring+1):
   for x in range(-ring,ring+1):
    var id=origin+Vector2i(x,y)
    if not grid.is_in_boundsv(id) or grid.is_point_solid(id):continue
    var q=Vector2(id)*.3;var length=maxi(1,ceili(p.distance_to(q)/.05));var valid=true
    for i in range(length+1):
     var at=p.lerp(q,i/float(length))
     if not clear(at) or not actor.is_empty() and not _duck_clear(at):valid=false;break
     if not actor.is_empty():
      for peer in animals:
       if peer==actor:continue
       var gap=at.distance_to(peer["p"])
       if gap<.62 and gap<p.distance_to(peer["p"])-.0001:valid=false;break
     if not valid:break
    if valid:return id
 return Vector2i(9999,9999)
func advance_to(time: float):
 var elapsed=maxf(0.,time-last_time);last_time=time
 if elapsed<=0.:return
 var count=maxi(1,ceili(elapsed/.05));var dt=elapsed/count
 for i in count:
  for a in animals:_step(a,dt)
func _new_roam(a: Dictionary):
 var origin: Vector2=a["p"]
 for attempt in 16:
  var p=origin+Vector2.from_angle(_rng.randf()*TAU)*_rng.randf_range(.8,1.65)
  if Layout.pond_distance(p)>-.50 or Layout.POND_WATER_Y-floor_height(p)<.25 or not clear(p):continue
  if animals.any(func(other):return other!=a and p.distance_to(other["p"])<.85):continue
  if not _duck_clear(p):continue
  a["roam_goal"]=p;_route(a,p)
  if not a["path"].is_empty():return
 a["roam_delay"]=1.

func _duck_clear(p: Vector2) -> bool:
 var residents=world.get_parent().get("residents")
 if not residents:return true
 var top:=INF
 for duck in residents.get_children():
  if duck.data["type"]!="duck":continue
  if top==INF:top=floor_height(p)+.42
  # Bottom-dwelling turtles and surface-swimming ducks occupy separate
  # vertical layers. On the shallow shore both use a real body clearance.
  if top<duck.position.y-.04:continue
  if p.distance_to(Vector2(duck.position.x,duck.position.z))<duck.spacing.extent+.31:return false
 return true

func _step(a: Dictionary,dt: float):
 a["moved"]=false
 if (Farm.is_night() or Farm.weather=="rain") and a["state"] in ["bask","shoreward"]:a["state"]="return";_route(a,a["water"])
 a["timer"]-=dt;a["roam_delay"]=maxf(0.,float(a["roam_delay"])-dt)
 if a["state"]=="bask":
  if a["timer"]<=0.:a["state"]="return";_route(a,a["water"])
 elif a["state"]=="swim":
  if a["timer"]<=0. and not Farm.is_night() and Farm.weather!="rain":
   var occupied=animals.any(func(other):return other!=a and other["shore"].distance_to(a["shore"])<.68 and other["state"] in ["shoreward","bask","return"])
   if occupied:a["timer"]=7.
   else:a["state"]="shoreward";_route(a,a["shore"])
  elif a["path"].is_empty() and a["roam_delay"]<=0.:_new_roam(a)
 if a["state"] in ["swim","shoreward","return"]:
  var goal: Vector2=a["water"] if a["state"]=="return" else a["shore"] if a["state"]=="shoreward" else a["roam_goal"]
  if a["path"].is_empty() and a["state"]!="swim" and Vector2(a["p"]).distance_to(goal)>.08:_route(a,goal)
  var p: Vector2=a["p"]
  while not a["path"].is_empty() and p.distance_to(a["path"][0])<.045:a["path"].remove_at(0)
  if not a["path"].is_empty():
   var next: Vector2=a["path"][0]
   var wanted=atan2(next.x-p.x,next.y-p.y);a["heading"]=rotate_toward(float(a["heading"]),wanted,dt*.90)
   var turn_error=absf(angle_difference(float(a["heading"]),wanted))
   var q=p.move_toward(next,dt*(.20 if a["state"]=="swim" else .18)*(1.-smoothstep(.24,1.0,turn_error)));var can_move=clear(q) and _duck_clear(q)
   for other in animals:
    if other!=a and q.distance_to(other["p"])<.62 and q.distance_to(other["p"])<p.distance_to(other["p"]):can_move=false
   if can_move:a["p"]=q;a["travel"]+=p.distance_to(q);a["walk_phase"]+=p.distance_to(q)*TAU/.24;a["blocked"]=0.;a["moved"]=p.distance_to(q)>.00005
   else:
    a["blocked"]+=dt
    if a["blocked"]>1.8:
     if a["state"]=="swim":_new_roam(a)
     else:_route(a,goal)
     a["blocked"]=1.1
  var left_rock=a["state"]=="return" and Layout.pond_distance(a["p"])<-.50 and ((a["p"]-a["stone"]["centre"])/a["stone"]["radii"]).length()>1.20
  if Vector2(a["p"]).distance_to(goal)<.08 or left_rock:
   a["path"]=PackedVector2Array()
   if a["state"]=="swim":a["roam_delay"]=.6
   else:
    a["state"]="swim" if a["state"]=="return" else "bask";a["timer"]=25.+animals.find(a)*6.
    if a["state"]=="bask":a["basks"]+=1;bask_visits+=1
    else:swim_visits+=1;a["returns"]+=1;_new_roam(a)
 _draw(a,dt)

func _draw(a: Dictionary,dt: float=.05):
 var node: Node3D=a["node"];var p: Vector2=a["p"]
 # Sample a shell-sized support patch, not a derivative on a rock seam.
 var facing=Basis(Vector3.UP,float(a["heading"]))
 var right=Vector2(facing.x.x,facing.x.z)*.18;var front=Vector2(facing.z.x,facing.z.z)*.21
 var fore=floor_height(p+front);var aft=floor_height(p-front)
 var left=floor_height(p-right);var r=floor_height(p+right)
 var target_y=maxf(floor_height(p),(fore+aft+left+r)*.25)+.012
 var smooth_y=move_toward(float(a.get("smooth_y",target_y)),target_y,dt*.23)
 # Never ease the body through a rising surface. Lowering follows a gentle curve.
 smooth_y=maxf(smooth_y,target_y-.015);a["smooth_y"]=smooth_y
 var pitch=clampf(-atan2(fore-aft,.42),-.25,.25);var roll=clampf(atan2(r-left,.36),-.22,.22)
 a["pitch"]=lerpf(float(a.get("pitch",pitch)),pitch,1.-exp(-dt*5.))
 a["roll"]=lerpf(float(a.get("roll",roll)),roll,1.-exp(-dt*5.))
 node.position=Vector3(p.x,smooth_y,p.y);node.rotation=Vector3(a["pitch"],a["heading"],a["roll"])
 a["gait"].pose(a,a["moved"],dt)
