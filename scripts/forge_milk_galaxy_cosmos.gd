extends RefCounted
## Milk becoming a galaxy: the slipstream climbs in local +Y, but the embedded
## galaxy turns about its own centre. No motion rotates the whole weapon.
class CosmosClock extends Node3D:
	var elapsed: float = 0.0
	var skies: Array[ShaderMaterial] = []
	var silks: Array[ShaderMaterial] = []
	func set_time(t: float) -> void:
		elapsed = t
		for sky in skies:
			sky.set_shader_parameter("galaxy_phase", fmod(t * .44, TAU))
		for silk in silks:
			silk.set_shader_parameter("flow_phase", fmod(t * 2.2, TAU))
	func _process(delta: float) -> void:
		set_time(elapsed + delta)

class Batch:
	var pts := PackedVector3Array()
	var norm := PackedVector3Array()
	var cols := PackedColorArray()
	var uv := PackedVector2Array()
	func tri(a:Vector3,b:Vector3,c:Vector3, ca:Color,cb:Color,cc:Color, ua:Vector2,ub:Vector2,uc:Vector2) -> void:
		var n := (c-a).cross(b-a).normalized()
		for v:Vector3 in [a,b,c]: pts.append(v)
		for k in 3: norm.append(n)
		for v:Color in [ca,cb,cc]: cols.append(v)
		for v:Vector2 in [ua,ub,uc]: uv.append(v)
	func attach(p:Node3D,label:String,m:Material) -> MeshInstance3D:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		arr[Mesh.ARRAY_NORMAL] = norm
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uv
		var msh := ArrayMesh.new()
		msh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		msh.surface_set_material(0,m)
		var inst := MeshInstance3D.new()
		inst.name = label
		inst.mesh = msh
		p.add_child(inst)
		return inst

const SKY_CODE := """
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float galaxy_phase = 0.0;
uniform float endgame = 0.0;
varying vec3 local_p;
void vertex(){ local_p=VERTEX; }
float hash21(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
vec3 linear_paint(vec3 p){
  if(OUTPUT_IS_SRGB){return p;}
  return mix(p/12.92,pow((p+.055)/1.055,vec3(2.4)),step(vec3(.04045),p));
}
void fragment(){
  vec2 p=local_p.xy;
  vec2 g=(p-vec2(0.,mix(.395,.420,endgame)))/vec2(mix(.218,.24,endgame),mix(.199,.222,endgame));
  float r=length(g);
  float phi=atan(g.y,g.x);
  float spiral=phi-galaxy_phase-6.1*r-1.10*sqrt(r);
  float sw=sin(2.0*spiral+.36*sin(spiral-1.8*r));
  float sr=clamp(.5+.5*sw,0.,1.);
  float env=exp(-1.54*r*r);
  float filaments=pow(sr,5.4)*env;
  float disc=(.30+ .70*sr)*env;
  float form=.49+.24*cos(UV.x*6.283185-1.1)+.15*sin(p.y*12.0-2.0*p.x)+.09*sin(UV.y*55.0+UV.x*7.0);
  vec3 outer=mix(vec3(.20,.068,.42),vec3(.045,.087,.27),endgame);
  vec3 lit=mix(vec3(.59,.24,.76),vec3(.19,.28,.68),endgame);
  vec3 base=mix(outer,lit,smoothstep(.08,.96,form));
  float clouds=.5+.5*sin(15.*p.y-11.*p.x+1.8*sin(p.y*8.6+UV.x*5.4));
  base=mix(base,mix(vec3(.64,.15,.77),vec3(.17,.26,.80),endgame),.25*clouds);
  base=mix(base,mix(vec3(.95,.41,.86),vec3(.98,.59,.56),endgame),.82*disc);
  base=mix(base,mix(vec3(1.,.77,.91),vec3(1.,.84,.38),endgame),.97*filaments);
  float smaller=pow(.5+.5*cos(3.*spiral-1.2),17.)*exp(-3.0*r);
  base=mix(base,vec3(1.,.92,.68),clamp(smaller+exp(-6.7*r*r)*.45,0.,1.));
  base=mix(base,vec3(1.,.977,.799),exp(-29.*r*r));
  vec2 grid=vec2(p.x+local_p.z*.6,p.y)*62.;
  vec2 id=floor(grid); vec2 pin=.50+.66*(vec2(hash21(id+.18),hash21(id+4.72))-.5);
  float seed=hash21(id+10.41);
  float dotlight=(1.-smoothstep(.012,.115+.073*seed,length(fract(grid)-pin)))*step(.62,seed);
  base=mix(base,vec3(.99,.92,.83),dotlight*(.54+.27*seed)*(1.-exp(-8.*r*r)));
  ALBEDO=linear_paint(clamp(base,vec3(0.),vec3(1.)));
}
"""
const SILK_CODE := """
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float flow_phase=0.0;
uniform vec4 shadow_color:source_color = vec4(.61,.34,.44,1.);
uniform vec4 crest_color:source_color = vec4(1.,.94,.78,1.);
void fragment(){
 float across=UV.x;
 float strand=sin(UV.y*22.0-flow_phase+across*3.1);
 float ink=.17+.64*sin(3.1415926*across)+.10*strand;
 float rim=1.-smoothstep(.008,.09,abs(across-.20-.045*strand));
 vec3 c=mix(shadow_color.rgb,crest_color.rgb,clamp(ink+.18*rim,0.,1.));
 ALBEDO=c;
}
"""

