class_name Creator
extends Node3D
## The Keeper (Creator) of the Magic for the story finale: an old toymaker and clockmaker, not a wizard.
## Long plum frock coat with swaying tails, gold brocade waistcoat, cravat with a ruby pin, a swinging pocket watch,
## white hair and a curled moustache, round spectacles, a top hat with a gear badge and holly, and a cane topped
## with a spinning clockwork star. His magic: golden gears orbiting him, a glowing clock face on the snow whose
## hands turn, and snow and sparks pouring from the cane. Faces +z.  talking = true moves the jaw, brows and hand.

var talking := false
var look_at_pos := Vector3.ZERO           # where the head turns to (world space); ZERO = straight ahead
var staff: Node3D                         # the cane (kept under the old name for the story)
var body: Node3D
var head: Node3D
var jaw: Node3D
var brows: Array = []
var arm_l: Node3D
var arm_r: Node3D
var star: Node3D
var star_gear: Node3D
var watch: Node3D
var tails: Array = []
var eyes: Array = []
var gears: Array = []
var clock: Node3D
var hand_h: Node3D
var hand_m: Node3D
var orbit: Node3D
var t := 0.0
var blink_t := 2.0
var key_light: OmniLight3D
var star_light: OmniLight3D

var M := {}

const ARM_R_REST := Vector3(-0.35, 0, 0.12)


