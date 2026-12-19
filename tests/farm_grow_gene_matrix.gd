extends SceneTree
## Fixed expected feature balance and exact seeded bucket boundaries, not a
## probabilistic/flaky Monte Carlo; temporary save is mandatory for mode parity.
const Cultivation:=preload("res://scripts/farm_cultivation.gd")
const EXPECTED:={
	"carrot":[550,1900,550,260,55,25,20],"pumpkin":[500,1800,700,300,50,30,20],
	"wheat":[450,1600,450,220,55,30,15],"corn":[600,2000,750,280,45,25,30],
	"tomato":[650,2300,850,300,40,25,35],"cabbage":[700,2200,700,260,20,50,30],
	"strawberry":[700,2400,950,320,25,30,45],"milk_tea_tree":[800,2500,800,360,45,35,20],
	"bread_tree":[600,2100,600,320,55,35,10],"starberry":[1200,3200,1200,450,20,30,50],
	"moonpumpkin":[900,2700,1200,400,15,40,45],"ember_pepper":[800,2300,800,340,65,20,15],
	"dew_mint":[900,2600,900,350,20,55,25],"wind_bell":[1000,2800,1000,360,20,30,50]}
const GIANTS:=["pumpkin","strawberry","tomato","corn","moonpumpkin"]
const VARIANTS:=["gold","ivory","violet"]
var farm:Node
var checks:=0
var failures:=0
var needed:Array[Dictionary]=[{},{}]

func _initialize() -> void:
	print("GROW_GENE_MATRIX_PID ",OS.get_process_id())
	create_timer(110.).timeout.connect(func():quit(90))
	call_deferred("run")

func check(ok:bool,what:String) -> bool:
	checks+=1
	failures+=int(not ok)
	if not ok:push_error(what)
	return ok

func cuts(spec:Array,mode:int,with_compost:bool) -> Vector3i:
	var bp:=int(spec[mode])+(int(spec[3]) if with_compost else 0)
	return Vector3i(floori(bp*int(spec[4])/100.),floori(bp*(int(spec[4])+int(spec[5]))/100.),bp)

func buckets(edge:Vector3i) -> Dictionary:
	return {"gold":edge.x,"ivory":edge.y-edge.x,"violet":edge.z-edge.y}

func seed_index() -> void:
	for crop:String in EXPECTED:
		var spec:Array=EXPECTED[crop]
		var table:=needed[int(crop in GIANTS)]
		for mode:int in range(3):
			for fertilized:bool in [false,true]:
				var limit:=cuts(spec,mode,fertilized)
				for edge:int in [limit.x-1,limit.x,limit.y-1,limit.y,limit.z-1,limit.z]:table[edge]=-1
	for family:int in 2:
		var map:=needed[family]
		var unfilled:=map.size()
		var fixture_rng:=RandomNumberGenerator.new()
		for num:int in range(1,170000):
			fixture_rng.seed=55193+num*7919
			if family==1:fixture_rng.randf()
			var draw:=fixture_rng.randi_range(0,9999)
			if map.get(draw,-2)!=-1:continue
			map[draw]=fixture_rng.seed
			unfilled-=1
			if unfilled==0:break
		check(unfilled==0,"fixed seed search covers all requested exact boundary buckets, family "+str(family))

func spectrum() -> void:
	check(EXPECTED.size()==farm.CROP_DATA.size(),"every playable crop explicitly covered, no fallback color catalogue")
	for crop:String in EXPECTED:
		var spec:Array=EXPECTED[crop]
		var family:=int(crop in GIANTS)
		for selection:int in range(3):
			var effective:=0 if selection==2 and family==0 else selection
			for enriched:bool in [false,true]:
				var limit:=cuts(spec,effective,enriched)
				var name:="%s/%d/%s"%[crop,selection,enriched]
				var report:Dictionary=farm.cultivation.gene_profile(crop,selection,enriched)
				check(report.mode==effective and report.requested_mode==selection and report.mutation_bp==limit.z and is_equal_approx(float(report.mutation_percent),limit.z/100.) and report.variant_bp_by_tag==buckets(limit) and report.supports_giant==bool(family) and not report.role.is_empty() and not report.title.is_empty(),"published planned probabilities "+name)
				var base:Dictionary={"crop":crop,"progress":.29,"hydrated":30.,"growing_time":40.}
				farm.cultivation.plant(base,0,effective,"")
				if enriched:base=farm.cultivation.compost_plan(base)
				check(not base.is_empty() and farm.cultivation.planted_gene_profile(base).mutation_bp==limit.z,"planting locks same recipe and applies compost once "+name)
				if base.is_empty():continue
				for edge:Array in [[limit.x-1,"gold"],[limit.x,"ivory"],[limit.y-1,"ivory"],[limit.y,"violet"],[limit.z-1,"violet"],[limit.z,"plain"]]:
					var stamp:int=needed[family].get(int(edge[0]),-1)
					if stamp<0:check(false,"missing boundary seed "+name);continue
					var clone:=base.duplicate(true)
					clone.seed_roll=stamp
					farm.cultivation._form(clone)
					check(clone.form_locked and clone.variant==str(edge[1]),"actual crop outcome at boundary %s/%s expected %s, got %s"%[name,edge[0],edge[1],clone.variant])

