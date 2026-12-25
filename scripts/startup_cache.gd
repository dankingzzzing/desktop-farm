extends RefCounted
# Cache only deterministic generated presentation data. Gameplay saves are separate.
const Retention = preload("res://scripts/startup_cache_retention.gd")
static var _signature: String=""
static var _policy: RefCounted
static var _pending: Dictionary = {}

static func _local() -> RefCounted:
 if _policy == null:
  _policy = Retention.new()
  _policy.begin(signature())
  var tree := Engine.get_main_loop() as SceneTree
  if tree: tree.root.tree_exiting.connect(_policy.end, CONNECT_ONE_SHOT)
 return _policy

static func world_ready() -> void:
 if _policy != null and _pending.is_empty(): _policy.complete()

static func _files(folder: String) -> Array[String]:
 var result: Array[String]=[]
 for file in DirAccess.get_files_at(folder):
  if file.ends_with(".uid"):continue
  # Input/window orchestration and the test-only probe do not generate cached data.
  if file in ["main.gd","bench_probe.gd"]:continue
  result.append(folder.path_join(file))
 for child in DirAccess.get_directories_at(folder):
  if child=="startup_cache":continue
  result.append_array(_files(folder.path_join(child)))
 return result
static func signature() -> String:
 if not _signature.is_empty():return _signature
 var paths: Array[String]=[]
 for folder in ["res://scripts","res://shaders","res://assets"]:paths.append_array(_files(folder))
 paths.sort()
 var context=HashingContext.new();context.start(HashingContext.HASH_SHA256)
 context.update(var_to_bytes(Engine.get_version_info()))
 for path in paths:
  context.update(path.to_utf8_buffer())
  context.update(FileAccess.get_file_as_bytes(path))
 _signature=context.finish().hex_encode()
 return _signature
static func _path(key: String,extension: String,baked: bool) -> String:
 var base="res://assets/startup_cache" if baked else "user://startup_cache"
 return base.path_join(signature()).path_join(key.sha256_text()+extension)
static func _existing(key: String,extension: String) -> String:
 var entry := key.sha256_text() + extension
 _pending[entry] = true
 for baked in [true,false]:
  if not baked and not _local().readable(entry):continue
  var path=_path(key,extension,baked)
  if FileAccess.file_exists(path):
   if extension==".scn":
    var expected=FileAccess.get_file_as_string(path+".sha256").strip_edges() if FileAccess.file_exists(path+".sha256") else ""
    if expected.is_empty() or FileAccess.get_sha256(path)!=expected:continue
   return path
 return ""
static func restore(parent: Node3D,key: String) -> bool:
 var path=_existing(key,".scn")
 if path.is_empty():return false
 var scene=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
 if scene==null:return false
 var root=scene.instantiate()
 if root.get_child_count()==0:root.free();return false
 for child in root.get_children():
  if not child is MeshInstance3D or child.mesh==null or child.mesh.get_surface_count()==0:root.free();return false
 for child in root.get_children():root.remove_child(child);child.owner=null;parent.add_child(child)
 for meta in root.get_meta_list():parent.set_meta(meta,root.get_meta(meta))
 root.free()
 _pending.erase(key.sha256_text() + ".scn")
 return true
static func store(parent: Node3D,before: Array,key: String) -> void:
 var entry := key.sha256_text() + ".scn"
 var p := _local()
 if not p.claim(entry):return
 var root=Node3D.new()
 for child in parent.get_children():
  if child in before or not child is MeshInstance3D:continue
  var copy=child.duplicate();root.add_child(copy);copy.owner=root
 for meta in parent.get_meta_list():root.set_meta(meta,parent.get_meta(meta))
 if root.get_child_count()>0:
  var scene=PackedScene.new()
  if scene.pack(root)==OK:
   var temp: String = p.stage(entry)
   if not temp.is_empty() and ResourceSaver.save(scene,temp)==OK:
    var checksum := FileAccess.get_sha256(temp)
    var side: String = p.stage(entry,true)
    var digest := FileAccess.open(side,FileAccess.WRITE) if not side.is_empty() else null
    if digest and Retention.hash_name(checksum):
     digest.store_string(checksum)
     digest.flush()
     var ok := digest.get_error() == OK
     digest.close()
     if ok and p.publish(temp,entry) and p.publish(side,entry,true): _pending.erase(entry)
 root.free()

static func image(key: String) -> Image:
 var path=_existing(key,".bin")
 if path.is_empty():return null
 var payload := Retention.valid_image(path)
 if payload.is_empty():return null
 _pending.erase(key.sha256_text() + ".bin")
 return Image.create_from_data(512,512,false,Image.FORMAT_RGBA8,payload)

static func store_image(key: String,value: Image) -> void:
 var entry := key.sha256_text() + ".bin"
 var p := _local()
 if not p.claim(entry):return
 var path: String = p.stage(entry)
 if path.is_empty():return
 var f=FileAccess.open(path,FileAccess.WRITE)
 if f:
  var payload=value.get_data()
  if payload.size() != Retention.BIN_SIZE - 32: return
  var context=HashingContext.new();context.start(HashingContext.HASH_SHA256);context.update(payload)
  f.store_buffer(context.finish());f.store_buffer(payload)
  f.flush()
  var ok: bool = f.get_error() == OK
  f.close()
  if ok and p.publish(path,entry): _pending.erase(entry)