func _mat(c: Color, rough := 0.7, metal := 0.0, emit := 0.0, rim := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if emit > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = emit
	if rim > 0.0: m.rim_enabled = true; m.rim = rim; m.rim_tint = 0.35
	return m


func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	mi.position = pos; mi.rotation = rot; mi.scale = sc; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _node(parent: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO) -> Node3D:
	var n := Node3D.new(); n.position = pos; n.rotation = rot; parent.add_child(n)
	return n


func _sph(r: float, seg := 16) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = seg; s.rings = maxi(4, seg / 2)
	return s


func _cyl(r_top: float, r_bot: float, h: float, seg := 16) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = r_top; c.bottom_radius = r_bot; c.height = h; c.radial_segments = seg; c.rings = 1
	return c


func _tor(ri: float, ro: float, seg := 24) -> TorusMesh:
	var t2 := TorusMesh.new(); t2.inner_radius = ri; t2.outer_radius = ro; t2.rings = seg; t2.ring_segments = 8
	return t2


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new(); b.size = Vector3(x, y, z)
	return b


func _gear(parent: Node3D, r: float, teeth: int, mat: Material, thick := 0.03) -> Node3D:
	## a flat cog in the node's XY plane (faces +z): rim, hub, spokes and teeth
	var g := Node3D.new(); parent.add_child(g)
	_mi(g, _tor(r * 0.72, r, 28), mat, Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(1, thick / (r * 0.28), 1))
	_mi(g, _cyl(r * 0.2, r * 0.2, thick * 1.4, 12), mat, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	for k in 4:
		_mi(g, _box(r * 1.5, r * 0.1, thick * 0.8), mat, Vector3.ZERO, Vector3(0, 0, k * PI / 4))
	for k in teeth:
		var a := k * TAU / teeth
		_mi(g, _box(r * 0.2, r * 0.24, thick), mat, Vector3(cos(a), sin(a), 0) * r * 1.05, Vector3(0, 0, a - PI / 2))
	return g


func _ready() -> void:
	M = {
		"coat": _mat(Color(0.2, 0.045, 0.14), 0.75, 0.0, 0.0, 0.35),
		"lining": _mat(Color(0.55, 0.38, 0.14), 0.45, 0.4),
		"vest": _mat(Color(0.85, 0.62, 0.2), 0.45, 0.5, 0.0, 0.2),
		"brocade": _mat(Color(0.55, 0.12, 0.1), 0.6),
		"pants": _mat(Color(0.13, 0.12, 0.16), 0.8),
		"shoe": _mat(Color(0.06, 0.05, 0.06), 0.3, 0.2),
		"linen": _mat(Color(0.96, 0.95, 0.92), 0.8, 0.0, 0.0, 0.2),
		"glove": _mat(Color(0.97, 0.96, 0.93), 0.7),
		"gold": _mat(Color(1.0, 0.76, 0.3), 0.25, 1.0, 0.25),
		"ruby": _mat(Color(0.9, 0.05, 0.12), 0.1, 0.0, 1.2),
		"skin": _mat(Color(0.95, 0.77, 0.66), 0.65, 0.0, 0.0, 0.25),
		"cheek": _mat(Color(0.95, 0.55, 0.55), 0.7),
		"lip": _mat(Color(0.7, 0.36, 0.36), 0.6),
		"mouth": _mat(Color(0.25, 0.06, 0.07), 0.9),
		"hair": _mat(Color(0.82, 0.82, 0.86), 0.9, 0.0, 0.0, 0.15),
		"eye": _mat(Color(0.98, 0.98, 1.0), 0.3),
		"iris": _mat(Color(0.2, 0.5, 0.8), 0.2, 0.0, 0.6),
		"pupil": _mat(Color(0.02, 0.02, 0.04), 0.2),
		"glass": _glow(Color(0.6, 0.8, 1.0, 0.18)),
		"hat": _mat(Color(0.12, 0.08, 0.14), 0.55, 0.0, 0.0, 0.3),
		"holly": _mat(Color(0.1, 0.45, 0.18), 0.5),
		"berry": _mat(Color(0.9, 0.08, 0.1), 0.3),
		"wood": _mat(Color(0.18, 0.09, 0.05), 0.35, 0.1),
		"crystal": _mat(Color(0.7, 0.9, 1.0), 0.1, 0.0, 3.0),
		"starm": _mat(Color(1.0, 0.85, 0.45), 0.3, 0.0, 2.6),
		"cog": _glow(Color(1.0, 0.75, 0.3, 0.55)),
		"cogb": _glow(Color(0.6, 0.85, 1.0, 0.45)),
		"rune": _glow(Color(1.0, 0.8, 0.4, 0.75)),
	}
	body = Node3D.new(); add_child(body)
	_legs(); _coat(); _vest(); _arms(); _head(); _hat(); _cane(); _fx()


# ---------------------------------------------------------------- build
var legs: Array = []                     # v41: hip pivots, so he can walk in
var walk_k := 0.0                        # 0 = standing, 1 = walking
var sack: Node3D


func _legs() -> void:
	for sx in [-1.0, 1.0]:
		var hip := _node(body, Vector3(0.13 * sx, 1.02, 0)); legs.append(hip)
		_mi(hip, _cyl(0.09, 0.075, 0.95, 12), M["pants"], Vector3(0, -0.47, 0))
		_mi(hip, _sph(0.1, 12), M["shoe"], Vector3(0, -0.96, 0.07), Vector3.ZERO, Vector3(0.9, 0.55, 1.7))
		_mi(hip, _box(0.08, 0.05, 0.02), M["gold"], Vector3(0, -0.92, 0.23))      # buckle


func carry_sack(on: bool) -> void:
	## v41: a big red sack of presents over his left shoulder (he brings the gifts himself)
	if on and sack == null:
		sack = _node(body, Vector3(-0.32, 1.55, -0.32), Vector3(0.35, 0, 0.25))
		var red := _mat(Color(0.72, 0.08, 0.1), 0.85)
		_mi(sack, _sph(0.5, 18), red, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.15, 0.95))
		_mi(sack, _cyl(0.12, 0.2, 0.22, 12), red, Vector3(0.05, 0.62, 0.05))
		_mi(sack, _tor(0.1, 0.15, 16), M["gold"], Vector3(0.05, 0.55, 0.05))
		for k in 3:                                          # presents peeking out of the top
			var b := _mi(sack, _box(0.2, 0.2, 0.2), _mat([Color(0.1, 0.5, 0.85), Color(0.15, 0.65, 0.35), Color(0.95, 0.75, 0.15)][k], 0.5), Vector3(-0.12 + k * 0.12, 0.78 + (k % 2) * 0.06, 0.02), Vector3(0.3 * k, 0.5 * k, 0.2))
			b.name = "peek%d" % k
	elif not on and sack != null:
		sack.queue_free(); sack = null


func _coat() -> void:
	# upper coat: slim chest, broad shoulders, open at the front
	_mi(body, _cyl(0.3, 0.27, 0.75, 20), M["coat"], Vector3(0, 1.68, -0.03), Vector3.ZERO, Vector3(1.0, 1, 0.82))
	_mi(body, _sph(0.33, 20), M["coat"], Vector3(0, 2.02, -0.03), Vector3.ZERO, Vector3(1.25, 0.42, 0.85))  # shoulders
	_mi(body, _cyl(0.29, 0.34, 0.25, 20), M["coat"], Vector3(0, 1.22, -0.03), Vector3.ZERO, Vector3(1.0, 1, 0.85))  # waist / hips
	for sx in [-1.0, 1.0]:                                      # lapels with gold edging
		_mi(body, _box(0.11, 0.5, 0.03), M["coat"], Vector3(0.12 * sx, 1.78, 0.21), Vector3(-0.12, 0, 0.32 * sx))
		_mi(body, _box(0.015, 0.5, 0.035), M["gold"], Vector3(0.07 * sx, 1.78, 0.225), Vector3(-0.12, 0, 0.32 * sx))
		_mi(body, _box(0.04, 0.95, 0.04), M["coat"], Vector3(0.24 * sx, 0.95, 0.12), Vector3(0.06, 0, -0.08 * sx))   # front skirt edges
		_mi(body, _box(0.012, 0.95, 0.045), M["gold"], Vector3(0.22 * sx, 0.95, 0.14), Vector3(0.06, 0, -0.08 * sx))
		for k in 3: _mi(body, _sph(0.025, 8), M["gold"], Vector3(0.21 * sx, 1.7 - k * 0.16, 0.23))
	# swaying tails: 7 panels round the sides and back, from the waist to the knees
	var n := 7
	for i in n:
		var a := lerpf(0.75, TAU - 0.75, float(i) / (n - 1)) + PI / 2       # 0 = +z front: skip around it
		var piv := _node(body, Vector3(cos(a) * 0.3, 1.18, sin(a) * 0.25), Vector3(0, -a + PI / 2, 0))
		var w := 0.27
		var wb := w * 1.35
		var ln := 0.95 if (i == 2 or i == 3 or i == 4) else 0.82        # longer at the back: tails
		var pm := ArrayMesh.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-w / 2, 0, 0), Vector3(w / 2, 0, 0), Vector3(wb / 2, -ln, 0), Vector3(-w / 2, 0, 0), Vector3(wb / 2, -ln, 0), Vector3(-wb / 2, -ln, 0)]:
			st.set_normal(Vector3(0, 0, 1)); st.add_vertex(v + Vector3(0, 0, 0.015))
		st.commit(pm)
		var pm2 := ArrayMesh.new(); var st2 := SurfaceTool.new(); st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(-w / 2, 0, 0), Vector3(wb / 2, -ln, 0), Vector3(w / 2, 0, 0), Vector3(-w / 2, 0, 0), Vector3(-wb / 2, -ln, 0), Vector3(wb / 2, -ln, 0)]:
			st2.set_normal(Vector3(0, 0, -1)); st2.add_vertex(v - Vector3(0, 0, 0.015))
		st2.commit(pm2)
		_mi(piv, pm, M["coat"]); _mi(piv, pm2, M["lining"])
		_mi(piv, _box(wb, 0.03, 0.04), M["gold"], Vector3(0, -ln, 0))       # gold hem
		if i == 3:                                                          # two buttons where the tails split
			for sx in [-1.0, 1.0]: _mi(piv, _sph(0.028, 8), M["gold"], Vector3(0.06 * sx, -0.04, 0.03))
		tails.append([piv, a])
	# stand-up collar behind the neck
	_mi(body, _cyl(0.17, 0.2, 0.18, 16), M["coat"], Vector3(0, 2.15, -0.06), Vector3(-0.25, 0, 0), Vector3(1.1, 1, 0.9))


