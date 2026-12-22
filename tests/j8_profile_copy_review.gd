extends SceneTree
## Run in a new disposable directory holding a copy of a player profile, never on live data.
var checks:=0
var fails:=0
func ck(ok:bool,note:String)->void:
 checks+=1
 if not ok:fails+=1;push_error(note)
func _initialize()->void:call_deferred("read_copy")
func compare(expected:Variant,actual:Variant,path:String,miss:Array[String])->void:
 if miss.size()>7:return
 if expected is Dictionary and actual is Dictionary:
  for k:Variant in expected:
   if not actual.has(k):miss.append(path+"/"+str(k)+" (missing)");continue
   compare(expected[k],actual[k],path+"/"+str(k),miss)
 elif expected is Array and actual is Array:
  if expected.size()!=actual.size():miss.append(path+" (count differs)");return
  for i in expected.size():compare(expected[i],actual[i],path+"/"+str(i),miss)
 elif (expected is float or expected is int) and (actual is float or actual is int):
  if absf(float(expected)-float(actual))>.000001:miss.append(path+" (number differs)")
 elif expected!=actual:miss.append(path+" (value differs)")
func read_copy()->void:
 var f=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 var slot:String=f.save_dir
 if not f.test_mode or not "--real-profile-copy" in args or not "--save-dir="+slot in args or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or slot.get_file()!="save":
  quit(2);return
 var raw:=FileAccess.get_file_as_string(slot.get_base_dir().path_join("source-reference.json"))
 var from:Variant=JSON.parse_string(raw)
 if not from is Dictionary or from.is_empty() or not FileAccess.file_exists(slot.path_join("single-debug-slot")):
  quit(2);return
 ck(f.single_debug_slot,"the copy honors the original single debug slot marker")
 ck(f.load_game(false,false),"existing copy loads from the primary file (no recovery or offline awards)")
 var keys:=["coins","seeds","selected_crop","inventory","inventory_lots","animals","plots","discovered_animals","discovered_crops","lapidary","progress_data","irrigation","automation","compost","kitchen_data","recipe_book","cookware"]
 for pass_no in 2:
  var live:Dictionary=JSON.parse_string(JSON.stringify(f.save_snapshot()))
  for k:String in keys:
   if not from.has(k):continue
   var miss:Array[String]=[]
   compare(from[k],live.get(k),k,miss)
   ck(miss.is_empty(),"copied profile pass "+str(pass_no+1)+": "+str(miss))
  if pass_no==0:ck(f.save_game() and f.load_game(false,false),"copy may be saved and reloaded with farm economy/custody untouched")
 print("J89_COPY_CENSUS animals=",from.get("animals",[]).size()," plots=",from.get("plots",[]).size()," items=",from.get("inventory",{}).size()," schema=",from.get("schema")," scope=no_offline_credit")
 print("RESULT J89_PROFILE_COPY ",checks-fails,"/",checks)
 quit(int(fails>0))
