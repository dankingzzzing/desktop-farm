extends SceneTree

var farm:Node
var court:RefCounted
var checks:=0
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("COURTYARD_FAIL ",label)

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or slot==OS.get_user_data_dir() or FileAccess.file_exists(slot.path_join("farm.json")):
  quit(2);return
 farm.coins=2000;farm.seeds=40
 court=farm.yard.courtyard
 var nursery:RefCounted=farm.yard.nursery
 farm.yard.check_space=func(_p:Vector2,_r:float,_road:bool):return ""
 check(court.state().level==1 and court.unlocked(0) and court.unlocked(1) and not court.unlocked(2),"two real original slots")
 check(farm.journey.place("glasshouse",Vector2(7.,4.)) and nursery.sow("daisy")=="","independent greenhouse starts")
 var before_nursery:Dictionary=nursery.state().duplicate(true)
 var previous:int=farm.coins
 var old_seeds:int=farm.seeds
 check(court.sow(0,"iris")!="" and court.sow(4,"daisy")!="" and farm.seeds==old_seeds,"locked plants and plots")
 check(court.sow(-1,"daisy")!="" and court.sow(88,"daisy")!="","invalid ids")
 farm.seeds=0
 check(court.sow(0,"daisy")!="" and court.phase(0)==0,"empty seed stock")
 farm.seeds=old_seeds
 farm.save_dir=slot.path_join("missing")
 check(court.sow(0,"daisy")!="" and court.phase(0)==0 and farm.seeds==old_seeds,"seed transaction rollback")
 check(court.upgrade()!="" and court.state().level==1 and farm.coins==previous,"upgrade rollback")
 farm.save_dir=slot
 check(court.sow(0,"daisy")=="" and court.phase(0)==1 and court.sow(0,"daisy")!="" and farm.seeds==old_seeds-1,"single sow charge")
 check(court.sow(1,"daisy")=="" and court.phase(1)==1 and court.pick(0)!="","independent buds cannot be picked")
 farm.paused=true;farm.advance(270.);farm.paused=false
 check(court.remaining(0)==90 and court.remaining(1)==90,"paused farm clock")
 farm.active_seconds+=48.;court.tick()
 check(court.phase(0)==2 and court.phase(1)==2,"actual flower buds")
 check(court.upgrade()=="" and court.unlocked(2) and court.unlocked(3) and not court.unlocked(4) and farm.coins==previous-125,"real level two while plants alive")
 check(court.set_frame("stone")=="" and court.state().frame=="stone" and court.set_frame("terracotta")!="","frame selection")
 check(court.sow(2,"poppy")=="" and court.phase(2)==1,"new species in expanded bed")
 check(farm.load_game(false) and court.remaining(0)==42 and court.remaining(2)==160 and court.state().frame=="stone","reload all phases")
 check(nursery.state()==before_nursery,"greenhouse batch identity untouched")
 farm.active_seconds+=42.;court.tick()
 check(court.phase(0)==3 and court.phase(1)==3 and court.phase(2)==1,"different growth duration")
 farm.save_dir=slot.path_join("missing")
 check(court.pick(0)!="" and court.phase(0)==3 and court.state().stems.daisy==0,"pick rollback")
 farm.save_dir=slot
 var balance:int=farm.coins
 check(court.pick(0)=="" and court.pick(0)!="" and court.phase(0)==0 and court.state().stems.daisy==1 and farm.coins==balance,"one actual bouquet and no sale")
 check(court.arrange(0,"daisy")=="" and court.state().displays[0]=="daisy" and court.state().stems.daisy==0,"display consumes bouquet")
 check(court.arrange(1,"daisy")!="","cannot duplicate bouquet")
 check(court.arrange(0,"daisy")=="" and court.state().stems.daisy==0,"identical arrangement is no-op")
 check(court.arrange(0,"")=="" and court.state().stems.daisy==1 and court.arrange(1,"daisy")=="","pick up and move bouquet")
 farm.save_dir=slot.path_join("missing")
 check(court.arrange(1,"")!="" and court.state().displays[1]=="daisy" and court.state().stems.daisy==0,"arrangement rollback")
 check(court.set_frame("cedar")!="" and court.state().frame=="stone","frame rollback")
 farm.save_dir=slot
 check(court.upgrade()=="" and court.unlocked(4) and court.unlocked(5) and court.upgrade()!="" and farm.coins==balance-260,"third level opens six max")
 check(court.set_frame("terracotta")=="" and court.sow(5,"iris")=="" and court.species(5)=="iris","level three species and structure")
 check(court.pick(1)=="" and court.state().stems.daisy==1,"second independent matured slot")
 check(farm.load_game(false) and court.state().displays[1]=="daisy" and court.remaining(5)==260 and court.state().level==3,"reload ownership, frame, vase and growing bed")
 var prior:float=farm.active_seconds
 court.resume_after(-99.)
 check(court.remaining(5)==260,"reject negative clock")
 court.resume_after(28800.)
 check(court.phase(2)==3 and court.phase(5)==3 and farm.active_seconds==prior and court.state().stems.daisy==1,"offline limited to existing flowers")
 check(nursery.state()==before_nursery,"offline garden does not advance greenhouse")
 var snap:Dictionary=farm.save_snapshot()
 snap.progress_data.yard.courtyard_v1={"level":1,"frame":"terracotta","slots":[{"species":"bogus","ready":20.},{"species":"daisy","ready":"bad"}],"stems":{"daisy":100000000,"iris":"bad"},"displays":["bogus","iris"]}
 check(farm._write_save(snap,"farm.json") and farm.load_game(false) and court.state().level==1 and court.state().frame=="cedar" and court.state().slots.size()==6 and court.species(0)=="" and court.species(1)=="" and court.state().stems.daisy==court.LIMIT and court.state().stems.iris==0 and court.state().displays==["",""],"normalise malformed foreign state without modifying legacy greenhouse")
 print("J18_COURTYARD ",checks-failures,"/",checks)
 quit(int(failures>0))