func _vest() -> void:
	_mi(body, _cyl(0.24, 0.25, 0.62, 18), M["vest"], Vector3(0, 1.58, 0.02), Vector3.ZERO, Vector3(0.82, 1, 0.82))
	for k in 5:                                                 # brocade pattern + buttons down the front
		_mi(body, _sph(0.03, 8), M["brocade"], Vector3(0.1, 1.35 + k * 0.11, 0.2), Vector3.ZERO, Vector3(1, 1.5, 0.4))
		_mi(body, _sph(0.03, 8), M["brocade"], Vector3(-0.1, 1.35 + k * 0.11, 0.2), Vector3.ZERO, Vector3(1, 1.5, 0.4))
		if k < 4: _mi(body, _sph(0.02, 8), M["gold"], Vector3(0, 1.38 + k * 0.11, 0.215))
	# cravat with a ruby pin
	_mi(body, _sph(0.1, 12), M["linen"], Vector3(0, 1.98, 0.17), Vector3.ZERO, Vector3(1.1, 0.75, 0.6))
	for sx in [-1.0, 1.0]: _mi(body, _sph(0.07, 10), M["linen"], Vector3(0.025 * sx, 1.85, 0.2), Vector3(0, 0, 0.3 * sx), Vector3(0.75, 1.5, 0.45))
	_mi(body, _sph(0.022, 8), M["ruby"], Vector3(0, 1.97, 0.235))
	# pocket watch on a chain, swinging from the waistcoat
	for k in 7:
		var u := k / 6.0
		_mi(body, _sph(0.011, 6), M["gold"], Vector3(lerpf(0.0, 0.15, u), 1.42 - sin(u * PI) * 0.06, 0.205))
	watch = _node(body, Vector3(0.16, 1.4, 0.21))
	_mi(watch, _sph(0.006, 6), M["gold"])
	var face := _node(watch, Vector3(0, -0.09, 0.005))
	_mi(face, _cyl(0.055, 0.055, 0.02, 20), M["gold"], Vector3.ZERO, Vector3(PI / 2, 0, 0))
	_mi(face, _cyl(0.045, 0.045, 0.022, 20), M["linen"], Vector3(0, 0, 0.002), Vector3(PI / 2, 0, 0))
	_mi(face, _box(0.005, 0.035, 0.005), M["pupil"], Vector3(0, 0.014, 0.015))
	_mi(face, _box(0.025, 0.005, 0.005), M["pupil"], Vector3(0.01, 0, 0.015))
	_mi(face, _sph(0.012, 6), M["gold"], Vector3(0, 0.062, 0))
	for k in 6:
		var u2 := (k + 1) / 7.0
		_mi(watch, _sph(0.008, 6), M["gold"], Vector3(0, -0.035 * u2 * 1.0, 0))


