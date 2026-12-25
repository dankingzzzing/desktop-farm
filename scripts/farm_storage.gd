extends RefCounted
## One live slot. Its two on-disk generations are never replaced from an
## unvalidated primary. Pending writes are not committed saves.

const MAIN:="farm.json"
const BACKUP:="farm.backup.json"
enum Status {EMPTY,SAVED,RECOVERED,FAILED,UNREADABLE,NEWER,CHANGED}
const LABELS:=["尚未保存","已保存","已从上一份恢复","未能保存，请重试",
 "只读保护 · 无法读取","只读保护 · 版本较新","只读保护 · 文件已变更"]

var status:=Status.EMPTY
var saved_at:=0.0
var _dir: String
var _seen: Dictionary={}
var _can_rotate:=false
# Scene migration has not committed its authored geometry yet. This is a
# storage-level interlock, not a new persistent status or file mutation.
var write_hold_reason:=""

func blocked() -> bool:
 return not write_hold_reason.is_empty() or status in [Status.UNREADABLE,Status.NEWER,Status.CHANGED]

func label() -> String:
 return write_hold_reason if not write_hold_reason.is_empty() else LABELS[status]

# Distinguish an empty (corrupt) file from a slot that has never been used.
# A failed read is not proof that the file is corrupt or safe to overwrite.
func _bytes(path: String) -> Variant:
 if DirAccess.dir_exists_absolute(path):return ERR_CANT_OPEN
 if not FileAccess.file_exists(path):return null
 var file:=FileAccess.open(path,FileAccess.READ)
 if not file:return ERR_CANT_OPEN
 var length:=file.get_length()
 var raw:=file.get_buffer(length)
 var ok:=file.get_error()==OK and raw.size()==length
 file.close()
 if not ok:return ERR_FILE_CANT_READ
 return raw

func read(dir: String,schema: int,validate: Callable,allow_backup: bool) -> Dictionary:
 _dir=dir
 status=Status.EMPTY
 write_hold_reason=""
 saved_at=0.
 _seen.clear()
 _can_rotate=false
 if not DirAccess.open(dir):
  status=Status.UNREADABLE
  return {}
 var result: Dictionary={}
 for name in [MAIN,BACKUP]:
  var raw: Variant=_bytes(dir.path_join(name))
  _seen[name]=raw
  if raw==null:continue
  if not raw is PackedByteArray:
   status=Status.UNREADABLE
   break
  var json:=JSON.new()
  var bytes: PackedByteArray=raw
  if bytes.slice(0,3)==PackedByteArray([239,187,191]):bytes=bytes.slice(3)
  var text:=bytes.get_string_from_utf8()
  if text.to_utf8_buffer()!=bytes or json.parse(text)!=OK or not json.data is Dictionary:continue
  var version: Variant=json.data.get("schema")
  if (version is float or version is int) and version>schema:
   status=Status.NEWER
   break
  if name==BACKUP and (not result.is_empty() or not allow_backup):continue
  if validate.call(json.data):
   result=json.data
   saved_at=float(result.get("saved_at",0.))
   _can_rotate=name==MAIN
   status=Status.SAVED if _can_rotate else Status.RECOVERED
 if result.is_empty() and not blocked() and (_seen[MAIN]!=null or _seen[BACKUP]!=null):
  status=Status.UNREADABLE
 return result

func _stage(name: String,raw: PackedByteArray) -> String:
 var pending:=_dir.path_join("%s.%d.pending"%[name.get_basename(),OS.get_process_id()])
 var file:=FileAccess.open(pending,FileAccess.WRITE)
 if not file:return ""
 var ok:=file.store_buffer(raw)
 file.flush()
 ok=ok and file.get_error()==OK
 file.close()
 var staged: Variant=_bytes(pending) if ok else null
 if staged is PackedByteArray and staged==raw:return pending
 DirAccess.remove_absolute(pending)
 return ""

