extends RefCounted
## Only the generating process may publish or rotate user://startup_cache.
## Baked res:// caches, save slots and other user:// directories are never targets.
const INDEX := ".desktop-farm-cache-v1.json"
const NEXT := ".desktop-farm-cache-v1.pending"
const LEASE_PREFIX := ".desktop-farm-use-"
const MAGIC := "desktop-farm/generated-presentation/1"
const BIN_SIZE := 32 + 512 * 512 * 4
var _base := ""
var _id := ""
var _lease_name := ""
var _lease: FileAccess
var _index: Dictionary = {}
var _current_owned := false
var _held := false

static func hash_name(s: String) -> bool:
 if s.length() != 64: return false
 for i in 64:
  var c := s.unicode_at(i)
  if not ((c >= 48 and c <= 57) or (c >= 97 and c <= 102)): return false
 return true

static func _key(s: String) -> bool:
 return (s.ends_with(".bin") or s.ends_with(".scn")) and hash_name(s.left(-4))

static func _plain(path: String) -> bool:
 # Absolute path only. On Windows is_link checks FILE_ATTRIBUTE_REPARSE_POINT
 # (not just symlinks); reject linked parents as well as the final component.
 var d := DirAccess.open("res://")
 if not d or not path.is_absolute_path(): return false
 var p := path
 while true:
  if d.is_link(p): return false
  var parent := p.get_base_dir()
  if parent == p or parent.is_empty(): break
  p = parent
 return true

func _root_ok() -> bool:
 return _base == OS.get_user_data_dir().path_join("startup_cache").simplify_path() and _plain(_base)

func _version_path(id: String) -> String:
 return _base.path_join(id) if hash_name(id) else ""

static func _names(path: String) -> PackedStringArray:
 var d := DirAccess.open(path)
 if d == null: return []
 d.include_hidden = true
 return d.get_files()

static func _dirs(path: String) -> PackedStringArray:
 var d := DirAccess.open(path)
 if d == null: return []
 d.include_hidden = true
 return d.get_directories()

static func _read_small(path: String, limit: int) -> String:
 if not _plain(path) or not FileAccess.file_exists(path): return ""
 var f := FileAccess.open(path, FileAccess.READ)
 if not f or f.get_length() > limit: return ""
 return f.get_as_text()

func _read(id: String) -> Dictionary:
 var path := _version_path(id)
 if path.is_empty(): return {}
 var raw := _read_small(path.path_join(INDEX), 2 * 1024 * 1024)
 if raw.is_empty(): return {}
 var value = JSON.parse_string(raw)
 if not value is Dictionary or value.get("owner") != MAGIC or value.get("fingerprint") != id: return {}
 if not value.get("entries") is Array or value.entries.size() > 16384: return {}
 var rank = value.get("order", -1)
 if not (rank is int or rank is float) or rank < 0 or rank > 9007199254740000 or rank != floor(rank): return {}
 for key in value.entries:
  if not key is String or not _key(key): return {}
 # JSON represents numbers as floats; keep receipt comparisons type-stable.
 value.order = int(rank)
 return value

func _write_index(data: Dictionary) -> bool:
 var path := _version_path(_id)
 if not _held or not _root_ok() or not _plain(path.path_join(INDEX)) or not _plain(path.path_join(NEXT)): return false
 var receipt := path.path_join(INDEX)
 if _current_owned:
  if _read(_id) != _index: return false
 elif FileAccess.file_exists(receipt) or DirAccess.dir_exists_absolute(receipt): return false
 var existed := FileAccess.file_exists(receipt)
 var prior := _read_small(receipt, 2 * 1024 * 1024)
 var serialized := JSON.stringify(data)
 var tmp := path.path_join(NEXT)
 # Never open a pre-existing path for truncation (even a hardlinked file).
 if FileAccess.file_exists(tmp) or DirAccess.dir_exists_absolute(tmp): return false
 var f := FileAccess.open(tmp, FileAccess.WRITE)
 if not f: return false
 f.store_string(serialized)
 f.flush()
 var ok := f.get_error() == OK
 f.close()
 if ok and _root_ok() and _plain(tmp) and _plain(receipt) and _read_small(tmp, 2 * 1024 * 1024) == serialized and FileAccess.file_exists(receipt) == existed and not DirAccess.dir_exists_absolute(receipt) and _read_small(receipt, 2 * 1024 * 1024) == prior:
  if DirAccess.rename_absolute(tmp, receipt) == OK: return true
 if _root_ok() and _plain(tmp) and _read_small(tmp, 2 * 1024 * 1024) == serialized: DirAccess.remove_absolute(tmp)
 return false