func _arm(side: float) -> Node3D:
	var sh := _node(body, Vector3(0.39 * side, 1.98, -0.02))
	_mi(sh, _cyl(0.1, 0.12, 0.42, 12), M["coat"], Vector3(0, -0.21, 0))           # upper arm
	var el := _node(sh, Vector3(0, -0.42, 0)); el.name = "elbow"
	_mi(el, _sph(0.1, 10), M["coat"])
	_mi(el, _cyl(0.085, 0.1, 0.4, 12), M["coat"], Vector3(0, -0.2, 0))           # forearm
	_mi(el, _tor(0.08, 0.13, 16), M["lining"], Vector3(0, -0.38, 0))               # turned-back cuff
	for k in 4:                                                                   # lace ruffle
		var a := k * TAU / 4
		_mi(el, _sph(0.045, 8), M["linen"], Vector3(cos(a) * 0.06, -0.43, sin(a) * 0.06), Vector3.ZERO, Vector3(1, 0.6, 1))
	var hand := _node(el, Vector3(0, -0.5, 0.01)); hand.name = "hand"
	_mi(hand, _sph(0.065, 12), M["glove"], Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.15, 0.7))
	_mi(hand, _sph(0.03, 8), M["glove"], Vector3(-0.05 * side, 0.02, 0.04), Vector3.ZERO, Vector3(0.8, 1.6, 0.8))  # thumb
	return sh


func _arms() -> void:
	arm_r = _arm(1.0); arm_r.rotation = ARM_R_REST
	(arm_r.get_node("elbow") as Node3D).rotation.x = -0.55
	arm_l = _arm(-1.0); arm_l.rotation = Vector3(-0.15, 0, -0.1)
	(arm_l.get_node("elbow") as Node3D).rotation.x = -0.3


