extends RefCounted

# Listen to the planted feet, not WASD: sliding, idle animation, jumping and
# a hidden first-person body all use the same movement solver.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Wilds:=preload("res://scripts/wilds_terrain.gd")
const WET:=preload("res://assets/audio/wet_step.wav")
var voices: Array[AudioStreamPlayer]=[]
var samples: Dictionary={}
var _rng:=RandomNumberGenerator.new()
var _beat:=-1
var _airborne:=false
var _landing_hold:=0.
var _pond_boards:=Rect2()
var _lake_trail:=Wilds.harbor_route()

func setup(music: AudioStreamPlayer) -> void:
	_rng.seed=61308
	for foot in 2:
		var voice:=AudioStreamPlayer.new()
		voice.name="FarmerStep%d"%foot
		music.add_child(voice)
		voices.append(voice)
	# Read the built boards, not a second manually positioned rectangle.
	var boards:=music.get_parent().world.get_node_or_null("PondDeckPlanks") as MeshInstance3D
	if boards:
		var bounds:=boards.global_transform*boards.get_aabb()
		_pond_boards=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
	for kind in ["grass","dirt","timber","stone","brick"]:
		samples[kind]=[music._wav(_sound(kind,music.RATE)),music._wav(_sound(kind,music.RATE))]
	samples["wet"]=[WET,WET]

func stop() -> void:
	for voice in voices:
		if voice.has_stream_playback():voice.stop()

func surface(game: Node3D,point: Vector3) -> String:
	var p:=Vector2(point.x,point.z)
	var world: Node3D=game.world
	if _pond_boards.has_point(p) or world.lake_harbor.deck_height(p)>-INF:return "timber"
	var terrain: float=world.walk_height_at(p.x,p.y)
	if Farm.construction.built("kitchen") and world.kitchen.walk_height(p,terrain)!=terrain:return "timber"
	if Layout.FORGE_FLOOR_BOUNDS.has_point(p) and world.forge_workshop.floor_at(p,terrain)>terrain:
		var z: float=world.forge_workshop.to_local(point).z
		return "timber" if z>=world.forge_workshop.PORCH_JOIN and z<=Layout.FORGE_DECK.end.y else "stone"
	# Resurfacing a yard changes the very next step. A deck or a raised
	# support should never splash in water underneath it.
	var paving: String=Farm.yard.cells.get(Farm.yard.cell(p),"")
	if not paving.is_empty():return paving
	if point.y<=terrain+.06 and game.weather_fx.is_puddle(point):return "wet"
	return "dirt" if _trail(world,p) else "grass"

func _trail(world: Node3D,p: Vector2) -> bool:
	if p.x>15.65:
		for strip: Rect2 in Layout.FIELD_PATHS:
			if strip.has_point(p):return true
	if p.x< -8.5:
		for route in [Layout.PASTURE_SPINE]+Layout.PASTURE_WALKS+Layout.OUTPOST_PATHS:
			for i in route.size()-1:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p,route[i],route[i+1]))<(.725 if route==Layout.PASTURE_SPINE else .55):return true
	if p.y<-6. and Wilds.harbor_route_distance(p,_lake_trail)<.36:return true
	# The grass mask is authored before relocating the garden lanes.
	var local: Vector2=p-world.buildings.horizontal("farm")
	if Layout.FARM_RECT.has_point(local):p=local
	elif Layout.FARM_RECT.has_point(p):return false
	return world._path_mask.has(Vector2i(floori(p.x/.16),floori(p.y/.16)))

func tick(game: Node3D,delta: float,away: bool) -> void:
	var field: Node3D=game.field_control
	if (away or not field.active or game.desktop_mode or Farm.paused or game.decorating.active
		or field.riding.busy() or game.world.lake_harbor.field==field
		or game.fishing.stage!=game.fishing.Stage.IDLE or game.hud.modal_open()):
		_beat=-1
		_airborne=false
		_landing_hold=0.
		stop()
		return
	# FieldControl caps ground travel below a half-stride even at low FPS.
	var foot:=int(field.avatar.phase>=.5)
	var strike:=_beat!=-1 and _beat!=foot
	_beat=foot
	var landing: bool=_airborne and not field.airborne
	_airborne=field.airborne
	_landing_hold=maxf(0.,_landing_hold-delta)
	if _airborne or (not landing and (not strike or _landing_hold>0.)):return
	if landing:_landing_hold=.085
	var point: Vector3=field.position if landing else field.avatar.feet[foot]
	if not point.is_finite():return
	var kind:=surface(game,point)
	if kind=="wet":game.weather_fx.emit_splash(game.world.ground_position(Vector2(point.x,point.z)))
	if Farm.muted:return
	# Road IDs are gameplay/material keys, not necessarily distinct audio banks.
	# Reuse the existing stone samples for the two added stone paving variants;
	# an unexpected future/transient ID must not interrupt the movement tick.
	var family: String="stone" if kind in ["bluestone","cobble"] else kind
	var bank: Array=samples.get(family,samples.get("dirt",[]))
	if bank.is_empty() or foot>=voices.size():return
	var voice:=voices[foot]
	voice.stream=bank[_rng.randi_range(0,bank.size()-1)]
	var weight:=smoothstep(.15,4.2,field.avatar.stride_speed)
	var accent:=2.5 if landing else lerpf(-4.,0.,weight)-foot*1.3
	voice.volume_db=(-21. if field.first_person.active else -24.)+accent+_rng.randf_range(-1.,.5)
	voice.pitch_scale=(.84 if landing else 1.)*_rng.randf_range(.94,1.06)
	voice.play()

# Two short, original mono samples per dry surface. A soft heel, followed
# by leaf friction, gravel grains, or a damped resonance. No per-step DSP.
func _sound(kind: String,rate: int) -> PackedFloat32Array:
	var out:=PackedFloat32Array()
	out.resize(roundi(.116*rate))
	var low:=0.
	var mid:=0.
	var pitch:=_rng.randf_range(.94,1.06)
	var scuff:=_rng.randf_range(.032,.049)
	for i in out.size():
		var t:=float(i)/rate
		var n:=_rng.randf_range(-1.,1.)
		low=lerpf(low,n,.055)
		mid=lerpf(mid,n,.43)
		var rustle:=mid-low
		var impact:=smoothstep(0.,.004,t)*exp(-t*46.)
		var brush:=smoothstep(.012,scuff,t)*(1.-smoothstep(scuff,.112,t))
		var heel:=.21*sin(TAU*112.*pitch*t*(1.-t*2.2))+.38*low
		var value:=heel*impact
		match kind:
			"grass":value+=rustle*(.39*impact+.17*brush)
			"dirt":value+=rustle*(.42*impact+.23*brush*pow(sin(261.*t*pitch),4.))+.21*brush*low
			"timber":value+=impact*(.22*rustle+.23*sin(TAU*215.*pitch*t)+.11*sin(TAU*392.*pitch*t))
			"stone":value+=impact*(.46*rustle+.27*sin(TAU*455.*pitch*t)*exp(-56.*t))
			"brick":value+=impact*(.31*rustle+.25*sin(TAU*304.*pitch*t)*exp(-30.*t))+.12*brush*rustle
		out[i]=value*(1.-smoothstep(.090,.115,t))
	return out
