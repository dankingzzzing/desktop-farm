extends SceneTree
## J1 contact test: real tool/bench meshes but no main scene, no purchase, no player save.
## Run with: --headless --script res://tests/j1_lapidary_seating.gd -- --test --save-dir=<empty temporary path>
const Art = preload("res://scripts/lapidary_carpentry.gd")
const Domain = preload("res://scripts/lapidary_domain.gd")
const Rough = preload("res://scripts/lapidary_rough_v1.gd")
const Cleave = preload("res://scripts/lapidary_cleave.gd")
const SUPPORT_SET := ["HoneyOak", "Iron", "Velvet"]
const TOLERANCE := .004

var checks := 0
var failures := 0
var supports: Array[Dictionary] = []

func _initialize() -> void:
 print("J1_SEAT_PID ", OS.get_process_id())
 create_timer(40.).timeout.connect(func(): quit(90))
 call_deferred("run")

func check(ok: bool, label_: String) -> bool:
 checks += 1
 if not ok:
  failures += 1
  push_error(label_)
 return ok

func add_supports(station: Node3D) -> void:
 for m: MeshInstance3D in station.find_children("*", "MeshInstance3D", true, false):
  if not str(m.name) in SUPPORT_SET or m.mesh == null:
   continue
  var points := m.mesh.get_faces()
  var basis := station.global_transform.affine_inverse() * m.global_transform
  for i in range(0, points.size(), 3):
   var a := basis * points[i]
   var b := basis * points[i+1]
   var c := basis * points[i+2]
   if absf(a.y-b.y) > .0001 or absf(a.y-c.y) > .0001:
    continue
   if (c-a).cross(b-a).y < .000001:
    continue
   var p := Vector2(a.x,a.z)
   var q := Vector2(b.x,b.z)
   var r := Vector2(c.x,c.z)
   var lo := p.min(q).min(r)
   var hi := p.max(q).max(r)
   supports.append({"bound":Rect2(lo,hi-lo).grow(.0001), "points":[p,q,r], "y":a.y})

func support_at(xz: Vector2, upper: float) -> float:
 var result := -INF
 for part: Dictionary in supports:
  if float(part.y) > upper or float(part.y) <= result or not part.bound.has_point(xz):
   continue
  var p: Array = part.points
  var pa: Vector2 = p[0]
  var pb: Vector2 = p[1]
  var pc: Vector2 = p[2]
  var a := (pb-pa).cross(xz-pa)
  var b := (pc-pb).cross(xz-pb)
  var c := (pa-pc).cross(xz-pc)
  if minf(a,minf(b,c)) >= -.00001 or maxf(a,maxf(b,c)) <= .00001:
   result = part.y
 return result

func clip_to_edge(points: Array[Vector3], a: Vector2, b: Vector2) -> Array[Vector3]:
 var clipped: Array[Vector3] = []
 if points.is_empty():
  return clipped
 var edge := b-a
 var prev := points.back() as Vector3
 var prev_d := edge.cross(Vector2(prev.x,prev.z)-a)
 for next: Vector3 in points:
  var next_d := edge.cross(Vector2(next.x,next.z)-a)
  if (prev_d < 0.) != (next_d < 0.):
   clipped.append(prev.lerp(next,prev_d/(prev_d-next_d)))
  if next_d >= 0.:
   clipped.append(next)
  prev = next
  prev_d = next_d
 return clipped

func minimum_gap(points: PackedVector3Array, basis: Transform3D, support_limit: float) -> float:
 # Exact XZ overlap for tilted stone triangles and flat (triangulated) support.
 # Intersecting edges count, including contacts narrower than pixel samples.
 var gap := INF
 for i in range(0, points.size(), 3):
  var a := basis * points[i]
  var b := basis * points[i+1]
  var c := basis * points[i+2]
  var lo := Vector2(minf(a.x,minf(b.x,c.x)),minf(a.z,minf(b.z,c.z)))
  var hi := Vector2(maxf(a.x,maxf(b.x,c.x)),maxf(a.z,maxf(b.z,c.z)))
  var box := Rect2(lo,hi-lo).grow(.000001)
  for part: Dictionary in supports:
   var level: float = part.y
   if level > support_limit or not box.intersects(part.bound):
    continue
   var p: Array = part.points
   var overlap: Array[Vector3] = [a,b,c]
   for j in 3:
    overlap = clip_to_edge(overlap,p[j],p[(j+1)%3])
   for q: Vector3 in overlap:
    gap = minf(gap,q.y-level)
 return gap

