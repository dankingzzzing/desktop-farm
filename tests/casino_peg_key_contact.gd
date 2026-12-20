extends SceneTree
## Headless, isolated and dry: exercises real physical control callbacks and
## a synthetic focused listener without clicking a wager or opening a window.
const Contact := preload("res://scripts/casino_peg_contact.gd")
const RoomSound := preload("res://scripts/casino_sound.gd")
const Cabinet := preload("res://scripts/casino_peg_controls.gd")

class Probe extends Contact:
	var focused := true
	func _window_focused() -> bool:return focused

var total := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		failed += 1
		push_error(label)

func _initialize() -> void:
	print("PEG_KEY_CONTACT_PID ", OS.get_process_id())
	call_deferred("_run")

func _run() -> void:
	var farm := root.get_node("Farm")
	if not farm.test_mode or farm.save_dir == OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--save-dir=")):
		push_error("Requires isolated --test --save-dir")
		quit(2)
		return
	var money: Vector2i = Vector2i(farm.coins,farm.casino_chips)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.audio_listener_enable_3d = true
	root.add_child(vp)
	var ear := Camera3D.new()
	vp.add_child(ear)
	ear.make_current()
	var cabinet := Cabinet.new()
	cabinet.build()
	vp.add_child(cabinet)
	var voice := Probe.new()
	cabinet.add_child(voice)
	cabinet._key_foley = voice
	ear.global_position = cabinet.control_target("left") + Vector3(0,.60,.8)
	farm.muted = false
	cabinet.set_state("",5,false)
	cabinet.set_focus("left")
	cabinet.press("xyz")
	check(voice.stream == null and not voice.playing,"idle, reticle and unrecognized control are silent")
	cabinet.press("left")
	var tick := voice.stream as AudioStreamWAV
	check(voice.playing and tick != null and tick.resource_name == "PegDetentContact", "genuine inlet gets short selector click")
	check(voice.global_position.is_equal_approx(cabinet.control_target("left")), "sound starts at physical left key")
	cabinet.press("right")
	check(voice.playing and voice.stream == tick and voice.global_position.is_equal_approx(cabinet.control_target("right")),"same material reused at different actual key")
	check(voice.max_polyphony == 1 and voice.max_distance == 3.0 and voice.volume_db <= -9. and cabinet.find_children("KeyContactFoley","",true,false).size() == 1,"one bounded quiet spatial channel for cabinet")
	cabinet.set_state("right",5,true)
	cabinet.press("launch")
	var latch := voice.stream as AudioStreamWAV
	check(voice.playing and latch != null and latch != tick and latch.resource_name == "PegPlungerContact","actual plunger stroke has distinct short cabinet sound")
	check(voice.global_position.is_equal_approx(cabinet.control_target("launch")), "spring source is at plunger, not board center or ears")
	var wave_ok := false
	if tick != null and latch != null:
		wave_ok = true
		for clip: AudioStreamWAV in [tick,latch]:
			var pcm := clip.data
			var peak := 0
			for j in range(0,pcm.size(),2):peak = maxi(peak,absi(pcm.decode_s16(j)))
			wave_ok = wave_ok and clip.get_length() < .07 and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED \
				and pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size()-2) == 0 and peak > 1600 and peak < 13000
		check(latch.data == Contact._contact_clip(true).data and tick.data == Contact._contact_clip(false).data,"repeat synthesis is deterministic, no random or outcome-dependent samples")
	check(wave_ok,"both clips have audible headroom, no clipping or chopped edges")
	farm.muted = true
	voice._process(.016)
	cabinet.press("middle")
	check(not voice.playing and not voice.is_processing() and voice.stream == latch,"mute cuts current stroke and discards fresh ones")
	farm.muted = false
	voice._process(.016)
	check(not voice.playing,"unmute never resumes old input")
	cabinet.press("left")
	voice.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not voice.playing and not voice.is_processing(),"focus out hard-stops active sound")
	voice.focused = false
	cabinet.press("launch")
	check(not voice.playing,"loss of focus denies new sound")
	voice.focused = true
	ear.global_position += Vector3(11,0,0)
	cabinet.press("launch")
	check(not voice.playing,"different room distance cannot hear stale contact")
	ear.global_position = cabinet.control_target("launch") + Vector3(0,.60,.8)
	vp.audio_listener_enable_3d = false
	cabinet.press("launch")
	check(not voice.playing,"disabled casino listener prevents sound")
	check(Vector2i(farm.coins,farm.casino_chips) == money,"no game or wallet action performed")
	if "--audio-proof" in OS.get_cmdline_user_args():await _capture_contacts(farm,vp,ear,cabinet,voice)
	vp.queue_free()
	for i in 4:await process_frame
	print("PEG_KEY_CONTACT ", total-failed, "/", total)
	quit(0 if failed==0 else 1)