func _head() -> void:
	_mi(body, _cyl(0.075, 0.09, 0.2, 12), M["skin"], Vector3(0, 2.16, 0.0))         # neck
	head = _node(body, Vector3(0, 2.42, 0.02)); head.scale = Vector3.ONE * 1.1
	_mi(head, _sph(0.2, 22), M["skin"], Vector3.ZERO, Vector3.ZERO, Vector3(0.92, 1.12, 1))
	_mi(head, _sph(0.11, 14), M["skin"], Vector3(0, -0.1, 0.07), Vector3.ZERO, Vector3(1.2, 0.8, 1))    # cheeks / jowls
	# long, slightly hooked nose
	_mi(head, _cyl(0.025, 0.045, 0.14, 10), M["skin"], Vector3(0, 0.0, 0.2), Vector3(-1.2, 0, 0))
	_mi(head, _sph(0.042, 10), M["skin"], Vector3(0, -0.04, 0.26), Vector3.ZERO, Vector3(1, 0.9, 1.1))
	for sx in [-1.0, 1.0]:
		_mi(head, _sph(0.045, 10), M["cheek"], Vector3(0.11 * sx, -0.05, 0.15), Vector3.ZERO, Vector3(1, 0.7, 0.5))
		_mi(head, _sph(0.045, 10), M["skin"], Vector3(0.19 * sx, 0.0, 0.0), Vector3.ZERO, Vector3(0.5, 1.1, 0.8))     # ears
		var e := _node(head, Vector3(0.075 * sx, 0.06, 0.165)); eyes.append(e)
		_mi(e, _sph(0.034, 12), M["eye"], Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 0.6))
		_mi(e, _sph(0.02, 10), M["iris"], Vector3(0, 0, 0.017))
		_mi(e, _sph(0.01, 8), M["pupil"], Vector3(0, 0, 0.026))
		_mi(e, _sph(0.005, 6), M["eye"], Vector3(0.006, 0.007, 0.032))
		# round gold spectacles
		_mi(head, _tor(0.046, 0.054, 20), M["gold"], Vector3(0.075 * sx, 0.06, 0.205), Vector3(PI / 2, 0, 0))
		_mi(head, _cyl(0.047, 0.047, 0.004, 18), M["glass"], Vector3(0.075 * sx, 0.06, 0.205), Vector3(PI / 2, 0, 0))
		_mi(head, _box(0.005, 0.005, 0.2), M["gold"], Vector3(0.13 * sx, 0.065, 0.11), Vector3(0, -0.25 * sx, 0))   # temples
		# bushy brows that move when he speaks
		var b := _node(head, Vector3(0.08 * sx, 0.125, 0.18)); brows.append(b)
		for k in 3: _mi(b, _sph(0.028 - k * 0.003, 8), M["hair"], Vector3((-0.03 + k * 0.03) * sx, 0.005 * k * sx * 0.0 + 0.004 * k, 0), Vector3.ZERO, Vector3(1.3, 0.8, 0.8))
		# swept-back white hair puffs at the sides and the back (he is bald on top under the hat)
		for k in 3: _mi(head, _sph(0.07, 10), M["hair"], Vector3((0.17 - k * 0.01) * sx, 0.04 - k * 0.07, -0.05 - k * 0.03), Vector3.ZERO, Vector3(0.8, 1, 1.2))
		_mi(head, _sph(0.05, 10), M["hair"], Vector3(0.19 * sx, 0.07, -0.02), Vector3.ZERO, Vector3(0.6, 0.9, 0.9))
		# curled moustache: a puffy wing ending in a little curl
		_mi(head, _sph(0.045, 10), M["hair"], Vector3(0.045 * sx, -0.085, 0.215), Vector3(0, 0, 0.3 * sx), Vector3(1.4, 0.7, 0.8))
		_mi(head, _sph(0.034, 10), M["hair"], Vector3(0.11 * sx, -0.08, 0.19), Vector3(0, 0, -0.4 * sx), Vector3(1.3, 0.6, 0.7))
		_mi(head, _tor(0.012, 0.028, 12), M["hair"], Vector3(0.15 * sx, -0.055, 0.175), Vector3(0, PI / 2, 0))
	for k in 4: _mi(head, _sph(0.08, 10), M["hair"], Vector3(-0.09 + k * 0.06, -0.02, -0.17), Vector3.ZERO, Vector3(1, 1.2, 0.8))
	# jaw: dark mouth, lower lip and a neat pointed goatee
	jaw = _node(head, Vector3(0, -0.1, 0.12))
	_mi(head, _sph(0.045, 10), M["mouth"], Vector3(0, -0.12, 0.17), Vector3.ZERO, Vector3(1.2, 0.5, 0.5))
	_mi(jaw, _sph(0.04, 10), M["lip"], Vector3(0, -0.03, 0.065), Vector3.ZERO, Vector3(1.3, 0.45, 0.6))
	_mi(jaw, _sph(0.07, 12), M["skin"], Vector3(0, -0.07, 0.02), Vector3.ZERO, Vector3(1.1, 0.75, 0.9))
	_mi(jaw, _cyl(0.002, 0.04, 0.16, 10), M["hair"], Vector3(0, -0.16, 0.06), Vector3(PI + 0.25, 0, 0))