func begin(id: String) -> bool:
 end()
 if not hash_name(id): return false
 _base = ProjectSettings.globalize_path("user://startup_cache").simplify_path()
 _id = id
 if not _root_ok() or DirAccess.make_dir_recursive_absolute(_base) != OK: return false
 # Publish intent before looking for peers. At most one simultaneous publisher
 # can see no live peer; on contention the other generates in memory instead.
 _lease_name = LEASE_PREFIX + str(OS.get_process_id()) + "-" + Crypto.new().generate_random_bytes(12).hex_encode()
 var file := _base.path_join(_lease_name)
 if FileAccess.file_exists(file) or not _plain(file): return false
 _lease = FileAccess.open(file, FileAccess.WRITE)
 if not _lease: return false
 _lease.store_string(MAGIC)
 _lease.flush()
 if _lease.get_error() != OK:
  end()
  return false
 for n in _names(_base):
  if n == _lease_name or not n.begins_with(LEASE_PREFIX): continue
  var path := _base.path_join(n)
  var pieces := n.trim_prefix(LEASE_PREFIX).split("-")
  if pieces.size() != 2 or not pieces[0].is_valid_int() or pieces[1].length() != 24 or not pieces[1].is_valid_hex_number(false) or _read_small(path, 128) != MAGIC:
   end()
   return false
  # Windows CRT handles do not share DELETE while the lease handle is open.
  # Removal can therefore succeed only for an abandoned, recognized marker.
  # For Linux, check the kernel process table. Other platforms fail closed.
  if OS.get_name() != "Windows":
   if OS.get_name() != "Linux" or not DirAccess.dir_exists_absolute("/proc/self") or DirAccess.dir_exists_absolute("/proc/" + pieces[0]):
    end()
    return false
  if not _root_ok() or not _plain(path) or _read_small(path, 128) != MAGIC or DirAccess.remove_absolute(path) != OK:
   end()
   return false
 _held = true
 var dir := _version_path(_id)
 if not _plain(dir):
  end()
  return false
 if DirAccess.dir_exists_absolute(dir):
  _index = _read(_id)
  _current_owned = not _index.is_empty()
 else:
  if DirAccess.make_dir_absolute(dir) != OK:
   end()
   return false
  _index = {"owner": MAGIC, "fingerprint": _id, "order": 0, "entries": []}
  _current_owned = _write_index(_index)
  # Repeatedly aborting different builds must not accumulate a full version per
  # crash. A receipt with order zero was never a good fallback.
  if _current_owned:
   for other in _dirs(_base):
    if other == id or not hash_name(other): continue
    var unfinished := _read(other)
    if not unfinished.is_empty() and int(unfinished.order) == 0: _discard(other, unfinished)
 if not _current_owned: _index = {}
 return true

func end() -> void:
 _held = false
 _current_owned = false
 _index = {}
 if _lease:
  _lease.close()
  _lease = null
  if _root_ok() and _lease_name.begins_with(LEASE_PREFIX) and _plain(_base.path_join(_lease_name)) and _read_small(_base.path_join(_lease_name), 128) == MAGIC:
   DirAccess.remove_absolute(_base.path_join(_lease_name))
 _lease_name = ""

func readable(key: String) -> bool:
 if not _held or not _key(key): return false
 var path := _version_path(_id).path_join(key)
 return _plain(path) and (not key.ends_with(".scn") or _plain(path + ".sha256"))

func claim(key: String) -> bool:
 if not _current_owned or not readable(key): return false
 var path := _version_path(_id).path_join(key)
 if key in _index.entries: return true
 if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path) or FileAccess.file_exists(path + ".sha256"): return false
 var next: Dictionary = _index.duplicate(true)
 next.entries.append(key)
 if not _write_index(next): return false
 _index = next
 return true

func stage(key: String, digest: bool = false) -> String:
 if not _held or not _current_owned or not _root_ok() or not _key(key) or not key in _index.entries or (digest and not key.ends_with(".scn")): return ""
 if _read(_id) != _index: return ""
 var dir := _version_path(_id)
 var tmp := dir.path_join(key.get_basename() + ".incoming." + ("sha256" if digest else key.get_extension()))
 if not _root_ok() or not _plain(tmp) or DirAccess.dir_exists_absolute(tmp): return ""
 if FileAccess.file_exists(tmp) and DirAccess.remove_absolute(tmp) != OK: return ""
 return tmp

