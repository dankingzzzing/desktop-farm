extends Control

const BACKDROP=preload("res://assets/ui/crayon/grove_stove.png")
const SharedStove=preload("res://scripts/kitchen_shared_stove.gd")
const WOK_TURNER=preload("res://assets/ui/crayon/shared_stove/wok_turner_crayon.png")
const GAUGE_SALT=preload("res://assets/ui/crayon/shared_stove/salt_gauge_crayon.png")
const GAUGE_HEAT=preload("res://assets/ui/crayon/shared_stove/heat_gauge_crayon.png")
const CHOP_CLEAVER=preload("res://assets/ui/crayon/shared_stove/mince_cleaver_crayon.png")
const SLICE_KNIFE=preload("res://assets/ui/crayon/shared_stove/slice_chef_knife_crayon.png")
const MINCE_COARSE=preload("res://assets/ui/crayon/shared_stove/mince_coarse_crayon.png")
const MINCE_FINE=preload("res://assets/ui/crayon/shared_stove/mince_fine_crayon.png")
const Week=preload("res://scripts/kitchen_week.gd")
const Art=preload("res://scripts/cartoon_art.gd")
const FACE=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const INK=Color("243e32")
const HONEY=Color("ffd47e")
const PAPER=Color("fff8df")
const MINT=Color("92e398")
const RED=Color("ff936c")
const CHOP=preload("res://assets/audio/plant_soft.wav")
const SIZZLE=preload("res://assets/audio/kitchen_sizzle.ogg")
const SPLASH=preload("res://assets/audio/water_soft.wav")
const NAMES={"salt":"落盐","heat":"扇火","mince":"剁馅","cut":"切片","flip":"颠勺"}
const TIPS={
 "salt":"白圈收至金环时撒料，每次后金环换位",
 "heat":"按住扇风，松开降温，让指针留在绿弧内",
 "mince":"连续点击剁馅，趁肉馅回弹前填满进度",
 "cut":"食材滑过刀口时点击，每份只切一次",
 "flip":"从左到右按方向键、WASD 或点击下方箭头"
}
const KEYS=[KEY_W,KEY_A,KEY_S,KEY_D]
const ARROWS=[KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]
const LETTERS=["W","A","S","D"]
const DIR=[Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]
const CENTER=Vector2(450,256)
# Stable game difficulty targets per recipe ID (not real-world cooking temperatures).
# Gentle warming/steaming; soups and braises; baking; searing/frying.
const HEAT_CENTERS={
 "honey_milk":0.39,
 "strawberry_milk":0.40,
 "star_milk":0.41,
 "egg_custard":0.42,
 "corn_steamed_fish":0.43,
 "veggie_buns":0.44,
 "pumpkin_mantou":0.45,
 "strawberry_bun":0.46,
 "corn_chowder":0.47,
 "pumpkin_soup":0.48,
 "fish_soup":0.49,
 "corn_chicken_soup":0.50,
 "noodle_flake_soup":0.51,
 "carrot_noodles":0.52,
 "rabbit_pot":0.53,
 "pork_stew":0.54,
 "duck_stew":0.55,
 "beef_stew":0.56,
 "cabbage_roll":0.57,
 "claypot_beef":0.58,
 "chicken_salad":0.59,
 "pumpkin_chicken":0.60,
 "tomato_pasta":0.61,
 "honey_pumpkin_cakes":0.62,
 "forest_tea_cake":0.63,
 "bread_pudding":0.64,
 "strawberry_tart":0.65,
 "moon_pie":0.66,
 "duck_yolk_pastry":0.67,
 "honey_pancake":0.68,
 "corn_pancake":0.69,
 "griddle_corn_cake":0.70,
 "truffle_rabbit":0.71,
 "honey_roast_pork":0.72,
 "peking_duck":0.73,
 "truffle_omelet":0.74,
 "pan_fish":0.75,
 "golden_fish_strips":0.76,
 "fried_chicken":0.77,
 "tomato_egg_pork":0.78,
 "pepper_steak":0.79,
 "garden_chow_mein":0.80,
}
const SALT_POSITIONS=[.27,.40,.53,.66,.79]
const SALT_MIN_SHIFT=.22
const SALT_FALLBACK_SHIFT=.12
const SALT_LOCK=.19
const SALT_PERFECT_HALF=.065
const MEAT=["beef","pork","rabbit_meat","chicken_meat","duck_meat"]
var host: Control
var round_ticket: RefCounted
var practice_round:=false
var submitting:=false
var dish: String
var items: Array
var period: int
var route: Array
var step:=0
var beat:=0
var clock:=0.
var elapsed:=0.
var bounce:=0.
var held:=false
var value:=0.
var progress:=0.
var ratings: Dictionary={}
var feedback:=""
var ended:=false
var retry_save:=false
var action: Button
var pause: Button
var sound: AudioStreamPlayer
var scores: Array[int]=[]
var pattern: Array[int]=[]
var stage_done:=false
var started:=false
var lock_time:=0.
var pointer:=0.
var salt_target:=.69
# A continuous two-leg phase separate from the per-attempt timeout clock.
var salt_phase:=0.
var salt_deadline:=0.
var salt_rng:=RandomNumberGenerator.new()
var last_dir:=0
# Visual clock and real contact only; no scoring or input state is derived from them.
var scene_time:=0.
var scene_contact:=false

