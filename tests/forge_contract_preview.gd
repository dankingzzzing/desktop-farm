extends SceneTree
## Positive/negative preview checks and legacy contract migration through the real Farm.
const Guild=preload("res://scripts/forge_guild.gd")
var good:=0
var fails:=0
func _initialize()->void:call_deferred("_go")
func ck(v:bool,label:String)->void:
 good+=1
 if not v:
  push_error(label)
  fails+=1
func _go()->void:
 var f:Node=root.get_node("Farm")
 if not f.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or not DirAccess.get_files_at(f.save_dir).is_empty():quit(2);return
 f.new_farm()
 var s:RefCounted=f.smithy
 var g:RefCounted=s.guild
 var p:Dictionary=s._new_job("iron")
 p.merge({"hits":6,"phase":"finished","begun":2000},true)
 var piece:Dictionary=s.appraisal(p)
 ck(not g.eligible(f,piece),"no contract not eligible")
 var c:Dictionary=Guild.EXAMS[0].duplicate(true)
 c.merge({"exam":0,"due":f.day+1,"opened_ms":1500,"deadline_ms":int(Time.get_unix_time_from_system()*1000)+60000},true)
 g.data(f).contract=c
 var before:Dictionary=g.data(f).duplicate(true)
 ck(g.eligible(f,piece),"real eligible appraisal")
 ck(g.eligible(f,p),"real raw completed weapon equally eligible")
 ck(g.data(f)==before,"preview pure and idempotent")
 for field in ["finished","hits","begun","family"]:
  var wrong:Dictionary=piece.duplicate()
  wrong[field]={"finished":false,"hits":5,"begun":1499,"family":"world_tree_blade"}[field]
  ck(not g.eligible(f,wrong),"specific failure "+field)
 piece.merge({"grade":0,"quenches":0,"sharp":0,"body":0,"tone":0},true)
 ck(g.eligible(f,piece),"retired grading/furnace stats have no effect")
 c.deadline_ms=1
 ck(not g.eligible(f,piece),"real deadline prevents hand-in")
 var old_day:int=f.day
 for old in ["spear","shield","hammer"]:
  g.data(f).completed={old:old_day}
  g.data(f).contract={"kind":old,"hits":5,"grade":1,"reward":18,"due":old_day+1,"exam":-1,"experience":22}
  ck(f.save_game() and f.load_game(false),"legacy save reload: "+old)
  var migrated:Dictionary=g.active(f)
  ck(not migrated.is_empty() and migrated.kind=="sword" and migrated.hits==5 and migrated.due==old_day+1,"legacy target is a legal sword with original deadline and minimum")
  ck(g.data(f).completed.get(Guild.LEGACY_CLIENT[old])==old_day,"legacy daily completion preserved")
  ck(g.eligible(f,piece),"legacy client accepts official sword")
  var low:Dictionary=piece.duplicate()
  low.hits=4
  ck(not g.eligible(f,low),"legacy client still enforces minimum")
  ck(g.cancel(f),"can drop migrated order")
 var t:=int(Time.get_unix_time_from_system()*1000.)
 var older:Dictionary={"kind":"shield","hits":6,"reward":42,"seconds":78,"opened_ms":t,"deadline_ms":t+75000,"due":old_day+1,"exam":0}
 g.data(f).rank=0
 g.data(f).contract=older
 ck(f.save_game() and f.load_game(false),"legacy ongoing exam read")
 var fixed:Dictionary=g.active(f)
 ck(not fixed.is_empty() and fixed.kind=="sword" and fixed.opened_ms==t and fixed.deadline_ms==older.deadline_ms,"old clock not extended or restarted")
 piece.begun=t+1
 ck(g.eligible(f,piece),"new post-enrollment sword qualifies")
 piece.begun=t-1
 ck(not g.eligible(f,piece),"old sword cannot qualify")
 f.day=old_day+2
 ck(g.active(f).is_empty(),"expired calendar day rejects submission")
 # No retired UI/payment runtime endpoints; live UI nodes exercised by forge_rhythm.gd on main.tscn.
 for endpoint in ["payout","listing_fee","reserve_bid","close_auctions","sell_unsold"]:
  ck(not g.has_method(endpoint),"removed inactive interface: "+endpoint)
 print("FORGE_PREVIEW_MIGRATION checks=",good," failed=",fails)
 quit(1 if fails else 0)