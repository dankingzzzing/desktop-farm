extends Node3D

signal field_requested(section: int)

const Layout = preload("res://scripts/ranch_layout.gd")
const BoundaryArt := preload("res://scripts/ranch_fence_art.gd")
var world: Node3D
var entries: Array[Dictionary] = []
var _joinery:=preload("res://scripts/gate_joinery.gd").new()
var _post_mesh: Mesh
var _rail_mesh: Mesh
var _temporary_rails:MultiMeshInstance3D
var _temporary_posts:MultiMeshInstance3D
var _permanent_posts:MultiMeshInstance3D
var _permanent_rails:MultiMeshInstance3D
var _previous:PackedInt32Array

func setup(land: Node3D) -> void:
 world = land
 name = "RanchGates"
 _post_mesh=BoundaryArt.timber(true)
 _rail_mesh=BoundaryArt.timber(false)
 for zone in ["cattle","sheep","pigs","poultry"]:
  var data: Dictionary = Layout.ZONES[zone]
  var r: Rect2 = data["rect"]
  var x: float = r.end.x if r.position.x<0 else r.position.x
  _gate(zone,Vector2(x,data["gate_z"]),data["gate_width"],data["fence_height"],-1.0 if x<0 else 1.0)
 _field_fence("farm",Layout.FARM_RECT,Layout.FARM_GATE_Z,true)
 _gate("farm",Vector2(Layout.FARM_RECT.position.x,Layout.FARM_GATE_Z),Layout.FIELD_GATE_WIDTH,Layout.FARM_FENCE_HEIGHT,1.0)
 _gate("field_link",Vector2(Layout.FARM_RECT.end.x,Layout.FIELD_LINK_Z),Layout.FIELD_GATE_WIDTH,Layout.FARM_FENCE_HEIGHT,1.0,Farm.fields.EXTENSION)
 for section in range(Farm.fields.EXTENSION,Layout.FIELD_SECTIONS.size()):
  var data: Dictionary=Layout.FIELD_SECTIONS[section]
  var rect: Rect2=data.rect
  _field_fence(data.gate,rect,data.gate_z)
  _gate(data.gate,Vector2(rect.position.x,data.gate_z),Layout.FIELD_GATE_WIDTH,Layout.FARM_FENCE_HEIGHT,1.0,section)
 Farm.changed.connect(refresh_tiers)
 refresh_tiers()

# Construction preview and the decorative Yard studio are not permissions and
# don't reach this path. Only a completed native home site controls its fence.
func finished_tier(zone:String) -> int:
 if zone=="farm" or zone=="field_link":return Farm.construction.level("fields")
 if zone.begins_with("field_"):return 1
 return Farm.construction.level("coop" if zone=="poultry" else "barns")

func _shape_grade(zone:String,grade:int) -> int:
 # Reinforced joints are localized at the actual east-side water crossing.
 # For all higher levels the opposite farm gate remains the same wood craft.
 return mini(1,grade) if zone=="farm" else grade

func refresh_tiers() -> void:
 var state:=PackedInt32Array([Farm.construction.level("fields"),Farm.construction.level("coop"),Farm.construction.level("barns")])
 if state==_previous:return
 _previous=state
 if is_instance_valid(_temporary_rails):
  _temporary_rails.visible=state[0]==0
  _temporary_posts.visible=state[0]==0
  _permanent_posts.visible=state[0]>0
  _permanent_rails.visible=state[0]>0
 for entry:Dictionary in entries:
  var grade:=finished_tier(entry.zone)
  if int(entry.get("visual_tier",-1))==grade:continue
  entry["visual_tier"]=grade
  var branch:Node3D=entry.terminals
  branch.set_meta("visual_tier",grade)
  for child:Node in branch.get_children():
   branch.remove_child(child)
   child.queue_free()
  var shape:=_shape_grade(entry.zone,grade)
  BoundaryArt.gate_posts(branch,entry.zone,entry.width,entry.height,entry.ends,shape)
  for hinge:Node3D in entry.hinges:
   var leaf:=hinge.get_node("GateJoinery") as MeshInstance3D
   leaf.mesh=_joinery.profile(entry.zone,float(entry.width)/float(entry.hinges.size()),entry.height,entry.hinges.size()>1,shape)
  _pose(entry)

func _gate(zone: String,point: Vector2,width: float,height: float,inward: float,section: int=-1) -> void:
 var leaves := 2 if width>1.5 else 1
 var id: String="farm" if zone=="field_link" else zone
 var entry := {"zone":zone,"building":id,"section":section,"hinges":[],"angles":[],"offsets":[],"open":0.0,"centre":world.ground_position(point)+Vector3(0,height*.5,0),"width":width,"height":height}
 if not _locked(entry) and Farm.gates.get(zone,false):entry["open"]=1.0
 var foundation:=Node3D.new()
 foundation.name="Joinery_"+zone
 foundation.position=world.ground_position(point)
 add_child(foundation)
 world.buildings.track(id,foundation)
 var ends:Array[Vector3]=[]
 for s:float in [-1.,1.]:
  ends.append(world.ground_position(point+Vector2(0,s*width*.5))-foundation.position)
 # Stationary, movable with this enclosure; never rebuild it in the grade
 # pass, which replaces threshold joinery only.
 var crest:=preload("res://scripts/pasture_gate_crest.gd").mount(zone)
 if crest!=null:
  add_child(crest)
  crest.position=foundation.position+ends[0]+Vector3(0,height+.004,0)
  world.buildings.track(id,crest)
 entry["terminals"]=foundation
 entry["ends"]=ends
 var grade:=finished_tier(zone)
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
  var leaf:=_joinery.mount(zone,hinge,length,height,slope,leaves>1,_shape_grade(zone,grade))
  var offset := inward*PI*.48*(1.0 if i==0 else -1.0)
  if zone=="rabbits":
   # Closed across the hill, open along the crest. The axis stays fixed.
   var tip:=p+Vector2(cos(angle+offset),-sin(angle+offset))*length
   var opened: float=(world.height_at(tip.x,tip.y)-world.height_at(p.x,p.y))/length
   entry["hill"]={"leaf":leaf,"closed":slope,"opened":opened}
  world.buildings.track(id,hinge)
  entry["hinges"].append(hinge)
  entry["angles"].append(angle)
  entry["offsets"].append(offset)
 _pose(entry)
 entries.append(entry)
 if not _previous.is_empty():
  _previous.clear()
  refresh_tiers()