var chain:=0

static func task_for(key: String,foods: Array,method: String) -> String:
 if method=="wok" or key in ["pan_fish","truffle_omelet","griddle_corn_cake"]:return "flip"
 if key in ["chicken_pie","cabbage_roll","rabbit_pie","pork_stew","claypot_beef","rabbit_pot"] or method=="mortar":return "mince"
 if key in ["veggie_salad","veg_soup","pumpkin_soup","strawberry_tart","baked_pumpkin","fish_soup","steamed_fish"]:return "cut"
 if method in ["pot","steam","oven","claypot","fry"]:return "heat"
 if foods.any(func(k):return k in MEAT):return "mince"
 return "salt"

func setup(owner_steps: Control,key: String,chosen: Dictionary,_method: String,challenge: int,is_practice: bool=false) -> void:
 host=owner_steps
 round_ticket=host.ticket
 dish=key
 items=chosen.keys()
 period=challenge
 practice_round=is_practice
 route=Farm.kitchen.round_route(round_ticket)
 custom_minimum_size=Vector2(900,548)
 mouse_filter=MOUSE_FILTER_STOP
 var ui=host.hud.kitchen_ui
 action=ui._skin(host.hud.button(self,"",func():pass,"",Vector2(260,54)),"primary",22)
 action.position=Vector2(320,475)
 action.button_down.connect(press)
 action.button_up.connect(release)
 var leave=ui._skin(host.hud.button(self,"退出 · Esc",host.cancel,"",Vector2(116,38)))
 leave.position=Vector2(772,10)
 pause=ui._skin(host.hud.button(self,"暂停 · P",toggle,"",Vector2(104,38)))
 pause.position=Vector2(658,10)
 sound=AudioStreamPlayer.new()
 add_child(sound)
 _reset()

func _reset() -> void:
 scene_time=0.
 scene_contact=false
 beat=0
 chain=0
 clock=0.
 elapsed=0.
 lock_time=0.
 bounce=0.
 pointer=0.
 last_dir=0
 progress=0.
 value=.23 if route[step]=="heat" else 0.
 if route[step]=="salt":
  salt_target=_salt_initial_target()
  salt_phase=0.
  salt_deadline=_cycle()
  salt_rng.randomize()
 held=false
 started=false
 stage_done=false
 feedback=""
 scores.clear()
 pattern.clear()
 var rng:=RandomNumberGenerator.new()
 rng.randomize()
 for i in _quota():pattern.append(rng.randi_range(0,3))
 action.visible=route[step]!="flip"
 action.text={"salt":"撒料","heat":"按住扇火","cut":"下刀","mince":"连点剁碎","flip":""}[route[step]]+"  ·  空格"
 queue_redraw()

func toggle() -> void:
 release()
 host._toggle_pause()
 pause.text="继续 · P" if host.paused_here else "暂停 · P"
 action.disabled=Farm.paused
 queue_redraw()

func release() -> void:
 held=false

func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  if not event.pressed:release()
  elif not ended and route[step]=="flip":
   for i in 4:
    if Rect2(289+i*82,472,76,62).has_point(event.position):direction(i)
  elif not ended and Rect2(10,60,880,350).has_point(event.position):press()

func arrow_key(code: int) -> void:
 var d:=KEYS.find(code)
 if d<0:d=ARROWS.find(code)
 if d>=0:direction(d)

func direction(d: int) -> void:
 if Farm.paused or ended or stage_done or route[step]!="flip" or lock_time>0.:return
 started=true
 last_dir=d
 _hit(100 if d==pattern[beat] else 0,SIZZLE)

func _quota() -> int:
 match route[step]:
  "salt":return 4 if period>=0 else 3
  "cut":return 6 if period>=0 else 5
  "flip":return 7 if period>=0 else 6
  _:return 1

func _cycle() -> float:
 return (1.32 if route[step]=="salt" else maxf(.81,1.45-beat*.095))*(.95 if period>=0 else 1.)

func _heat_center() -> float:
 return float(HEAT_CENTERS.get(dish,.595))

func _heat_band() -> PackedFloat64Array:
 # The same recipe center in both modes; preserve original target widths.
 var half_width:=.115 if period>=0 else .145
 var center:=_heat_center()
 return PackedFloat64Array([center-half_width,center+half_width])