func legacy_compatibility() -> void:
	var old_rng:=RandomNumberGenerator.new()
	for mode:int in range(3):
		for kind:String in ["pumpkin","wheat"]:
			var matches:=true
			for count:int in 128:
				var seed:=41291+count*7919
				var original:Dictionary={"crop":kind,"style":mode,"seed_roll":seed,"hydrated":8.,"growing_time":20.,
					"form_locked":false,"progress":.65,"field_specialty":"giant"}
				old_rng.seed=seed
				var giant_chance:float=(.21 if mode==2 else .035)*(.55+.45*.4)+(.03 if mode==2 else 0.)
				var was_giant:bool=kind=="pumpkin" and old_rng.randf()<giant_chance
				var previous:String=VARIANTS[old_rng.randi_range(0,2)] if old_rng.randf()<(.20 if mode==1 else .055) else "plain"
				farm.cultivation._form(original)
				matches=matches and original.giant==was_giant and original.variant==previous
			check(matches,"exact original roll stream is preserved for legacy "+kind+"/"+str(mode))

func mode_parity() -> void:
	preload("res://tests/established_farm.gd").prepare(farm)
	farm.seeds=40;farm.coins=300
	farm.weather="sun";farm.weather_mode="sun"
	farm.selected_crop="pumpkin";farm.planting_mode=1
	var p:Dictionary=farm.plots[0]
	p["crop"]="";p["last_crop"]="pumpkin";p["last_style"]=1
	if not check(farm.set_automation_option(0,"sow",true) and farm.save_game(),"record deterministic baseline for real manual vs Auto plot"):return
	if not check(farm.plant_plot(0),"ordinary manual plant command is accepted"):return
	var manual:Dictionary=farm.plots[0].duplicate(true)
	var seeds:int=farm.seeds
	var target:Array[int]=[0]
	if not check(farm.load_game(false,false) and farm._commit_automation_job("sow",target),"real restored auto worker sows identical history into same plot"):return
	var auto:Dictionary=farm.plots[0].duplicate(true)
	check(seeds==farm.seeds and manual.seed_roll==auto.seed_roll and manual.gene==auto.gene and manual.style==auto.style and farm.cultivation.result(manual)==farm.cultivation.result(auto),"manual/auto pay same seeds, store same immutable rule and resolve the same outcome")
	var original:=farm.cultivation.planted_gene_profile(farm.plots[0]) as Dictionary
	check(farm.load_game(false,false) and farm.cultivation.planted_gene_profile(farm.plots[0])==original,"auto-seeded rule round-trips without adopting current default crop mode")
	var immutable:Dictionary=farm.plots[0].duplicate(true)
	immutable.progress=.65
	check(farm.cultivation.compost_plan(immutable).is_empty(),"65 percent locks compost plan even before next visual frame")
	immutable.progress=.3;immutable.erase("gene")
	check(farm.cultivation.compost_plan(immutable).is_empty(),"older planted save is not silently opted into a new mutation recipe")
	var literal:Dictionary={"amount":8,"stars":5,"variant":"violet","giant":true}
	var ripe:Dictionary=farm.plots[1]
	ripe["crop"]="pumpkin";ripe["progress"]=1.;ripe["result"]=literal.duplicate(true)
	ripe["form_locked"]=true
	if check(farm.save_game() and farm.load_game(false,false),"save prior mature outcome"):
		var actual:Dictionary=farm.cultivation.result(farm.plots[1])
		check(int(actual.get("amount",0))==8 and int(actual.get("stars",0))==5 and actual.get("variant")=="violet" and actual.get("giant")==true and farm.cultivation.compost_plan(farm.plots[1]).is_empty(),"stored mature result survives JSON numeric normalization and cannot reroll from fertilizer: "+str(actual))

func run() -> void:
	farm=root.get_node("Farm")
	var slot:String=farm.save_dir
	if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2);return
	seed_index()
	spectrum()
	legacy_compatibility()
	mode_parity()
	print("FARM_GROW_GENE_MATRIX_RESULT ",checks-failures,"/",checks)
	quit(int(failures>0))