# Optional original-level stereo capture. Only the cabinet is routed to this
# isolated temporary bus; no wallet, farm bus or user's output is recorded.
func _capture_contacts(farm: Node, vp: SubViewport, ear: Camera3D, cabinet: Node3D, voice: Probe) -> void:
	if DisplayServer.get_name() != "headless":
		check(false,"capture is intentionally restricted to isolated headless mode")
		return
	vp.audio_listener_enable_3d = true
	ear.global_position = cabinet.control_target("middle") + Vector3(0,.42,.90)
	ear.look_at(cabinet.control_target("middle"),Vector3.UP)
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"PegContactProof")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.
	AudioServer.add_bus_effect(bus,capture)
	voice.bus = &"PegContactProof"
	# Give the dummy audio device time to activate the bus and reach silence.
	await create_timer(.21).timeout
	capture.clear_buffer()
	var combined := PackedVector2Array()
	var peaks: Array[float] = []
	for action: String in ["", "left", "", "launch", ""]:
		if not action.is_empty():cabinet.press(action)
		await create_timer(.23).timeout
		var frames := capture.get_frames_available()
		var chunk := capture.get_buffer(frames) if frames > 0 else PackedVector2Array()
		var peak := 0.
		for frame in chunk:peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		peaks.append(peak)
		combined.append_array(chunk)
	var valid := peaks[0] < .0001 and peaks[1] > .00012 and peaks[2] < .0001 and peaks[3] > .00012 and peaks[4] < .0001
	# Reference the genuine occupied-floor bed at its shipping level. These
	# samples are not part of the dry proof, and no real room output is recorded.
	capture.clear_buffer()
	var reference := AudioStreamPlayer.new()
	reference.stream = RoomSound._make_bed(1)
	reference.volume_linear = RoomSound.BED_GAIN
	reference.bus = &"PegContactProof"
	vp.add_child(reference)
	reference.play(.20)
	await create_timer(1.20).timeout
	var bed_frames := capture.get_frames_available()
	var bed := capture.get_buffer(bed_frames) if bed_frames > 0 else PackedVector2Array()
	var bed_peak := 0.
	var energy := 0.
	for frame in bed:
		bed_peak = maxf(bed_peak,maxf(absf(frame.x),absf(frame.y)))
		energy += frame.length_squared()*.5
	var bed_rms := sqrt(energy/maxi(1,bed.size()))
	reference.stop()
	reference.queue_free()
	print("PEG_KEY_REFERENCE bed_rms=",bed_rms," bed_peak=",bed_peak," detent_peak_to_bed_rms_db=",linear_to_db(peaks[1]/maxf(.000001,bed_rms))," plunger_peak_to_bed_rms_db=",linear_to_db(peaks[3]/maxf(.000001,bed_rms)))
	check(bed_rms > .0001 and peaks[1] > bed_rms and peaks[3] > bed_rms and peaks[1] < 2.*bed_peak and peaks[3] < 2.*bed_peak,"both contacts clear the room-bed RMS without a loud accent")
	print("PEG_KEY_CAPTURE rate=",AudioServer.get_mix_rate()," peaks=",peaks," frames=",combined.size())
	check(valid,"dummy audio device captured separate dry selector and plunger, with silence between them")
	if valid:
		var pcm := PackedByteArray()
		pcm.resize(combined.size()*4)
		for i in combined.size():
			pcm.encode_s16(i*4,roundi(clampf(combined[i].x,-1.,1.)*32767.))
			pcm.encode_s16(i*4+2,roundi(clampf(combined[i].y,-1.,1.)*32767.))
		var proof := AudioStreamWAV.new()
		proof.format = AudioStreamWAV.FORMAT_16_BITS
		proof.stereo = true
		proof.mix_rate = roundi(AudioServer.get_mix_rate())
		proof.data = pcm
		var path: String = farm.save_dir.path_join("peg-detent-then-plunger.wav")
		check(proof.save_to_wav(path)==OK,"stored original-level stereo capture in fixture")
		print("PEG_KEY_SAMPLE ",path)
	voice.bus = &"Master"
	AudioServer.remove_bus(bus)
