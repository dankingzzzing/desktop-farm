extends RefCounted

# The prompt, the player's choice and the final state change refer to one
# resident. The menu never falls back to a second, newly-nearer animal.
var field: Node3D
const Art=preload("res://scripts/cartoon_art.gd")
const CROPS:=["tomato","carrot","corn"]
const REACH:=1.64

func can_offer() -> bool:
 var game: Node3D=field.game
 return (field.active and not Farm.paused and not field.airborne and not is_instance_valid(field.held)
  and not field.shore.wet() and not field.rest.active() and not field.riding.busy() and not field._pending.is_valid() and not field.resource_work.active()
  and field.world.lake_harbor.field!=field and game.fishing.stage==game.fishing.Stage.IDLE
  and not game.desktop_mode and not game.hud.watching() and not game.hud.navigation_open()
  and not game.hud.modal_open() and game.hud.root.visible and not game.decorating.active
  and not game.building_editor.active and not game.forge_station.active
  and not (game.intro and game.intro.active))

func available(actor: Node3D,distance: float=REACH) -> bool:
 if not is_instance_valid(actor) or actor.field_handled or not actor.is_visible_in_tree():return false
 if actor.adventure and actor.adventure.phase!="home":return false
 if not is_same(Farm.get_animal(actor.animal_id),actor.data):return false
 return field.first_person.target.reachable({"kind":"pet","id":actor.animal_id,"point":actor.position,"reach":distance})

func open_nearby() -> bool:
 if not can_offer() or not field.prompt.is_visible_in_tree():return false
 var item: Dictionary=field._nearest_interaction()
 if item.get("kind") not in ["animal","pet"] or not field.first_person.target.same(item,field._interactable):return false
 var actor: Node3D=field.game.residents.get_node_or_null("Animal_%d"%item.id)
 if not available(actor):return false
 # Like the other mouse-driven menus, never recapture the cursor on dismissal.
 field.first_person.leave()
 field.velocity=Vector2.ZERO
 field.game.hud.actions.open_encounter(actor,self)
 return true

func choose(actor: Node3D,action: String) -> void:
 if not can_offer() or not available(actor):
  field.game.hud.show_toast("伙伴已不在身边，走近后再试")
  return
 field._face(actor.position)
 match action:
  "pet":field._pet_actor(actor)
  "lift":field.pickup(actor)
  "feed":_feed(actor)
  "kick","slap":bump(actor,action)
  "process":field.game.hud.actions.open_slaughter(actor.animal_id)
  _:
   if action in CROPS:_toss(actor,action)

func _feed(actor: Node3D) -> void:
 var data: Dictionary=actor.data
 var before: float=data.hunger
 if before>=99. or Farm.feed<1:
  field.game.hud.show_toast("已经吃饱了" if before>=99. else "牧草不足，先去小商店补给")
  return
 Farm.feed-=1
 data.hunger=minf(100.,before+22.)
 if not Farm.save_game():
  data.hunger=before
  Farm.feed+=1
  field.game.hud.show_toast("喂食未保存，牧草已退回")
  return
 Farm.changed.emit()
 actor.react()
 field._play("work")
 field.avatar.farm_gesture("pet",actor.position+Vector3.UP*actor.height*.6,actor)
 field.game.hud.show_toast("%s 吃了一份牧草 · 饱食 %d%% → %d%%"%[data.name,int(before),int(data.hunger)])

func _toss(actor: Node3D,crop: String) -> void:
 # One visible choice spends one actual item, using the same least-valuable
 # compatible lot as the kitchen. Animation callbacks never debit inventory.
 var old_counts:=Farm.inventory.duplicate()
 var old_lots:=Farm.inventory_lots.duplicate(true)
 if Farm.lots.take(crop,1).is_empty():
  field.game.hud.show_toast("仓库里没有"+str(Farm.PRODUCTS[crop].name))
  return
 if not Farm.save_game():
  Farm.inventory=old_counts
  Farm.inventory_lots=old_lots
  field.game.hud.show_toast("投掷未保存，作物已退回")
  return
 bump(actor,crop)
 Farm.changed.emit()

# A physically clear fan, not a teleport or a nudge into a wall. Shorten the
# arc in a crowded pen and turn it into an in-place hop as a last resort.
func _landing(actor: Node3D,distance: float,side_first:bool=false) -> Vector3:
 var start:=Vector2(actor.position.x,actor.position.z)
 var away:=Vector2(start.x-field.position.x,start.y-field.position.z).normalized()
 if away.is_zero_approx():away=Vector2(sin(field.heading),cos(field.heading))
 var bounds:Rect2=field.world.animal_bounds(actor.habitat_key,actor.radius)
 var angles:=([.86,-.86,1.26,-1.26,0.] if side_first else [0.,-.58,.58,-1.26,1.26])
 for fraction in [1.,.66,.34]:
  for angle in angles:
   var goal: Vector2=start+away.rotated(angle)*distance*fraction
   if not bounds.has_point(goal) or not field.world.animal_segment_clear(actor.habitat_key,start,goal,actor.radius):continue
   var y: float=field.world.animal_floor_height(actor.habitat_key,goal.x,goal.y,actor.life_scale)+.025
   var at:=Vector3(goal.x,y,goal.y)
   if actor.spacing.clear(at,actor.visual.rotation.y,.04):return at
 return actor.position