func _salt_initial_target() -> float:
 # Recipe-specific start, independent of week, order and challenge.
 return lerpf(.29,.79,clampf((_heat_center()-.39)/.41,0.,1.))

func _salt_crossing_delay(target:float,minimum_wait:float=0.) -> float:
 # Each target is crossed twice per full oscillation, once in each direction.
 var cycle:=_cycle()
 var rising:=fposmod(target-salt_phase,2.)*cycle
 var falling:=fposmod(2.-target-salt_phase,2.)*cycle
 while rising+0.0000001<minimum_wait:rising+=2.*cycle
 while falling+0.0000001<minimum_wait:falling+=2.*cycle
 return minf(rising,falling)

func _salt_required_time(target:float) -> float:
 # Guarantee one complete original perfect window AFTER the original input lock.
 # Avoid giving extra time whenever the next window fits inside one normal leg.
 var half_window:=SALT_PERFECT_HALF*_cycle()
 return _salt_crossing_delay(target,SALT_LOCK+half_window)+half_window

func _advance_salt_target() -> void:
 var options:Array[float]=[]
 var fallback:float=-1.
 var farthest:=0.
 var earliest:float=-1.
 var shortest:=INF
 var cycle:=_cycle()
 for candidate in SALT_POSITIONS:
  var gap:=absf(candidate-salt_target)
  if gap+0.0000001<SALT_FALLBACK_SHIFT:continue
  var required:=_salt_required_time(candidate)
  if required<=cycle+0.0000001:
   if gap+0.0000001>=SALT_MIN_SHIFT:options.append(candidate)
   if gap>farthest:
    farthest=gap
    fallback=candidate
  if required<shortest:
   shortest=required
   earliest=candidate
 if not options.is_empty():salt_target=options[salt_rng.randi_range(0,options.size()-1)]
 elif fallback>=0.:salt_target=fallback
 else:salt_target=earliest

func _salt_ring_radius(at:float) -> float:
 return 148.-(50./.69)*at

func _salt_track_y(at:float) -> float:
 return 330.-145.*at

func press() -> void:
 if not visible or Farm.paused or held or lock_time>0.:return
 if ended:
  if retry_save:_submit()
  elif not _passed():
   if not Farm.kitchen.retry_round(round_ticket):return
   step=0
   ended=false
   ratings.clear()
   _reset()
  else:_submit()
  return
 if stage_done:return
 var kind:String=route[step]
 if kind=="flip":return
 held=true
 started=true
 if kind=="heat":return
 if kind=="mince":
  progress=minf(1.,progress+(.092 if period>=0 else .102))
  lock_time=.057
  bounce=.17
  _play(CHOP)
  if progress>=1.:_hit(clampi(114-roundi(elapsed*6),65,100),CHOP)
  return
 var miss:=absf(pointer-(salt_target if kind=="salt" else .50))
 _hit(100 if miss<.065 else (85 if miss<.135 else (60 if miss<.20 else 10)),CHOP if kind=="cut" else SPLASH)

func _play(clip: AudioStream) -> void:
 if Farm.muted:return
 sound.stream=clip
 sound.volume_db=-10.
 sound.pitch_scale=.96+.06*(beat%3)
 sound.play()

func _hit(points: int,clip: AudioStream) -> void:
 if ended or stage_done or not Farm.kitchen.manual_active(round_ticket):return
 feedback="漂亮" if points>=95 else ("不错" if points>=60 else "错过了")
 chain=chain+1 if points>=60 else 0
 scores.append(points)
 scene_contact=clip!=null
 beat+=1
 # Judge the current input using the old target; move only for the next accepted click.
 # Automatic timing misses and the completed round have no next-click transition.
 if route[step]=="salt":
  # Do not reset the moving marker on a click or timeout (only the attempt clock).
  if beat<_quota():
   if clip!=null:_advance_salt_target()
   salt_deadline=maxf(_cycle(),_salt_required_time(salt_target))
 else:pointer=0.
 clock=0.
 bounce=.30
 lock_time=.065 if route[step]=="flip" else .19
 if clip:_play(clip)
 if beat==_quota():
  stage_done=true
  release()
  var stage_score:=roundi(float(scores.reduce(func(a,b):return a+b,0))/scores.size())
  if not Farm.kitchen.record_round_stage(round_ticket,route[step],stage_score):
   host.cancel()
   return
  ratings[route[step]]=stage_score

