extends RefCounted

static func apply(avatar: Node3D, step: int, heavy: bool, charging: bool, progress: float) -> void:
	if not charging and not heavy and step == 0:
		return
	var weight := sin(clampf(progress,0,1)*PI)
	if charging:
		var gather := smoothstep(0.0,.62,progress)
		avatar.arms[1].rotation += Vector3(-1.05,-.62,-.46)*gather
		avatar.arms[0].rotation += Vector3(-.58,.27,.20)*gather
		avatar.elbows[1].rotation.x -= .72*gather
		return
	var sweep := smoothstep(.25,.70,progress)
	if heavy:
		avatar.arms[1].rotation += Vector3(-1.0,lerpf(-.95,.98,sweep),-.68)*weight
		avatar.arms[0].rotation += Vector3(-.48,-.22,.62)*weight
		avatar.elbows[1].rotation.x -= .38*weight
		return
	var handed := -1.0 if step == 2 else 1.0
	avatar.arms[1].rotation += Vector3(-.86,handed*lerpf(-1.12,1.08,sweep),-.45)*weight
	avatar.elbows[1].rotation.x -= .44*weight
	if step == 3:
		avatar.arms[1].rotation.x -= .67*weight
		avatar.arms[0].rotation.x -= .4*weight
