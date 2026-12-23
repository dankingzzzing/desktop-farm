extends SceneTree
## Exercises real Farm autoload, real saves, real stages/UIDs and production transactions.
## Test fixtures change the calendar/rank and select legal rolls in an isolated slot only.
const Gallery=preload("res://scripts/forge_collection.gd")
var f:Node
var s:RefCounted
var g:RefCounted
var n:=0
var bad:=0
var examples:Dictionary={}
func _initialize()->void:call_deferred("_go")
func ck(v:bool,t:String)->void:
 n+=1
 if not v:
  bad+=1
  push_error(t)
func pieces()->Dictionary:
 var result:={}
 for w in s.owned_weapons(f):result[w.uid]=w
 return result
func roll(outcome:String)->bool:
 var odds:Dictionary=s.odds(s.draft(f))
 for seed_i in range(1,4000):
  s.rng.seed=seed_i
  var keep:int=s.rng.state
  var pick:int=s.rng.randi_range(1,1000)
  s.rng.state=keep
  if s.choose_outcome(odds,pick)==outcome:return s.strike_result(f).get("last")==outcome
 return false
func make(fam:String,level:int,base_uid:String="")->String:
 var before:Dictionary=pieces()
 if s.is_branch(fam):
  if base_uid=="":base_uid=make("iron",9)
  if base_uid=="":return ""
  f.lots.add(s.STOCK[fam].item,1,{"stars":2})
  if not s.begin_branch(f,fam,base_uid):return ""
 else:
  if fam=="streamfish_blade":f.lots.add("fish",1,{"stars":2})
  if not s.begin(f,fam):return ""
  if fam=="iron" and not(s.complete_treatment(f,"heat") and s.complete_treatment(f,"normalize")):return ""
 while int(s.draft(f).hits)<level:
  if not roll("crit" if int(s.draft(f).hits)+1<level else "steady"):return ""
 if not s.request_finish(f):return ""
 if fam not in s.INDEPENDENT:
  if not(s.complete_treatment(f,"heat") and s.complete_treatment(f,"quench")):return ""
 if not s.draft(f).is_empty() and not s.store_finished(f):return ""
 if base_uid!="":return base_uid if pieces().has(base_uid) else ""
 for uid in pieces():
  if not before.has(uid):return uid
 return ""
func accept_offer(o:Dictionary)->bool:
 return g.accept(f,str(o.client_id))
func family_of(o:Dictionary)->String:
 var fam:=str(o.get("family",""))
 return fam if fam!="" else ("iron" if int(o.hits)<=9 else "world_tree_blade")
func expected_price(q:Dictionary,p:Dictionary,order:Dictionary)->bool:
 var val:int=s.price(p)
 var lo:float={"ordinary":1.20,"series":1.35,"form":1.50,"rare":1.8}.get(order.type,0.)
 var hi:=2. if order.type=="rare" else lo
 return q.coins>=roundi(val*lo) and q.coins<=roundi(val*hi) and q.experience>0
func alter_snapshot()->void:
 var file:=FileAccess.open(f.save_dir.path_join("farm.json"),FileAccess.READ_WRITE)
 file.seek_end()
 file.store_string(" ")
 file.close()