func _process(delta: float) -> void:
 if not is_visible_in_tree() or Farm.paused:return
 lock_time=maxf(0.,lock_time-delta)
 if ended:return
 scene_time+=delta
 bounce=maxf(0.,bounce-delta)
 queue_redraw()
 if stage_done:
  if bounce>0.:return
  if step+1<route.size():
   step+=1
   _reset()
  else:
   ended=true
   lock_time=.25
   action.show()
   action.text=("再来一锅" if not _passed() else ("领取香气" if period>=0 else ("完成练习" if practice_round else "确认出锅")))+"  ·  空格"
  return
 var kind:String=route[step]
 clock+=delta
 if started:elapsed+=delta
 if kind=="salt":
  # Same time and speed as one original upward leg. At 1 and 0 the direction
  # reverses continuously; the gauge, ring and hit judgement share pointer.
  salt_phase=fposmod(salt_phase+delta/_cycle(),2.)
  pointer=1.-absf(salt_phase-1.)
  if clock>=salt_deadline:
   if started:_hit(0,null)
   else:clock=0.
 elif kind=="cut":
  pointer=fmod(clock/_cycle(),1.)
  if clock>=_cycle():
   clock=0.
   if started:_hit(0,null)
 elif kind=="flip" and started and clock>(1.45 if period>=0 else 1.6):_hit(0,null)
 elif kind=="mince":
  if bounce<.02:progress=maxf(0.,progress-delta*.105)
 elif kind=="heat" and started:
  value=clampf(value+delta*(.54 if held else -.35),0.,1.)
  var heat_band:=_heat_band()
  if value>=heat_band[0] and value<=heat_band[1]:progress+=delta/(2.9 if period>=0 else 2.6)
  if progress>=1.:_hit(clampi(126-roundi(elapsed*6.),60,100),SIZZLE)
  elif elapsed>11.:_hit(0,null)

func _score() -> int:
 var total:=0
 for n in ratings.values():total+=n
 return roundi(float(total)/maxi(1,ratings.size()))

func _threshold() -> int:
 return Farm.kitchen.ROUND_CHALLENGE_MIN if period>=0 else Farm.kitchen.ROUND_NORMAL_MIN

func _passed() -> bool:
 if not ended or not stage_done or step+1!=route.size() or ratings.size()!=route.size():return false
 for kind in route:
  var score:Variant=ratings.get(kind)
  if not score is int or score<Farm.kitchen.ROUND_STAGE_MIN or score>100:return false
 return _score()>=_threshold()

func _submit() -> void:
 # Never let a stale detached overlay, premature submit, or failed stage claim rewards.
 if submitting or not _passed() or not is_instance_valid(host) or host.supper!=self or not Farm.kitchen.manual_active(round_ticket):return
 submitting=true
 var ui=host.hud.kitchen_ui
 var receipt:Dictionary
 if period>=0:
  receipt=Farm.kitchen.submit_challenge_round(Farm,round_ticket,ratings)
 elif practice_round:
  receipt={"accepted":Farm.kitchen.submit_practice_round(round_ticket,ratings)}
 else:
  receipt=Farm.kitchen.submit_round(Farm,round_ticket,ratings)
 retry_save=receipt.get("retry",false)
 if retry_save:
  submitting=false
  action.text="保存失败 · 点击重试"
  queue_redraw()
  return
 if not receipt.get("accepted",false):
  host.cancel()
  ui.notice("本周菜单已更新，挑战已结束。" if receipt.get("expired",false) else ("挑战未完成或无法领取，未发放奖励。" if period>=0 else "库存不足、工序未完成或无法保存，未扣食材。"))
  return
 if period<0 and not practice_round and host.free_cook:ui.selected.clear()
 host.cancel()
 ui.refresh(true)
 if period>=0:ui.notice("本周挑战完成 · 香气 +35")
 elif practice_round:ui.notice("原方练习完成 · 不扣食材，不入库")

func _box(rect: Rect2,tint: Color,radius:int=14) -> void:
 var style:=StyleBoxFlat.new()
 style.bg_color=tint
 style.set_corner_radius_all(radius)
 draw_style_box(style,rect)

func _text(s: String,y: float,px:int,tint: Color=INK,x:=385.,width:=700.) -> void:
 draw_string(FACE,Vector2(x-width*.5,y),s,HORIZONTAL_ALIGNMENT_CENTER,width,px,tint)

func _oval(at: Vector2,r: Vector2,c: Color) -> void:
 draw_set_transform(at,0,r)
 draw_circle(Vector2.ZERO,1,c,true,-1,true)
 draw_set_transform(Vector2.ZERO)

func _arrow(at: Vector2,d: int,shade: Color) -> void:
 var v:Vector2=DIR[d]
 draw_line(at-v*13,at+v*13,shade,5,true)
 for signum in [-1,1]:draw_line(at+v*13,at+v.orthogonal()*12*signum,shade,5,true)