func _replace(name: String,pending: String,raw: PackedByteArray) -> bool:
 if DirAccess.rename_absolute(pending,_dir.path_join(name))!=OK:
  DirAccess.remove_absolute(pending)
  return false
 if name in [MAIN,BACKUP]:_seen[name]=raw
 return true

func _unchanged() -> bool:
 for name in [MAIN,BACKUP]:
  var now: Variant=_bytes(_dir.path_join(name))
  if now is int:return false
  if typeof(now)!=typeof(_seen[name]) or now!=_seen[name]:
   status=Status.CHANGED
   return false
 return true

# Only cooperating writers use this lease. Publish a non-empty directory in
# one rename, never an empty lock which another writer might mistake for stale.
# On Windows OS.is_process_running only knows child processes, so the lease
# expires after a crash and every replacement checks its own ticket.
const LOCK:="farm.writing"
const LEASE_SECONDS:=60

func _claim() -> String:
 var dir:=DirAccess.open(_dir)
 if not dir or dir.file_exists(LOCK) or dir.is_link(LOCK):return ""
 var now:=int(Time.get_unix_time_from_system())
 if dir.dir_exists(LOCK):
  var current:=DirAccess.open(_dir.path_join(LOCK))
  if not current or not current.get_files().is_empty():return ""
  var owners:=current.get_directories()
  if owners.size()>1:return ""
  if owners.size()==1:
   var fields:=owners[0].split("_")
   if fields.size()!=2 or not fields[0].is_valid_int() or not fields[1].is_valid_int():return ""
   if int(fields[0])<=0 or int(fields[1])<=0:return ""
   if absi(now-int(fields[1]))<LEASE_SECONDS or current.is_link(owners[0]):return ""
   if current.remove(owners[0])!=OK:return ""
  current=null
  if dir.remove(LOCK)!=OK:return ""
 var ticket:="%d_%d"%[OS.get_process_id(),now]
 var claim:="farm.%s.claim"%ticket
 if dir.make_dir(claim)!=OK:return ""
 var marker:=claim.path_join(ticket)
 if dir.make_dir(marker)!=OK:
  dir.remove(claim)
  return ""
 if dir.rename(claim,LOCK)!=OK:
  dir.remove(marker)
  dir.remove(claim)
  return ""
 return _dir.path_join(LOCK).path_join(ticket)

func write(dir: String,data: Dictionary,name: String,rotate: bool,validate: Callable) -> bool:
 if blocked():return false
 var prior:=status
 status=Status.FAILED
 if dir!=_dir:return false
 var raw:=JSON.stringify(data).to_utf8_buffer()
 # The regular save path must reject data that the loader cannot read back.
 # Creator mode has its own draft validator and explicit rollback path.
 if rotate and not validate.call(JSON.parse_string(raw.get_string_from_utf8())):return false
 var pending:=_stage(name,raw)
 if pending.is_empty():return false
 var ticket:=_claim()
 if ticket.is_empty():
  DirAccess.remove_absolute(pending)
  return false
 var committed:=_commit(name,pending,raw,rotate,ticket)
 if DirAccess.remove_absolute(ticket)==OK:DirAccess.remove_absolute(ticket.get_base_dir())
 if not committed:
  if FileAccess.file_exists(pending):DirAccess.remove_absolute(pending)
  return false
 if name==MAIN:
  _can_rotate=rotate or validate.call(data)
  saved_at=float(data.get("saved_at",0.)) if _can_rotate else 0.
  status=Status.SAVED if _can_rotate else Status.FAILED
 else:status=prior
 return true

func _commit(name: String,pending: String,raw: PackedByteArray,rotate: bool,ticket: String) -> bool:
 if not _unchanged():return false
 if rotate and _can_rotate:
  var previous: PackedByteArray=_seen[MAIN]
  var staged:=_stage(BACKUP,previous)
  if staged.is_empty():return false
  if not DirAccess.dir_exists_absolute(ticket):
   DirAccess.remove_absolute(staged)
   return false
  if not _replace(BACKUP,staged,previous) or not _unchanged():return false
 return DirAccess.dir_exists_absolute(ticket) and _replace(name,pending,raw)