func _hat() -> void:
	var h := _node(head, Vector3(0, 0.19, -0.01), Vector3(-0.08, 0, 0.06))
	_mi(h, _cyl(0.3, 0.3, 0.02, 28), M["hat"], Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.9))       # brim
	_mi(h, _tor(0.28, 0.31, 28), M["hat"], Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 1.5, 0.9))   # curled brim edge
	_mi(h, _cyl(0.2, 0.18, 0.4, 24), M["hat"], Vector3(0, 0.21, 0))                                    # crown, a little flared
	_mi(h, _cyl(0.186, 0.186, 0.07, 24), M["lining"], Vector3(0, 0.06, 0))                             # gold band
	var g := _gear(h, 0.05, 8, M["gold"], 0.015); g.position = Vector3(0.0, 0.07, 0.19)               # gear badge
	g.name = "badge"
	for k in 3:                                                                                        # holly sprig
		_mi(h, _sph(0.04, 8), M["holly"], Vector3(0.12 + k * 0.03, 0.08 + k * 0.015, 0.14 - k * 0.03), Vector3(0, 0, 0.5 + k * 0.4), Vector3(1.6, 0.5, 0.3))
	for k in 3: _mi(h, _sph(0.018, 8), M["berry"], Vector3(0.1 + k * 0.02, 0.1, 0.16 - k * 0.02))


func _cane() -> void:
	staff = _node(arm_r.get_node("elbow/hand") as Node3D)
	staff.rotation = Vector3(0.9, 0, -0.12)                    # cancel the arm's pose: the cane stands upright
	_mi(staff, _cyl(0.022, 0.026, 2.0, 10), M["wood"], Vector3(0, -0.35, 0))
	_mi(staff, _cyl(0.026, 0.012, 0.06, 10), M["gold"], Vector3(0, -1.36, 0))                         # ferrule
	for k in 3: _mi(staff, _tor(0.022, 0.034, 14), M["gold"], Vector3(0, 0.5 + k * 0.05, 0))            # gold collar
	star = _node(staff, Vector3(0, 0.82, 0))
	star_gear = _gear(star, 0.13, 12, M["gold"], 0.025)
	var core := _node(star)
	for k in 5:                                                # a five-point crystal star inside the cog
		var sp := _node(core, Vector3.ZERO, Vector3(0, 0, k * TAU / 5))
		_mi(sp, _cyl(0.0, 0.035, 0.13, 6), M["starm"], Vector3(0, 0.065, 0))
	_mi(core, _sph(0.04, 10), M["crystal"])
	star_light = OmniLight3D.new(); star_light.light_color = Color(1.0, 0.85, 0.55); star_light.omni_range = 5.0; star_light.light_energy = 0.9
	star.add_child(star_light)
	# snow and gold sparks pour from the star
	for k in 2:
		var e := CPUParticles3D.new()
		var q := QuadMesh.new(); q.size = Vector2(0.05, 0.05)
		var m := _glow(Color(1.0, 0.86, 0.5) if k == 0 else Color(0.85, 0.95, 1.0)); m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		q.material = m
		e.mesh = q; e.amount = 24; e.lifetime = 1.8; e.local_coords = false
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; e.emission_sphere_radius = 0.12
		e.direction = Vector3.UP; e.spread = 70; e.initial_velocity_min = 0.2; e.initial_velocity_max = 0.6; e.gravity = Vector3(0, -0.5, 0)
		var cr := Curve.new(); cr.add_point(Vector2(0, 0.3)); cr.add_point(Vector2(0.25, 1.0)); cr.add_point(Vector2(1, 0.0)); e.scale_amount_curve = cr
		star.add_child(e)


