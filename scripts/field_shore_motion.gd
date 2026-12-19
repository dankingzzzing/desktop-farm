extends RefCounted
## Only the three surveyed entrances. The dock, pond, and all other
## lake/creek banks keep their former rules.
const W=preload("res://scripts/wilds_terrain.gd")
const Creek=preload("res://scripts/valley_stream.gd")
const DRY:=0
const WADE:=1
const SWIM:=2
const ENTER_DEPTH:=.082
const EXIT_DEPTH:=.043
const FLOAT_ENTER:=.84
const FLOAT_EXIT:=.76
const EYE_CLEARANCE:=.27
const MAX_POOL_DEPTH:=1.25
const MAX_CREEK_DEPTH:=.31
const LAKE_SHORES:=[Vector2(-5.865765,-26.89825),Vector2(-10.20845,-25.3598)]
const LAKE_ANGLES:=[1.066,1.430]
const CREEK_SHORE:=Vector2(-15.242,-.926)
const CREEK_IN:=Vector2(-.795,.609)
const HOME_SHORE:=Vector2(-.50,6.30)
var field:Node3D
var mode:=DRY
var last_dry:=Vector2.INF
var last_route:=-1

func route_at(p:Vector2)->int:
 # Fast reject the rest of the ranch before sampling any terrain.
 if p.y< -21. and p.y> -31. and p.x< -3. and p.x> -12.:
  for i in LAKE_SHORES.size():
   var axis:= -Vector2.from_angle(LAKE_ANGLES[i])
   var delta:Vector2=p-LAKE_SHORES[i]
   var distance:=delta.dot(axis)
   if distance>=-1.40 and distance<=3.16 and absf(delta.dot(axis.orthogonal()))<=.62:return i
 elif p.x> -16.2 and p.x< -14.0 and absf(p.y+.91)<1.4:
  var delta:=p-CREEK_SHORE
  var advance:=delta.dot(CREEK_IN)
  if advance>=-1.26 and advance<=.37 and absf(delta.dot(CREEK_IN.orthogonal()))<=.47:return 2
 return -1

func state_at(p:Vector2)->Dictionary:
 var route:=route_at(p)
 if route<0 or field.world.lake_harbor.deck_height(p)>-INF:return {}
 var is_lake:=route<2
 var river:=Vector2.INF if is_lake else Creek.sample(p)
 var surface:=W.level(p) if is_lake else river.y
 var bank:=W.signed_shore(p) if is_lake else river.x
 var bed:float=field.world.height_at(p.x,p.y,river)
 # Wet lips can touch the stream's outline. Use physical water, never
 # animated normal maps, for the hysteresis and buoyancy thresholds.
 var depth:=surface-bed if bank<=.04 else minf(0.,surface-bed)
 var hull_blocked:bool=is_lake and depth>=EXIT_DEPTH and field.world.lake_harbor.protects_swimmer(p,float(field.RADIUS)+.05)
 return {"route":route,"lake":is_lake,"bed":bed,"surface":surface,"depth":depth,"hull_blocked":hull_blocked}

func wet()->bool:return mode!=DRY
func floating()->bool:return mode==SWIM

func permits(point:Vector2)->bool:
 return allows(state_at(point))

func allows(data:Dictionary)->bool:
 if data.is_empty() or data.hull_blocked:return false
 if float(data.depth)>(MAX_POOL_DEPTH if data.lake else MAX_CREEK_DEPTH):return false
 if float(data.depth)>=EXIT_DEPTH and (is_instance_valid(field.held) or field.resource_work.active() or field.riding.busy()):return false
 return true

func raised_support(point:Vector2,walking_y:float)->float:
 var data:=state_at(point)
 if not data.get("lake",false) or float(data.depth)<FLOAT_EXIT or not allows(data):return walking_y
 # At the first floating gate the bed is still higher than this support,
 # so gradual ankle/water contact becomes buoyancy without a step or dive.
 return maxf(walking_y,float(data.surface)+EYE_CLEARANCE-float(field.first_person.EYE_HEIGHT))

func update_contact()->void:
 var point:=Vector2(field.position.x,field.position.z)
 var data:=state_at(point)
 if data.is_empty():
  if not wet():return
  if field.world.lake_harbor.deck_height(point)>-INF:
   change_mode(DRY)
   return
  if W.in_lake(point) or Creek.sample(point).x<0.:
   return_to_bank()
  else:change_mode(DRY)
  return
 last_route=int(data.route)
 var depth:float=data.depth
 if data.hull_blocked or depth>(MAX_POOL_DEPTH if data.lake else MAX_CREEK_DEPTH):
  if wet():return_to_bank()
  return
 # Jump arcs may cross a shoreline while still high and dry.
 if not wet() and field.airborne and field.position.y>float(data.surface)+.055:return
 if depth<(ENTER_DEPTH if mode==DRY else EXIT_DEPTH):
  if depth<-.08 and (not last_dry.is_finite() or point.distance_to(last_dry)>.18) and _standable_bank(point):
   last_dry=point
  change_mode(DRY)
 elif data.lake and depth>=(FLOAT_EXIT if mode==SWIM else FLOAT_ENTER):
  change_mode(SWIM)
 else:change_mode(WADE)

func change_mode(value:int)->void:
 if mode==value:return
 mode=value
 field.avatar.reset_feet()
 if wet():field.avatar.clear_farm_gesture()
 if is_instance_valid(field.game.hud):field.game.hud.set_field_mode(field.active,field.first_person.active)

func return_to_bank()->void:
 if not wet():return
 # F9 builds, permitted regions, or a resident may invalidate our previous
 # spot. Recheck the measured dry shore before any view-mode relocation.
 var candidates:Array[Vector2]=[last_dry]
 if last_route in [0,1]:
  candidates.append(Vector2(LAKE_SHORES[last_route])+Vector2.from_angle(LAKE_ANGLES[last_route])*.98)
 if last_route==2:candidates.append(CREEK_SHORE-CREEK_IN*.88)
 candidates.append(Vector2(-5.406,-26.067))
 candidates.append(Vector2(-10.075,-24.419))
 candidates.append(HOME_SHORE)
 for p in candidates:
  if not _standable_bank(p):continue
  field.position=Vector3(p.x,field.floor_height(p),p.y)
  field.velocity=Vector2.ZERO
  field.airborne=false
  field._vertical_speed=0.
  last_dry=p
  change_mode(DRY)
  return

func _standable_bank(p:Vector2)->bool:
 if not p.is_finite() or W.in_lake_margin(p,.48) or Creek.sample(p).x<.10 or not field._clear(p,p+Vector2(.07,.03)):
  return false
 var ground:float=field.floor_height(p)
 # _clear also permits objects already intersected by both ends of a
 # movement step. Landing/repair must check the absolute occupancy.
 for pile:Dictionary in field._ground_obstacles(p):
  if not Rect2(pile.rect).grow(field.RADIUS).has_point(p):continue
  if pile.tree or float(pile.height)>field.STEP_HEIGHT and float(pile.top_y)>ground+field.SURFACE_SKIN:return false
 for solid:Dictionary in field.solids:
  if solid.outpost!="" and not Farm.outposts.is_developed(solid.outpost):continue
  if Rect2(solid.rect).has_point(p) and float(solid.top_y)>ground+field.SURFACE_SKIN:return false
 return field._animals_clear(p,p+Vector2(.35,.15))

func cue()->String:
 return "湖岸游泳 · WASD 划水 · 沿浅水回岸" if floating() else "浅水涉行 · WASD 移动 · 可原路回岸"
