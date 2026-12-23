extends SceneTree
## Real migration reads legacy escrow through save/loading; duplicate and conflicting records are never paid twice.
const E=preload("res://scripts/forge_legacy_escrow.gd")
var n:=0
var errs:=0
func ck(value:bool,label:String)->void:
 n+=1
 if not value:
  errs+=1
  push_error(label)
func _initialize()->void:call_deferred("_go")
func _go()->void:
 var f:Node=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not f.test_mode or not args.any(func(x):return x.begins_with("--save-dir=")):quit(2);return
 var s:RefCounted=f.smithy
 var g:RefCounted=s.guild
 if "--cold" in args:
  ck(f.load_game(false),"separate-process load")
  ck(f.coins==211 and s.owned_weapons(f).size()==2,"reconstructed and compensated once only")
  ck(f.progress_data.get(E.ARCHIVE_KEY,{}).get("credit")==11,"migration receipt survived restart")
  ck(not g.data(f).has("lots") and not g.data(f).has("history") and g.rank(f)==1,"no daily auction; rank preserved")
  print("ESCROW COLD checks=",n," failures=",errs)
  quit(int(errs>0));return
 if not DirAccess.get_files_at(f.save_dir).is_empty():quit(2);return
 f.new_farm()
 f.coins=200
 var base:={"number":1,"kind":"sword","family":"iron","name":s.title({"id":"iron","hits":6}),"value":41,"reserve":49,"status":"listed","day":5}
 var discontinued:={"number":2,"kind":"shield","family":"retired","value":11,"status":"unsold","day":4,"name":"Archived shield"}
 var sold:={"number":3,"kind":"sword","family":"iron","value":41,"status":"sold","day":3,"name":"Sold"}
 var from_history:Dictionary=base.duplicate()
 from_history.number=4
 var collision:Dictionary=base.duplicate()
 collision.number=5
 var conflict:Dictionary=collision.duplicate()
 conflict.value=300
 var badval:Dictionary=discontinued.duplicate()
 badval.merge({"number":6,"value":-11},true)
 var explicit:= {"number":7,"uid":"forge-000000000077","kind":"sword","family":"streamfish_blade","hits":12,"value":60,"status":"unsold"}
 var rows:=[base,base.duplicate(),discontinued,sold,from_history,collision,conflict,badval,explicit]
 var logrows:=[{"number":4,"name":"already sold","net":40,"kind":"sword","day":3},{"name":"receipt without lot number","net":35,"day":2}]
 g.data(f).merge({"rank":1,"experience":120,"lots":rows,"history":logrows,"serial":8,"sales_day":f.day,"sales":{"sword":2}},true)
 ck(f.save_game() and f.load_game(false),"actual old-schema open")
 var archive:Dictionary=f.progress_data.get(E.ARCHIVE_KEY,{})
 ck(not archive.is_empty(),"archive exists")
 if archive.is_empty():quit(1);return
 ck(archive.source.lots==JSON.parse_string(JSON.stringify(rows)) and archive.source.history==JSON.parse_string(JSON.stringify(logrows)),"raw original listings/history preserved exactly")
 ck(not g.data(f).has("lots") and not g.data(f).has("history") and not g.has_method("close_auctions"),"only inert archive survives")
 ck(s.owned_weapons(f).size()==2,"two uniquely known weapons restored, no duplicates")
 var exact:Array=s.owned_weapons(f).filter(func(w):return w.uid=="forge-000000000077" and w.id=="streamfish_blade" and w.hits==12)
 ck(exact.size()==1,"known original UID retained")
 var identified:Array=s.owned_weapons(f).filter(func(w):return w.id=="iron" and w.hits==6)
 ck(identified.size()==1,"old canonical exact name identifies old level/family")
 ck(f.coins==211 and g.data(f).experience==120 and g.data(f).sales.sword==2 and g.rank(f)==1,"only valid retired quote, no fees, XP or demand change")
 var actions:Array=archive.resolutions.map(func(row):return row.action)
 ck(actions.count("restored_to_armory")==2 and actions.count("duplicate_lot")==1 and actions.count("history_only")==2 and actions.count("unresolved")==3 and actions.count("retired_value_credit")==1,"all nine row dispositions exact")
 ck(f.save_game() and f.load_game(false) and f.coins==211 and s.owned_weapons(f).size()==2,"same save no second reward")
 var initial_day:int=f.day
 f.paused=false
 for i in 12:
  f.minute=1439.9
  f.advance(0.2)
 ck(f.day==initial_day+12 and f.coins==211,'real farm clock crossed twelve midnights without settlement')
 ck(f.save_game() and f.load_game(false) and f.coins==211 and s.owned_weapons(f).size()==2,"no next-day settlement after migration")
 print("ESCROW LIVE checks=",n," failures=",errs)
 quit(int(errs>0))