func _fx() -> void:
	# warm key light in front, cool rim light behind: sculpts him like a film still
	key_light = OmniLight3D.new(); key_light.light_color = Color(1.0, 0.82, 0.6); key_light.light_energy = 0.7; key_light.omni_range = 4.5
	key_light.position = Vector3(0.8, 2.6, 2.2); add_child(key_light)
	var rim := OmniLight3D.new(); rim.light_color = Color(0.5, 0.7, 1.0); rim.light_energy = 1.2; rim.omni_range = 3.5
	rim.position = Vector3(-0.4, 2.8, -1.4); add_child(rim)
	# a glowing clock face on the snow: two rings, 12 hour marks, roman-ish numerals as bars, turning hands
	clock = _node(self, Vector3(0, 0.04, 0))
	_mi(clock, _tor(1.3, 1.36, 56), M["rune"], Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.1, 1))
	_mi(clock, _tor(1.08, 1.11, 48), M["rune"], Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.1, 1))
	for k in 12:
		var a := k * TAU / 12
		var big := k % 3 == 0
		_mi(clock, _box(0.05 if big else 0.03, 0.01, 0.2 if big else 0.12), M["rune"], Vector3(sin(a), 0, cos(a)) * 1.2, Vector3(0, a, 0))
	for k in 60:
		if k % 5 == 0: continue
		var a2 := k * TAU / 60
		_mi(clock, _box(0.015, 0.01, 0.05), M["rune"], Vector3(sin(a2), 0, cos(a2)) * 1.33, Vector3(0, a2, 0))
	hand_h = _node(clock); _mi(hand_h, _box(0.06, 0.01, 0.6), M["rune"], Vector3(0, 0.01, 0.3))
	hand_m = _node(clock); _mi(hand_m, _box(0.035, 0.01, 0.95), M["rune"], Vector3(0, 0.02, 0.47))
	# golden and icy gears slowly orbiting him at different heights
	orbit = _node(self)
	var spec := [[0.18, 10, 1.05, 0.9, "cog"], [0.12, 8, 0.95, 1.9, "cogb"], [0.22, 12, 1.15, 2.6, "cog"],
		[0.09, 6, 0.85, 1.4, "cogb"], [0.15, 9, 1.1, 3.1, "cog"], [0.1, 7, 0.9, 2.2, "cogb"]]
	for i in spec.size():
		var s: Array = spec[i]
		var a3 := i * TAU / spec.size()
		var holder := _node(orbit, Vector3(sin(a3) * s[2], s[3], cos(a3) * s[2]), Vector3(0, a3, 0))
		var g := _gear(holder, s[0], s[1], M[s[4]], 0.02)
		gears.append([g, holder, 1.0 if i % 2 == 0 else -1.0, float(s[3])])


