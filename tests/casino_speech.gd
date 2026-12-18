extends SceneTree
## These checks use the same synthesized WAV and AudioStreamPlayer as the visit.
const Speech := preload("res://scripts/casino_speech.gd")
var _checks := 0
var _failures := 0

class FocusFixture extends Speech:
	var focused := true
	func _window_is_focused() -> bool:
		return focused

func _initialize() -> void:
	print("CASINO_SPEECH_PID ",OS.get_process_id())
	call_deferred("_run")

func _check(value: bool, msg: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		push_error(msg)

func _run() -> void:
	_check("--test" in OS.get_cmdline_user_args(), "run with a disposable farm")
	var farm := root.get_node_or_null("Farm")
	if farm == null or _failures != 0:
		quit(2)
		return
	var seen := {}
	for role: String in Speech.ROLES:
		for stern: bool in [false, true]:
			var clip := Speech._make_voice(role, stern)
			var data := clip.data
			var stamp := data.hex_encode().sha256_text()
			_check(not seen.has(stamp), "unique nonword phrase for "+role+" / "+str(stern))
			seen[stamp] = true
			var peak := 0
			for i in range(0, data.size(), 2):
				peak = maxi(peak, absi(data.decode_s16(i)))
			var seconds := .355 if stern else .520
			_check(data.size()==roundi(Speech.RATE*seconds)*2 and clip.mix_rate==Speech.RATE and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,
				"bounded, nonlooping phrase for "+role)
			_check(peak >= 2500 and peak <= 20000 and data.decode_s16(0)==0 and data.decode_s16(data.size()-2)==0, "soft peak and smooth silent edges for "+role)
	_check(Speech._make_voice("unknown",false).data==Speech._make_voice("another unknown",false).data,"bounded fallback for arbitrary unknown identifiers")

	var speech := FocusFixture.new()
	root.add_child(speech)
	var prior := bool(farm.get("muted"))
	farm.set("muted",true)
	_check(not speech.play_voice("cashier") and not speech._voice.playing,"farm mute suppresses voice before synthesis")
	farm.set("muted",false)
	_check(speech.play_voice("cashier") and speech._voice.playing and speech._voice.volume_db == Speech.VOICE_DB,"explicit conversation starts one quiet voice")
	var greeting := speech._voice.stream
	_check(not speech.play_voice("mechanic") and speech._voice.stream == greeting,"repeat cannot layer or restart voice")
	farm.set("muted",true)
	await process_frame
	await process_frame
	_check(not speech._voice.playing and not speech.is_processing(),"mute stops a voice already begun")
	farm.set("muted",false)
	_check(not speech._voice.playing,"unmute does not replay old voice")
	_check(speech.play_voice("cashier",true) and speech._voice.stream != greeting,"firm cue plays different, shorter audio")
	speech.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(not speech._voice.playing and not speech.is_processing(),"window focus loss immediately stops voice")
	speech.focused=false
	_check(not speech.play_voice("mechanic"),"window out of focus cannot begin a voice")
	speech.focused=true
	_check(speech.play_voice("tea_server"),"focus restoration permits a new request")
	paused=true
	await process_frame
	await process_frame
	_check(not speech._voice.playing and not speech.play_voice("curator"),"pause stops, and still denies new voice")
	paused=false
	_check(not speech._voice.playing,"resume has no old audio")
	_check(speech.play_voice("cashier") and speech._voice.stream == greeting,"cached phrase reused")
	root.remove_child(speech)
	_check(not speech._voice.playing and not speech.is_processing(),"removing conversation scene cancels all voice immediately")
	speech.free()
	farm.set("muted",prior)
	var until := Time.get_ticks_msec()+120
	while Time.get_ticks_msec()<until:
		await process_frame
	print("CASINO_SPEECH ",_checks-_failures,"/",_checks)
	quit(0 if _failures==0 else 1)