func _field_fence(id: String,r: Rect2,west_gate: float,east_entry: bool=false) -> void:
 var half:=Layout.FIELD_GATE_WIDTH*.5
 var northeast:=Vector2(r.end.x,r.position.y)
 var southwest:=Vector2(r.position.x,r.end.y)
 var segments: Array=[[r.position,northeast],[r.end,southwest],[r.position,Vector2(r.position.x,west_gate-half)],[Vector2(r.position.x,west_gate+half),southwest]]
 if east_entry:
  segments.append([northeast,Vector2(r.end.x,Layout.FIELD_LINK_Z-half)])
  segments.append([Vector2(r.end.x,Layout.FIELD_LINK_Z+half),r.end])
 else:segments.append([northeast,r.end])
 var posts: Array[Transform3D] = []
 var rails: Array[Transform3D] = []
 var rough: Array[Transform3D] = []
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
   if east_entry:
    var from:Vector3=world.ground_position(p+direction*.028)+Vector3.UP*.295
    var to:Vector3=world.ground_position(end-direction*.022)+Vector3.UP*(.304+.019*sin(p.x*5.9+p.y*4.27))
    var d:=to-from
    rough.append(Transform3D(Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(.017,d.length(),.020)),from))
 var post_node: Node3D=world._instances(posts,_post_mesh,world._fence_material())
 post_node.name=id+"_FencePosts"
 world.buildings.track(id,post_node)
 var rail_node: Node3D=world._instances(rails,_rail_mesh,world._fence_material())
 rail_node.name=id+"_FenceRails"
 world.buildings.track(id,rail_node)
 if east_entry:
  _permanent_rails=rail_node as MultiMeshInstance3D
  _permanent_posts=post_node as MultiMeshInstance3D
  _temporary_posts=world._instances(posts,BoundaryArt.rough_stake(),world._fence_material())
  _temporary_posts.name="farm_TemporaryFencePosts"
  world.buildings.track(id,_temporary_posts)
  _temporary_rails=world._instances(rough,_rail_mesh,world._fence_material())
  _temporary_rails.name="farm_TemporaryFenceRails"
  world.buildings.track(id,_temporary_rails)

func _process(delta: float) -> void:
 if Farm.paused:return
 for entry in entries:
  var target:=1.0 if Farm.gates.get(entry["zone"],false) and not _locked(entry) else 0.0
  if entry["open"]==target:continue
  entry["open"]=move_toward(entry["open"],target,delta*1.6)
  _pose(entry)

func _pose(entry: Dictionary) -> void:
 var t:=smoothstep(0.,1.,entry.open)
 for i in entry.hinges.size():
  entry.hinges[i].rotation.y=entry.angles[i]+entry.offsets[i]*t
 if entry.has("hill"):
  var hill: Dictionary=entry.hill
  hill.leaf.basis.x.y=lerpf(hill.closed,hill.opened,smoothstep(0.,.9,t))

func _locked(entry: Dictionary) -> bool:
 return int(entry["section"])>=0 and not Farm.fields.is_open(entry["section"])

func action_text(entry: Dictionary) -> String:
 if _locked(entry):return "查看"+str(Layout.FIELD_SECTIONS[entry["section"]].name)
 return "关栅栏" if Farm.gates.get(entry["zone"],false) else "开栅栏"

func use(entry: Dictionary) -> void:
 if _locked(entry):field_requested.emit(entry["section"])
 else:Farm.toggle_gate(entry["zone"])

# The actual leaf drives both the reticle and mouse. Undo its slope and swing
# before testing; the open doorway itself must never swallow a crop click.
func leaf_hit(gate: Dictionary,hinge: Node3D,origin: Vector3,ray: Vector3) -> Variant:
 var leaf:=hinge.get_node_or_null("GateJoinery") as MeshInstance3D
 if not leaf or not leaf.is_visible_in_tree():return null
 var local:=leaf.global_transform.affine_inverse()
 var length: float=gate.width/gate.hinges.size()
 var bounds:=AABB(Vector3(0.,0.,-.068),Vector3(length,gate.height,.136))
 var hit: Variant=bounds.intersects_ray(local*origin,local.basis*ray)
 if hit==null:return null
 return leaf.global_transform*hit

func pick(origin: Vector3,direction: Vector3,from: Vector3=Vector3.INF) -> bool:
 var closest: Dictionary={}
 var best:=INF
 for entry in entries:
  var centre: Vector3=entry["centre"]
  if from.is_finite() and Vector2(from.x-centre.x,from.z-centre.z).length_squared()>2.15*2.15:continue
  for hinge in entry.hinges:
   var hit: Variant=leaf_hit(entry,hinge,origin,direction)
   if hit==null:continue
   var distance:=origin.distance_squared_to(hit)
   if distance<best:
    closest=entry
    best=distance
 if closest.is_empty():return false
 use(closest)
 return true
