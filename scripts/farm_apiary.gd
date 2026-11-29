extends RefCounted

const PERIOD=240.0
const CAPACITY=3
func state(farm: Node,index: int) -> Dictionary:
 var key=str(clampi(index,0,1))
 if not farm.apiary_data.has(key):farm.apiary_data[key]={"clock":0.,"ready":0,"harvests":0}
 return farm.apiary_data[key]
func tick(farm: Node,delta: float):
 for i in 2:
  var hive=state(farm,i)
  if int(hive["ready"])>=CAPACITY:continue
  # Rain slows foraging, the night colony rests; progress survives save/load.
  var hour=float(farm.minute)/60.
  var speed=0. if hour<6. or hour>=20. else (.45 if farm.weather=="rain" else 1.)
  hive["clock"]=float(hive["clock"])+delta*speed
  while float(hive["clock"])>=PERIOD and int(hive["ready"])<CAPACITY:
   hive["clock"]-=PERIOD;hive["ready"]+=1
  if int(hive["ready"])>=CAPACITY:hive["clock"]=0.
func collect(farm: Node,index: int) -> int:
 var hive=state(farm,index);var count=int(hive["ready"])
 if count<=0:
  farm.message.emit("蜂箱 %d · 蜜蜂还在采花，约 %.0f 秒采满下一罐%s"%[index+1,PERIOD-float(hive["clock"]),"（夜间休息）" if farm.minute<360. or farm.minute>=1200. else ""]);return 0
 hive["ready"]=0;hive["harvests"]=int(hive["harvests"])+count
 farm.lots.add("honey",count,{"stars":2})
 farm.journey.award(count*3);farm.save_game()
 farm.harvested.emit({"source":"apiary","id":index,"product":"honey","amount":count,"xp":count*3})
 farm.changed.emit();farm.message.emit("采蜜完成 · %d 罐蜂蜜已收好"%count);return count