func _food(id: String,at: Vector2,extent: float,angle:=0.) -> void:
 _oval(at+Vector2(2,extent*.31),Vector2(extent*.36,extent*.095),Color(0,0,0,.21))
 draw_set_transform(at,angle)
 var tex:=Art.texture(id)
 draw_texture_rect(tex,Art.aspect_fit(tex,Rect2(-Vector2.ONE*extent*.5,Vector2.ONE*extent)),false)
 draw_set_transform(Vector2.ZERO)

const KITCHEN_PARCHMENT=Color("fff4d8")
const KITCHEN_BROWN=Color("604631")
const KITCHEN_RUST=Color("95492e")
const KITCHEN_TEAL=Color("385f4d")
const STAGE_TITLE={"salt":"掌勺撒料","heat":"蒲扇控火","mince":"案上剁馅","cut":"案上切片","flip":"起锅翻炒"}
const SHORT_TIP={
 "salt":"白圈套上金环时撒料，每次后金环换位",
 "heat":"按住扇火，松手降温，把指针留在绿弧里",
 "mince":"连续下刀，趁食材回弹前剁细",
 "cut":"食材滑到虚线刀口时，下刀一次",
 "flip":"按右边亮起的方向颠勺，也可点击下方方向键"
}

func _slice_knife(aim: Vector2,stroke:float) -> void:
 # Independent pointed chef's knife. It waits to the RIGHT of the hit guide, then the
 # painted blade heel travels onto that guide when the existing cut animation plays.
 var depth:=clampf(stroke,0.,1.)
 var angle:=deg_to_rad(56.+4.*depth)
 var contact:=Vector2(aim.x+80.*(1.-depth),236.+34.*depth)
 var extent:=Vector2(205.,32.)
 var blade_heel:=Vector2(.664,.984)
 draw_set_transform(contact,angle)
 draw_texture_rect(SLICE_KNIFE,Rect2(-extent*blade_heel,extent),false)
 draw_set_transform(Vector2.ZERO)

func _mince_cleaver(at: Vector2,angle:float) -> void:
 # Separate broad, square cleaver. Its handle points down-right at 15–20 degrees,
 # preserving the old lowest cutting edge contact despite the corrected orientation.
 var extent:Vector2=CHOP_CLEAVER.get_size()*209./CHOP_CLEAVER.get_width()
 var old_anchor:=Vector2(.254,.984)
 var edge_anchor:=Vector2(.311,.984)
 var edge_left:=Vector2(.012-.311,0.)*extent
 var edge_right:=Vector2(.610-.311,0.)*extent
 var visual_angle:float=.302+(angle+.1)*.32
 var old_low:=maxf(edge_left.rotated(angle).y,edge_right.rotated(angle).y)
 var new_low:=maxf(edge_left.rotated(visual_angle).y,edge_right.rotated(visual_angle).y)
 var contact:=at+(extent*(edge_anchor-old_anchor)).rotated(angle)+Vector2(0,old_low-new_low)
 var highest:=Vector2(-extent.x*edge_anchor.x,-extent.y*edge_anchor.y).rotated(visual_angle).y
 contact.y=maxf(contact.y,108.-highest)
 draw_set_transform(contact,visual_angle)
 draw_texture_rect(CHOP_CLEAVER,Rect2(-extent*edge_anchor,extent),false)
 draw_set_transform(Vector2.ZERO)
func _fan(at: Vector2) -> void:
 # Hand-painted woven fan: rotate around the actual upper grip, not the texture centre.
 # A +.39 correction compensates for the pre-painted diagonal handle.
 var tex:Texture2D=SharedStove.PALM_FAN
 var extent:Vector2=tex.get_size()*158./tex.get_height()
 draw_set_transform(at,-.20+.39+(sin(elapsed*20.)*.32 if held else 0.))
 draw_texture_rect(tex,Rect2(-extent*Vector2(.75,.735),extent),false)
 draw_set_transform(Vector2.ZERO)
