extends SceneTree
const Wall=preload("res://scripts/forge_collection.gd")
const Archive=preload("res://scripts/forge_legacy_escrow.gd")
var farm:Node
var forge:RefCounted
var checks:=0
var failed:=0
func _initialize() -> void:
 call_deferred("_run")

func ck(ok:bool,caption:String) -> void:
 checks+=1
 if not ok:
  failed+=1
  push_error(caption)

func _touch() -> void:
 var f:=FileAccess.open(farm.save_dir.path_join("farm.json"),FileAccess.READ_WRITE)
 ck(f!=null,"isolated save exists for conflict injection")
 if f:
  f.seek_end()
  f.store_string(" ")
  f.close()

func _make_iron(hits:int) -> String:
 if not forge.begin(farm,"iron"):return ""
 if not forge.complete_treatment(farm,"heat") or not forge.complete_treatment(farm,"normalize"):return ""
 var attempts:=0
 while int(forge.draft(farm).hits)<hits and attempts<12:
  var d:Dictionary=forge.draft(farm)
  var ods:Dictionary=forge.odds(d)
  var seed_number:=1
  while seed_number<=600:
   forge.rng.seed=seed_number
   var prev:int=forge.rng.state
   var outcome:String=forge.choose_outcome(ods,forge.rng.randi_range(1,1000))
   forge.rng.state=prev
   if outcome=="steady":break
   seed_number+=1
  if seed_number>600 or forge.strike_result(farm).get("last","")!="steady":return ""
  attempts+=1
 if not forge.request_finish(farm) or not forge.complete_treatment(farm,"heat") or not forge.complete_treatment(farm,"quench"):return ""
 return "ready"

func _obsolete_and_caps() -> void:
 for phase in ["finished","forge","broken"]:
  farm.new_farm()
  var start:int=farm.coins
  var old:Dictionary=forge._new_job("reed_spear")
  old.phase=phase if phase!="broken" else "forge"
  old.hits=6
  if phase=="broken":old.last="shatter"
  var credit:int=forge.guild.buyer_quote(farm,forge.appraisal(old)) if phase=="finished" else (0 if phase=="broken" else 4)
  forge.state(farm).draft=old
  forge.setup(farm)
  ck(forge.draft(farm).is_empty() and forge.owned_weapons(farm).is_empty(),"no obsolete weapon or blocked anvil "+phase)
  ck(farm.coins==start+credit and farm.progress_data.retired_smithy_draft_v1.source==old,"obsolete draft archived at previous price "+phase)
  forge.setup(farm)
  ck(farm.coins==start+credit,"obsolete draft never reapplies "+phase)
 farm.new_farm()
 farm.coins=forge.COIN_LIMIT-7
 var raw:={"lots":[{"number":7,"name":"无法辨认的武器","family":"unknown","kind":"sword","value":65,"status":"listed"}]}
 Archive.restore(farm,raw)
 var arch:Dictionary=farm.progress_data[Archive.ARCHIVE_KEY]
 ck(farm.coins==forge.COIN_LIMIT and arch.credit==7 and arch.unresolved_credit==58,"overflow credit retained explicitly")
 Archive.restore(farm,raw)
 ck(farm.coins==forge.COIN_LIMIT and farm.progress_data[Archive.ARCHIVE_KEY].unresolved_credit==58,"credit cap no repetition")

func _run() -> void:
 farm=root.get_node("Farm")
 forge=farm.smithy
 var args:=OS.get_cmdline_user_args()
 if not farm.test_mode or not Array(args).any(func(x):return x.begins_with("--save-dir=")):
  quit(2)
  return
 _obsolete_and_caps()
 farm.new_farm()
 farm.coins=1500
 ck(_make_iron(6)=="ready","ordinary purchase + full heating, 6 real RNG successes, quench")
 var initial_xp:int=forge.guild.data(farm).experience
 _touch()
 ck(not forge.store_finished(farm),"bank rejects competing writer")
 ck(forge.guild.data(farm).experience==initial_xp and forge.owned_weapons(farm).is_empty() and forge.finished(forge.draft(farm)),"failed bank restores finished draft, XP, ownership")
 ck(farm.load_game(false),"reload interrupted finished checkpoint")
 var xp:int=forge.guild.experience_for(forge.appraisal(forge.draft(farm)))
 ck(forge.store_finished(farm) and not forge.store_finished(farm),"bank exactly once")
 ck(forge.guild.data(farm).experience==initial_xp+xp,"single craft XP after bank")
 var first:String=forge.owned_weapons(farm)[0].uid
 ck(_make_iron(6)=="ready" and forge.store_finished(farm),"second identical sword")
 var second:=""
 for item in forge.owned_weapons(farm):
  if item.uid!=first:second=item.uid
 ck(not second.is_empty() and Wall.place(farm,1,second),"mount exact second UID")
 var offer:Dictionary={}
 for o in forge.guild.offers(farm):
  var item:Dictionary=forge.owned_weapons(farm)[0]
  var checks_list:Array=forge.guild.contract_checks(o,forge.appraisal(item))
  if not checks_list.is_empty() and checks_list.all(func(c):return bool(c.ok)):
   offer=o
   break
 ck(not offer.is_empty() and forge.guild.accept(farm,str(offer.get("offer_id",""))),"accept actual daily commission matching two owned swords")
 var active:Dictionary=forge.guild.active(farm)
 if active.is_empty():
  quit(1)
  return
 var id:String=active.contract_id
 var stock:Dictionary=Wall.item_at(farm,1)
 var preview:Dictionary=forge.guild.reward_preview(farm,active,forge.appraisal(stock))
 var wallet:int=farm.coins
 var before:int=forge.guild.data(farm).experience
 ck(not forge.deliver_owned_weapon(farm,second,"stale-contract"),"stale confirmation rejected")
 _touch()
 ck(not forge.deliver_owned_weapon(farm,second,id),"commission rejects competing save")
 ck(farm.coins==wallet and forge.guild.data(farm).experience==before and forge.guild.active(farm).contract_id==id and Wall.slots(farm)[1]==second and forge.owned_weapons(farm).size()==2,"all five pieces of failed transaction restored")
 ck(farm.load_game(false) and forge.deliver_owned_weapon(farm,second,id),"durable selected delivery after reload")
 ck(forge.owned_weapons(farm).size()==1 and forge.owned_weapons(farm)[0].uid==first and Wall.slots(farm)[1]=="","exact UID removed, sibling unchanged, mounted copy removed")
 ck(farm.coins==wallet+int(preview.coins) and forge.guild.data(farm).experience==before+int(preview.experience),"preview equals actual coin and XP, no base sale added")
 ck(not forge.deliver_owned_weapon(farm,first,id) and not forge.deliver_owned_weapon(farm,second,id),"neither sibling nor depleted UID redeems completed contract")
 ck(farm.load_game(false) and farm.coins==wallet+int(preview.coins) and forge.owned_weapons(farm).size()==1,"no duplicated coins or inventory after reload")
 var sale: int=forge.guild.buyer_quote(farm,forge.appraisal(forge.owned_weapons(farm)[0]))
 var sell_xp:int=forge.guild.data(farm).experience
 var sell_wallet:int=farm.coins
 ck(forge.sell_owned_weapon(farm,first) and farm.coins==sell_wallet+sale,"ordinary sale still pays current demand quote")
 ck(not forge.sell_owned_weapon(farm,first) and forge.guild.data(farm).experience==sell_xp,"selling cannot duplicate completion XP or gold")
 print("GUILD_TRANSACTION_CHECKS=",checks," FAILED=",failed)
 quit(int(failed>0))