func publish(tmp: String, key: String, digest: bool = false) -> bool:
 if not _held or not _current_owned or not _root_ok() or not _key(key) or not key in _index.entries or (digest and not key.ends_with(".scn")): return false
 if _read(_id) != _index: return false
 var dir := _version_path(_id)
 var expected := dir.path_join(key.get_basename() + ".incoming." + ("sha256" if digest else key.get_extension()))
 var path := dir.path_join(key + (".sha256" if digest else ""))
 return not tmp.is_empty() and tmp == expected and _root_ok() and _plain(tmp) and _plain(path) and DirAccess.rename_absolute(tmp, path) == OK

static func valid_image(path: String) -> PackedByteArray:
 var f := FileAccess.open(path, FileAccess.READ)
 if not f or f.get_length() != BIN_SIZE: return PackedByteArray()
 var digest := f.get_buffer(32)
 var bytes := f.get_buffer(BIN_SIZE - 32)
 var ctx := HashingContext.new()
 ctx.start(HashingContext.HASH_SHA256)
 ctx.update(bytes)
 return bytes if bytes.size() == BIN_SIZE - 32 and ctx.finish() == digest else PackedByteArray()

static func _allowed_names(data: Dictionary, verify_payload: bool) -> Dictionary:
 var allowed := {INDEX: true}
 if not verify_payload: allowed[NEXT] = true
 for k in data.get("entries", []):
  if not k is String or not _key(k): return {}
  allowed[k] = true
  if not verify_payload: allowed[k.get_basename() + ".incoming." + k.get_extension()] = true
  if k.ends_with(".scn"):
   allowed[k + ".sha256"] = true
   if not verify_payload: allowed[k.get_basename() + ".incoming.sha256"] = true
 return allowed

func _inventory(id: String, allowed: Dictionary) -> Dictionary:
 var dir := _version_path(id)
 if allowed.is_empty() or dir.is_empty() or not _root_ok() or not _plain(dir): return {}
 var d := DirAccess.open(dir)
 if not d: return {}
 d.include_hidden = true
 if not d.get_directories().is_empty(): return {} # never descend
 var present := {}
 for n in d.get_files():
  if not allowed.has(n) or d.is_link(n): return {}
  present[n] = true
 return present if _plain(dir) else {}

func _inspect(id: String, data: Dictionary, verify_payload: bool) -> bool:
 var allowed := _allowed_names(data, verify_payload)
 if data.is_empty() or not _inventory(id, allowed).has(INDEX) or _read(id) != data: return false
 if not verify_payload: return true
 if data.entries.is_empty() or int(data.order) == 0: return false
 var dir := _version_path(id)
 for k: String in data.entries:
  var file := dir.path_join(k)
  if not _plain(file) or not FileAccess.file_exists(file): return false
  if k.ends_with(".scn"):
   var scene := FileAccess.open(file, FileAccess.READ)
   if not scene or scene.get_length() < 4 or scene.get_buffer(4).get_string_from_ascii() not in ["RSRC","RSCC"]: return false
   scene.close()
   var sum := _read_small(file + ".sha256", 64)
   if not hash_name(sum) or not _plain(file) or FileAccess.get_sha256(file) != sum: return false
  elif valid_image(file).is_empty(): return false
  if not _plain(file): return false
 return _inventory(id, allowed).has(INDEX) and _read(id) == data

static func _discard_stamp(path: String) -> Dictionary:
 if not _plain(path) or not FileAccess.file_exists(path): return {}
 var modified := FileAccess.get_modified_time(path)
 var f := FileAccess.open(path, FileAccess.READ)
 if not f: return {}
 var length := f.get_length()
 f.close()
 # A manually substituted, enormous file is not a normal startup-cache asset.
 # Do not spend an unbounded time hashing it, and never delete it.
 if length > 64 * 1024 * 1024 or not _plain(path): return {}
 var digest := FileAccess.get_sha256(path)
 if not hash_name(digest) or not _plain(path) or modified != FileAccess.get_modified_time(path): return {}
 var check := FileAccess.open(path, FileAccess.READ)
 if not check: return {}
 var same_length := check.get_length() == length
 check.close()
 return {"sha": digest, "bytes": length, "modified": modified} if same_length else {}