# ---------------------------------------------------------------- animate
func _process(dt: float) -> void:
	t += dt
	body.position.y = sin(t * 1.4) * 0.03 * (1.0 - walk_k) + absf(sin(t * 6.0)) * 0.05 * walk_k
	for i in legs.size():                                      # v41: a steady stride when he walks
		(legs[i] as Node3D).rotation.x = sin(t * 6.0 + PI * i) * 0.42 * walk_k
	if walk_k > 0.0 and arm_l != null and not talking: arm_l.rotation.x = sin(t * 6.0 + PI) * 0.35 * walk_k
	body.rotation.z = sin(t * 0.9) * 0.015
	for p in tails:                                            # coat tails flutter, more at the back
		var piv: Node3D = p[0]; var a: float = p[1]
		var back := 0.5 + 0.5 * absf(sin(a))
		piv.rotation.x = -0.12 + 0.05 * back * sin(t * 1.8 + a * 2.0)
	watch.rotation.z = 0.35 * sin(t * 2.2)                     # the pocket watch swings
	# face: jaw, brows and blinking
	var open := 0.0
	if talking: open = 0.12 + 0.12 * absf(sin(t * 9.0)) * (0.6 + 0.4 * sin(t * 2.3))
	jaw.rotation.x = lerpf(jaw.rotation.x, open * 2.2, minf(1.0, dt * 14.0))
	var raise := (0.012 + 0.01 * sin(t * 3.1)) if talking else 0.0
	for i in brows.size():
		var b: Node3D = brows[i]
		b.position.y = lerpf(b.position.y, 0.125 + raise, minf(1.0, dt * 8.0))
		b.rotation.z = (0.15 if i == 0 else -0.15) * (1.0 if talking else 0.3)
	blink_t -= dt
	var lid := 1.0
	if blink_t < 0.0:
		lid = 0.12
		if blink_t < -0.12: blink_t = randf_range(2.0, 4.5)
	for e in eyes: (e as Node3D).scale.y = lid
	if look_at_pos != Vector3.ZERO:                            # turn the head to whoever he talks to
		var d := look_at_pos - global_position
		var want := clampf(atan2(d.x, d.z) - global_rotation.y, -0.7, 0.7)
		head.rotation.y = lerp_angle(head.rotation.y, want, minf(1.0, dt * 3.0))
		head.rotation.x = lerpf(head.rotation.x, clampf(-atan2(d.y - 2.4, Vector2(d.x, d.z).length()) * 0.5, -0.25, 0.25), minf(1.0, dt * 3.0))
	head.rotation.z = (0.08 * sin(t * 1.7) if talking else 0.02 * sin(t * 0.7))
	# the free hand gestures while he speaks: open palm, a little wave
	var k := minf(1.0, dt * 2.5)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, -0.9 + 0.18 * sin(t * 3.0) if talking else -0.15, k)
	arm_l.rotation.z = lerpf(arm_l.rotation.z, -0.4 if talking else -0.1, k)
	var el := arm_l.get_node("elbow") as Node3D
	el.rotation.x = lerpf(el.rotation.x, -0.9 + 0.2 * sin(t * 3.0 + 1.0) if talking else -0.3, k)
	# magic
	star_gear.rotation.z += dt * 1.6
	star.rotation.y = sin(t * 0.8) * 0.4
	star_light.light_energy = 0.9 + 0.25 * sin(t * 5.0)
	hand_m.rotation.y -= dt * 0.9
	hand_h.rotation.y -= dt * 0.075
	orbit.rotation.y += dt * 0.45
	for g in gears:
		(g[0] as Node3D).rotation.z += dt * 1.2 * g[2]
		(g[1] as Node3D).position.y = g[3] + 0.08 * sin(t * 1.3 + g[3] * 2.0)


func head_pos() -> Vector3:
	return head.global_position


func raise_staff() -> void:
	## lifts the cane high: the star flares and the clock hands spin
	var tw := create_tween()
	tw.tween_property(arm_r, "rotation", Vector3(-2.5, 0, 0.3), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(arm_r, "rotation", ARM_R_REST, 0.7).set_trans(Tween.TRANS_SINE)
	var el := arm_r.get_node("elbow") as Node3D
	var te := create_tween()
	te.tween_property(el, "rotation:x", 0.0, 0.45); te.tween_interval(0.6); te.tween_property(el, "rotation:x", -0.55, 0.7)
	var ts := create_tween()                                   # keep the cane pointing at the sky while the arm lifts it
	ts.tween_property(staff, "rotation", Vector3(2.5, 0, -0.3), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ts.tween_interval(0.6)
	ts.tween_property(staff, "rotation", Vector3(0.9, 0, -0.12), 0.7).set_trans(Tween.TRANS_SINE)
	var tl := create_tween()
	tl.tween_property(key_light, "light_energy", 2.5, 0.4); tl.tween_property(key_light, "light_energy", 0.7, 1.0)
	var tg := create_tween()
	tg.tween_property(star_light, "omni_range", 10.0, 0.4); tg.tween_property(star_light, "omni_range", 5.0, 1.0)
	var th := create_tween()
	th.tween_property(hand_m, "rotation:y", hand_m.rotation.y - TAU * 2, 1.4).set_trans(Tween.TRANS_CUBIC)
	var tc := create_tween()
	tc.tween_property(clock, "scale", Vector3.ONE * 1.25, 0.4); tc.tween_property(clock, "scale", Vector3.ONE, 1.0)
