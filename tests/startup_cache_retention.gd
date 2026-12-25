extends SceneTree
const Policy = preload("res://scripts/startup_cache_retention.gd")
const Cache = preload("res://scripts/startup_cache.gd")
var count := 0
var failures: Array[String] = []
var base: String
var qa: String
var scene_key := "bedding/test".sha256_text()+".scn"

func expect(ok: bool, label: String) -> void:
 count += 1
 if not ok: failures.append(label); print("FAIL ",label)

func exists(label: String) -> bool:
 return DirAccess.dir_exists_absolute(base.path_join(label.sha256_text()))

func put(path: String, value: String) -> void:
 var f := FileAccess.open(path,FileAccess.WRITE)
 if not f: expect(false,"fixture write "+path.get_file()); return
 f.store_string(value); f.close()

func begin(label: String) -> RefCounted:
 var p := Policy.new()
 expect(p.begin(label.sha256_text()),"acquire "+label)
 return p

func add_scene(p: RefCounted, key: String, data: String) -> void:
 expect(p.claim(key),"receipt precedes write "+data)
 var path: String = p.stage(key)
 if path.is_empty(): expect(false,"staging "+data);return
 var scene := PackedScene.new()
 var node := Node3D.new()
 var mesh := MeshInstance3D.new()
 mesh.mesh = BoxMesh.new()
 node.add_child(mesh); mesh.owner = node; node.set_meta("fixture",data)
 var generated := scene.pack(node) == OK and ResourceSaver.save(scene,path) == OK
 node.free()
 expect(generated,"genuine generated PackedScene "+data)
 var sum := FileAccess.get_sha256(path)
 var side: String = p.stage(key,true)
 put(side,sum)
 expect(p.publish(path,key) and p.publish(side,key,true),"publish verified fixture "+data)

func gen(label: String, success: bool = true) -> void:
 var p := begin(label)
 add_scene(p,scene_key,label)
 if success:p.complete()
 p.end()

func _initialize() -> void: run.call_deferred()