func _matches_discard_plan(id: String, allowed: Dictionary, remaining: Dictionary) -> bool:
 var current := _inventory(id, allowed)
 if not current.has(INDEX) or not remaining.has(INDEX) or current.size() != remaining.size(): return false
 for file in remaining:
  if not current.has(file): return false
 return true

func _capture_discard(id: String, data: Dictionary) -> Dictionary:
 if not _held or id == _id or not _inspect(id, data, false): return {}
 var allowed := _allowed_names(data, false)
 var actual := _inventory(id, allowed)
 if not actual.has(INDEX): return {}
 var dir := _version_path(id)
 var plan := {}
 # Derive candidates from this receipt, not an open-ended directory scan.
 for file in allowed:
  if not actual.has(file): continue
  var stamp := _discard_stamp(dir.path_join(file))
  if stamp.is_empty(): return {}
  plan[file] = stamp
 if _read(id) != data or not _matches_discard_plan(id, allowed, plan): return {}
 return plan

func _discard_checked(id: String, data: Dictionary, plan: Dictionary) -> void:
 if not _held or id == _id or plan.is_empty() or not _root_ok() or _read(id) != data: return
 var allowed := _allowed_names(data, false)
 if not _matches_discard_plan(id, allowed, plan): return
 var dir := _version_path(id)
 var receipt := dir.path_join(INDEX)
 # On Windows an open FileAccess handle does not share DELETE. Keep the
 # original receipt pinned until the payload removal has finished.
 var guard := FileAccess.open(receipt, FileAccess.READ)
 if not guard or _discard_stamp(receipt) != plan.get(INDEX): return
 var remaining := plan.duplicate()
 # Only fixed receipt-derived paths; the inventory is validation only.
 for file in allowed:
  if file == INDEX or not remaining.has(file): continue
  var path := dir.path_join(file)
  if not _matches_discard_plan(id, allowed, remaining) or _discard_stamp(receipt) != plan[INDEX] or _discard_stamp(path) != remaining[file]: return
  if not _matches_discard_plan(id, allowed, remaining) or not _root_ok() or not _plain(path) or not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) != OK: return
  remaining.erase(file)
 # Keep the index whenever an unexpected entry or changed snapshot can be
 # detected. Remove the directory nonrecursively only once the index is gone.
 if remaining.size() != 1 or not _matches_discard_plan(id, allowed, remaining) or _discard_stamp(receipt) != plan[INDEX]: return
 guard.close()
 if not _matches_discard_plan(id, allowed, remaining) or _discard_stamp(receipt) != plan[INDEX] or not _plain(receipt): return
 if not _matches_discard_plan(id, allowed, remaining) or not _plain(receipt) or DirAccess.remove_absolute(receipt) != OK: return
 if _root_ok() and _plain(dir): DirAccess.remove_absolute(dir)

func _discard(id: String, data: Dictionary) -> void:
 var plan := _capture_discard(id, data)
 if not plan.is_empty(): _discard_checked(id, data, plan)

func complete() -> void:
 if not _held or not _current_owned or _index.entries.is_empty() or not _root_ok(): return
 var old: Array[Dictionary] = []
 var order := int(_index.order)
 for id in _dirs(_base):
  if id == _id or not hash_name(id) or not _plain(_version_path(id)): continue
  var candidate := _read(id)
  if candidate.is_empty(): continue
  order = maxi(order, int(candidate.order))
  old.append(candidate)
 var next: Dictionary = _index.duplicate()
 next.order = order + 1
 # Set order only after the actual world completed and every attempted cache
 # key succeeded. Do not evict the old fallback on interrupted/failed boots.
 if not _write_index(next): return
 _index = next
 if old.is_empty() or (old.size() == 1 and int(old[0].order) > 0): return
 # Rollover only: verify on-disk integrity, exclude incomplete generations
 # from fallback selection. Ordinary warm starts do not hash older payloads.
 if not _inspect(_id, _index, true): return
 old.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.order) > int(b.order))
 var fallback := ""
 for candidate in old:
  if _inspect(candidate.fingerprint, candidate, true):
   fallback = candidate.fingerprint
   break
 for candidate in old:
  if candidate.fingerprint != fallback: _discard(candidate.fingerprint, candidate)
