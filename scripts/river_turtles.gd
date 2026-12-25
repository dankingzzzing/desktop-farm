extends RefCounted
const Layout=preload("res://scripts/ranch_layout.gd")
const Wake=preload("res://shaders/turtle_wake.gdshader")
# Highest vertex on the existing GLB (Curved shell scute) in model space.
const SHELL_TOP:=.412
const SWIM_ENTER:=.34
const SWIM_EXIT:=.24
const SURFACE_CLEARANCE:=.030
var world: Node3D
var animals: Array[Dictionary]=[]
var last_time=0.
var bask_visits=0
var swim_visits=0
var grid=AStarGrid2D.new()
var shore_obstacles: Array[Rect2]=[]
var _rng=RandomNumberGenerator.new()
var _wake_plane:PlaneMesh
var _wake_material:ShaderMaterial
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
  a["swim_phase"]=.17+i*.27;a["wake"]=_make_wake(i)
  a["returns"]=0;a["roam_goal"]=water;a["roam_delay"]=0.;animals.append(a);_new_roam(a);_draw(a)
func _rock(stone: Dictionary):
 var centre: Vector2=stone["centre"];var radii: Vector2=stone["radii"];var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var bands:=[0.,.32,.60,.82,.99,1.14,1.28,1.40]
 for band in bands.size()-1:
  var a:float=bands[band];var b:float=bands[band+1]
  for i in 28:
   var points=[]
   for row in [[a,i],[a,i+1],[b,i+1],[b,i]]:
    var angle=float(row[1])*TAU/28.;var irregular=1.+.06*sin(angle*3.)+.025*cos(angle*5.);var p=centre+Vector2(cos(angle),sin(angle))*radii*row[0]*irregular
    var surface:float=rock_height(p,stone)
    points.append(Vector3(p.x,surface,p.y))
   for j in ([0,3,2] if band==0 else [0,2,1,0,3,2]):
    var p=Vector2(points[j].x,points[j].z);var e=.01
    st.set_normal(Vector3(rock_height(p-Vector2(e,0),stone)-rock_height(p+Vector2(e,0),stone),e*2.,rock_height(p-Vector2(0,e),stone)-rock_height(p+Vector2(0,e),stone)).normalized())
    st.set_color(Color("b5b09a").lerp(Color("939b7c"),clampf(.18+.14*sin(p.x*8.+p.y*3.)+band*.045,0.,.5)));st.add_vertex(points[j])
 var rock=MeshInstance3D.new();rock.name="TurtleBaskingRock_%d"%world.basking_stones.size();rock.mesh=st.commit();var mat=ShaderMaterial.new();mat.shader=load("res://shaders/river_stone.gdshader");mat.set_shader_parameter("waterline",Layout.POND_WATER_Y);rock.material_override=mat;world.add_child(rock);rock.create_trimesh_collision()

func _water_lilies():
 # Keep the wide central lane clear; reuse the three authored clusters in
 # two smaller pockets, outside the full rock approach and duck-house ramp.
 var pockets:=[Vector2(-10.64,4.27),Vector2(-10.65,3.49),Vector2(-12.92,2.48)]
 var used:Array[Vector2]=[]
 for plant in world.get_children():
  if not plant is Node3D or plant.get_meta("source_asset","")!="lotus_cluster":continue
  var original:=Vector2(plant.position.x,plant.position.z)
  var chosen:=original
  var pocket:Vector2=pockets[mini(used.size(),pockets.size()-1)]
  for i in 39:
   var candidate:=pocket+Vector2.from_angle(i*2.399)*float(i%6)*.11
   if Layout.pond_distance(candidate)>-.55:continue
   if candidate.y<2.35 and absf(candidate.x-Layout.DUCK_HOME["position"].x)<1.55:continue
   if world.basking_stones.any(func(s):return ((candidate-s["centre"])/(s["radii"]+Vector2(.67,.67))).length()<1.10):continue
   if used.any(func(q):return candidate.distance_to(q)<.71):continue
   chosen=candidate
   break
  plant.position=Vector3(chosen.x,Layout.POND_WATER_Y+.015,chosen.y)
  used.append(chosen)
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
func rock_height(p:Vector2,stone:Dictionary)->float:
 return _rock_support(p,stone,world.height_at(p.x,p.y))