func run() -> void:
 qa = OS.get_environment("DESKTOP_FARM_QA_RUN").replace("\\","/").simplify_path()
 if not qa.to_lower().begins_with("d:/") or not FileAccess.file_exists(qa.path_join("qa-owner.txt")) or OS.get_user_data_dir() != qa.path_join("AppData/Roaming/DesktopFarm"):
  quit(2);return
 base = OS.get_user_data_dir().path_join("startup_cache")
 if "--retention-peer" in OS.get_cmdline_user_args():
  var peer := Policy.new()
  var busy := not peer.begin("peer".sha256_text())
  peer.end()
  print("CONCURRENT_PEER deferred=", busy)
  quit(0 if busy else 4);return
 if DirAccess.dir_exists_absolute(base):quit(3);return # fresh QA run only
 DirAccess.make_dir_recursive_absolute(base)
 DirAccess.make_dir_absolute(base.path_join("manual"))
 put(base.path_join("manual/keep.txt"),"user artifact")
 var foreign := base.path_join("not ours".sha256_text())
 DirAccess.make_dir_absolute(foreign)
 put(foreign.path_join(scene_key),"unowned hash-shaped directory")
 var invalid := Policy.new()
 expect(not invalid.begin("../save"),"non-hash traversal rejected")
 expect(not Policy.hash_name("-" + "a".repeat(63)) and not Policy.hash_name("A".repeat(64)),"only lowercase 64 hexadecimal digits accepted")
 var abandoned:=base.path_join(Policy.LEASE_PREFIX+"9999999-00112233445566778899aabb")
 put(abandoned,Policy.MAGIC)
 var root_sentinel := qa.path_join("save/sentinel.txt")
 put(root_sentinel,"keep outside cache")
 gen("A"); gen("B"); gen("C")
 expect(not exists("A") and exists("B") and exists("C"),"third leaves two full generations")
 expect(not FileAccess.file_exists(abandoned),"closed orphan lease reclaimed")
 # Reusing B must make it newest; directory timestamps deliberately are not the policy.
 var p := begin("B")
 var other := "same fingerprint/other field layout".sha256_text()+".scn"
 add_scene(p,other,"another layout")
 p.complete();p.end()
 gen("D")
 expect(exists("B") and exists("D") and not exists("C"),"successful reuse refreshes recency")
 expect(FileAccess.file_exists(base.path_join("B".sha256_text()).path_join(other)),"all per-save/per-layout entries survive")
 gen("unfinished",false)
 expect(exists("B") and exists("D"),"unfinished generation does not evict previous two")
 gen("second interruption",false)
 expect(not exists("unfinished") and exists("B") and exists("D"),"repeated interrupted builds preserve both successes and bound partial disk use")
 # Deliberately corrupt the newest fallback; next successful version must keep B.
 put(base.path_join("D".sha256_text()).path_join(scene_key),"damaged")
 gen("E")
 expect(exists("E") and exists("B") and not exists("D") and not exists("unfinished"),"corrupt/partial cannot displace verified backup")
 gen("E")
 expect(exists("E") and exists("B"),"repeating current does not evict previous")
 var held := begin("E")
 var args := ["--headless","--audio-driver","Dummy","--path",ProjectSettings.globalize_path("res://"),"--log-file",qa.path_join("reports/peer.godot.log"),"--script","res://tests/startup_cache_retention.gd","--","--test","--save-dir="+qa.path_join("peer-save"),"--retention-peer"]
 var output := []
 var code := OS.execute(OS.get_executable_path(),args,output,true,false)
 expect(code == 0 and not exists("peer") and str(output).contains("deferred=true"),"live independent Godot process excluded")
 held.end()
 var bad := begin("bad-state")
 expect(not bad.claim("../save.scn"),"unrecognized filename not claimed")
 add_scene(bad,scene_key,"bad-state")
 # If metadata publication fails, no predecessor is touched.
 put(base.path_join("bad-state".sha256_text()).path_join(Policy.NEXT),"interrupted metadata")
 bad.complete();bad.end()
 expect(exists("E") and exists("B"),"failed publication keeps both valid predecessors")
 gen("F")
 expect(exists("E") and exists("F") and not exists("bad-state"),"recoverable failed generation reclaimed after success")
 # A valid-looking extra filename is still not in the receipt, so keep it.
 var ef := base.path_join("E".sha256_text()).path_join("manual asset".sha256_text()+".bin")
 put(ef,"ordinary file")
 gen("G")
 expect(FileAccess.get_file_as_string(ef)=="ordinary file","unregistered hash-shaped payload preserved")
 var dir_f := base.path_join("F".sha256_text())
 var link := dir_f.path_join("no-follow")
 if OS.get_name()=="Windows":
  var ps: String = OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
  # Only the fixed isolated fixture paths are passed as environment variables.
  OS.set_environment("DESKTOP_FARM_TEST_LINK",link);OS.set_environment("DESKTOP_FARM_TEST_DEST",qa.path_join("save"))
  var rc:=OS.execute(ps,["-NoLogo","-NoProfile","-NonInteractive","-Command","$ErrorActionPreference='Stop'; New-Item -ItemType Junction -Path $env:DESKTOP_FARM_TEST_LINK -Target $env:DESKTOP_FARM_TEST_DEST | Out-Null"],[],true,false)
  expect(rc==0 and DirAccess.open(dir_f).is_link(link),"real NTFS junction created and detected")
 else: expect(DirAccess.open(dir_f).create_link(qa.path_join("save"),link)==OK,"create fixture link")
 gen("H")
 expect(DirAccess.dir_exists_absolute(link) and FileAccess.get_file_as_string(root_sentinel)=="keep outside cache","entire linked candidate and outside data preserved")
 if DirAccess.open(dir_f).is_link(link):
  expect(DirAccess.remove_absolute(link)==OK and FileAccess.file_exists(root_sentinel),"fixture unlinks only its own junction")
 gen("I")
 expect(not exists("F") and exists("H") and exists("I"),"now-plain owned generation can rotate")
 expect(FileAccess.file_exists(base.path_join("manual/keep.txt")) and FileAccess.file_exists(foreign.path_join(scene_key)),"unowned directories untouched")
 # Split validation from deletion to reproduce an external tool arriving
 # after the original directory inventory, without timing-dependent sleeps.
 var sweep := begin("I")
 var h_id := "H".sha256_text()
 var h_data: Dictionary = sweep._read(h_id)
 var h_dir := base.path_join(h_id)
 var late := h_dir.path_join("late unknown".sha256_text()+".scn")
 var before_late: Dictionary = sweep._capture_discard(h_id,h_data)
 expect(not before_late.is_empty(),"validated fixed delete plan exists")
 put(late,"user-owned late file")
 sweep._discard_checked(h_id,h_data,before_late)
 expect(FileAccess.get_file_as_string(late)=="user-owned late file" and FileAccess.file_exists(h_dir.path_join(Policy.INDEX)) and FileAccess.file_exists(h_dir.path_join(scene_key)),"late unregistered file and entire generation preserved")
 expect(DirAccess.remove_absolute(late)==OK,"remove own late fixture")
 var before_receipt_change: Dictionary = sweep._capture_discard(h_id,h_data)
 var receipt_path := h_dir.path_join(Policy.INDEX)
 var original_receipt := FileAccess.get_file_as_string(receipt_path)
 var altered: Dictionary = h_data.duplicate(true)
 altered.order = int(altered.order)+100
 put(receipt_path,JSON.stringify(altered))
 sweep._discard_checked(h_id,h_data,before_receipt_change)
 expect(sweep._read(h_id)==altered and FileAccess.file_exists(h_dir.path_join(scene_key)),"changed ownership receipt invalidates earlier plan")
 put(receipt_path,original_receipt)
 var before_replacement: Dictionary = sweep._capture_discard(h_id,h_data)
 var victim := h_dir.path_join(scene_key)
 # Same approved name, changed byte content: the original plan is stale.
 put(victim,"replacement at original name")
 sweep._discard_checked(h_id,h_data,before_replacement)
 expect(FileAccess.get_file_as_string(victim)=="replacement at original name" and FileAccess.file_exists(h_dir.path_join(Policy.INDEX)),"changed payload and receipt retained rather than reused stale plan")
 sweep.end()
 # Exercise the actual game-facing store/restore/image entry points as well as
 # the genuine PackedScene files generated in the rollover fixtures.
 Cache._signature = "real API".sha256_text()
 var a:=Node3D.new();var m:=MeshInstance3D.new();m.mesh=BoxMesh.new();a.add_child(m)
 expect(not Cache.restore(a,"mesh/smoke"),"first scene read misses")
 Cache.store(a,[],"mesh/smoke")
 var b := Node3D.new()
 expect(Cache.restore(b,"mesh/smoke") and b.get_child_count()==1,"real PackedScene roundtrip")
 var img:=Image.create_empty(512,512,false,Image.FORMAT_RGBA8);img.fill(Color.DARK_GREEN)
 expect(Cache.image("ground/smoke")==null,"first image read misses")
 Cache.store_image("ground/smoke",img)
 var back := Cache.image("ground/smoke")
 expect(back!=null and back.get_data()==img.get_data(),"real binary image checksum roundtrip")
 Cache.world_ready()
 var actual: Dictionary = Cache._policy._read(Cache._signature)
 expect(not actual.is_empty() and int(actual.order)>0 and actual.entries.size()==2,"complete only after successful keys")
 var old_order:=int(actual.get("order",0))
 Cache.image("failed/key")
 Cache.world_ready()
 expect(int(Cache._policy._read(Cache._signature).order)==old_order,"unresolved real cache key cannot advance rank")
 var key: String = "ground/smoke".sha256_text()+".bin"
 put(base.path_join(Cache._signature).path_join(key),"broken")
 expect(Cache.image("ground/smoke")==null,"truncated cached image rejected")
 a.free();b.free(); Cache._policy.end()
 print("CACHE_RETENTION ",JSON.stringify({"checks":count,"failures":failures,"ok":failures.is_empty()}))
 quit(0 if failures.is_empty() else 5)
