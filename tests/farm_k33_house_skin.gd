extends SceneTree

var n:=0
var failures:=0

func expect(condition: bool,label: String) -> void:
 n+=1
 if not condition:
  failures+=1
  printerr("K33_SKIN_FAIL ",label)

func _initialize() -> void:
 create_timer(45.).timeout.connect(func():quit(90))
 call_deferred("run")

func run() -> void:
 var f: Node=root.get_node("Farm")
 if not f.test_mode or not Array(OS.get_cmdline_user_args()).any(func(v):return v.begins_with("--save-dir=")) or FileAccess.file_exists(f.save_dir.path_join("farm.json")):
  quit(2)
  return
 f.new_farm()
 f.paused=true
 var y: RefCounted=f.yard
 var st: Dictionary=y.state()
 st.erase("house_skin");st.erase("firefly_owned")
 var economy: int=f.coins
 y.setup(f)
 expect(y.house_skin()=="base" and not y.owns_house_skin() and f.coins==economy,"legacy, no debit")
 f.coins=180
 f.construction.data().levels.house=0
 expect(y.equip_house_skin("firefly")!="" and f.coins==180,"camp excluded")
 f.construction.data().levels.house=1
 expect(y.equip_house_skin("foreign")!="" and f.coins==180,"only local catalog")
 f.coins=119
 expect(y.equip_house_skin("firefly")!="" and y.house_skin()=="base" and not y.owns_house_skin() and f.coins==119,"insufficient coins")
 f.coins=180
 var valid: String=f.save_dir
 f.save_dir=valid.path_join("missing")
 expect(y.equip_house_skin("firefly")!="" and f.coins==180 and y.house_skin()=="base" and not y.owns_house_skin(),"rejected save reverses ownership + equipped + debit")
 f.save_dir=valid
 var rating: Dictionary=y.review().duplicate(true)
 for i in 2:
  expect(y.equip_house_skin("firefly")=="" and f.coins==60 and y.owns_house_skin() and y.house_skin()=="firefly","only first equip charges")
 expect(f.load_game(false) and y.owns_house_skin() and y.house_skin()=="firefly" and f.coins==60,"purchase round trip")
 f.save_dir=valid.path_join("missing")
 expect(y.equip_house_skin("base")!="" and y.house_skin()=="firefly" and f.coins==60,"failed free change is rolled back")
 f.save_dir=valid
 expect(y.equip_house_skin("base")=="" and y.house_skin()=="base" and y.owns_house_skin() and f.coins==60,"can restore default without refund")
 expect(f.load_game(false) and y.owns_house_skin() and y.house_skin()=="base","unequipped ownership survives reload")
 expect(y.equip_house_skin("firefly")=="" and f.coins==60 and y.house_skin()=="firefly","free re-equip")
 expect(y.review()==rating and f.construction.level("house")==1,"cosmetic does not mutate rating or tier")
 for t in [2,3]:
  f.construction.data().levels.house=t
  y.state().finishes.house={"tier":t-1,"color":"sage"}
  expect(y.equip_house_skin("base")=="" and y.finish("house").tier==t-1 and f.construction.level("house")==t,"restores purchased native finish")
  expect(y.equip_house_skin("firefly")=="" and f.coins==60 and y.finish("house").tier==t-1,"purchased tier-independent")
 for bad in [false,1,"true",[],null]:
  y.state()["firefly_owned"]=bad
  y.state()["house_skin"]="firefly"
  y.setup(f)
  expect(not y.owns_house_skin() and y.house_skin()=="base","malformed, unowned selection discarded")
 y.state()["firefly_owned"]=true
 y.state()["house_skin"]="other"
 y.setup(f)
 expect(y.owns_house_skin() and y.house_skin()=="base","unknown choice resets without erasing valid ownership")
 print("K33_SKIN_FINANCE ",n-failures,"/",n)
 quit(0 if failures==0 else 1)
