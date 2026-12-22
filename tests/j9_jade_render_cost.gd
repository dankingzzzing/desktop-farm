extends SceneTree
## CPU-only, same test process, both version paths use the shipping renderer builder.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Art=preload("res://scripts/lapidary_free_piece_art.gd")
const Stock=preload("res://scripts/lapidary_portfolio.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 if not "--test" in OS.get_cmdline_user_args():quit(2);return
 var seed_=Stock.seed_for(1,"dew")
 var times:Dictionary={3:[],4:[]};var cuts:Dictionary={3:[],4:[]}
 for it in 12:
  for ver:int in ([3,4] if it%2==0 else [4,3]):
   var raw:=Cut.root(seed_,"dew",ver);var az:=float(it)*PI/18.
   var n:=Vector3(cos(az),.07,sin(az)).normalized();var off:=.001*(it%4)
   var t:=Time.get_ticks_usec();var pair:=Cut.split(raw,n,off)
   if pair.is_empty():quit(3);return
   var middle:=Time.get_ticks_usec()
   var m:=Art.mesh(pair.positive,seed_,"dew",{"normal":-n,"offset_m":-off-Cut.KERF_M*.5,"stage":3})
   var worked:=false
   for idx in m.get_surface_count():
    if m.surface_get_name(idx)=="FinishedFacet":worked=true
   if not worked:quit(4);return
   if it>1:times[ver].append((Time.get_ticks_usec()-middle)/1000.);cuts[ver].append((middle-t)/1000.)
 for ver:int in [3,4]:
  var t:Array=times[ver];var c:Array=cuts[ver];t.sort();c.sort()
  print("J9_JADE_PAIRED_CPU version=",ver," n=",t.size()," cut median ms=",c[5]," max=",c[-1]," polished render rebuild median=",t[5]," max=",t[-1])
 quit(0)
