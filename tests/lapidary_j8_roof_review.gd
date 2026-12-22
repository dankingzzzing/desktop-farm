extends "res://tests/lapidary_j7_native_route.gd"
## Identical physical viewpoints on a frozen baseline and the working version.
func run()->void:
 farm=root.get_node("Farm");var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 audit_size=Vector2i(1280,800);prefix="pose-";pictures=true;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=start_coins;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not await launch_world():await finish();return
 pre_ledger=outsider_ledger()
 for k in range(1,5):
  if not await paid_next(k):await finish();return
 await camera_witness("j85-roof-wide",Vector3(-5.00,6.50,4.25),Vector3(.0,2.08,-.73),63.)
 await camera_witness("j85-slate",Vector3(-3.27,5.21,1.64),Vector3(-1.31,3.05,-.48),42.)
 await camera_witness("j85-plinth",Vector3(2.97,.73,3.37),Vector3(1.87,.48,1.60),52.)
 await finish()