func _salt() -> void:
 var at:=Vector2(450,253)
 var target_radius:=_salt_ring_radius(salt_target)
 draw_arc(at,target_radius,0,TAU,90,Color("654738"),9,true)
 draw_arc(at,target_radius,0,TAU,90,HONEY,5,true)
 var moving:=_salt_ring_radius(pointer)
 draw_arc(at,moving,0,TAU,100,Color(.25,.20,.13,.64),6,true)
 draw_arc(at,moving,0,TAU,100,PAPER,3,true)
 # Hand-painted housing only. The actual target and live progress remain game-driven.
 draw_texture_rect(GAUGE_SALT,Rect2(56,136,77,236),false)
 _text("撒料",167,20,KITCHEN_BROWN,94,65)
 var track:=Rect2(82,185,13,145)
 _box(track.grow(2),Color("86684a"),8)
 _box(track,Color("d2b58a"),6)
 _box(Rect2(track.position+Vector2(2,2),track.size-Vector2(4,4)),Color("b89d77"),4)
 draw_line(Vector2(84,191),Vector2(84,324),Color("e7d4a6"),1.4,true)
 var y:=_salt_track_y(salt_target)
 _box(Rect2(78,y-9,21,18),Color("755335"),4)
 _box(Rect2(80,y-7.5,17,15),Color("c89540"),3)
 _box(Rect2(80.5,y-6.5,16,4),Color("f1ce83"),2)
 draw_line(Vector2(82,y+5),Vector2(95,y+5),Color("a16e2e"),1.2,true)
 for t in 6:
  var yy:=track.end.y-t*29
  draw_line(Vector2(100,yy+.7),Vector2(105+3*(t%2),yy+.7),Color("b3936a"),1.6,true)
  draw_line(Vector2(100,yy),Vector2(105+3*(t%2),yy),Color("755e48"),1.25,true)
 var current:=_salt_track_y(pointer)
 var arrow:=PackedVector2Array([Vector2(68.5,current-7),Vector2(80.8,current),Vector2(68.5,current+7)])
 draw_colored_polygon(arrow,KITCHEN_TEAL)
 draw_polyline(arrow+PackedVector2Array([arrow[0]]),Color("2d4d3d"),1.4,true)
 draw_line(Vector2(70,current-5),Vector2(78,current),Color("a8c3a2"),1.1,true)
 draw_line(Vector2(81,current+1),Vector2(98,current+1),Color("2d4d3d"),4,true)
 draw_line(Vector2(81,current),Vector2(97,current),Color("729c77"),2.,true)
 _text("金标",353,16,KITCHEN_BROWN,94,67)
func _heat() -> void:
 var at:=Vector2(112,254)
 # The frame and parchment are hand-painted, but dial sectors, angle and target read live values.
 draw_texture_rect(GAUGE_HEAT,Rect2(at-Vector2.ONE*74.,Vector2.ONE*148.),false)
 var a:=PI*.77
 var sweep:=PI*1.46
 draw_arc(at,53,a,a+sweep,64,Color("866343"),11,true)
 draw_arc(at,53,a,a+sweep,64,Color("cc895e"),8,true)
 draw_arc(at,50,a,a+sweep,64,Color("edb98d"),1.4,true)
 var heat_band:=_heat_band()
 draw_arc(at,53,a+sweep*heat_band[0],a+sweep*heat_band[1],40,Color("2f5140"),12,true)
 draw_arc(at,53,a+sweep*heat_band[0],a+sweep*heat_band[1],40,KITCHEN_TEAL,8.5,true)
 draw_arc(at,50.3,a+sweep*heat_band[0],a+sweep*heat_band[1],40,Color("a1c49a"),1.6,true)
 for j in 11:
  var r:=Vector2.from_angle(a+sweep*j/10.)
  draw_line(at+r*59,at+r*(63 if j%2==0 else 61),Color("8d6b44"),1.6,true)
 var ray:=Vector2.from_angle(a+sweep*value)
 var normal:=ray.orthogonal()
 var needle:=PackedVector2Array([at-ray*7-normal*1.5,at-normal*3.,at+ray*49,at+normal*3.,at-ray*7+normal*1.5])
 var shade:=needle+PackedVector2Array([needle[0]])
 draw_colored_polygon(needle,Color("805b3c"))
 draw_polyline(shade,Color("523c2b"),1.2,true)
 draw_line(at-normal*.9,at+ray*45-normal*.4,Color("d6a96c"),1.1,true)
 draw_circle(at+Vector2(0,1),7.,Color("7b5a36"),true,-1,true)
 draw_circle(at,6.,Color("bf945c"),true,-1,true)
 draw_circle(at+Vector2(-1,-1),3.3,Color("e7c28c"),true,-1,true)
 _text("火候",at.y+31,19,KITCHEN_BROWN,at.x,75)
 _fan(Vector2(741,306))
func _progress_rail(center: Vector2, span: float) -> void:
 _box(Rect2(center.x-span*.5,center.y-6,span,12),Color("b2a18a"),6)
 _box(Rect2(center.x-span*.5+2,center.y-4,span-4,8),Color("f3e9d0"),4)
 if progress>.015:
  _box(Rect2(center.x-span*.5+2,center.y-4,(span-4)*minf(1.,progress),8),KITCHEN_TEAL,4)

