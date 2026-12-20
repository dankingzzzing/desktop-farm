extends "res://tests/casino_staff_lift.gd"
## Through the real cashier buttons, physical lift buttons and guard, never a real player slot.
## Parent _run requires an explicitly empty, non-production --test --save-dir=.
var tracked_bubble: Node
var heights: Array[float]=[]
var visual_errors: Array[String]=[]

# Sample the true on-screen control from the first drawn frame of a new denial,
# not just the state after a size settle. An initially narrow wrapping Label
# can otherwise leave a mostly empty tall panel obscuring the doorman.
func sample_rendered_denial() -> void:
	if not is_instance_valid(tracked_bubble):return
	var paper:=tracked_bubble.get_node_or_null("Paper") as Control
	var text:=tracked_bubble.find_child("DialogueText",true,false) as Label
	var voice:=tracked_bubble.find_child("Speaker",true,false) as Label
	if not paper or not text or not voice or not paper.is_visible_in_tree() or text.text.is_empty():return
	var lines:=text.get_line_count()
	var line_h:=text.get_line_height()
	var wanted:=float(lines*line_h)+voice.get_line_height()+36.+maxi(0,lines-1)*2.
	var height:=paper.get_global_rect().size.y
	heights.append(height)
	if lines<1 or lines>3 or height>wanted+4. or height>root.get_visible_rect().size.y*.27:
		visual_errors.append("height=%.0f lines=%d max=%.0f"%( [height,lines,wanted] ))

func member_button(level:int) -> Button:
	return visit.screen.find_child("CasinoMembership%d"%level,true,false) as Button

func close_sheet() -> void:
	if visit.screen.is_open():
		visit.handle_input(key_down(KEY_ESCAPE))
		await settle()

func lobby_to_counter(from_entry:bool=false) -> bool:
	if from_entry:
		if not await leg(Vector2(0.,6.4)):return false
	else:
		if not await leg(Vector2(0.,12.)) or not await leg(Vector2(0.,6.4)):return false
	if not await leg(Vector2(-4.8,4.45)) or not await leg(Vector2(-8.74,2.86)):return false
	if not verify(visit._target()=="cashier","first-person capsule reaches the staffed front desk"):return false
	var clerk:Node3D=visit.set_piece.get_node("CasinoStaff/CrewCashier")
	look_at_crown(clerk)
	await invoke_world()
	return verify(member_button(2)!=null and member_button(3)!=null,"both tiers appear at the actual cashier")

func counter_to_lift() -> bool:
	await close_sheet()
	return await leg(Vector2(-4.8,4.45)) and await leg(Vector2(0.,6.4)) and await leg(Vector2(0.,12.)) and await leg(EYE_STOP)

func pocket(coins:int,chips:int,tier:int) -> bool:
	return farm.coins==coins and farm.casino_chips==chips and farm.casino_membership_tier==tier

func hit_key(level:int) -> bool:
	await close_sheet()
	if not await leg(EYE_STOP) or not await face(level):return false
	visit.set_physics_process(true)
	await invoke_world()
	for step in 8:await physics_frame
	visit.set_physics_process(false)
	return true

func frame_guard() -> void:
	var g:=visit.set_piece.get_node_or_null("CasinoGatekeeper/TalkAnchor") as Node3D
	if g!=null:visit.view.look_at(g.global_position-Vector3.UP*.30,Vector3.UP)

func guard_peak(blocks: bool, id: String) -> bool:
	frame_guard()
	var actor:=visit.set_piece.get_node_or_null("CasinoGatekeeper/BullfrogConcierge") as MeshInstance3D
	var active_channel:=0 if blocks else 1
	var want: StringName=&"BlockWithPaw" if blocks else &"SweepAside"
	if not verify(actor!=null and actor.mesh.get_blend_shape_name(active_channel)==want,"live gatekeeper has physical blend shape "+str(want)):return false
	var starting_floor:int=visit.floor_index
	var timer:=create_timer(.26)
	visit.set_physics_process(true)
	while actor.get_blend_shape_value(active_channel)<.94 and timer.time_left>0.:await physics_frame
	var weight:=actor.get_blend_shape_value(active_channel)
	var other:=actor.get_blend_shape_value(1-active_channel)
	if not verify(weight>=.94 and other<.05 and visit.floor_index==starting_floor,"%s plays in the world before transfer (weight %.2f/%.2f)"%[want,weight,other]):
		visit.set_physics_process(false)
		return false
	await record_frame(id,true)
	visit.set_physics_process(false)
	return true