func _rock_support(p:Vector2,stone:Dictionary,bed:float)->float:
 var q:Vector2=(p-stone["centre"])/stone["radii"]
 var angle:=atan2(q.y,q.x)
 var radius:=q.length()/(1.+.06*sin(angle*3.)+.025*cos(angle*5.))
 if radius>=1.40:return bed-.049
 var shoulder:=float(stone["base"])+.13*(1.-smoothstep(.40,1.08,radius))
 shoulder+=.007*sin(p.x*8.+p.y*3.)*(1.-smoothstep(.65,1.04,radius))
 # Merge the stone into a real sloped apron, not a vertical support jump
 # at the boundary of an ellipse. The same function drives turtle feet.
 var buried:=.049*smoothstep(.91,1.27,radius)
 return lerpf(shoulder,bed,smoothstep(.82,1.40,radius))-buried

func floor_height(p:Vector2)->float:
 var bed:float=world.height_at(p.x,p.y)
 var value:=bed
 for stone in world.basking_stones:
  if ((p-stone["centre"])/stone["radii"]).length_squared()<2.36:
   value=maxf(value,_rock_support(p,stone,bed))
 return value
func clear(p: Vector2) -> bool:
 for zone in ["cattle","sheep","pigs","poultry"]:
  if Layout.ZONES[zone]["rect"].grow(.30).has_point(p):return false
 for rect in shore_obstacles:
  if rect.has_point(p):return false
 var a: Vector2=Layout.DUCK_HOME["position"]
 if Rect2(-1.8,-.3,3.6,Layout.DUCK_HOME.ramp_end+.3).grow(.35).has_point(Layout.duck_local(p)):return false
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
     if q.distance_to(p)>radius or _candidate_crown(a,q)<duck.position.y-.04:continue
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
     if not clear(at) or not actor.is_empty() and not _duck_clear(actor,at):valid=false;break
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
  if not _duck_clear(a,p):continue
  a["roam_goal"]=p;_route(a,p)
  if not a["path"].is_empty():return
 a["roam_delay"]=1.

func _candidate_crown(a:Dictionary,p:Vector2)->float:
 var node:Node3D=a["node"]
 var ground:=floor_height(p)
 # Expand by 3.5 cm for nose/roll across a contact or changing water sample.
 var dry_crown:=ground+SHELL_TOP*node.scale.x+.035
 if Layout.pond_distance(p)<-.18 and Layout.POND_WATER_Y-ground>SWIM_EXIT:
  return maxf(dry_crown,Layout.POND_WATER_Y)
 return dry_crown

func duck_body_overlap(a:Dictionary,p:Vector3,radius:float)->bool:
 if Vector2(p.x,p.z).distance_squared_to(a["p"])>=radius*radius:return false
 var node:Node3D=a["node"]
 var crown:=node.position.y+SHELL_TOP*node.scale.x+.025
 return crown>=p.y-.04

func _duck_clear(a:Dictionary,p:Vector2)->bool:
 var residents=world.get_parent().get("residents")
 if not residents:return true
 for duck in residents.get_children():
  if duck.data["type"]!="duck":continue
  var distance:=p.distance_to(Vector2(duck.position.x,duck.position.z))
  var radius:float=duck.spacing.extent+.35
  if distance>=radius or _candidate_crown(a,p)<duck.position.y-.04:continue
  # An actor caught close by a moving neighbour may retreat, not close the gap.
  if distance<Vector2(a["p"]).distance_to(Vector2(duck.position.x,duck.position.z))-.00005:return false
 return true

func _make_wake(index:int)->MeshInstance3D:
 if not _wake_plane:
  _wake_plane=PlaneMesh.new();_wake_plane.size=Vector2(.94,.95)
  _wake_material=ShaderMaterial.new();_wake_material.shader=Wake
 var wake:=MeshInstance3D.new()
 wake.name="TurtleWake_%d"%index
 wake.mesh=_wake_plane
 wake.material_override=_wake_material
 wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 wake.set_meta("reflection_ignore",true)
 wake.hide()
 world.add_child(wake)
 return wake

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
   var phase:=float(a["swim_phase"])
   var paddle:=lerpf(.93,1.08,pow(sin(phase*TAU),2.))
   var speed:=lerpf(.18 if a["state"]!="swim" else .20,.20*paddle,float(a.get("swim_blend",0.)))
   var q=p.move_toward(next,dt*speed*(1.-smoothstep(.24,1.0,turn_error)))
   var can_move=clear(q) and _duck_clear(a,q)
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