func on_surface(station: Node3D, m: MeshInstance3D, ceiling: float, label_: String) -> void:
 if not check(is_instance_valid(m) and m.mesh != null, label_+" physical geometry exists"):
  return
 var relative := station.global_transform.affine_inverse() * m.global_transform
 var gap := minimum_gap(m.mesh.get_faces(), relative,ceiling)
 var core := m.get_parent().get_node_or_null("LithicCore") as MeshInstance3D
 if is_instance_valid(core) and core.mesh != null:
  var core_rel := station.global_transform.affine_inverse() * core.global_transform
  gap = minf(gap, minimum_gap(core.mesh.get_faces(),core_rel,ceiling))
 print("J1_SEAT_GAP ", label_, " m=", gap)
 check(is_finite(gap) and absf(gap) <= TOLERANCE, label_+" contacts actual top; gap must be within 4mm")

func run() -> void:
 var farm := root.get_node("Farm")
 var slot: String = farm.save_dir
 var flags := Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot == OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2)
  return
 var station: Node3D = load("res://scripts/lapidary_workshop.gd").new()
 station.name = "SeatFixture"
 root.add_child(station)
 station.placed = true
 Art.build(station)
 station.live_piece = Node3D.new()
 station.live_piece.name = "CurrentStock"
 station.add_child(station.live_piece)
 station.cabinet_piece = Node3D.new()
 station.cabinet_piece.name = "LastAppraisal"
 station.add_child(station.cabinet_piece)
 station.wheel = station.get_node("Wheel")
 add_supports(station)
 check(absf(support_at(Vector2(-.18,.32),.937)-.8525) < .0001, "actual preview oak plane")
 check(absf(support_at(Vector2(-.82,.30),.937)-.935) < .0001, "actual cutting bed plane")
 check(absf(support_at(Vector2(.98,.26),.95)-.9395) < .0001, "actual appraisal velvet plane")
 check(absf(support_at(Vector2(1.32,-.60),1.53)-1.5075) < .0001, "actual collection shelf plane")

 for lot: String in Domain.LOT_ORDER:
  var first: Dictionary = farm.lapidary.preview_specimen(lot)
  if not check(not first.is_empty(), "real isolated preview has a specimen "+lot):
   continue
  station.preview_desk(lot,"","empty")
  var tray := station.sample.get_node_or_null("RoughSpecimen") as MeshInstance3D
  on_surface(station,tray,.937,lot+" actual unowned tray")
  station.update_piece({"phase":"rough","lot":lot,"specimen":first})
  var saw := station.live_piece.get_node_or_null("RoughSpecimen") as MeshInstance3D
  on_surface(station,saw,.937,lot+" actual paid bed")
  if is_instance_valid(tray) and is_instance_valid(saw):
   check(tray.mesh.get_faces() == saw.mesh.get_faces(),lot+" preview and purchased rough are the exact same indexed surface")
  for face: String in Domain.FACES:
   station.update_piece({"phase":"cut","lot":lot,"face":face,"specimen":first})
   station.finish_cut_preview()
   var slab := station.live_piece.get_node_or_null("Slice/StoneRind") as MeshInstance3D
   on_surface(station,slab,.95,lot+"/"+face+" actual shown slab")
   var tail := station.live_piece.get_node_or_null("RindCap/StoneRind") as MeshInstance3D
   on_surface(station,tail,.937,lot+"/"+face+" actual remainder")
   station.update_piece({"phase":"empty","last":{"lot":lot,"face":face},"specimens":{lot:{face:first}}})
   var stored := station.cabinet_piece.get_node_or_null("Slice") as Node3D
   check(is_instance_valid(stored) and stored.get_meta("lapidary_specimen_seed",-1)==first.seed,lot+"/"+face+" archive uses the actual specimen, not legacy fallback")
   on_surface(station,station.cabinet_piece.get_node_or_null("Slice/StoneRind") as MeshInstance3D,1.53,lot+"/"+face+" real collection shelf")
  # More seeds than the current three offerings, through the production origin
  # helper and native surface evaluator. No artificial flattened or scaled copy.
  for i in 16:
   var seed := 20003 + i*7297
   var profile: Dictionary = Rough.profile(seed,lot)
   var model: ArrayMesh = Rough.mesh(profile)
   var origin: Vector3 = Cleave.specimen_rough_origin(profile)
   var gap := minimum_gap(model.get_faces(),Transform3D(Basis.IDENTITY,origin),.937)
   check(is_finite(gap) and absf(gap) <= TOLERANCE,lot+" seeded cutter contact "+str(seed)+" gap "+str(gap))
 check(DirAccess.get_files_at(slot).is_empty(),"fixture did not run a save transaction")
 station.queue_free()
 await process_frame
 print("RESULT J1_LAPIDARY_SEATING ",checks-failures,"/",checks)
 quit(int(failures>0))