static func _shader(src:String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = src
	var m := ShaderMaterial.new()
	m.shader = s
	return m

static func _paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _shape(t:float, final:bool) -> Vector3:
	# Rounded whirlpool belly, abruptly changing waist, draught-like taper.
	var width := .002 + .23 * pow(maxf(sin(PI*pow(t,.73)),0.),.72) * (1.-.69*t)
	width += .032 * exp(-pow((t-.27)/.145,2.))
	var x := .038*sin(t*TAU*1.50-.55)*sin(PI*t)
	if not final:
		x += .037*sin(t*TAU*1.82+1.2)*sin(PI*t)
		width *= 1.-.22*exp(-pow((t-.52)/.09,2.))
	return Vector3(x, width, width*(.48 if final else .50))

static func _skin(t:float, a:float, final:bool, pad:float=0.0) -> Vector3:
	var sc := _shape(t,final)
	var facets := 1.0+.038*cos(3.*a-6.6*t)+.018*cos(5.*a+7.4*t)
	var height := 1.465 if final else 1.354
	var heel := .047*(1.0-smoothstep(0.,.083,t))
	return Vector3(sc.x+cos(a)*(sc.y*facets+pad+heel),.008+t*(height+.018),sin(a)*(sc.z*facets+pad+.72*heel))

static func _hull(p:Node3D, final:bool, mat:ShaderMaterial) -> void:
	var b := Batch.new()
	var n := 18
	var rows := 31
	for i in rows:
		var t := float(i)/rows
		var v := float(i+1)/rows
		for j in n:
			var l := float(j)/n
			var h := float(j+1)/n
			var a := _skin(t,l*TAU,final)
			var c := _skin(t,h*TAU,final)
			var d := _skin(v,h*TAU,final)
			var e := _skin(v,l*TAU,final)
			var white := Color.WHITE
			b.tri(a,c,d,white,white,white,Vector2(l,t),Vector2(h,t),Vector2(h,v))
			b.tri(a,d,e,white,white,white,Vector2(l,t),Vector2(h,v),Vector2(l,v))
	b.attach(p,"PointedFlowingGalaxyShell",mat)
static func _silk_p(u:float,k:float,final:bool,kind:int) -> Vector3:
	# Broad, ridged bands are full 3D. The leading milk strand tapers into
	# the tip; a shorter purple current circles the base and dies out earlier.
	var astart := -1.53 if final else -1.54
	var t := lerpf(.016, .992, u)
	var a := astart + u*TAU*(1.28 if final else 1.41)
	var spread := (.36 if final else .30)*pow(sin(PI*u),.62)
	if kind==1:
		t = lerpf(.02,.815,u)
		a = 3.77 + u*TAU*1.17
		spread = .16*pow(sin(PI*u),.58)
	var offset := .003+.010*sin(PI*k)*pow(sin(PI*u),.6)
	return _skin(t,a+(k-.5)*spread*2.5,final,offset)

static func _silk(p:Node3D, final:bool, kind:int, mat:ShaderMaterial) -> void:
	var b := Batch.new()
	var bands := 5
	for i in 83:
		var u := float(i)/83.
		var v := float(i+1)/83.
		for j in bands:
			var a := float(j)/bands
			var e := float(j+1)/bands
			var p1 := _silk_p(u,a,final,kind)
			var p2 := _silk_p(u,e,final,kind)
			var p3 := _silk_p(v,e,final,kind)
			var p4 := _silk_p(v,a,final,kind)
			b.tri(p1,p2,p3,Color.WHITE,Color.WHITE,Color.WHITE,Vector2(a,u),Vector2(e,u),Vector2(e,v))
			b.tri(p1,p3,p4,Color.WHITE,Color.WHITE,Color.WHITE,Vector2(a,u),Vector2(e,v),Vector2(a,v))
	var label := "AscendingCreamStream" if kind==0 else "RefractedAuroraWisps"
	b.attach(p,label,mat)

static func _star(b:Batch,p:Vector3,r:float,angle:float,light:bool) -> void:
	var ring := PackedVector3Array()
	for j in 8:
		var a := angle+PI*.5+j*TAU/8.
		var v := Vector2(cos(a),sin(a))*(r if j%2==0 else r*.22)
		v.x*=.69
		ring.append(p+Vector3(v.x,v.y,0))
	for j in 8:
		var k := (j+1)%8
		var c := Color("fff0a6") if j%2==0 else Color("d9892d")
		if light: c=Color("fff0da") if j%2==0 else Color("d0a4f1")
		var midpoint := p+Vector3(0,0,.15*r)
		b.tri(midpoint,ring[k],ring[j],Color("fff6bd"),c,c,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
		b.tri(p-Vector3(0,0,.13*r),ring[j],ring[k],c,c,c,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)

static func _tendril(b:Batch, base:Vector3, bend:Vector3, end:Vector3, rad:float, purple:bool,cream:bool=false) -> void:
	var sides := 6
	var rows := 10
	var points := PackedVector3Array()
	for i in rows+1:
		var t := float(i)/rows
		var mid := (1.-t)*(1.-t)*base+2.*(1.-t)*t*bend+t*t*end
		var tanv := ((bend-base)*(1.-t)+(end-bend)*t).normalized()
		var right := Vector3.FORWARD.cross(tanv).normalized()
		var back := tanv.cross(right).normalized()
		var rr := rad*pow(1.-t,.75)*(.84+.42*sin(t*PI))
		if cream: rr = rad * sqrt(maxf(1.-t,0.)) * (.79+.32*sin(PI*t)+.20*exp(-pow((t-.80)/.17,2.)))
		for j in sides:
			var a := TAU*j/sides
			points.append(mid+right*cos(a)*rr+back*sin(a)*rr*.73)
	for i in rows:
		var rt := float(i)/rows
		for j in sides:
			var k := (j+1)%sides
			var tone := clampf(.39+.38*sin(j*TAU/sides+.9)+.16*rt,.0,1.)
			var col := Color("703abb").lerp(Color("df85f1"),tone) if purple else Color("30479a").lerp(Color("a2b6f3"),tone)
			if cream: col = Color("d9bda2").lerp(Color("fff2d8"),tone)
			var v1 := points[i*sides+j]
			var v2 := points[i*sides+k]
			var v3 := points[(i+1)*sides+k]
			var v4 := points[(i+1)*sides+j]
			b.tri(v1,v2,v3,col,col,col,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
			b.tri(v1,v3,v4,col,col,col,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)

static func _well(p:Node3D,last:bool) -> void:
	# A low liquid crown is welded into the bottom stalk and sits inside the
	# gold guard. A closed skirt joins the individual splash arms in depth.
	var batch := Batch.new()
	var rz := .044
	var n := 13
	var rings := [Vector2(.040,.010),Vector2(.061,.029),Vector2(.079,.061),Vector2(.083,.089),Vector2(.055,.121)]
	for i in rings.size()-1:
		var l:Vector2 = rings[i]
		var u:Vector2 = rings[i+1]
		for j in n:
			var a := j*TAU/n
			var b := (j+1)*TAU/n
			var st := .005*sin(3.*a)+.003*sin(5.*a)
			var en := .005*sin(3.*b)+.003*sin(5.*b)
			var v1 := Vector3(l.x*cos(a),l.y+st,rz*sin(a))
			var v2 := Vector3(l.x*cos(b),l.y+en,rz*sin(b))
			var v3 := Vector3(u.x*cos(b),u.y+en,rz*.92*sin(b))
			var v4 := Vector3(u.x*cos(a),u.y+st,rz*.92*sin(a))
			var shade := clampf(.55+.32*cos(a-1.8),0.,1.)
			var low := Color("ddc8aa").lerp(Color("fff3db"),shade)
			var high := low.lerp(Color("f0d5d3") if not last else Color("e6dcff"),float(i)*.15)
			batch.tri(v1,v2,v3,low,low,high,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
			batch.tri(v1,v3,v4,low,high,high,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
	_tendril(batch,Vector3(-.035,.030,.031),Vector3(-.113,.168,.055),Vector3(-.191,.089,.038),.041, false, true)
	_tendril(batch,Vector3(.039,.028,.034),Vector3(.136,.126,.050),Vector3(.171,.109,.022),.037, false, true)
	_tendril(batch,Vector3(-.025,.041,-.027),Vector3(-.089,.138,-.082),Vector3(-.129,.148,-.071),.029, false, true)
	_tendril(batch,Vector3(.039,.029,-.025),Vector3(.106,.100,-.055),Vector3(.159,.093,-.040),.033, false, true)
	batch.attach(p,"MilkCrownSeatedInsideGoldGuard",_paint())

static func _accents(p:Node3D, last:bool) -> void:
	var decor := Batch.new()
	# All tongues grow out of a specific surface point, never sit as decals.
	for k in (4 if last else 7):
		var sgn := -1. if k%2==0 else 1.
		var t := .12+.078*k
		var edge := _skin(t, PI if sgn<0. else 0.,last,-.024)
		var reach := .052+.020*sin(k*1.93)
		if last: reach *= .57
		_tendril(decor,edge,edge+Vector3(sgn*(reach+.025),.064,.007*sin(k)),edge+Vector3(sgn*reach,.114+.025*cos(k*1.64),.018*cos(k)),.025 if last else .034,not last)
	var refs := [Vector3(.150,.79,.102),Vector3(-.201,.39,.067),Vector3(.034,1.122,.061),Vector3(.078,.159,.086)]
	if not last: refs.append(Vector3(-.220,.659,.034))
	var sizes := [.053,.035,.043,.025,.059]
	for j in refs.size():
		var pt:Vector3 = refs[j]
		_star(decor,pt,sizes[j],-.10+.11*(j%3),j==3)
		pt.z=-pt.z
		_star(decor,pt,sizes[j]*.86,-.07,j==3)
	decor.attach(p,"DetachedGlintsAndFlameLips",_paint())

static func build(root:Node3D,level:int) -> void:
	if level != 27 and level != 30: return
	var last := level==30
	var clock := CosmosClock.new()
	clock.name = "GoldSpinningMilkGalaxy" if last else "VioletSpinningMilkGalaxy"
	root.add_child(clock)
	var sky := _shader(SKY_CODE)
	sky.set_shader_parameter("endgame",1.0 if last else 0.0)
	clock.skies.append(sky)
	_hull(clock,last,sky)
	for kind in 2:
		var m := _shader(SILK_CODE)
		if kind==0:
			m.set_shader_parameter("shadow_color",Color("dbc7b2") if last else Color("c67bba"))
			m.set_shader_parameter("crest_color",Color("fff4d8") if last else Color("ffe2e1"))
		else:
			m.set_shader_parameter("shadow_color",Color("37449c") if last else Color("7134a7"))
			m.set_shader_parameter("crest_color",Color("939cfa") if last else Color("dc85f0"))
		clock.silks.append(m)
		_silk(clock,last,kind,m)
	_accents(clock,last)
	_well(clock,last)
	clock.set_time(0.)

## For stills/photo mode the clock may be sampled deterministically.
static func animate(root:Node3D,time:float) -> void:
	if root is CosmosClock: (root as CosmosClock).set_time(time)