func _cut(p: float,lift: float) -> void:
 var aim:=Vector2(546,254)
 for j in 13:
  var yy:=139+j*16
  draw_line(Vector2(aim.x-1,yy),Vector2(aim.x-1,yy+9),Color("594b2d"),5,true)
  draw_line(Vector2(aim.x,yy),Vector2(aim.x,yy+9),PAPER,2.5,true)
 if not stage_done:
  _food(items[beat%items.size()],Vector2(aim.x+(.5-pointer)*466,aim.y),112)
 if bounce>0 and not scores.is_empty() and scores.back()>=60:
  var tex=Art.texture(items[(beat-1)%items.size()])
  var src:Vector2=tex.get_size()
  var fit:Rect2=Art.aspect_fit(tex,Rect2(aim-Vector2.ONE*56,Vector2.ONE*112))
  for h in 2:
   var dest:=Rect2(fit.position+Vector2(h*fit.size.x*.5+(h*2-1)*(1.-p)*75,-lift*25),Vector2(fit.size.x*.5,fit.size.y))
   draw_texture_rect_region(tex,dest,Rect2(h*src.x*.5,0,src.x*.5,src.y))
 _slice_knife(aim,minf(1.,bounce*6.))

func _mince(p: float) -> void:
 # Coarse and finely chopped food are original transparent painted layers.
 # The mound accumulates in exactly the same _process progress; no fake food or scoring state.
 var at:=Vector2(450,269)
 var amount:=clampf(progress,0.,1.)
 var finely:float=smoothstep(.06,.84,amount)
 var settle:=sin(PI*clampf(p,0.,1.))*1.8
 _oval(at+Vector2(0,19),Vector2(104.+12.*amount,25.+3.*amount),Color("83512c26"))
 var coarse_width:=235.-amount*52.
 var coarse_extent:Vector2=MINCE_COARSE.get_size()*coarse_width/MINCE_COARSE.get_width()
 var coarse_alpha:float=1.-smoothstep(.29,.96,amount)
 if coarse_alpha>.015:
  draw_texture_rect(MINCE_COARSE,Rect2(at-Vector2(0,5)-coarse_extent*.5,coarse_extent),false,Color(1.,1.,1.,coarse_alpha))
 var fine_width:=132.+amount*112.
 var fine_extent:Vector2=MINCE_FINE.get_size()*fine_width/MINCE_FINE.get_width()
 if finely>.015:
  draw_set_transform(at+Vector2(0,settle),.012*settle)
  draw_texture_rect(MINCE_FINE,Rect2(-fine_extent*.5,fine_extent),false,Color(1.,1.,1.,finely))
  draw_set_transform(Vector2.ZERO)
 _mince_cleaver(Vector2(434,200+minf(1.,bounce*6.)*74),-.23+p*.26)
func _turner(lift: float) -> void:
 # The separate hand-painted turner follows the existing swing, not the static counter spoon.
 # Anchor its iron blade at the previous contact center. The .09 correction aligns the painted
 # handle's diagonal with the original tool, without changing the timing or direction of the hit.
 var swing:Vector2=DIR[last_dir]*lift*40.
 var at:=Vector2(528,282)+swing+Vector2(0,-lift*23)
 var angle:float=-.08+lift*(.17+DIR[last_dir].x*.35+DIR[last_dir].y*.12)
 var extent:Vector2=WOK_TURNER.get_size()*159./WOK_TURNER.get_width()
 var contact:=at+Vector2(-18,-12).rotated(angle)
 draw_set_transform(contact,angle+.09)
 draw_texture_rect(WOK_TURNER,Rect2(-extent*Vector2(.154,.282),extent),false)
 draw_set_transform(Vector2.ZERO)
func _flip() -> void:
 _box(Rect2(733,132,117,244),Color("705138"),14)
 _box(Rect2(736,135,111,238),KITCHEN_PARCHMENT,12)
 _text("颠勺方向",163,19,KITCHEN_BROWN,791,106)
 var count:=mini(3,pattern.size()-beat)
 for j in count:
  var at:=Vector2(791,203+j*62)
  var radius:=24 if j==0 else 18
  draw_circle(at,radius,KITCHEN_TEAL if j==0 else Color("e5d7b6"),true,-1,true)
  _arrow(at,pattern[beat+j],PAPER if j==0 else KITCHEN_BROWN)
 _text("当前优先",355,15,KITCHEN_BROWN,791,100)
 for j in 4:
  var rect:=Rect2(289+j*82,472,76,62)
  _box(rect,Color("6e583d"),9)
  _box(rect.grow(-2),KITCHEN_TEAL if j==last_dir and bounce>0. else KITCHEN_PARCHMENT,8)
  var color:=PAPER if j==last_dir and bounce>0. else KITCHEN_BROWN
  _arrow(Vector2(312+j*82,503),j,color)
  _text(LETTERS[j],510,20,color,341+j*82,32)

