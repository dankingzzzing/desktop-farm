extends SceneTree
const Gate=preload("res://scripts/j15_layout_migration.gd")
var checks:=0
var failed:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failed+=1;push_error(label)
 print("J15_MIGRATION ",ok," ",label)
func denied(progress:Dictionary,label:String)->void:
 var before:=JSON.stringify(progress)
 var plan:=Gate.inspect(progress)
 check(not plan.ok and not str(plan.get("reason","")).is_empty(),label)
 check(JSON.stringify(progress)==before,label+" input unchanged")
func run()->void:
 var roads:Array=[]
 for x in range(-4,0):
  for z in range(16,22):roads.append([x,z,"cobble"])
 var current_shape:Dictionary={"building_offsets":{"farm":[.5,.0625002086,0.]},"yard":{"roads":roads},"decor":[]}
 var before:=JSON.stringify(current_shape)
 var admitted:=Gate.inspect(current_shape)
 check(admitted.ok and admitted.needs_ground and admitted.farm_shift==Vector2(.5,0.),"surveyed field displacement may be re-grounded")
 check(JSON.stringify(current_shape)==before and not current_shape.has(Gate.KEY),"inspection never persists marker or changes roads")
 check(Gate.inspect({}).ok,"untouched legacy default")
 var epoch15:Dictionary=current_shape.duplicate(true);epoch15[Gate.KEY]=15
 var old15:=JSON.stringify(epoch15);var plan15:=Gate.inspect(epoch15)
 check(plan15.ok and plan15.source_version==15 and plan15.farm_shift==Vector2(.5,0.),"epoch15 originated field shift retains actual world location")
 check(JSON.stringify(epoch15)==old15 and epoch15[Gate.KEY]==15,"epoch15 raw bytes untouched until live scene")
 denied({Gate.KEY:15,"building_offsets":{"cattle":[1.,.1,0.]}},"epoch15 custom animal origin cannot be reinterpreted")
 denied({Gate.KEY:15,"yard":{"roads":[[7,16,"stone"]]}},"epoch15 new freight bay obstruction")
 denied({Gate.KEY:15,"decor":[{"key":"bench","x":6.60,"z":17.6}]},"epoch15 freight lane furnishing")
 denied({Gate.KEY:15,"decor":[{"key":"bench","x":-18.57,"z":-8.90}]},"epoch15 actual bridge occupation")
 denied({Gate.KEY:15,"decor":[{"key":"bench","x":-20.55,"z":-6.13}]},"epoch15 actual bench occupation")
 denied({Gate.KEY:15,"decor":[{"key":"bench","x":19.50,"z":6.50}]},"paid furnishing on new external field passage")
 var epoch16:Dictionary=current_shape.duplicate(true);epoch16[Gate.KEY]=16
 epoch16.building_offsets.farm=[.5,.020153496,0.]
 var readback:=JSON.stringify(epoch16)
 var plan16:=Gate.inspect(epoch16)
 check(plan16.ok and plan16.get("source_version",-1)==16 and plan16.get("needs_ground",false),"J16 genuine layout shape may advance to J17 after actual scene grounding")
 check(JSON.stringify(epoch16)==readback,"epoch16 inspect keeps roads, stage and coordinates byte-equivalent")
 denied({Gate.KEY:16,"building_offsets":{"field_sun":[.25,0.,0.]}},"independently moved legacy south plot must not be silently relocated")
 denied({Gate.KEY:16,"yard":{"roads":[[37,19,"brick"]]}},"paid path under the new far south-east field must not disappear")
 check(Gate.inspect(current_shape).ok,"actual user twenty-four paid cobble tiles remain admitted")
 denied({Gate.KEY:12},"unknown historic epoch rejected")
 denied({"building_offsets":{"pigs":[.2,0.,0.]}},"unsupported legacy custom pigsty")
 denied({"building_turns":{"farmhouse":1}},"rotated former farmhouse")
 denied({"building_offsets":{"warehouse":[1.,0.,1.]}},"custom warehouse and attachments")
 denied({"building_offsets":{"farm":[.8,0.,0.]}},"outside surveyed field shift")
 denied({"building_offsets":{"farm":[.5,20.,0.]}},"invalid legacy height")
 denied({"yard":{"roads":[[-35,-3,"stone"]]}},"west pasture paving conflict")
 denied({"yard":{"roads":[[5,-4,"stone"]]}},"kitchen paving conflict")
 denied({"decor":[{"key":"bench","x":-10.65,"z":-8.3}]},"forge player furnishing conflict")
 denied({"decor":[{"key":"bench","x":-22.1,"z":-3.72}]},"duck shelter furnishing conflict")
 denied({"decor":[{"key":"flowers","x":-27.2,"z":-10.}]},"alpaca shelter furnishing conflict")
 denied({"decor":[{"key":"bench","x":-14.,"z":-6.35}]},"new connecting route conflict")
 denied({"yard":{"roads":[[-4.9,16,"cobble"]]}},"fractional row would truncate toward zero")
 denied({"yard":{"roads":[[0,100.01,"stone"]]}},"road beyond grid bounds")
 denied({"yard":{"roads":[[0,0,"unknown"]]}},"unknown paving ID")
 denied({"yard":{"roads":[[-2.,17.,"stone"],[-2,17,"cobble"]]}},"duplicate serialized cell")
 var excess:Array=[]
 for i in 385:excess.append([i%100,int(i/100),"stone"])
 denied({"yard":{"roads":excess}},"oversized paving list")
 denied({"decor":[{"key":"made_up","x":20.,"z":25.}]},"unknown furnishing")
 denied({"decor":[{"key":"bench","x":101.,"z":2.}]},"furnishing outside yard grid")
 denied({"decor":[{"key":"glasshouse","x":20.,"z":25.},{"key":"glasshouse","x":25.,"z":25.}]},"multiple nurseries would drop a player object")
 check(Gate.inspect({"yard":{"roads":[[-2.,17.,"stone"],[99,-100,"brick"]]}}).ok,"integer-valued JSON floats and exact grid boundary accepted")
 denied({Gate.KEY:Gate.VERSION+1},"later layout version not overwritten")
 check(Gate.inspect({Gate.KEY:Gate.VERSION,"building_turns":{"farmhouse":1}}).ok,"already migrated layouts retain validated F9 capability")
 print("J15_MIGRATION_RESULT ",checks-failed,"/",checks)
 quit(0 if failed==0 else 1)