func test_tour() -> bool:
	if DisplayServer.get_name()!="headless" and "--compact" in OS.get_cmdline_user_args():
		root.size=Vector2i(900,600)
		await settle()
	if not verify(farm.casino_membership_tier==1 and farm.set_casino_wallet(9_900,99),"ordinary new slot, one coin below basic membership"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not await leg(Vector2(0.,7.60)) or not await leg(Vector2(0.,1.28)):return false
	await invoke_world()
	if not await lobby_to_counter(true):return false
	if not verify(member_button(2).disabled and member_button(3).disabled,"cannot apply while below threshold"):return false
	await record_frame("counter_locked",true)
	await close_sheet()
	if not verify(farm.set_casino_wallet(9_900,100),"combined holdings now exactly qualify; no card issued automatically"):return false
	# Returning chips at the exit remains possible, but it is not a remote
	# enrollment point. Even issuing the same UI action cannot grant a card.
	if not await leg(Vector2(-10.70,3.85)) or not await leg(Vector2(-10.70,9.)) or not await leg(Vector2(-9.23,9.05)):return false
	if not verify(visit._target()=="exit","visits the actual exit exchange, not the counter"):return false
	await invoke_world()
	if not verify(visit.screen.is_open() and member_button(2)==null and member_button(3)==null,"exit exchange contains no enrollment controls"):return false
	visit.screen.action.emit("membership",2)
	if not verify(pocket(9_900,100,1),"membership action at exit rejects without modifying a qualified wallet"):return false
	await close_sheet()
	if not await leg(Vector2(-10.70,9.)) or not await leg(Vector2(-10.70,3.85)) or not await leg(Vector2(-8.74,2.86)):return false
	if not await counter_to_lift():return false
	var was:Vector3=visit.body.global_position
	tracked_bubble=visit.find_child("CasinoDialogueBubble",true,false)
	if DisplayServer.get_name()!="headless":RenderingServer.frame_post_draw.connect(sample_rendered_denial)
	if not verify(await hit_key(2) and visit.floor_index==1 and not visit.screen.is_open(),"real physical 2F button cannot bypass enrollment"):return false
	await settle()
	if not verify(pocket(9_900,100,1) and visit._pending_floor==0,"wealth without a card does not enable the button or change wallet"):return false
	var displacement:float=visit.body.global_position.distance_to(was)
	if not verify(displacement>.02 and displacement<.55,"grounded rejection gives a bounded physical retreat (%.2f m)"%displacement):return false
	var bubble:=visit.find_child("CasinoDialogueBubble",true,false)
	var line:=bubble.find_child("DialogueText",true,false) as Label if bubble else null
	if not verify(line!=null and not line.text.strip_edges().is_empty(),"rejection is explained by the speaking guard"):return false
	if not await guard_peak(true,"physical_guard_declines"):return false
	if DisplayServer.get_name()!="headless":
		RenderingServer.frame_post_draw.disconnect(sample_rendered_denial)
		print("CASINO_GUARD_DRAWN_BUBBLE ",heights.size()," measured frames, screen=",root.size," minH=",heights.min()," maxH=",heights.max()," anomalies=",visual_errors.slice(0,3))
		if not verify(heights.size()>=2 and visual_errors.is_empty(),"wrapped guard caption hugs text in every drawn frame without covering the actor"):return false
	if not verify(line.is_visible_in_tree() and (DisplayServer.get_name()=="headless" or line.get_global_rect().intersects(root.get_visible_rect())),"speaking guard text is visible in the actual visitor viewport"):return false
	if not verify(await leg(EYE_STOP) and await open_bank() and button(2).disabled,"disabled accessible picker explains missing card; it cannot bypass guard"):return false
	await close_sheet()
	if not await lobby_to_counter():return false
	if not verify(not member_button(2).disabled and member_button(3).disabled,"exact 10,000 in coins plus redeemable chips unlocks only the lower card"):return false
	if not verify(await mouse_on(member_button(2)) and pocket(9_900,100,2),"explicit counter application earns card with no fee or wager"):return false
	if not verify(farm.load_game(false) and pocket(9_900,100,2),"reloading keeps applied membership and both balances"):return false
	var card_line:=visit.screen.find_child("CasinoCounterDialogue",true,false) as Control
	var member:=member_button(2)
	if not verify(card_line!=null and card_line.is_visible_in_tree() and member!=null and not card_line.get_global_rect().intersects(member.get_global_rect()) and not line.is_visible_in_tree(),"cashier speech uses a unique non-overlapping inline callout, not a bubble covering the form"):return false
	await record_frame("counter_card",true)
	await create_timer(5.2).timeout
	if not verify(visit.screen.is_open() and visit.screen.find_child("CasinoCounterDialogue",true,false)==null and member_button(2)!=null and pocket(9_900,100,2),"cashier line times out cleanly while the original form and card remain available"):return false
	if not await counter_to_lift():return false
	if not verify(await hit_key(2) and visit.floor_index==1,"approved 2F ascent does not skip the guard gesture"):return false
	if not await guard_peak(false,"physical_guard_bows"):return false
	# Repeated key presses cannot restart the admission or start a second transfer.
	visit._press_lift_button(2)
	visit.handle_input(key_down(KEY_R))
	visit.handle_input(key_down(KEY_E))
	if not verify(not visit.screen.is_open() and visit._pending_floor==2,"E and receipt shortcut cannot open another panel during admission"):return false
	if not verify(visit._pending_floor==2 and await await_floor(2) and pocket(9_900,100,2),"qualified member arrives after greeting without charge"):return false
	if not verify(farm.set_casino_wallet(9_899,100),"one coin below the access threshold after arrival"):return false
	if not verify(await hit_key(1) and visit.floor_index==1 and pocket(9_899,100,2),"downward travel remains immediate even with low holdings"):return false
	if not verify(await hit_key(2) and visit.floor_index==1 and not visit.screen.is_open() and visit._pending_floor==0 and pocket(9_899,100,2),"owned card persists but cannot ascend without enough current assets"):return false
	await close_sheet()
	if not verify(farm.set_casino_wallet(99_990,9),"one coin below premium threshold"):return false
	if not await lobby_to_counter():return false
	if not verify(member_button(3).disabled,"99,999 cannot issue premium membership"):return false
	await close_sheet()
	if not verify(farm.set_casino_wallet(99_990,10),"exact 100,000 test budget"):return false
	await invoke_world()
	if not verify(member_button(3)!=null and not member_button(3).disabled and await mouse_on(member_button(3)) and pocket(99_990,10,3),"premium enrollment from the actual cashier with no spend"):return false
	if not await counter_to_lift():return false
	if not verify(await hit_key(3) and visit.floor_index==1 and await await_floor(3) and pocket(99_990,10,3),"exact boundary premium gate opens after its physical greeting"):return false
	if not verify(farm.set_casino_wallet(0,0) and await hit_key(2) and visit.floor_index==2 and pocket(0,0,3),"third-to-second-floor escape is free at zero assets"):return false
	if not verify(await hit_key(1) and visit.floor_index==1 and pocket(0,0,3),"second-to-first-floor escape is free at zero assets"):return false
	await record_frame("public_floor_return",true)
	return verify(visit.screen._history.is_empty() and farm.load_game(false) and pocket(0,0,3),"no phantom transactions; highest membership survives reload independent of wealth")