func bump(actor: Node3D,action: String) -> void:
 if not can_offer() or not available(actor,field.REACH):return
 var light: bool=actor.data.type in field.SMALL
 var aside:=action=="step_aside"
 var kick:=action=="kick" or aside
 var toss:=action in CROPS
 var duration:=.32 if toss else (.15 if kick else .12)
 var distance:float=(1.28 if light else .78) if kick else (.56 if light else .36)
 var hop:float=(.62 if light else .28) if kick else (.29 if light else .15)
 if aside:
  distance=.81 if light else .45
  hop=.18 if light else .09
 var at:=_landing(actor,distance,aside)
 field.game._select(null)
 actor.begin_field_action()
 field.avatar.knife_drawn=false
 field.avatar.clear_farm_gesture()
 field._play("kick" if kick else "work",.47)
 var arc:={"node":actor,"start":actor.position,"end":at,"age":0.,"hop":hop,"kind":"animal",
  "windup":duration,"impact":action,"contact":false}
 if toss:
  var icon:=Sprite3D.new()
  icon.name="TossedProduce"
  icon.texture=Art.texture(action)
  icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  icon.pixel_size=.32/maxf(1.,icon.texture.get_width())
  icon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  field.game.add_child(icon)
  icon.position=field.avatar.hands[1].global_position
  arc["fruit"]=icon
  arc["origin"]=icon.position
 field.arcs.append(arc)

func contact(entry: Dictionary) -> void:
 if entry.contact:return
 entry.contact=true
 var actor: Node3D=entry.node
 if entry.impact=="step_aside":
  actor._play("Jump" if actor.data.type in field.SMALL else "Walk")
  field.game.hud.show_toast("%s 让开了"%actor.data.name if Vector3(entry.start).distance_squared_to(entry.end)>.02 else "%s 往后缩了缩"%actor.data.name)
  return
 actor._play("Jump")
 var toss: bool=entry.impact in CROPS
 if toss:cleanup(entry)
 var note: String="砰！"+str(actor.data.name)+" 跳开了" if entry.impact=="kick" else "啪嗒！"+str(actor.data.name)+" 往旁边一闪"
 if toss:note="%s 跳开了 · %s −1"%[actor.data.name,Farm.PRODUCTS[entry.impact].name]
 field.game.hud.show_toast(note)
 var tint:=Color("f6c452")
 if toss:tint=Color({"tomato":"ed694b","carrot":"f39a41","corn":"f8d869"}[entry.impact])
 # Billboards use the existing farm palette. Their lifetime is tied to the
 # arc, so a mode switch cannot leave an orphaned effect behind.
 var burst:=Node3D.new()
 burst.name="OrchardPop"
 field.game.add_child(burst)
 burst.position=actor.position+Vector3.UP*actor.height*.68
 burst.global_basis=field.world.camera.global_basis.orthonormalized()
 entry["burst"]=burst
 for i in 8:
  var fleck:=Label3D.new()
  fleck.text="✦" if i%3==0 else "●"
  fleck.font_size=42 if i%3==0 else 23
  fleck.outline_size=5
  fleck.modulate=tint if i%3 else Color("fff7ca")
  fleck.outline_modulate=Color("774933")
  fleck.pixel_size=.0033
  burst.add_child(fleck)

func animate(entry: Dictionary) -> void:
 if entry.age<entry.windup:
  if entry.has("fruit"):
   var u: float=entry.age/entry.windup
   var target: Vector3=entry.start+Vector3.UP*entry.node.height*.63
   entry.fruit.position=Vector3(entry.origin).lerp(target,u)+Vector3.UP*sin(u*PI)*.50
  return
 contact(entry)
 if entry.impact=="step_aside":return
 var t:=clampf((float(entry.age)-float(entry.windup))/.40,0.,1.)
 var burst: Node3D=entry.burst
 for i in burst.get_child_count():
  var fleck: Label3D=burst.get_child(i)
  var angle:=i*TAU/8.+.22
  var offset:=Vector2.from_angle(angle)*(.12+.53*(1.-pow(1.-t,3.)))*(1. if i%2 else .81)
  fleck.position=Vector3(offset.x,offset.y+.18-.38*t*t,.08)
  fleck.scale=Vector3.ONE*maxf(.001,1.-smoothstep(.55,1.,t))

func cleanup(entry: Dictionary) -> void:
 for key in ["fruit","burst"]:
  var effect: Node3D=entry.get(key)
  if is_instance_valid(effect):effect.queue_free()
  entry.erase(key)