func _result(title: String) -> void:
 var ok:=_passed()
 _box(Rect2(8,63,884,349),Color(.20,.16,.10,.51),12)
 _box(Rect2(165,90,570,293),Color("795b40"),17)
 _box(Rect2(168,93,564,287),KITCHEN_PARCHMENT,15)
 _box(Rect2(181,106,538,261),Color("d7bd8e"),9)
 _box(Rect2(183,108,534,257),Color("fffae7"),8)
 var tex:Texture2D=host.hud.kitchen_ui._book_icon(dish)
 draw_circle(Vector2(319,235),89,Color("e1cda4"),true,-1,true)
 draw_circle(Vector2(319,232),83,Color("f4ecd1"),true,-1,true)
 if tex:draw_texture_rect(tex,Art.aspect_fit(tex,Rect2(240,153,158,158)),false)
 _text("本 周 挑 战" if period>=0 else ("原 方 练 习" if practice_round else "手 作 出 锅"),157,18,KITCHEN_RUST,543,300)
 _text(("挑战达成" if period>=0 else ("练习完成" if practice_round else "好味出锅")) if ok else "再来一锅",204,38,KITCHEN_TEAL,543,329)
 _text(title,246,23,KITCHEN_BROWN,543,315)
 draw_line(Vector2(436,266),Vector2(650,266),Color("d8c39e"),1.5,true)
 _text("手作 %d 分   ／   目标 %d 分"%[_score(),_threshold()],307,20,KITCHEN_BROWN,543,320)
 var note:="每道工序需达到 %d 分，可重新练习全部工序 · 未扣食材"%Farm.kitchen.ROUND_STAGE_MIN if not ok else ("挑战只领取香气，不消耗库存" if period>=0 else ("练习不消耗食材，不入仓" if practice_round else ("搭配未命中，将做成黑暗大杂烩" if dish=="hodgepodge" else "确认后扣料，收尾完成自动入库")))
 if retry_save:note="上次保存未完成，请重试"
 _text(note,450,21,KITCHEN_RUST if retry_save else INK,450,845)

func _draw() -> void:
 if not host or not is_inside_tree():return
 var k:String=route[step]
 var title:String=Farm.PRODUCTS[dish].name if dish!="hodgepodge" else "自由试做"
 var board:=k in ["cut","mince"]
 _box(Rect2(8,63,884,349),Color("8c7151"),11)
 draw_texture_rect_region(BACKDROP,Rect2(11,66,878,343),Rect2(82,0 if board else 530,1320,504 if board else 530))
 _text(("%s   %d / %d"%["本周挑战" if period>=0 else ("原方练习" if practice_round else "林间小灶"),step+1,route.size()]),37,19,KITCHEN_BROWN,100,176)
 _text("出锅小记" if ended else STAGE_TITLE[k],41,34,KITCHEN_TEAL,444,350)
 if ended:
  _result(title)
  return
 # Instruction occupies its own paper banner; the scene and its touch targets remain unchanged.
 _box(Rect2(190,62,520,41),Color("876d4f"),7)
 _box(Rect2(192,63,516,37),KITCHEN_PARCHMENT,6)
 var tip:String=SHORT_TIP[k]
 if period>=0 and k=="heat":tip="按住扇火，松手降温，稳在较窄绿弧里"
 elif period>=0 and k=="mince":tip="挑战剁得更细，连续下刀，填满进度"
 _text(tip,89,19,KITCHEN_BROWN,450,510)
 var p:=clampf(bounce/.30,0.,1.)
 var lift:=4*p*(1-p)
 if board:
  if k=="cut":_cut(p,lift)
  else:_mince(p)
 else:
  var success:bool=not scores.is_empty() and scores.back()>=60
  SharedStove.draw_underlay(self,k,scene_time,1.-p,success,scene_contact,DIR[last_dir],value)
  if k=="salt":
   _salt()
   SharedStove.draw_salt_tool(self,scene_time,1.-p,scene_contact,success)
  elif k=="heat":
   SharedStove.draw_air(self,scene_time,held)
   _heat()
  else:
   _turner(lift*(1. if success else .13) if scene_contact else 0.)
   _flip()
 var status:=str(roundi(minf(1.,progress)*100.))+"%" if k in ["heat","mince"] else "%d / %d"%[beat,_quota()]
 draw_line(Vector2(41,424),Vector2(859,424),Color("bba783"),1.2,true)
 _text(title,454,21,KITCHEN_BROWN,170,283)
 if k in ["heat","mince"]:
  _progress_rail(Vector2(443,445),184)
  _text(status,453,17,KITCHEN_TEAL,574,64)
 else:_text("本轮    "+status,454,20,KITCHEN_TEAL,450,250)
 if bounce>0 and not feedback.is_empty():
  _text(feedback+(" ×%d"%chain if chain>1 else ""),454,23,KITCHEN_RUST,753,206)
 if Farm.paused:
  _box(Rect2(8,62,884,348),Color(.11,.19,.13,.87),10)
  _text("已暂停",246,33,PAPER,450)

