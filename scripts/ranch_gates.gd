extends Node3D

const Layout = preload("res://scripts/ranch_layout.gd")
var world: Node3D
var entries: Array[Dictionary] = []

func setup(land: Node3D) -> void:
 world = land
 name = "RanchGates"
 for zone in ["cattle","sheep","pigs","poultry"]:
  var data: Dictionary = Layout.ZONES[zone]
  var r: Rect2 = data["rect"]
  var x: float = r.end.x if r.position.x<0 else r.position.x
  _gate(zone,Vector2(x,data["gate_z"]),data["gate_width"],data["fence_height"],-1.0 if x<0 else 1.0)
 _farm_fence()
 _gate("farm",Vector2(Layout.FARM_RECT.position.x,Layout.FARM_GATE_Z),1.35,Layout.FARM_FENCE_HEIGHT,1.0)

func _gate(zone: String,point: Vector2,width: float,height: float,inward: float) -> void:
 var leaves := 2 if width>1.5 else 1
 var entry := {"zone":zone,"hinges":[],"angles":[],"offsets":[],"open":1.0 if Farm.gates.get(zone,false) else 0.0,"centre":world.ground_position(point)+Vector3(0,height*.5,0),"width":width,"height":height}
 for i in leaves:
  var p := point+Vector2(0,(-width*.5 if i==0 else width*.5))
  var hinge := Node3D.new()
  hinge.name = "%s_Hinge_%d"%[zone,i]
  add_child(hinge)
  hinge.position = world.ground_position(p)+Vector3(0,.025,0)
  var angle := -PI*.5 if i==0 else PI*.5
  var length:=width/float(leaves)
  var end_z:=p.y+length*(1. if i==0 else -1.)
  var slope: float=(world.height_at(p.x,end_z)-world.height_at(p.x,p.y))/length
  _build_leaf(zone,hinge,length,height,slope)
  var offset := inward*PI*.48*(1.0 if i==0 else -1.0)
  hinge.rotation.y = angle+offset*entry["open"]
  entry["hinges"].append(hinge)
  entry["angles"].append(angle)
  entry["offsets"].append(offset)
 entries.append(entry)

func _build_leaf(zone: String,hinge: Node3D,length: float,height: float,slope: float) -> void:
 var craft=preload("res://scripts/mesh_craft.gd").new()
 var timber:=Color("ac8b60")
 var dark:=Color("514f40")
 var top:=height-.049
 var start:=.050
 var finish:=length-.012
 if zone=="farm" or zone=="cattle":top=height*(.78 if zone=="cattle" else .79)
 for x in [start+.016,finish-.024]:
  craft.box(Vector3(x,top*.51+x*slope,0.),Vector3(.042,top,.065),"GateStiles",timber)
 var y_low:=height*(.36 if zone=="cattle" else .21 if zone in ["rabbits","poultry"] else .39)
 for y in [y_low,top]:
  craft.rod(Vector3(start,y+start*slope,0.),Vector3(finish,y+finish*slope,0.),.027,"GateRails",timber,.027,8)
 if zone in ["rabbits","poultry"]:
  for y in range(1,4):
   var h:=lerpf(y_low,top,float(y)/4.)
   craft.rod(Vector3(start,h+start*slope,0.),Vector3(finish,h+finish*slope,0.),.006,"WireGrid",dark)
  for i in range(1,ceili(length/.105)):
   var x:=lerpf(start,finish,float(i)/ceili(length/.105))
   craft.rod(Vector3(x,y_low+x*slope,0),Vector3(x,top+x*slope,0),.006,"WireGrid",dark)
 elif zone in ["sheep","pigs"]:
  var spacing:=.116 if zone=="sheep" else .12
  var count:=ceili((finish-start)/spacing)
  var pitch:=(finish-start)/count
  for i in count:
   var x:=start+(i+.5)*pitch
   craft.box(Vector3(x,top*.52+x*slope,0),Vector3(pitch*(.54 if zone=="sheep" else .96),top*.89,.037),"GateInfill",timber.lightened(.05))
 else:
  craft.rod(Vector3(start,y_low+start*slope,.033),Vector3(finish,top+finish*slope,.033),.020,"GateBrace",timber.darkened(.1))
 for y in [y_low,top]:
  craft.box(Vector3(.10,y,.041),Vector3(.20,.034,.026),"GateHardware",dark)
  craft.box(Vector3(.064,y,.058),Vector3(.020,.019,.010),"GatePins",Color("b6a071"))
 craft.box(Vector3(finish-.024,top-.042,.052),Vector3(.088,.045,.031),"GateHardware",dark)
 craft.mount(hinge)

func _farm_fence() -> void:
 var r: Rect2 = Layout.FARM_RECT
 var half := 1.35*.5
 var segments := [[r.position,Vector2(r.end.x,r.position.y)],[Vector2(r.end.x,r.position.y),r.end],[r.end,Vector2(r.position.x,r.end.y)],[r.position,Vector2(r.position.x,Layout.FARM_GATE_Z-half)],[Vector2(r.position.x,Layout.FARM_GATE_Z+half),Vector2(r.position.x,r.end.y)]]
 var posts: Array[Transform3D] = []
 var rails: Array[Transform3D] = []
 var seen := {}
 for segment in segments:
  var a: Vector2 = segment[0]
  var b: Vector2 = segment[1]
  var count := ceili(a.distance_to(b)/1.7)
  for i in count+1:
   var p := a.lerp(b,float(i)/count)
   if not seen.has(p):
    seen[p] = true
    posts.append(Transform3D(Basis.from_scale(Vector3(.052,Layout.FARM_FENCE_HEIGHT,.052)),world.ground_position(p)))
   if i==count:continue
   var end := a.lerp(b,float(i+1)/count)
   var direction := (end-p).normalized()
   for h in [.22,.45]:
    var start: Vector3 = world.ground_position(p+direction*.030)+Vector3(0,h,0)
    var finish: Vector3 = world.ground_position(end-direction*.030)+Vector3(0,h,0)
    var d := finish-start
    rails.append(Transform3D(Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(.022,d.length(),.028)),start))
 world._instances(posts,world._timber_mesh(true),world._fence_material()).name = "FieldFencePosts"
 world._instances(rails,world._timber_mesh(false),world._fence_material()).name = "FieldFenceRails"

func _process(delta: float) -> void:
 if Farm.paused:return
 for entry in entries:
  entry["open"] = move_toward(entry["open"],1.0 if Farm.gates.get(entry["zone"],false) else 0.0,delta*1.6)
  for i in entry["hinges"].size():entry["hinges"][i].rotation.y = entry["angles"][i]+entry["offsets"][i]*smoothstep(0.0,1.0,entry["open"])

func pick(origin: Vector3,direction: Vector3,from: Vector3=Vector3.INF) -> bool:
 for entry in entries:
  var centre: Vector3=entry["centre"]
  if from.is_finite() and Vector2(from.x-centre.x,from.z-centre.z).length_squared()>2.15*2.15:continue
  var extent := Vector3(.42,entry["height"]*.65,entry["width"]*.54)
  var box := AABB(entry["centre"]-extent,extent*2)
  if box.intersects_ray(origin,direction)!=null:
   Farm.toggle_gate(entry["zone"])
   return true
 return false