func run_days()->void:
 var families:={}
 var clients:={}
 for rank_i in 4:
  g.data(f).rank=rank_i
  for i in range(1,97):
   f.day=100*rank_i+i
   var opts:Array=g.offers(f)
   var signatures:={}
   var tied_families:={}
   var seen_clients:={}
   ck(opts.size()==3,"exactly three daily options")
   ck(opts==g.offers(f),"same day repeat must be stable")
   for o in opts:
    var fam:=str(o.get("family",""))
    var hi:=int(o.get("max_hits",-1))
    var key:="%s/%d/%d"%[fam,o.hits,hi]
    ck(not signatures.has(key) and not seen_clients.has(o.client_id),"unique requirements/clients on same day")
    signatures[key]=true
    seen_clients[o.client_id]=true
    clients[o.client_id]=true
    if fam!="":
     ck(fam in s.FORMAL_SERIES and not tied_families.has(fam),"unique formal requested families")
     families[fam]=true
     tied_families[fam]=true
    ck(o.type in ["ordinary","series","form","rare"],"legal type")
    ck(int(o.hits)>=0 and int(o.hits)<=30 and (fam!="iron" or int(o.hits)<=9) and (not s.is_branch(fam) or int(o.hits)>=9),"reachable offer")
    if o.type=="form":
     ck(hi>=o.hits and hi<=30 and (hi/3)==(int(o.hits)/3),"exact single-stage interval")
    if rank_i==0:ck(fam in ["","iron"] and o.hits<=9,"starter difficulty")
    if not examples.has(o.type):
     examples[o.type]={"day":int(f.day),"rank":rank_i,"order":o.duplicate(true)}
   if i==1:
    ck(f.save_game() and f.load_game(false) and g.offers(f)==opts,"normal disk reload same choices")
 ck(clients.size()>=4 and families.size()==10 and examples.size()==4,"ten legal series, four clients/types covered")
 for old in ["spear","shield","hammer"]:ck(not g.accept(f,old),"retired client ID rejected")
func run_handoffs()->void:
 for typ in ["ordinary","series","form","rare"]:
  if not examples.has(typ):continue
  var ex:Dictionary=examples[typ]
  g.data(f).rank=ex.rank
  f.day=ex.day
  var options:Array=g.offers(f)
  var o:Dictionary={}
  for x in options:
   if x.type==typ:o=x;break
  if o.is_empty():ck(false,"cannot recreate observed offer "+typ);continue
  var fam:=family_of(o)
  var one:=make(fam,o.hits)
  var two:=make(fam,o.hits)
  ck(one!="" and two!="" and one!=two,"separately crafted matching pieces: "+typ)
  if one=="" or two=="":continue
  ck(accept_offer(o),"accept "+typ)
  var order:Dictionary=g.active(f).duplicate(true)
  ck(not accept_offer(o),"one active only")
  ck(g.eligible(f,pieces()[one]) and g.eligible(f,pieces()[two]),"existing same-series inventory accepted")
  if typ=="form":
   var false_form:Dictionary=pieces()[one].duplicate()
   var adjacent:=int(o.max_hits)+1 if o.max_hits<30 else int(o.hits)-1
   false_form.hits=adjacent
   false_form.form=s.form(false_form)
   ck(not g.eligible(f,false_form),"next/previous evolution not eligible for exact form")
  var q:Dictionary=g.reward_preview(f,order,pieces()[two])
  ck(expected_price(q,pieces()[two],o),"exact advertised reward ratio")
  var coins:int=f.coins
  var xp:int=g.data(f).experience
  ck(Gallery.place(f,0,two),"display chosen weapon")
  alter_snapshot()
  ck(not s.deliver_owned_weapon(f,two,order.contract_id),"expected write-conflict rejected")
  ck(pieces().has(two) and Gallery.slots(f)[0]==two and g.active(f)==order and f.coins==coins and g.data(f).experience==xp,"rolled back UID, wall, cash, XP & order")
  ck(f.load_game(false),"reload after write conflict")
  ck(not s.deliver_owned_weapon(f,two,"wrong-contract-id"),"stale selection blocked")
  ck(s.deliver_owned_weapon(f,two,order.contract_id),"deliver chosen UID "+typ)
  ck(pieces().has(one) and not pieces().has(two) and Gallery.slots(f)[0]=="","only chosen piece removed")
  ck(f.coins==coins+int(q.coins) and g.data(f).experience==xp+int(q.experience),"coins and XP awarded once, no sale added")
  ck(not s.deliver_owned_weapon(f,one,order.contract_id) and not s.sell_owned_weapon(f,two),"no repeat reward or phantom sale")
  ck(f.load_game(false) and f.coins==coins+int(q.coins) and g.data(f).experience==xp+int(q.experience) and pieces().has(one) and not pieces().has(two),"transaction persists")
  ck(not accept_offer(o),"same day cannot farm completed card")
  var prev_xp:int=g.data(f).experience
  ck(s.sell_owned_weapon(f,one) and g.data(f).experience==prev_xp and not s.sell_owned_weapon(f,one),"ordinary sale has zero duplicate craft XP")