func _draw(a:Dictionary,dt:float=.05):
 var node:Node3D=a["node"]
 var p:Vector2=a["p"]
 # Footprint-wide support prevents bobbing or entering the paddle pose at a
 # narrow seam. The rock is evaluated by the same height sampler as dry feet.
 var heading:=float(a["heading"])
 var facing:=Basis(Vector3.UP,heading)
 var right:=Vector2(facing.x.x,facing.x.z)*.18
 var front:=Vector2(facing.z.x,facing.z.z)*.21
 var centre:=floor_height(p)
 var fore:=floor_height(p+front)
 var aft:=floor_height(p-front)
 var left:=floor_height(p-right)
 var r:=floor_height(p+right)
 var support:=maxf(centre,(fore+aft+left+r)*.25)
 var depth:=Layout.POND_WATER_Y-maxf(centre,maxf(maxf(fore,aft),maxf(left,r)))
 var coast:=Layout.pond_distance(p)
 var was_swimming:bool=a.get("swimming",false)
 var swimming:bool=a["state"]!="bask" and coast<-.16 and depth>=(SWIM_EXIT if was_swimming else SWIM_ENTER)
 a["swimming"]=swimming
 var blend:=move_toward(float(a.get("swim_blend",1. if swimming else 0.)),1. if swimming else 0.,dt/(.37 if swimming else .32))
 a["swim_blend"]=blend
 var mix_pose:=smoothstep(0.,1.,blend)*smoothstep(.215,.302,depth)
 if a["moved"] and mix_pose>.025:
  a["swim_phase"]=fposmod(float(a["swim_phase"])+dt*.74,1.)
 var phase:=float(a["swim_phase"])
 var thrust:=sin(phase*TAU)
 var y_dry:=support+.012
 # Rest the carapace just below wave troughs; it follows the water plane, not
 # the pond floor. Rowing has a few millimetres of vertical follow-through.
 var y_swim:=Layout.POND_WATER_Y-SHELL_TOP*node.scale.x-SURFACE_CLEARANCE+thrust*thrust*.006
 var target_y:=lerpf(y_dry,maxf(y_swim,y_dry),mix_pose)
 var smooth_y:=move_toward(float(a.get("smooth_y",target_y)),target_y,dt*lerpf(.25,.47,mix_pose))
 smooth_y=maxf(smooth_y,y_dry-.011)
 if mix_pose>.999:smooth_y=minf(smooth_y,Layout.POND_WATER_Y-SHELL_TOP*node.scale.x-.018)
 a["smooth_y"]=smooth_y
 var pitch:=lerpf(clampf(-atan2(fore-aft,.42),-.25,.25),-.012-.018*thrust*thrust,mix_pose)
 var roll:=lerpf(clampf(atan2(r-left,.36),-.22,.22),.034*thrust,mix_pose)
 a["pitch"]=lerpf(float(a.get("pitch",pitch)),pitch,1.-exp(-dt*7.))
 a["roll"]=lerpf(float(a.get("roll",roll)),roll,1.-exp(-dt*7.))
 node.position=Vector3(p.x,smooth_y,p.y);node.rotation=Vector3(a["pitch"],heading,a["roll"])
 a["gait"].pose(a,a["moved"],dt,mix_pose,phase)
 var wake:MeshInstance3D=a["wake"]
 var signal_value:=float(a.get("wake_opacity",0.))
 var producing:bool=a["moved"] and mix_pose>.72 and coast<-.68
 signal_value=move_toward(signal_value,1. if producing else 0.,dt*3.2)
 a["wake_opacity"]=signal_value
 wake.visible=coast<-.54 and signal_value>.015
 if wake.visible:
  wake.position=Vector3(p.x,Layout.POND_WATER_Y+.012,p.y)-facing.z*.23
  wake.rotation.y=heading
  wake.set_instance_shader_parameter("strength",signal_value*mix_pose)
  wake.set_instance_shader_parameter("stroke",phase)
