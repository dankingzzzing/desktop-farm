extends RefCounted
## Original cool-neutral bench illuminator beside the existing brass loupe.
## It lights the exposed mineral only on request; it does not disclose a
## stone's contents, simulate transillumination, or grade any game material.
const Craft = preload("res://scripts/mesh_craft.gd")
const SOCKET := Vector3(1.39,1.32,.43)
const FACE := Vector3(.98,1.08,.265)

static func install(station:Node3D) -> SpotLight3D:
 var frame := Node3D.new()
 frame.name = "RakingLampFixture"
 station.add_child(frame)
 var parts = Craft.new()
 var pin := Vector3(1.51,1.32,-.025)
 var elbow := Vector3(1.51,1.39,.36)
 var normal := (FACE-SOCKET).normalized()
 var tail := SOCKET-normal*.08
 parts.rod(pin,elbow,.012,"LampJoint",Color("a78d62"),-1.,8)
 parts.rod(elbow,tail,.012,"LampJoint",Color("a78d62"),-1.,8)
 parts.rod(tail,SOCKET,.025,"LampHood",Color("4b5357"),.052,12)
 parts.rod(SOCKET+.001*normal,SOCKET+.003*normal,.042,"PorcelainEmitter",Color("e0ddce"),-1.,12)
 parts.mount(frame)
 var key := SpotLight3D.new()
 key.name = "InspectionSideLight"
 key.position = SOCKET+normal*.006
 key.basis = Basis.looking_at(normal,Vector3.UP)
 key.light_color = Color("fffaf4")
 key.light_energy = .45
 key.spot_range = .98
 key.spot_angle = 30.
 key.spot_angle_attenuation = .75
 key.shadow_enabled = false
 key.visible = false
 frame.add_child(key)
 return key