func run_exams()->void:
 g.data(f).rank=0
 g.data(f).experience=999
 for tier in 3:
  f.day=500+tier
  var fam:String=["iron","carrot_rapier","streamfish_blade"][tier]
  var threshold:int=[6,12,18][tier]
  var older:=make(fam,threshold)
  var base:=make("iron",9) if tier==1 else ""
  # Separate real wall-clock enrollment from old craft even on a fast machine.
  OS.delay_msec(4)
  ck(g.enroll(f),"enroll tier "+str(tier))
  var order:Dictionary=g.active(f).duplicate(true)
  if order.is_empty():ck(false,"missing active exam");continue
  ck(int(order.hits)==threshold and order.exam==tier and order.deadline_ms>order.opened_ms,"correct exam level + time")
  ck(f.load_game(false) and g.active(f).get("contract_id")==order.contract_id,"exam survives reload")
  ck(not g.eligible(f,pieces().get(older,{})) and not s.deliver_owned_weapon(f,older,order.contract_id),"pre-enrollment inventory cannot certify")
  if tier==1:
   var wrong:=make("streamfish_blade",12)
   ck(not g.eligible(f,pieces().get(wrong,{})),"mid exam requires converted material, not independent")
  var after:=make(fam,threshold,base)
  ck(after!="" and (tier!=1 or after==base),"new craft; branch preserves pre-enrollment base UID")
  if after=="":continue
  ck(g.eligible(f,pieces()[after]),"new qualifying piece eligible")
  var coins:int=f.coins
  var xp:int=g.data(f).experience
  var reward:Dictionary=g.reward_preview(f,order,pieces()[after])
  ck(s.deliver_owned_weapon(f,after,order.contract_id) and g.rank(f)==tier+1,"one rank advancement")
  ck(f.coins==coins+int(reward.coins) and g.data(f).experience==xp+int(reward.experience) and not s.deliver_owned_weapon(f,after,order.contract_id),"exam pays advertised once")
  ck(f.load_game(false) and g.rank(f)==tier+1,"rank persists")
 ck(not g.enroll(f),"top tier cannot reenroll")
func deadlines()->void:
 f.day=620
 var card:Dictionary=g.offers(f)[0]
 ck(accept_offer(card),"deadline test accept")
 var original:Dictionary=g.active(f).duplicate(true)
 if original.is_empty():return
 f.day+=1
 var today:Array=g.offers(f)
 ck(today.size()==3 and g.active(f)==original and not accept_offer(today[0]),"daily refresh retains active")
 ck(f.save_game() and f.load_game(false) and g.active(f)==original,"active survives next-day reload")
 f.day=int(original.due)+1
 ck(g.active(f).is_empty() and accept_offer(g.offers(f)[0]),"past due can accept new order")
 ck(g.cancel(f) and g.active(f).is_empty() and not g.cancel(f),"voluntary cancellation only once")
func _go()->void:
 f=root.get_node("Farm")
 if not f.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or not DirAccess.get_files_at(f.save_dir).is_empty():quit(2);return
 f.new_farm()
 f.coins=100000
 f.seeds=1000
 s=f.smithy
 g=s.guild
 run_days()
 run_handoffs()
 run_exams()
 deadlines()
 print("GUILD_SWORD_RULES checks=",n," failed=",bad," generated: ",examples.keys())
 quit(1 if bad else 0)