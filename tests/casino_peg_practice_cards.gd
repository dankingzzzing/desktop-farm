extends SceneTree
## Run all nine inlet/card combinations, not just the three intended solutions.
const Drill:=preload("res://scripts/casino_peg_practice.gd")
var checks:=0
var errors:=0

func check(test:bool, label:String) -> void:
 checks+=1
 if not test:
  errors+=1
  push_error(label)

func _initialize() -> void:
 print("CASINO_PEG_PRACTICE_CARDS_PID ",OS.get_process_id())
 var lanes:=["left","middle","right"]
 # Independent route reconstruction: each row's entry is an independent offset
 # relative to the original lane; it is not derived from the production directions.
 var entries:=[[0,1,1,2,2],[0,0,1,2,3],[0,0,0,1,1]]
 var solutions:=[0,2,1]
 var targets:=[3,6,3]
 for card:int in range(3):
  for lane:int in range(3):
   var d:=Drill.new()
   d.start()
   for earlier:int in range(card):
    d.select(lanes[solutions[earlier]])
    d.launch()
    d.advance(2.)
    check(d.next(),"explicit earlier card")
   check(not d.launch() and not d.next(),"unarmed action")
   check(d.select(lanes[lane]) and d.launch(),"manual release")
   var expected:Array=[]
   for shift:int in entries[card]:expected.append(lane+shift)
   check(d.values==expected and d.target()==targets[card],"all five rail positions")
   check(d.landed()==-1 and not d.matched and not d.launch() and not d.next() and not d.select("left"),"no early result / duplicate")
   d.advance(NAN)
   d.advance(-5.)
   check(d.progress()==0.0,"invalid elapsed ignored")
   d.advance(.75)
   check(d.landed()==-1 and d.progress()==.5,"halfway no outcome")
   d.advance(.75)
   var correct:bool=lane==solutions[card]
   check(d.landed()==int(expected.back())+1 and d.matched==correct,"factual endpoint")
   var old:int=d.index
   d.advance(100.)
   check(d.index==old,"never flips next card by time")
   if not correct:
    check(not d.next() and d.select("middle") and d.values.is_empty() and d.landed()==-1,"fresh explicit selection after miss")
   elif card<2:
    check(not d.select("right") and d.next() and d.selected=="" and d.landed()==-1,"manual next/clear")
   else:
    check(d.phase=="complete" and not d.next() and not d.launch() and not d.select("left"),"terminal card")
   d.stop()
   check(d.phase=="off" and d.index==0 and d.values.is_empty() and d.target()==-1 and not d.available("practice"),"dispose")
 print("CASINO_PEG_PRACTICE_CARDS ",checks-errors,"/",checks)
 quit(0 if errors==0 else 1)