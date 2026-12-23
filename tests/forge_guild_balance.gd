extends SceneTree
## Export canonical attainable jobs, actual odds/valuation and advertised commission payouts.
func _initialize()->void:call_deferred("_go")
func _go()->void:
 var f:Node=root.get_node("Farm")
 if not f.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or not DirAccess.get_files_at(f.save_dir).is_empty():quit(2);return
 f.new_farm()
 var s:RefCounted=f.smithy
 var g:RefCounted=s.guild
 var jobs:={}
 var odds:={}
 var seen:={}
 var cards:=[]
 for fam in s.FORMAL_SERIES:
  var prices:={}
  var cap:int=9 if fam=="iron" else 30
  for lv in range(9 if s.is_branch(fam) else 0,cap+1):
   var p:Dictionary=s._new_job(fam)
   p.hits=lv
   p.phase="finished"
   prices[lv]=s.price(p)
  jobs[fam]={"price":prices,"branch":s.is_branch(fam),"cost":s.STOCK[fam].cost,"mat":s.MATERIAL_ESTIMATE.get(fam,0),"cap":cap}
 for lv in range(30):
  var p:Dictionary=s._new_job("world_tree_blade")
  p.hits=lv
  p.phase="forge"
  var normal:Dictionary=s.odds(p)
  p.frenzy=2.
  odds[lv]=[normal,s.odds(p)]
 for tier in 4:
  g.data(f).rank=tier
  for day in range(1,225):
   f.day=tier*250+day
   for o in g.offers(f):
    var target:Dictionary=g.target_piece(f,o)
    var sig:="%s:%s:%d:%s"%[o.type,target.id,o.hits,str(o.get("max_hits",-1))]
    if seen.has(sig):continue
    seen[sig]=true
    var payouts:={}
    for lv in range(int(target.hits),int(jobs[target.id].cap)+1):
     var p:Dictionary=target.duplicate()
     p.hits=lv
     p.phase="finished"
     payouts[lv]=g.reward_preview(f,o,p).coins
    cards.append({"tier":tier,"type":o.type,"id":target.id,"min":target.hits,"end":o.get("max_hits",-1),"pct":o.percent,"xp":o.experience,"payout":payouts})
 var out:=FileAccess.open(f.save_dir.path_join("balance.json"),FileAccess.WRITE)
 out.store_string(JSON.stringify({"jobs":jobs,"odds":odds,"cards":cards,"trigger":s.FRENZY_CHANCE,"cd":s.FRENZY_COOLDOWN,"fmin":s.FRENZY_MIN_SECONDS,"fmax":s.FRENZY_SECONDS}))
 out.close()
 print("BALANCE export unique rules=",cards.size()," families=",jobs.size()," odds=",odds.size())
 quit()
