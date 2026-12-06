class_name StoryRun
extends Node
## Story chapter 1 "Разрушенный город" (the writers' script, 5–7 minutes):
##  1. the abandoned house: the second Nutcracker lies by the fireplace -> dialogue with a choice
##  2. he finds the old snowball sack -> the player can scoop and throw from now on -> second choice
##  3. the two walk to the main square: smoke, mouse tracks, sounds of a battle, a short talk on the way
##  4. the square: the Mouse King on his dais, the armies fight -> "Snow battle", 2 minutes on points
##     -> the King comes down himself (boss: volley, ice slam, dash, summons)
##  5. finale: golden magic, everyone dissolves, the giant tree rises and lights, the town is restored,
##     the Keeper of the Magic appears and conjures gifts, everyone comes back
##  6. "Give the magic": hand a gift to everybody, kindness points -> all gather at the tree, the closing line.

const PLAYER_THAW := 5.0
const GIFT_GOAL := 3                # v41: 3 gifts (was 5); everyone else swaps gifts too
const BOSS_HP := 15                 # v41: 15 hits (was 21)
const BATTLE_TIME := 120.0
const ARMY := ["private", "scout", "grenadier", "drummer", "private"]     # v40: one more mouse (the first wave, already on the square)
const WAVES := [[], ["scout", "private", "grenadier", "drummer"], ["officer", "grenadier", "scout", "private", "drummer"]]   # v40: +1 mouse per wave
const WAVE_GATES := [[-25.0, 0.5], [25.0, -0.5], [-2.5, 17.5], [2.5, 17.5], [-24.0, -1.5], [24.0, 1.5]]   # v41: west, east and the street — never past the king
const SPK := {"n1": Color(1.0, 0.78, 0.36), "n2": Color(0.62, 0.84, 1.0), "king": Color(1.0, 0.42, 0.45), "creator": Color(1.0, 0.9, 0.6), "m1": Color(0.86, 0.8, 1.0), "m2": Color(1.0, 0.66, 0.82)}
const GIFT_COLS := [Color(0.86, 0.12, 0.2), Color(0.1, 0.5, 0.85), Color(0.15, 0.65, 0.35), Color(0.95, 0.75, 0.15), Color(0.6, 0.25, 0.8), Color(0.95, 0.95, 0.95)]

var game
var L: Dictionary
var phase := ""
var pt := 0.0
var survivor: Unit                 # the second Nutcracker
var fire_p := 0.0                  # v33: how far the player has lit the hearth (0..1, hold E)
var boss: Unit                     # the Mouse King (on the dais, then the boss)
var has_bag := false
var cutscene := false
var no_route := false
var interacting := false
var inv_t := 0.0
var beacon: Node3D
var target := Vector3.ZERO
var obj_key := ""
var obj_vars := {}
var boss_st := {}
var ring: MeshInstance3D
var tele: MeshInstance3D
var summons_done := 0
var sack: Node3D
var allies: Array = []
var army: Array = []
var smoke: Array = []
var talked3 := false
var armies_up := false
var btime := 0.0
var king_t := 0.0
var creator: Node3D
var pile: Node3D
var carried: Node3D
var gifted := {}
var kind_pts := 0
var markers := {}
var npc_gift := {}                  # unit id -> {"st": idle|to_pile|to_target, "t": timer, "to": Unit}
var bubbles: Array = []
var sparkle: CPUParticles3D
var orbit_a := 0.0
var fw_t := 0.0
# v32
var amb: Array = []                 # the two mice of the current ambush
var amb_n := 0                      # 1 = on the street at the start, 2 = on the way with the second Nutcracker
var amb_on := false
var amb2_up := false
var armed := false                  # the player may throw (2 snowballs before the sack)
var wave := 0
var wave_wait := false
var ability: Ability
var trail: Array = []               # snowflake hints on the road: [node, passed]
var flake_mesh: ArrayMesh
var arrow_mesh: ArrayMesh
var ts_side := 0.0                  # keep the two-shot camera on one side for a whole conversation
var ts_pair: Array = []             # v40: the two people the two-shot is following (re-framed while they move)
var ts_t := 0.0
var ts_inside := false
var crawl_t := -1.0
var warming := false               # v42: shaders / town are being warmed up under the curtain
var room_cam := false               # v41: inside the survivor's house the camera stays up in a corner of the room
var room_yaw := 0.0
var room_mid := Vector3.ZERO                 # v41: the hero crawls in through the hole in the town wall
# dialogue runner
var seq: Array = []
var seq_i := -1
var step_t := 0.0
var waiting := ""
var auto_t := 0.0
var free_dlg := false
var seq_done := Callable()
var walk_wait: Array = []
# cutscene camera
var cam_on := false
var cam_eye := Vector3.ZERO
var cam_at := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_k := 3.0


func begin(g) -> void:
	game = g
	L = game.world.layout
	var p: Unit = game.player
	var st: Array = L["start"]
	p.position = Vector3(st[0], 0, st[1]); p.yaw = PI; p.rotation.y = PI; p.face_yaw = PI
	p.max_hp = 3; p.hp = 3; p.snow = 0
	game.cam_yaw = PI; game.cam_pitch = -0.08; game.cam_pos = p.position + Vector3(0, 2.2, 4)
	# v41: he starts inside the breach and crawls out into the street, seen from the front
	if L.has("breach"):
		var b: Array = L["breach"]
		p.position = Vector3(b[0], 0, b[1] + 0.3); crawl_t = 0.0
		_cam_to(Vector3(b[0] - 3.4, 1.7, b[1] - 5.4), Vector3(b[0] - 0.6, 1.1, b[1] - 0.4), 3.0, true)
	game.world.show_tree(false); game.world.restore_city(false); game.world.set_tree_lit(0.0)
	# the second Nutcracker, lying by the dying fire
	survivor = game._spawn(0, "nut", "", {"skin": "guard"})        # v41: the same Nutcracker as the hero, only blue
	survivor.name_txt = Lines.t("n2")
	var lie: Array = L["n2_lie"]
	survivor.position = Vector3(lie[0], 0, lie[1]); survivor.yaw = 0.0; survivor.rotation.y = 0.0; survivor.face_yaw = 0.0   # along the hearth
	_lie(survivor, true)
	survivor.snow = 0
	# v33: the fire went out and he froze — the player has to light the hearth to thaw him
	survivor.set_meta("iced", true); survivor.freeze()
	game.world.set_hearth(0.0); fire_p = 0.0
	game.world.set_room_warm(0.0)          # v35: and the whole room froze with him
	_make_sack()
	_smoke()
	_beacon()
	_amb_spawn(1)
	_set_phase("intro")
	game.ui.story_hud(true)
	game.ui.ammo_visible(false)
	game.ui.chapter(G.t("ch1"), G.t("ch1_name"))
	game.sfx.mood("mystery", 2.5)
	game.ui.curtain(1.0)
	_prewarm.call_deferred()
	get_tree().create_timer(4.5).timeout.connect(func(): if is_instance_valid(game) and phase == "intro": game.ui.hint(G.t("hint_sprint")))
	get_tree().create_timer(10.0).timeout.connect(func(): if is_instance_valid(game) and phase == "intro": game.ui.hint(""))


func _prewarm() -> void:
	## v42: everything the story will ever draw is drawn once, tiny, right in front of the camera, while a dark curtain
	## hides the screen — the first frames after the comic. Each new material otherwise compiles its shader the moment
	## it first comes into view (the ambush mice, the boss, the finale), which is what made the game hitch.
	if not is_instance_valid(game): return
	var t0 := Time.get_ticks_msec()
	warming = true
	var holder := Node3D.new(); game.cam.add_child(holder)
	holder.position = Vector3(0, 0, -2.0); holder.scale = Vector3.ONE * 0.02
	# 1) skinned models: a copy of every unit standing now (the hero, the frozen friend, the first mice) + the king
	var seen := {}
	var models: Array = []
	for u in game.units:
		var uu: Unit = u
		var key := uu.model.scene_file_path if uu.model else ""
		if seen.has(key) or uu.model == null: continue
		seen[key] = true; models.append(uu.model.duplicate())
	models.append(load("res://models/lo/mouse_king.scn").instantiate())
	for m in models: holder.add_child(m)
	for sk in ["ranger", "steppe"]:                 # the two allies who join on the square
		var tu := Unit.new(); holder.add_child(tu); tu.setup(0, "nut", "", {"skin": sk}); tu.process_mode = Node.PROCESS_MODE_DISABLED
	# 2) every other material in the scene, hidden ones included (the festive town, the tree, the lit lamps)
	var mats: Array = game.world.finale_mats()
	_collect_mats(game, mats)
	var bx := BoxMesh.new()
	for m in mats:
		var mi := MeshInstance3D.new(); mi.mesh = bx; mi.material_override = m; holder.add_child(mi)
	# 3) the finale's own pieces and effects
	holder.add_child(Creator.new())
	for gc in GIFT_COLS: holder.add_child(_gift_mesh(gc, 0.5))    # every wrapping paper is painted now, not in the finale
	var l := Label3D.new(); l.text = "."; l.no_depth_test = true; l.outline_size = 12; holder.add_child(l)
	_gold_burst(holder.global_position, 4)
	_firework_at(holder.global_position, Color(1, 0.8, 0.3), 4)
	game._burst(holder.global_position, 4, 1.0)
	print("prewarm: %d models, %d materials" % [models.size(), mats.size()])
	# GL Compatibility builds a separate shader for "lit by a lamp / a spot light" and for "no lamp nearby", so the
	# same set is drawn three times: as it is, under an extra lamp + spot light, and with every lamp switched off
	await get_tree().process_frame
	var om := OmniLight3D.new(); om.omni_range = 6.0; om.position = Vector3(0.3, 0.4, -1.4); game.cam.add_child(om)
	var sp := SpotLight3D.new(); sp.spot_range = 6.0; sp.spot_angle = 40.0; sp.position = Vector3(0, 0.6, -0.5); game.cam.add_child(sp)
	await get_tree().process_frame
	await get_tree().process_frame
	om.queue_free(); sp.queue_free()
	var off: Array = []
	for lt in get_tree().root.find_children("*", "Light3D", true, false):
		if (lt is OmniLight3D or lt is SpotLight3D) and (lt as Light3D).visible and (lt as Node3D).is_visible_in_tree():
			(lt as Light3D).visible = false; off.append(lt)
	await get_tree().process_frame
	await get_tree().process_frame
	for lt in off:
		if is_instance_valid(lt): (lt as Light3D).visible = true
	holder.queue_free()
	# the whole town once from above: the GL driver uploads a mesh / texture only when it is first drawn, which
	# otherwise hitched at the first wide shot of a street (the ambush cut-scene)
	var top := Camera3D.new(); top.fov = 100.0; top.far = 400.0; game.add_child(top)
	for at in [Vector3(-12, 0, 84), Vector3(8, 0, 62), Vector3(20, 0, 40), Vector3(0, 0, 8), Vector3(0, 0, -20)]:
		top.global_position = at + Vector3(0, 34, 14); top.look_at(at)
		top.make_current()
		await get_tree().process_frame
	game.cam.make_current(); top.queue_free()
	warming = false
	print("prewarm done in %d ms" % (Time.get_ticks_msec() - t0))
	if is_instance_valid(game) and game.ui: game.ui.curtain(0.0, 0.7)


func _collect_mats(n: Node, out: Array) -> void:
	if n is Unit: return                       # units are covered by their model copies (skinned)
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		if g.material_override and not out.has(g.material_override): out.append(g.material_override)
		var mesh: Mesh = null
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			mesh = mi.mesh
			if mi.skin == null and mesh:
				for i in mesh.get_surface_count():
					var m := mi.get_active_material(i)
					if m and not out.has(m): out.append(m)
				mesh = null
		elif n is CPUParticles3D: mesh = (n as CPUParticles3D).mesh
		if mesh:
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i)
				if m and not out.has(m): out.append(m)
	for c in n.get_children(): _collect_mats(c, out)


# ================================================================ small helpers
func _mouse(v: String, pos: Vector3) -> Unit:
	var u: Unit = game._spawn(1, "mouse", v, {"mskin": game._rand_mskin()})
	u.name_txt = G.t("m_" + v)
	u.position = pos; u.yaw = 0.0; u.rotation.y = 0.0
	return u


func _lie(u: Unit, on: bool) -> void:
	## lying on the floor (rotate the model onto its back) / standing up again
	if on:
		u.set_meta("pose_lock", true)
		u.model.rotation = Vector3(-PI / 2, 0, 0); u.model.position = Vector3(0, 0.25, 0.0)
	else:
		var tw := u.model.create_tween()
		tw.finished.connect(func(): u.remove_meta("pose_lock"))
		tw.tween_property(u.model, "rotation", Vector3.ZERO, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(u.model, "position", Vector3.ZERO, 0.9)


func _mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.7
	if emit > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = emit
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh
	mi.material_override = mat; mi.position = pos; mi.rotation = rot; mi.scale = sc
	parent.add_child(mi)
	return mi


func _make_sack() -> void:
	## v32: a proper old burlap sack — woven cloth with folds gathered at the neck, a rope tie with tassels,
	## a stitched patch, presents and a candy cane peeking out of the top
	sack = Node3D.new(); game.add_child(sack)
	var burlap := _burlap_mat()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[0.0, 0.0], [0.03, 0.2], [0.08, 0.29], [0.18, 0.335], [0.3, 0.345], [0.42, 0.33], [0.52, 0.29], [0.6, 0.21], [0.66, 0.135],
		[0.7, 0.115], [0.74, 0.13], [0.8, 0.18], [0.86, 0.215], [0.9, 0.2]]
	var seg := 36
	var rows: Array = []
	for pr in prof:
		var h: float = pr[0]; var r0: float = pr[1]
		var row: Array = []
		for j in seg + 1:
			var a := j * TAU / seg
			var fold := 0.0
			if h > 0.45: fold = 0.09 * smoothstep(0.45, 0.68, h) * (1.0 - smoothstep(0.72, 0.9, h) * 0.4) * sin(a * 9.0 + h * 5.0)
			elif h > 0.05: fold = 0.025 * sin(a * 5.0 + h * 11.0)
			var r := r0 * (1.0 + fold) * (1.0 + 0.04 * sin(a * 2.0 + 1.3))
			row.append([Vector3(cos(a) * r, h * 0.98, sin(a) * r * 0.9), Vector2(float(j) / seg * 4.0, h * 4.0)])
		rows.append(row)
	for i in rows.size() - 1:
		for j in seg:
			var q := [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]]
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[idx][1]); st.add_vertex(q[idx][0])
	st.generate_normals()
	var body := MeshInstance3D.new(); body.mesh = st.commit(); body.material_override = burlap; sack.add_child(body)
	# the dark inside of the opening
	var inside := CylinderMesh.new(); inside.top_radius = 0.17; inside.bottom_radius = 0.1; inside.height = 0.05
	_mesh(sack, inside, _mat(Color(0.12, 0.08, 0.05)), Vector3(0, 0.84, 0))
	# presents and a candy cane sticking out
	var g1 := _gift_mesh(GIFT_COLS[0], 0.2); sack.add_child(g1); g1.position = Vector3(-0.05, 0.8, 0.02); g1.rotation = Vector3(0.25, 0.4, -0.3)
	var g2 := _gift_mesh(GIFT_COLS[1], 0.16); sack.add_child(g2); g2.position = Vector3(0.08, 0.82, -0.05); g2.rotation = Vector3(-0.2, -0.3, 0.35)
	var cane := Node3D.new(); sack.add_child(cane); cane.position = Vector3(0.02, 0.8, 0.09); cane.rotation = Vector3(0.35, 0, 0.15)
	var red := _mat(Color(0.86, 0.1, 0.14)); var wht := _mat(Color(0.97, 0.95, 0.92))
	for k in 6:
		var cy := CylinderMesh.new(); cy.top_radius = 0.018; cy.bottom_radius = 0.018; cy.height = 0.04; cy.radial_segments = 8
		_mesh(cane, cy, red if k % 2 == 0 else wht, Vector3(0, k * 0.04, 0))
	var hook := TorusMesh.new(); hook.inner_radius = 0.035; hook.outer_radius = 0.07; hook.rings = 12; hook.ring_segments = 8
	_mesh(cane, hook, red, Vector3(0.05, 0.24, 0), Vector3(PI / 2, 0, 0), Vector3(1, 1, 1)).scale = Vector3(1, 1, 1)
	# rope tie, knot, two tails with tassels
	var rope := _mat(Color(0.55, 0.16, 0.12)); rope.roughness = 0.95
	var tie := TorusMesh.new(); tie.inner_radius = 0.105; tie.outer_radius = 0.135; tie.rings = 24
	_mesh(sack, tie, rope, Vector3(0, 0.69, 0), Vector3.ZERO, Vector3(1, 1, 0.9))
	var knot := SphereMesh.new(); knot.radius = 0.035; knot.height = 0.07
	_mesh(sack, knot, rope, Vector3(0.03, 0.68, 0.125))
	for sx in [-1.0, 1.0]:
		var tl := CylinderMesh.new(); tl.top_radius = 0.012; tl.bottom_radius = 0.012; tl.height = 0.2; tl.radial_segments = 6
		_mesh(sack, tl, rope, Vector3(0.03 + sx * 0.045, 0.6, 0.15), Vector3(0.3, 0, sx * 0.35))
		var ts := CylinderMesh.new(); ts.top_radius = 0.018; ts.bottom_radius = 0.032; ts.height = 0.06; ts.radial_segments = 8
		_mesh(sack, ts, _mat(Color(0.85, 0.7, 0.25)), Vector3(0.03 + sx * 0.08, 0.5, 0.18))
	# a patch with stitches, and a stencilled star
	var patch := BoxMesh.new(); patch.size = Vector3(0.15, 0.13, 0.01)
	var pnode := _mesh(sack, patch, _mat(Color(0.32, 0.42, 0.62)), Vector3(-0.17, 0.28, 0.27), Vector3(0, -0.55, 0.1))
	for k in 8:
		var stc := BoxMesh.new(); stc.size = Vector3(0.025, 0.006, 0.006)
		var e := k % 4; var side := 1.0 if k < 4 else -1.0
		var sp := Vector3(-0.06 + e * 0.04, side * 0.07, 0.006) if true else Vector3.ZERO
		_mesh(pnode, stc, _mat(Color(0.95, 0.9, 0.75)), sp, Vector3(0, 0, 0.5 * side))
	var star := _mat(Color(0.9, 0.12, 0.15))
	for k in 5:
		var arm := PrismMesh.new(); arm.size = Vector3(0.05, 0.07, 0.006)
		var ang := k * TAU / 5.0
		_mesh(sack, arm, star, Vector3(0.12, 0.33, 0.31) + Vector3(sin(ang) * 0.035, cos(ang) * 0.035, 0).rotated(Vector3.UP, 0.4), Vector3(0, 0.4, -ang))
	# a little snow on the shoulders
	var sn := SphereMesh.new(); sn.radius = 0.12; sn.height = 0.08
	_mesh(sack, sn, _mat(Color(0.95, 0.97, 1.0)), Vector3(0.12, 0.6, -0.08), Vector3.ZERO, Vector3(1.2, 1, 0.9))
	var s: Array = L["sack"]
	sack.position = Vector3(s[0], 0, s[1])


var _burlap: StandardMaterial3D


func _burlap_mat() -> StandardMaterial3D:
	## woven burlap: a generated thread pattern + a matching normal map (sharp up close)
	if _burlap: return _burlap
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var hgt := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new(); rng.seed = 32
	for y in n:
		for x in n:
			var cx := x % 8; var cy := y % 8
			var over := ((x / 8) + (y / 8)) % 2 == 0
			var hthr := sin(float(cy) / 8.0 * PI); var vthr := sin(float(cx) / 8.0 * PI)
			var h := (hthr if over else vthr) * 0.8 + 0.2 * (vthr if over else hthr)
			var gap := 1.0 if (cx != 0 and cy != 0) else 0.55
			var v := (0.68 + 0.32 * h) * gap * rng.randf_range(0.9, 1.06)
			img.set_pixel(x, y, Color(0.6 * v, 0.44 * v, 0.27 * v))
			hgt.set_pixel(x, y, Color(h * gap, h * gap, h * gap))
	img.generate_mipmaps()
	hgt.bump_map_to_normal_map(6.0)
	hgt.generate_mipmaps()
	_burlap = StandardMaterial3D.new()
	_burlap.albedo_texture = ImageTexture.create_from_image(img)
	_burlap.normal_enabled = true; _burlap.normal_texture = ImageTexture.create_from_image(hgt); _burlap.normal_scale = 0.8
	_burlap.roughness = 0.95; _burlap.cull_mode = BaseMaterial3D.CULL_DISABLED
	_burlap.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _burlap


func _smoke() -> void:
	## dark smoke over the square, visible from the street
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.vertex_color_use_as_albedo = true; m.albedo_color = Color(0.32, 0.3, 0.34, 1)
	q.material = m
	for c in [Vector3(-9, 3, -6), Vector3(10, 3, -9), Vector3(2, 6, -20)]:
		var e := CPUParticles3D.new(); e.mesh = q; e.amount = 26; e.lifetime = 7.0
		e.direction = Vector3(0.15, 1, 0); e.spread = 12; e.initial_velocity_min = 1.4; e.initial_velocity_max = 2.4; e.gravity = Vector3(0.25, 0.25, 0)
		e.scale_amount_min = 2.0; e.scale_amount_max = 4.5
		var cr := Curve.new(); cr.add_point(Vector2(0, 0.4)); cr.add_point(Vector2(1, 1.6)); e.scale_amount_curve = cr
		var gr := Gradient.new(); gr.set_color(0, Color(0.3, 0.28, 0.32, 0.0)); gr.add_point(0.15, Color(0.3, 0.28, 0.32, 0.55)); gr.set_color(gr.get_point_count() - 1, Color(0.4, 0.4, 0.45, 0.0))
		e.color_ramp = gr; e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; e.emission_sphere_radius = 1.5
		e.position = c; game.add_child(e); smoke.append(e)


func _beacon() -> void:
	beacon = Node3D.new(); game.add_child(beacon)
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.7; cm.bottom_radius = 0.9; cm.height = 40.0; cm.radial_segments = 16
	cm.cap_top = false; cm.cap_bottom = false
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.72, 0.3, 0.16)
	cm.material = mat; m.mesh = cm; m.position.y = 20.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(m)


func _v(a: Array) -> Vector3:
	return Vector3(a[0], 0, a[1])


func _set_phase(ph: String) -> void:
	phase = ph; pt = 0.0
	if not ph in ["intro", "amb_talk", "amb", "amb_done", "reach", "hearth"] and game.world.hearth_k < 1.0:
		game.world.set_hearth(1.0); game.world.set_room_warm(1.0)
		if survivor and survivor.has_meta("iced"): survivor.remove_meta("iced"); survivor.unfreeze()
	_trail_clear()
	match ph:
		"intro": obj_key = ""; beacon.visible = false
		"reach":
			_goal(_v(L["door_out"]), "obj_house")
			_trail_make(_route_from(game.player.position, [Vector3(-16, 0, 97), Vector3(-16, 0, 70), Vector3(18, 0, 70), Vector3(18, 0, 58.25), _v(L["door_out"]), _v(L["door_in"])]))
		"to_square":
			_goal(Vector3(0, 0, 24), "obj_square")
			_trail_make(_route_from(game.player.position, [_v(L["door_out"]), Vector3(18, 0, 58.25), Vector3(18, 0, 46), Vector3(0, 0, 46), Vector3(0, 0, 26)]))
		"battle": _goal(Vector3.ZERO, "obj_battle"); beacon.visible = false
		"boss": obj_key = "obj_boss"; obj_vars = {}; beacon.visible = false
		"gifts": obj_key = "obj_gifts"; obj_vars = {"n": 0, "t": _gift_goal()}; beacon.visible = false
		_: obj_key = ""; beacon.visible = false
	_obj()


func _goal(p: Vector3, key: String) -> void:
	target = p; obj_key = key; obj_vars = {}
	beacon.visible = key != ""; beacon.position = Vector3(p.x, 0, p.z)


func _obj() -> void:
	var t := ""
	if obj_key != "":
		t = G.t(obj_key) if obj_key == "obj_boss" else str(Lines.t(obj_key, obj_vars))
	game.ui.set_objective(t)


# ================================================================ dialogue runner
func run(steps: Array, done := Callable(), modal := true) -> void:
	seq = steps.duplicate(); seq_i = -1; seq_done = done; free_dlg = not modal
	game.sfx.set_duck(true)
	if modal: cutscene = true
	_next_step()


func _next_step() -> void:
	seq_i += 1
	if seq_i >= seq.size():
		game.ui.dialog_hide(); waiting = ""
		game.sfx.set_duck(false)
		var was_modal := not free_dlg
		seq = []; free_dlg = false
		if was_modal:
			cutscene = false
			if not room_cam: _cam_release()
		var d := seq_done; seq_done = Callable()
		if d.is_valid(): d.call()
		return
	var st: Dictionary = seq[seq_i]
	step_t = 0.0
	if creator: (creator as Creator).talking = false
	if st.has("say"):
		var who: String = st["say"]
		if creator: (creator as Creator).talking = who == "creator"
		var text: String = Lines.t(st["t"])
		game.ui.dialog_line(Lines.t(who), SPK[who], text, free_dlg)
		game.sfx.play("talk", 0.6)
		var u = _speaker(who)
		for w in ["n1", "n2", "king"]:
			var o = _speaker(w)
			if o is Unit and is_instance_valid(o): (o as Unit).talk_t = 0.0
		if u is Unit:
			(u as Unit).talk_t = clampf(text.length() / 24.0, 0.8, 5.0)
			if who == "king": (u as Unit).set_emotion("sly", 3.0)
		if u is Unit and st.has("g"): (u as Unit).play_gesture(st["g"], 2.2)
		if not free_dlg and u != null and not st.has("nocam"): _frame(u, who)
		waiting = "line"; auto_t = 1.6 + text.length() / 20.0
	elif st.has("choice"):
		var opts := []
		for k in st["choice"]: opts.append(Lines.t(k))
		game.ui.dialog_line(Lines.t("n1"), SPK["n1"], "…", false)
		game.ui.dialog_choices(opts, _choose)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if not free_dlg: _frame(survivor, "n2_listen")
		waiting = "choice"
	elif st.has("do"):
		waiting = ""
		(st["do"] as Callable).call()
		_next_step()
	elif st.has("wait"):
		waiting = "wait"; auto_t = st["wait"]
		game.ui.dialog_hide()
	elif st.has("walk"):
		waiting = "walk"; auto_t = st.get("max", 4.0)
		walk_wait = st["walk"]
		_walk_to(walk_wait[0], walk_wait[1])


func _choose(i: int) -> void:
	if waiting != "choice": return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var st: Dictionary = seq[seq_i]
	var ins: Array = [{"say": "n1", "t": st["choice"][i]}]
	ins.append_array(st["then"][i])
	for j in ins.size(): seq.insert(seq_i + 1 + j, ins[j])
	_next_step()


func _input(e: InputEvent) -> void:
	if game == null or game.mode != "play" or seq.is_empty() or free_dlg: return
	if waiting == "choice":
		if e is InputEventKey and e.pressed and not e.echo:
			var k: int = (e as InputEventKey).keycode
			if k >= KEY_1 and k <= KEY_3: _choose(k - KEY_1); get_viewport().set_input_as_handled()
		return
	if waiting != "line": return
	var adv := false
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = (e as InputEventKey).keycode
		adv = k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]
	elif e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		adv = true
	if adv:
		get_viewport().set_input_as_handled()
		if game.ui.dialog_typing(): game.ui.dialog_finish()
		else: _next_step()


func _tick_seq(dt: float) -> void:
	if seq.is_empty(): return
	step_t += dt
	var at: bool = game.has_meta("autotest_dlg")
	match waiting:
		"wait":
			if step_t >= auto_t: _next_step()
		"walk":
			var u: Unit = walk_wait[0]
			if step_t >= auto_t or not u.has_meta("goto"): _next_step()
		"line":
			if (free_dlg and step_t >= auto_t) or (at and step_t > 0.9): _next_step()
		"choice":
			if at and step_t > 0.6: _choose(int(game.get_meta("autotest_choice", 0)))


func _speaker(who: String):
	match who:
		"n1": return game.player
		"n2": return survivor
		"king": return boss
		"creator": return creator
		"m1": return amb[0] if amb.size() > 0 and is_instance_valid(amb[0]) else null
		"m2": return amb[1] if amb.size() > 1 and is_instance_valid(amb[1]) else null
	return null


# ================================================================ cutscene camera
func _cam_to(eye: Vector3, at: Vector3, k := 3.0, cut := false) -> void:
	ts_pair = []                               # any explicit shot stops the two-shot tracking
	if not cam_on:
		cam_look = game.cam.global_position - game.cam.global_transform.basis.z * 4.0
	cam_on = true; game.set_meta("cam_lock", true)
	cam_eye = eye; cam_at = at; cam_k = k
	if cut:                                    # hard cut (indoors a glide would pass through walls)
		game.cam.global_position = eye; cam_look = at; game.cam.look_at(at)


func _cam_release() -> void:
	ts_pair = []
	if not cam_on: return
	cam_on = false; game.remove_meta("cam_lock")
	var f: Vector3 = -game.cam.global_transform.basis.z
	game.cam_yaw = atan2(f.x, f.z); game.cam_pitch = clampf(asin(clampf(f.y, -1, 1)), -0.45, 0.05)
	game.cam_pos = game.cam.global_position


func _head(n) -> Vector3:
	if n is Unit and (n as Unit).has_meta("pose_lock"):
		# v40: lying on the floor — use the real head bone, not "standing height", so the camera doesn't aim at thin air
		var u: Unit = n; var hb: int = u.skel.find_bone("head")
		if hb >= 0: return (u.skel.global_transform * u.skel.get_bone_global_pose(hb)).origin
	if n is Unit: return (n as Unit).position + Vector3(0, (n as Unit).height * 0.86, 0)
	if n is Creator: return (n as Creator).head_pos()
	return (n as Node3D).global_position + Vector3(0, 2.3, 0)


func _frame(sp, who: String) -> void:
	if room_cam: return
	## camera on the speaker: search spots around (or inside the cabin) and keep the one that shows
	## the speaker's face, has the listener at the edge of the frame and nothing in between
	var lis = survivor if sp == game.player else game.player
	if who == "n2_listen": lis = game.player
	if who == "n1" and phase in ["arrive", "battle_won", "defeat", "pre_boss"] and is_instance_valid(boss): lis = boss
	if who == "n1" and phase == "magic" and creator: lis = creator
	if phase == "amb_talk" and amb.size() > 1 and is_instance_valid(amb[0]):
		lis = amb[0] if sp == game.player or sp == survivor else game.player
	var sh := _head(sp)
	var lh: Vector3 = _head(lis) if lis != null else sh + Vector3(0, 0, 3)
	var spos: Vector3 = (sp as Node3D).global_position
	var fy: float = (sp as Unit).yaw if sp is Unit else 0.0
	var fwd := Vector3(sin(fy), 0, cos(fy))
	var w = game.world
	var inside: bool = w.in_room(spos)
	# v32: indoors and in the ambushes a calm two-shot from the side — nobody's head fills the frame
	if phase == "amb_talk" and amb.size() > 1 and is_instance_valid(amb[0]) and is_instance_valid(amb[1]):
		# the ambush: over the Nutcracker's shoulder, both mice (and the second Nutcracker) in the frame
		var g: Vector3 = (amb[0].position + amb[1].position) * 0.5
		var pl: Vector3 = game.player.position
		var dir := Vector3(g.x - pl.x, 0, g.z - pl.z).normalized()
		var side := dir.cross(Vector3.UP)
		var eye := pl - dir * 3.4 + side * 1.5 + Vector3(0, 2.0, 0)
		if not w.walkable(eye, 0.3) or w.in_box(eye): eye = pl - dir * 3.0 - side * 1.5 + Vector3(0, 2.0, 0)
		_cam_to(eye, g.lerp(pl, 0.25) + Vector3(0, 0.8, 0), 3.0)
		return
	if lis != null and inside and sh.distance_to(_head(lis)) < 9.0:
		var ts = _two_shot(sp, lis, inside)
		if ts != null:
			_cam_to(ts[0], ts[1], 3.0, inside)
			ts_pair = [sp, lis]; ts_inside = inside; ts_t = 0.0
			return
	ts_pair = []
	var big := clampf(((sp as Unit).height if sp is Unit else 2.4) / 1.7, 1.0, 2.2)
	var cands: Array = []
	if inside:
		var r: Array = L["room"]
		var x: float = r[0] + 0.45
		while x < r[2] - 0.4:
			var z: float = r[1] + 0.45
			while z < r[3] - 0.4:
				cands.append(Vector3(x, 1.9, z)); z += 0.4
			x += 0.4
	else:
		var far := sh.distance_to(lh) > 9.0
		for rad0 in ([3.6, 4.6, 5.8] if not far else [3.2, 4.2]):
			var rad: float = rad0 * big
			for i in 24:
				var a := i * TAU / 24.0
				var c := Vector3(sh.x + cos(a) * rad, maxf(sh.y + 0.35 - (big - 1.0) * 1.2, 1.6), sh.z + sin(a) * rad)
				if w.walkable(c, 0.4) and not w.in_room(c): cands.append(c)
	var best := Vector3.ZERO; var bs := -1e9
	var near_cols: Array = []                      # only what is close enough to matter (keeps the search ~0.5 ms)
	for col in w.colliders:
		if Vector2(sh.x - col["x"], sh.z - col["z"]).length() < 9.0 * big: near_cols.append(col)
	var near_units: Array = []
	for o in game.units:
		if o != sp and not o.has_meta("gone") and (o as Unit).position.distance_to(sh) < 9.0 * big: near_units.append(o)
	for c in cands:
		var vs: Vector3 = sh - c; var ds := vs.length()
		var sc := -absf(ds - (2.6 if inside else 4.2 * big)) * 1.2
		sc += fwd.dot(Vector3(-vs.x, 0, -vs.z).normalized()) * 3.2          # see the face
		if lis != null and sh.distance_to(lh) < 9.0:
			var vl: Vector3 = lh - c
			var ang := rad_to_deg(vs.angle_to(vl))
			sc -= maxf(0.0, ang - 30.0) * 0.12                              # listener in the frame
			sc -= maxf(0.0, 8.0 - ang) * 0.25                               # ... but not in front of the speaker
			if vl.length() < 1.3: sc -= 4.0
		for col in near_cols:
			if Vector2(c.x - col["x"], c.z - col["z"]).length() < float(col["r"]) + 0.35: sc -= 10.0
		for o in near_units:                                                # nobody standing in the shot
			var oh: Vector3 = (o as Unit).position + Vector3(0, (o as Unit).height * 0.7, 0)
			var t := clampf((oh - c).dot(vs) / (ds * ds), 0.0, 1.0)
			if t < 0.97 and (c + vs * t).distance_to(oh) < 0.75 + (o as Unit).height * 0.25: sc -= 8.0
		if sc > bs: bs = sc; best = c
	if cands.is_empty():
		best = sh - fwd * -3.5 + Vector3(0, 0.4, 0)
	var at := sh - Vector3(0, 0.15, 0)
	if lis != null and sh.distance_to(lh) < 9.0: at = at.lerp(lh, 0.22)
	_cam_to(best, at, 3.0, inside)


func _two_shot(sp, lis, inside: bool):
	## v40: both speakers always in the frame — the distance is worked out from how far apart they stand,
	## the side that shows the speaker's face wins, nobody may stand between the camera and either face
	var a := _head(sp); var b := _head(lis)
	var mid := (a + b) * 0.5
	var ab := Vector3(b.x - a.x, 0, b.z - a.z)
	if ab.length() < 0.2: return null
	var perp := ab.normalized().cross(Vector3.UP)
	var w = game.world
	# half the horizontal view at fov 52° on 16:9 is ~41°; keep both heads inside the middle ~75% of it
	var need := (ab.length() * 0.5 + 0.7) / 0.62
	var dmin := 2.0 if inside else 3.6
	var ds := [maxf(need, dmin), maxf(need, dmin) + 0.5, maxf(need, dmin) + 1.0, maxf(need - 0.35, dmin)]
	var others: Array = []
	for o in game.units:
		if o != sp and o != lis and not o.has_meta("gone") and (o as Unit).visible and (o as Unit).position.distance_to(mid) < 9.0: others.append(o)
	var best = null; var bs := -1e9; var bside := 0.0
	for side in [1.0, -1.0]:
		for d in ds:
			var e: Vector3 = mid + perp * side * d - ab.normalized() * 0.4 + Vector3(0, 0.35 if inside else 1.0, 0)
			e.y = clampf(e.y, 1.5, 2.9)
			var ok := true
			if inside:
				var r: Array = L["room"]
				ok = e.x > r[0] + 0.3 and e.x < r[2] - 0.3 and e.z > r[1] + 0.3 and e.z < r[3] - 0.3
				# v40: never inside the fireplace masonry or the wardrobe
				for k in [["hearth", 2.2], ["wardrobe_at", 1.0]]:
					if L.has(k[0]) and Vector2(e.x - L[k[0]][0], e.z - L[k[0]][1]).length() < k[1]: ok = false
			else:
				ok = w.walkable(e, 0.4) and not w.in_box(e)
			for col in w.colliders:
				if Vector2(e.x - col["x"], e.z - col["z"]).length() < float(col["r"]) + 0.4: ok = false
			if not ok: continue
			var sc: float = -absf(d - maxf(need, dmin)) * 0.8
			if sp is Unit:
				var f := Vector3(sin((sp as Unit).yaw), 0, cos((sp as Unit).yaw))
				sc += f.dot(Vector3(e.x - a.x, 0, e.z - a.z).normalized()) * 1.5
			if side == ts_side and cam_on: sc += 1.2                    # don't flip sides in the middle of a talk
			for o in others:                                              # someone standing in front of a face
				var oh: Vector3 = (o as Unit).position + Vector3(0, (o as Unit).height * 0.6, 0)
				for h in [a, b]:
					var v: Vector3 = h - e; var t := clampf((oh - e).dot(v) / v.length_squared(), 0.0, 1.0)
					if t < 0.95 and (e + v * t).distance_to(oh) < 0.55: sc -= 5.0
			if sc > bs: bs = sc; best = [e, mid + Vector3(0, -0.2, 0)]; bside = side
	if best != null: ts_side = bside
	return best


func _ts_visible(c: Camera3D, p: Vector3) -> bool:
	if c.is_position_behind(p): return false
	var vp := c.get_viewport().get_visible_rect().size
	var q := c.unproject_position(p)
	return q.x > vp.x * 0.1 and q.x < vp.x * 0.9 and q.y > vp.y * 0.08 and q.y < vp.y * 0.86   # react before anyone leaves the frame


func _tick_cam(dt: float) -> void:
	if not cam_on: return
	if phase == "final":
		orbit_a += dt * 0.16
		cam_eye = Vector3(sin(orbit_a) * 17.0, 6.5, cos(orbit_a) * 17.0); cam_at = Vector3(0, 4.0, 0)
	# v40: a two-shot follows the pair while they move, and finds a new spot if one of them leaves the frame
	if ts_pair.size() == 2 and is_instance_valid(ts_pair[0]) and is_instance_valid(ts_pair[1]):
		var ha := _head(ts_pair[0]); var hb := _head(ts_pair[1])
		cam_at = (ha + hb) * 0.5 + Vector3(0, -0.2, 0)
		ts_t += dt
		if ts_t > 0.2:
			ts_t = 0.0
			if not (_ts_visible(game.cam, ha) and _ts_visible(game.cam, hb)):
				var ts = _two_shot(ts_pair[0], ts_pair[1], ts_inside)
				if ts != null: cam_eye = ts[0]
	if room_cam:
		game.cam_yaw = room_yaw                   # walking stays relative to what the player sees
		var mid := room_mid
		if survivor and is_instance_valid(survivor): mid = (game.player.position + survivor.position) * 0.5 + Vector3(0, 0.9, 0)
		cam_at = room_mid.lerp(mid, 0.45)
	var k := minf(1.0, dt * cam_k)
	var c: Camera3D = game.cam
	c.global_position = c.global_position.lerp(cam_eye, k)
	cam_look = cam_look.lerp(cam_at, minf(1.0, dt * cam_k * 1.3))
	c.look_at(cam_look)
	c.fov = lerpf(c.fov, 64.0 if room_cam else 52.0, k); c.h_offset = 0.0


# ================================================================ scripted walking
func _walk_to(u: Unit, p: Vector3) -> void:
	u.set_meta("goto", p)


func _tick_walkers() -> void:
	for u in game.units:
		if not u.has_meta("goto"): continue
		var g: Vector3 = u.get_meta("goto")
		var d := Vector2(g.x - u.position.x, g.z - u.position.z)
		if d.length() < 0.35:
			u.remove_meta("goto"); u.in_move = Vector2.ZERO
			if u.has_meta("face"): u.face_yaw = u.get_meta("face"); u.yaw = u.face_yaw
			continue
		var r: Vector2 = game.world.route(u.position, g)
		u.in_move = r * minf(1.0, 0.35 + d.length() * 0.4) * (0.55 if u.has_meta("stroll") else 1.0)
		u.face_yaw = atan2(r.x, r.y)


func _face(u: Unit, at: Vector3) -> void:
	var y := atan2(at.x - u.position.x, at.z - u.position.z)
	u.face_yaw = y; u.yaw = y; u.rotation.y = y


# ================================================================ per frame
func tick(dt: float) -> void:
	pt += dt
	inv_t = maxf(0.0, inv_t - dt)
	var p: Unit = game.player
	interacting = false
	_tick_seq(dt)
	_tick_walkers()
	_tick_cam(dt)
	if beacon.visible and not cutscene:
		var d := Vector2(target.x - p.position.x, target.z - p.position.z).length()
		game.ui.set_objective_dist(d if d > 4.0 else -1.0)
	else: game.ui.set_objective_dist(-1.0)
	if sack and sack.has_meta("hold"):
		var h: Unit = sack.get_meta("hold")
		sack.global_position = h.position + Vector3(sin(h.yaw), 0, cos(h.yaw)) * 0.42 + Vector3(0, 0.55, 0)
	_tick_trail(dt)
	if ability: ability.tick(dt)
	if survivor and survivor.has_meta("iced"): survivor.frozen_t = 3.0       # stays frozen until the fire is lit
	if warming:                                    # v42: under the curtain he waits, crouched in the breach
		p.in_crouch = true; p.in_move = Vector2.ZERO
	elif crawl_t >= 0.0:
		crawl_t += dt
		var st: Array = L["start"]
		if p.position.z > st[1] + 0.3 and crawl_t < 4.0:
			p.in_crouch = true; p.in_move = Vector2(0, -0.8); p.face_yaw = PI
		else:
			crawl_t = -1.0; p.in_crouch = false; p.in_move = Vector2.ZERO
			game.cam_yaw = PI; _cam_release()
	match phase:
		"intro":
			if amb.size() > 0 and is_instance_valid(amb[0]) and not p.is_frozen() and Vector2(p.position.x - amb[0].position.x, p.position.z - amb[0].position.z).length() < 11.5: _scene_amb(1)
		"amb":
			if pt > 0.5 and _amb_alive() == 0: _amb_done()
		"reach":
			if game.world.in_room(p.position) and not p.is_frozen(): _scene_hearth()
		"hearth":
			_tick_hearth(dt, p)
		"to_square":
			if room_cam and seq.is_empty() and not game.world.in_room(p.position):
				_room_cam_off()                          # v42: outside again — the usual camera behind his back
				var fy: float = p.yaw
				game.cam_yaw = fy; game.cam_pitch = -0.12
				game.cam_pos = p.position - Vector3(sin(fy), 0, cos(fy)) * 3.2 + Vector3(0, 2.0, 0)
			_battle_noise(dt)
			var dsq := Vector2(p.position.x, p.position.z).length()
			if not armies_up and dsq < 62.0: _armies()
			if not amb2_up and p.position.z < 61.0: amb2_up = true; _amb_spawn(2)
			if amb_n < 2 and amb2_up and seq.is_empty() and (game.world._path_seg(p.position) >= 3 or (amb.size() > 0 and is_instance_valid(amb[0]) and p.position.distance_to(amb[0].position) < 13.0)):
				_scene_amb(2)
			if not talked3 and amb_n >= 2 and game.world._path_seg(p.position) >= 4: talked3 = true; _scene_walk_talk()
			if p.position.z < 38.0 and absf(p.position.x) < 7.5 and seq.is_empty(): _scene_arrive()
		"battle":
			if not wave_wait:
				var a := _wave_alive()
				if int(obj_vars.get("m", -1)) != a: _wave_obj()
				if a == 0: _wave_next()
		"boss":
			_boss_fx(dt)
		"gifts":
			_tick_gifts(dt)
		"final":
			fw_t -= dt
			if fw_t <= 0.0: fw_t = randf_range(0.35, 0.8); _firework()
	if phase in ["arrive", "battle", "battle_won", "pre_boss"] and is_instance_valid(boss): _king_idle(boss, dt)
	_tick_bubbles(dt)
	for m in markers.values():
		var mk: Node3D = m[0]; var u: Unit = m[1]
		if is_instance_valid(u): mk.global_position = u.position + Vector3(0, u.height + 0.55 + sin(pt * 3.0) * 0.08, 0); mk.rotation.y += dt * 2.0
	var cp: Vector3 = game.cam.global_position
	for u in game.units:
		if not u.has_meta("gone"): u.visible = u == p or u.position.distance_to(cp) < 58.0
	if is_instance_valid(beacon) and beacon.visible:
		beacon.get_child(0).rotation.y += dt * 0.6


func _hold_e() -> bool:
	return Input.is_action_just_pressed("scoop") or game.has_meta("force_e")


# ================================================================ 1–2: the house
func _scene_hearth() -> void:
	## v33: the second Nutcracker lies frozen by a dead fireplace — first a look, then the player lights it (hold E)
	phase = "hearth"; beacon.visible = false; game.ui.hint(""); _trail_clear(); game.ui.set_objective("")
	var p: Unit = game.player
	_face(p, survivor.position)
	_room_cam_on()
	run([
		{"wait": 1.0},
		{"say": "n1", "t": "h1"},
	], func():
		var hp := _v(L["hearth"])
		_goal(hp, "obj_hearth"); beacon.visible = false
		_obj())


func _tick_hearth(dt: float, p: Unit) -> void:
	if not seq.is_empty() or cutscene: return
	if not game.world.in_room(p.position):           # walked back out: the corner camera lets go until he comes in again
		_room_cam_off(); fire_p = 0.0; game.world.set_hearth(0.0); game.ui.interact("", -1.0)
		_set_phase("reach"); return
	var hp := _v(L["hearth"])
	var near := Vector2(p.position.x - hp.x, p.position.z - hp.z).length() < 2.7
	if not near:
		fire_p = move_toward(fire_p, 0.0, dt * 0.6)
		game.ui.interact("", -1.0)
		game.world.set_hearth(fire_p * 0.25)
		return
	interacting = true                                  # E lights the fire here, it doesn't scoop snow
	var hold: bool = Input.is_action_pressed("scoop") or game.has_meta("force_e")
	fire_p = move_toward(fire_p, 1.0 if hold else 0.0, dt * (0.62 if hold else 0.4))
	game.world.set_hearth(fire_p * 0.25)              # sparks catch: a small flame while you hold E
	if hold and randf() < dt * 10.0: game._burst(hp + Vector3(0.0, 0.5, 0.0), 2, 1.2)
	game.ui.interact(Lines.t("light_fire"), fire_p)
	if fire_p >= 1.0: _fire_lit()


func _fire_lit() -> void:
	phase = "house"; game.ui.interact("", -1.0); game.ui.set_objective("")
	var hp := _v(L["hearth"])
	game._burst(hp + Vector3(0, 0.6, 0), 30, 3.5)
	game.sfx.play("thaw", 0.8)
	var tw := create_tween()
	tw.tween_method(func(k: float): game.world.set_hearth(k), 0.25, 1.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# v35: the warmth spreads through the room — the frost melts patch by patch, icicles drip away, the garland lights up
	var tw2 := create_tween()
	tw2.tween_interval(0.5)
	tw2.tween_method(func(k: float): game.world.set_room_warm(k), 0.0, 1.0, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_scene_house()


func _scene_house() -> void:
	phase = "house"; beacon.visible = false; game.ui.set_objective(""); game.ui.hint("")
	var p: Unit = game.player
	_face(p, survivor.position)
	_room_cam_on()
	run([
		{"say": "n1", "t": "h2"},
		{"do": func():
			survivor.remove_meta("iced"); survivor.frozen_t = 0.01},     # the warmth reaches him: the frost melts away
		{"wait": 1.6},
		{"say": "n1", "t": "s1_1"},
		{"do": func(): _lie(survivor, false)},
		{"wait": 0.9},
		{"do": func(): _face(survivor, p.position)},
		{"say": "n2", "t": "s1_2", "g": "wave"},
		{"say": "n1", "t": "s1_3"},
		{"say": "n2", "t": "s1_4"},
		{"choice": ["c1_a", "c1_b", "c1_c"], "then": [[{"say": "n2", "t": "r1_a"}], [{"say": "n2", "t": "r1_b"}], [{"say": "n2", "t": "r1_c"}]]},
		{"do": func(): _face(survivor, sack.position)},
		{"say": "n2", "t": "s2_1", "g": "salute"},
		{"walk": [survivor, _v(L["wardrobe_at"])], "max": 4.0},
		{"do": func(): _face(survivor, sack.position); survivor.play_gesture("scoop", 0.9)},
		{"wait": 0.7},
		{"do": func(): sack.set_meta("hold", survivor)},
		{"walk": [survivor, p.position + (survivor.position - p.position).normalized() * 1.5], "max": 3.0},
		{"do": func(): _face(survivor, p.position); _face(p, survivor.position)},
		{"say": "n2", "t": "s2_2"},
		{"say": "n1", "t": "s2_3"},
		{"say": "n2", "t": "s2_4"},
		{"do": _give_bag},
		{"wait": 1.3},
		{"choice": ["c2_a", "c2_b", "c2_c"], "then": [[{"say": "n2", "t": "r2_a", "g": "salute"}], [{"say": "n2", "t": "r2_b"}], [{"say": "n2", "t": "r2_c", "g": "victory"}]]},
	], func():
		# v42: the fixed corner camera stays after the talk — it lets go only once the player steps out of the house
		survivor.set_meta("follow", true); survivor.snow = 6
		_room_cam_on()
		game.ui.hint(Lines.t("bag_hint"))
		get_tree().create_timer(7.0).timeout.connect(func(): if is_instance_valid(game) and game.ui: game.ui.hint(""))
		_set_phase("to_square"))


func _room_cam_on() -> void:
	## v41: one fixed shot from high up in the corner by the door: the hearth, the frozen friend, the wardrobe and
	## the player all stay in view while he comes in, lights the fire and talks — the camera never jumps around
	var r: Array = L["room"]
	var x0: float = minf(r[0], r[2]); var x1: float = maxf(r[0], r[2]); var z0: float = minf(r[1], r[3]); var z1: float = maxf(r[1], r[3])
	var eye := Vector3(x0 + 0.45, 2.5, z0 + 0.45)       # (the upper floor slab is at 3 m)
	room_mid = Vector3(x0 + (x1 - x0) * 0.62, 0.8, z0 + (z1 - z0) * 0.55)
	room_yaw = atan2(room_mid.x - eye.x, room_mid.z - eye.z)
	var first := not room_cam
	room_cam = true
	_cam_to(eye, room_mid, 2.0, first)
	game.cam_yaw = room_yaw


func _room_cam_off() -> void:
	if not room_cam: return
	room_cam = false
	_cam_release()


func _give_bag() -> void:
	sack.remove_meta("hold")
	var p: Unit = game.player
	var tw := sack.create_tween()
	tw.tween_property(sack, "global_position", p.position + Vector3(0, 1.0, 0), 0.45).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(sack, "scale", Vector3.ONE * 0.2, 0.45)
	tw.tween_callback(func(): sack.visible = false)
	has_bag = true; armed = true
	p.snow_max = Unit.MAX_SNOW; p.snow = maxi(p.snow, 4)
	game.ui.ammo_visible(true)
	game.ui.big(Lines.t("got_bag"), 2.0)
	game.sfx.play("buy")
	game._burst(p.position + Vector3(0, 1.1, 0), 18, 2.5)
	p.play_gesture("victory", 1.2)


# ================================================================ 3: on the way
func _battle_noise(dt: float) -> void:
	var p: Unit = game.player
	var d := Vector2(p.position.x, p.position.z).length()
	var v := clampf(1.0 - d / 120.0, 0.0, 0.55)
	if v > 0.04 and randf() < dt * (1.5 + v * 6.0):
		game.sfx.play(["throw", "splat", "thud", "splat"][randi() % 4], v * randf_range(0.4, 1.0))


func _armies() -> void:
	armies_up = true
	# v40: only two bots join — four Nutcrackers in all (the hero, his friend and these two)
	# v41: plain Nutcrackers in their own colours — no accessories, no name tags over their heads
	for i in 2:
		var of: Dictionary = G.ally_outfit(G.ALLY_OUTFITS[[0, 3][i]], [0, 3][i])
		var u: Unit = game._spawn(0, "nut", "", {"skin": ["ranger", "steppe"][i]})
		u.name_txt = G.ally_name(of)
		u.position = Vector3(-4.5 + i * 9.0, 0, 10.0 + randf_range(-1, 1)); u.yaw = PI; u.rotation.y = PI
		u.snow = 5; allies.append(u)
	for i in ARMY.size():
		var m := _mouse(ARMY[i], Vector3(-12.0 + i * 6.0, 0, -8.0 + randf_range(-1.5, 1.5)))
		m.snow = 5; m.set_meta("wave", 1); army.append(m)
	boss = game._spawn(1, "king", "general", {"mskin": "king"})
	boss.make_boss(1.55)
	boss.max_hp = BOSS_HP; boss.hp = BOSS_HP
	boss.name_txt = Lines.t("king")
	var dz: Array = L["dais"]
	boss.floor_y = dz[2]; boss.position = Vector3(dz[0], dz[2], dz[1]); boss.yaw = 0.0; boss.rotation.y = 0.0
	boss.set_meta("boss", true)
	boss.snow = Unit.MAX_SNOW


func _scene_walk_talk() -> void:
	run([{"say": "n1", "t": "s3_1"}, {"say": "n2", "t": "s3_2"}, {"say": "n1", "t": "s3_3"}], Callable(), false)


# ================================================================ 4: the square
func _scene_arrive() -> void:
	phase = "arrive"; beacon.visible = false; game.ui.set_objective("")
	game.sfx.mood("battle", 2.0)
	if not armies_up: _armies()
	var p: Unit = game.player
	run([
		{"do": func(): _cam_to(Vector3(0, 13, 34), Vector3(0, 1.5, -6), 1.1)},
		{"wait": 2.8},
		{"say": "king", "t": "s4_1", "g": "salute"},
		{"say": "n1", "t": "s4_2"},
		{"say": "n2", "t": "s4_3", "g": "salute"},
		{"say": "king", "t": "s4_4", "g": "victory"},
	], func():
		survivor.remove_meta("follow")
		_face(p, Vector3(0, 0, 0))
		_ability_pick())


func _start_battle() -> void:
	game.S["score"] = [0, 0]
	btime = BATTLE_TIME
	wave = 1; wave_wait = false
	_set_phase("battle")
	game.ui.battle_plate(false)
	game.ui.chapter(Lines.t("battle_t"), Lines.t("battle"))
	game.sfx.play("go")
	for u in allies + army:
		if not is_instance_valid(u): continue
		if u.is_frozen(): u.unfreeze()
		u.snow = maxi(u.snow, 4)
	_wave_obj()


# ================================================================ v32: waves
func _wave_alive() -> int:
	var n := 0
	for u in game.units:
		if int(u.get_meta("wave", 0)) == wave and not u.is_frozen() and not u.has_meta("gone"): n += 1
	return n


func _wave_obj() -> void:
	obj_key = "obj_wave"; obj_vars = {"w": wave, "n": WAVES.size(), "m": _wave_alive() if not wave_wait else 0}
	_obj()


func _wave_next() -> void:
	wave_wait = true
	if wave >= WAVES.size():
		get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(game) and phase == "battle": _battle_end())
		return
	wave += 1
	var w := wave
	_wave_obj()
	get_tree().create_timer(2.6).timeout.connect(func():
		if not is_instance_valid(game) or phase != "battle": return
		game.ui.big(Lines.t("wave_last") if w == WAVES.size() else Lines.t("wave_big", {"w": w}), 2.2)
		game.sfx.play("go")
		var list: Array = WAVES[w - 1]
		for i in list.size():
			var g: Array = WAVE_GATES[i % WAVE_GATES.size()]
			var m := _mouse(list[i], Vector3(g[0] + randf_range(-1.2, 1.2), 0, g[1] + randf_range(-1.2, 1.2)))
			m.snow = 5; m.set_meta("wave", w); army.append(m)
			_face(m, Vector3.ZERO)
			game._burst(m.position + Vector3(0, 0.8, 0), 14, 3.0)
		wave_wait = false
		_wave_obj())


# ================================================================ v32: ambushes (2 mice on the street, 2 more on the way)
func _amb_spawn(n: int) -> void:
	amb = []
	var spots: Array = [[-17.4, 78.5, 0.0], [-14.6, 79.8, 0.0]] if n == 1 else [[3.2, 47.4, PI / 2], [5.8, 44.8, PI / 2]]
	var vs := ["scout", "grenadier"]
	for i in 2:
		var sp: Array = spots[i]
		var m := _mouse(vs[i], Vector3(sp[0], 0, sp[1]))
		m.yaw = sp[2]; m.rotation.y = sp[2]; m.face_yaw = sp[2]
		m.snow = 4; m.set_meta("amb", n); m.set_meta("idle", true)
		amb.append(m)


func _scene_amb(n: int) -> void:
	amb_n = n; phase = "amb_talk"; pt = 0.0
	game.ui.hint("")
	beacon.visible = false; game.ui.set_objective(""); _trail_clear()
	var p: Unit = game.player
	for m in amb: if is_instance_valid(m): _face(m, p.position)
	if amb.size() > 0 and is_instance_valid(amb[0]): _face(p, amb[0].position)
	var steps: Array
	if n == 1:
		steps = [{"say": "m1", "t": "a1_1"}, {"say": "m2", "t": "a1_2", "g": "victory"}, {"say": "n1", "t": "a1_3"}, {"say": "m1", "t": "a1_4"}]
	else:
		steps = [{"say": "m1", "t": "a2_1"}, {"say": "n2", "t": "a2_2", "g": "salute"}, {"say": "m2", "t": "a2_3", "g": "victory"}]
	game.sfx.play("deny", 0.6)
	run(steps, _amb_fight)


func _amb_fight() -> void:
	phase = "amb"; pt = 0.0; amb_on = true
	var p: Unit = game.player
	if not armed:
		armed = true; p.snow_max = 2; p.snow = 2
		game.ui.ammo_visible(true)
		game.ui.hint(Lines.t("amb_hint"))
		get_tree().create_timer(7.0).timeout.connect(func(): if is_instance_valid(game) and game.ui and phase in ["amb", "amb_done"]: game.ui.hint(""))
	for m in amb:
		if is_instance_valid(m): m.remove_meta("idle")
	game.sfx.play("go")
	_amb_obj()


func _amb_alive() -> int:
	var n := 0
	for m in amb:
		if is_instance_valid(m) and game.units.has(m) and not m.is_frozen(): n += 1
	return n


func _amb_obj() -> void:
	obj_key = "obj_amb"; obj_vars = {"n": _amb_alive()}; _obj()


func _amb_done() -> void:
	phase = "amb_done"; amb_on = false
	game.ui.big(Lines.t("amb_win"), 1.8)
	game.ui.set_objective("")
	game.sfx.play("buy")
	var n := amb_n
	get_tree().create_timer(1.7).timeout.connect(func():
		if not is_instance_valid(game) or phase != "amb_done": return
		if n == 1:
			_set_phase("reach")
			game.ui.hint(Lines.t("follow"))
			get_tree().create_timer(5.0).timeout.connect(func(): if is_instance_valid(game) and game.ui and phase == "reach": game.ui.hint(""))
		else:
			_set_phase("to_square"))


# ================================================================ v32: the ability cards
func _ability_pick() -> void:
	phase = "pick"; cutscene = true
	game.ui.set_objective("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AbilityArt.cards(game.ui, _ability_chosen)
	if game.has_meta("autotest_dlg"):
		get_tree().create_timer(2.0).timeout.connect(func(): if is_instance_valid(game) and phase == "pick": AbilityArt.choose(game.ui, int(game.get_meta("autotest_ability", 0))))


func _ability_chosen(i: int) -> void:
	if phase != "pick": return
	cutscene = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var k: String = ["sword", "slow"][clampi(i, 0, 1)]
	ability = Ability.new(); add_child(ability); ability.setup(game, k)
	_start_battle()
	game.ui.hint(Lines.t("ab_ready"))
	get_tree().create_timer(6.0).timeout.connect(func(): if is_instance_valid(game) and game.ui: game.ui.hint(""))


# ================================================================ v32: snowflakes on the road show the way
func _route_from(p: Vector3, pts: Array) -> Array:
	## from the player's spot onwards along the waypoints (skips the ones already behind)
	var best := 0; var bd := 1e9
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]
		var ab := b - a; var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d := (a + ab * t).distance_to(p)
		if d < bd: bd = d; best = i
	var out: Array = [Vector3(p.x, 0, p.z)]
	for i in range(best + 1, pts.size()): out.append(pts[i])
	return out


func _make_flake_meshes() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector2, b: Vector2, w: float):
		var d := (b - a).normalized(); var nn := Vector2(-d.y, d.x) * w * 0.5
		var v := [a + nn, b + nn, b - nn, a - nn]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP); st.add_vertex(Vector3(v[idx].x, 0, v[idx].y))
	for k in 6:
		var a := k * TAU / 6.0
		var dir := Vector2(cos(a), sin(a))
		quad.call(Vector2.ZERO, dir * 0.46, 0.06)
		for r in [0.2, 0.32]:
			var base: Vector2 = dir * r
			var l := 0.14 if r < 0.3 else 0.1
			quad.call(base, base + dir.rotated(0.8) * l, 0.04)
			quad.call(base, base + dir.rotated(-0.8) * l, 0.04)
	flake_mesh = st.commit()
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.albedo_color = Color(0.3, 0.62, 1.0)
	flake_mesh.surface_set_material(0, mt)
	var s2 := SurfaceTool.new(); s2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var a := Vector2(side * 0.24, -0.12); var b := Vector2(0, 0.14)
		var d := (b - a).normalized(); var nn := Vector2(-d.y, d.x) * 0.035
		var v := [a + nn, b + nn, b - nn, a - nn]
		for idx in [0, 1, 2, 0, 2, 3]:
			s2.set_normal(Vector3.UP); s2.add_vertex(Vector3(v[idx].x, 0, v[idx].y))
	arrow_mesh = s2.commit()
	var m2 := mt.duplicate() as StandardMaterial3D; m2.albedo_color = Color(1.0, 0.7, 0.2)
	arrow_mesh.surface_set_material(0, m2)


func _trail_clear() -> void:
	for m in trail:
		if is_instance_valid(m[0]): (m[0] as Node3D).queue_free()
	trail = []


func _trail_make(pts: Array) -> void:
	_trail_clear()
	if flake_mesh == null: _make_flake_meshes()
	var carry := 2.6
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]
		var ln := a.distance_to(b)
		if ln < 0.01: continue
		var dir := (b - a) / ln
		var d := carry
		while d < ln:
			var pos := a + dir * d
			var n := Node3D.new(); game.add_child(n); n.position = Vector3(pos.x, 0.06, pos.z)
			var fm := MeshInstance3D.new(); fm.mesh = flake_mesh; fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fm.rotation.y = randf() * TAU; n.add_child(fm)
			var am := MeshInstance3D.new(); am.mesh = arrow_mesh; am.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			am.position = Vector3(0, 0.03, 0); am.rotation.y = atan2(dir.x, dir.z); am.scale = Vector3.ONE * 1.3; n.add_child(am)
			n.scale = Vector3.ZERO
			trail.append([n, false])
			d += 3.6
		carry = d - ln


func _tick_trail(dt: float) -> void:
	if trail.is_empty(): return
	var p: Vector3 = game.player.position
	var reached := -1
	for i in trail.size():
		var n: Node3D = trail[i][0]
		if not is_instance_valid(n) or trail[i][1]: continue
		if Vector2(n.position.x - p.x, n.position.z - p.z).length() < 2.4: reached = i
	for i in trail.size():
		var e: Array = trail[i]; var n: Node3D = e[0]
		if not is_instance_valid(n): continue
		if i <= reached and not e[1]:
			e[1] = true
			var tw := n.create_tween(); tw.tween_property(n, "scale", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			game._burst(n.position + Vector3(0, 0.2, 0), 5, 1.4)
			continue
		if e[1]: continue
		# a wave of light runs along the road towards the goal; far flakes stay small
		var k := 0.5 + 0.5 * sin(pt * 3.2 - i * 0.55)
		var far := clampf(1.0 - (n.position.distance_to(p) - 6.0) / 40.0, 0.35, 1.0)
		var want := (1.15 + 0.4 * k) * far * (1.0 if not cutscene else 0.0)
		n.scale = n.scale.lerp(Vector3.ONE * want, minf(1.0, dt * 5.0))
		n.get_child(0).rotation.y += dt * 0.5
		(n.get_child(1) as Node3D).position.y = 0.04 + 0.12 * k


func _battle_end() -> void:
	var sc: Array = game.S["score"]
	if true:
		game.ui.battle_plate(false)
		game.ui.big(Lines.t("battle_win"), 2.6)
		game.sfx.play("win")
		phase = "battle_won"; pt = 0.0
		game.ui.set_objective("")
		for u in allies: if not u.is_frozen(): u.play_gesture("victory", 2.0)
		get_tree().create_timer(2.8).timeout.connect(func(): if is_instance_valid(self) and phase == "battle_won": _scene_king_down())
	else:
		game.ui.big(Lines.t("battle_lose"), 2.6)
		game.sfx.play("lose")
		game.S["score"] = [0, 0]; btime = BATTLE_TIME


func _king_idle(u: Unit, dt: float) -> void:
	## on the dais: watch the player, now and then throw a snowball at him during the battle
	u.in_move = Vector2.ZERO
	if u.has_meta("goto"): return
	var p: Unit = game.player
	_face(u, p.position)
	if phase != "battle": return
	king_t -= dt
	if king_t <= 0.0:
		king_t = randf_range(3.5, 5.5)
		if not p.is_frozen() and u.position.distance_to(p.position) < 30.0: _volley(u, 1)


func _scene_king_down() -> void:
	phase = "pre_boss"
	run([
		{"say": "king", "t": "s4_5", "g": "salute"},
		{"do": func():
			# v42: back to the jump — he leaps off the dais into the square and comes for the player
			boss.play_gesture("boss_appear", 1.0)
			boss.floor_y = 0.0
			var tw := boss.create_tween()
			tw.tween_property(boss, "position", Vector3(0, 2.6, -12.5), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(boss, "position", Vector3(0, 0, -11.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				if is_instance_valid(boss): game.cam_shake = 0.9; game.sfx.play("slam"); _burst_ring(boss.position + Vector3(0, 0.3, 0)))},
		{"wait": 1.2},
	], _start_boss)


# ================================================================ boss
func _start_boss() -> void:
	boss.set_meta("aggro", true)
	boss.snow = Unit.MAX_SNOW
	boss_st = {"cd": 2.5, "act": "", "t": 0.0, "seq": 0, "air": false, "hit": false, "dir": Vector3.ZERO, "r": 0.0, "wave_on": false}
	_set_phase("boss")
	game.ui.big(G.t("boss_come"), 2.6)
	boss.play_gesture("boss_appear", 2.0); boss.set_emotion("happy", 2.0)
	game.ui.boss_bar(true)
	game.sfx.play("boss")
	game.sfx.mood("boss", 1.2)
	game.cam_shake = 0.8
	ring = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.82; tm.outer_radius = 1.0; tm.rings = 48; tm.ring_segments = 6
	var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.7, 0.9, 1.0, 0.85); rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.material = rm; ring.mesh = tm; ring.visible = false; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; game.add_child(ring)
	tele = MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 1.0; cm.bottom_radius = 1.0; cm.height = 0.03; cm.radial_segments = 40
	var tmm := StandardMaterial3D.new(); tmm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tmm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmm.albedo_color = Color(1.0, 0.2, 0.25, 0.3)
	cm.material = tmm; tele.mesh = cm; tele.visible = false; tele.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; game.add_child(tele)
	# the armies step back and watch
	for u in allies + army:
		if is_instance_valid(u):
			var a := atan2(u.position.z, u.position.x)
			_walk_to(u, Vector3(cos(a) * 16.0, 0, clampf(sin(a) * 16.0, -14.0, 16.0))); u.set_meta("stroll", true)


func boss_ai(u: Unit, dt: float) -> void:
	var p: Unit = game.player
	var bs := boss_st
	u.snow = Unit.MAX_SNOW
	var to := Vector2(p.position.x - u.position.x, p.position.z - u.position.z)
	var dist := to.length(); var n := to / maxf(dist, 0.01)
	var rage := u.hp <= BOSS_HP / 3
	u.in_jump = false; u.in_crouch = false; u.in_sprint = false; u.aiming = true
	bs["t"] += dt
	match bs["act"]:
		"":
			# v42: he walks the square again — keeps his distance, circles, then attacks
			var want := 10.0
			var k := 1.0 if dist > want + 3.0 else (-0.7 if dist < want - 3.0 else 0.0)
			u.in_move = (n * k + Vector2(-n.y, n.x) * 0.45).limit_length(1.0) * 0.8
			u.face_yaw = atan2(n.x, n.y)
			bs["cd"] -= dt
			if summons_done < 2 and u.hp <= BOSS_HP - (summons_done + 1) * BOSS_HP / 3:
				_boss_start("summon")
			elif bs["cd"] <= 0.0 and not p.is_frozen():
				var order := ["volley", "slam", "dash", "volley", "rain"]
				_boss_start(order[bs["seq"] % order.size()]); bs["seq"] += 1
		"volley":
			u.in_move = Vector2.ZERO; u.face_yaw = atan2(n.x, n.y)
			if bs["t"] < 0.05 and not u.charging: u.start_charge()
			if bs["t"] > 0.7:
				u.play_gesture("boss_attack", 1.0); u.set_emotion("angry", 1.2)
				_volley(u, 8 if rage else 5)
				_boss_end(1.8 if rage else 2.65)
		"slam":
			u.in_move = Vector2.ZERO
			if bs["t"] < 0.6:
				tele.visible = true; tele.position = Vector3(u.position.x, 0.03, u.position.z)
				var s: float = 1.5 + bs["t"] * 6.0; tele.scale = Vector3(s, 1, s)
				u.in_crouch = true
			elif not bs["air"] and bs["t"] < 0.7:
				u.in_jump = true; bs["air"] = true
				game.ui.big(G.t("boss_jump"), 1.2)
			elif bs["air"] and u.on_ground and bs["t"] > 0.9:
				bs["air"] = false; tele.visible = false
				_shockwave(u)
				_boss_end(2.4 if rage else 3.3)
		"rain":
			# v41 (instead of the dash): he raises both arms and snowballs rain down around the player
			u.in_move = Vector2.ZERO; u.face_yaw = atan2(n.x, n.y)
			if bs["t"] < 0.05: u.play_gesture("boss_summon", 1.2); u.set_emotion("angry", 1.4)
			if bs["t"] > 0.55 and not bs["hit"]:
				bs["hit"] = true
				for i in (7 if rage else 5):
					var to_p := p.position + Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
					_lob(u, to_p, 0.12 * i)
			if bs["t"] > 1.6: _boss_end(2.0 if rage else 2.8)
		"dash":
			if bs["t"] < 0.8:
				u.in_move = Vector2.ZERO; u.in_crouch = true; u.face_yaw = atan2(n.x, n.y)
				bs["dir"] = Vector3(n.x, 0, n.y)
				tele.visible = true; tele.position = Vector3(u.position.x, 0.03, u.position.z) + bs["dir"] * 3.0
				tele.scale = Vector3(1.4, 1, 1.4)
			elif bs["t"] < 2.0:
				tele.visible = false
				var dv: Vector3 = bs["dir"]
				u.in_move = Vector2(dv.x, dv.z); u.in_sprint = true
				u.position += dv * 13.0 * dt
				game.collide(u)
				if randf() < dt * 20.0: game._burst(u.position + Vector3(0, 0.2, 0), 5, 2.0)
				if not bs["hit"] and not p.is_frozen() and Vector2(p.position.x - u.position.x, p.position.z - u.position.z).length() < u.hit_r + 1.0:
					bs["hit"] = true
					game._hit_unit(p, u, p.position + Vector3(0, 1, 0))
					var push := Vector3(dv.x, 0, dv.z) * 3.5
					p.position += push; game.collide(p)
					game.cam_shake = 1.0
			else:
				_boss_end(2.0 if rage else 2.85)
		"summon":
			u.in_move = Vector2.ZERO
			if bs["t"] < 0.05:
				u.play_gesture("boss_summon", 1.4); u.set_emotion("sly", 1.6)
				game.ui.big(G.t("boss_call"), 2.0)
				summons_done += 1
				if summons_done == 2: game.ui.pop(G.t("boss_rage"))
				var spots: Array = L["alleys"]
				for i in 2:                                     # v24: 3 -> 2 per call
					var a: Array = spots[i % 2]
					var m := _mouse(["private", "scout", "grenadier"][i], Vector3(a[0], 0, a[1]) + Vector3(randf_range(-1, 1), 0, randf_range(-1.5, 1.5)))
					m.set_meta("summon", true); m.snow = 4
			if bs["t"] > 1.4: _boss_end(1.5)


func _boss_start(a: String) -> void:
	boss_st["act"] = a; boss_st["t"] = 0.0; boss_st["hit"] = false; boss_st["air"] = false


func _lob(u: Unit, at: Vector3, delay: float) -> void:
	## a high snowball falling on a spot (the king's "rain")
	get_tree().create_timer(delay).timeout.connect(func():
		if not is_instance_valid(u) or phase != "boss": return
		var from := u.position + Vector3(0, u.height * 0.95, 0)
		var tt := 1.25
		var flat := Vector3(at.x - from.x, 0, at.z - from.z)
		var vy: float = (0.3 - from.y + 0.5 * game.G_BALL * tt * tt) / tt
		game._on_threw(u, from, flat / tt + Vector3(0, vy, 0)))


func _boss_end(cd: float) -> void:
	boss_st["act"] = ""; boss_st["cd"] = cd; tele.visible = false
	if is_instance_valid(boss) and boss.charging: boss.cancel_charge()


func _volley(u: Unit, n: int) -> void:
	var p: Unit = game.player
	var from := u.position + Vector3(0, u.height * 0.75, 0)
	var aim := p.position + Vector3(0, p.hit_h() * 0.5, 0)
	var flat := Vector3(aim.x - from.x, 0, aim.z - from.z)
	var dist := flat.length(); var dir := flat / maxf(dist, 0.01)
	var spd := 21.0
	var tt := dist / spd
	var vy: float = (aim.y - from.y + 0.5 * game.G_BALL * tt * tt) / maxf(tt, 0.05)
	var spread := deg_to_rad(52.0) if n > 1 else 0.0
	for i in n:
		var a := -spread / 2 + spread * i / maxf(1, n - 1)
		var d2 := dir.rotated(Vector3.UP, a)
		game._on_threw(u, from + d2 * 0.6, d2 * spd + Vector3(0, vy, 0))
	u.cancel_charge()
	u.play_gesture("", 0.0)


func _shockwave(u: Unit) -> void:
	game.cam_shake = 1.3
	game.sfx.play("slam")
	for i in 10:
		var a := i * TAU / 10.0
		game._burst(u.position + Vector3(cos(a), 0.2, sin(a)) * 2.0, 10, 4.0)
	boss_st["wave_on"] = true; boss_st["r"] = 1.0; boss_st["c"] = u.position; boss_st["whit"] = false
	ring.visible = true


func _boss_fx(dt: float) -> void:
	if not boss_st.get("wave_on", false): return
	boss_st["r"] += dt * 15.0
	var r: float = boss_st["r"]
	var c: Vector3 = boss_st["c"]
	ring.position = Vector3(c.x, 0.15, c.z); ring.scale = Vector3(r, 2.0, r)
	(ring.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = clampf(1.0 - r / 17.0, 0, 1) * 0.9
	var p: Unit = game.player
	var d := Vector2(p.position.x - c.x, p.position.z - c.z).length()
	if not boss_st["whit"] and absf(d - r) < 0.9 and p.position.y < 0.35 and not p.is_frozen():
		boss_st["whit"] = true
		game._hit_unit(p, boss, p.position + Vector3(0, 0.5, 0))
	if r > 17.0:
		boss_st["wave_on"] = false; ring.visible = false


# ================================================================ 5: finale
func _boss_defeated() -> void:
	phase = "defeat"; pt = 0.0
	obj_key = ""; _obj()
	game.sfx.mood("", 2.5)
	game.ui.boss_bar(false)
	game.ui.big(G.t("victory_boss"), 2.6)
	ring.visible = false; tele.visible = false
	for u in game.units.duplicate():
		if u.has_meta("summon"): _shatter(u)
	get_tree().create_timer(2.6).timeout.connect(func():
		if not is_instance_valid(self): return
		game.thaw(boss); boss.play_gesture("boss_defeat", 2.4); boss.set_emotion("sad", 3.0)
		_scene_finale())


func _scene_finale() -> void:
	var p: Unit = game.player
	if p.is_frozen(): game.thaw(p)
	for u in game.units:
		u.won = false
		if u != boss and u != p: _face(u, boss.position)
	_face(p, boss.position); _face(boss, p.position)
	if survivor.position.distance_to(p.position) > 4.0: survivor.position = p.position + Vector3(1.6, 0, 1.2)
	run([
		{"say": "king", "t": "s5_1"},
		{"say": "n1", "t": "s5_2"},
		{"do": func(): boss.in_crouch = true},
		{"say": "king", "t": "s5_3"},
		{"do": _magic_start},
		{"wait": 1.6},
		{"do": _dissolve_all},
		{"wait": 2.4},
		{"do": _grow_tree},
		{"wait": 5.2},
		{"do": _creator_appear},
		{"wait": 5.4},
		{"say": "creator", "t": "s5_4"},
		{"say": "creator", "t": "s5_5"},
		{"do": _conjure_gifts},
		{"wait": 2.0},
		{"say": "creator", "t": "s5_6"},
		{"do": _creator_leave},
		{"wait": 1.3},
		{"do": _all_return},
		{"wait": 2.2},
	], func():
		_set_phase("gifts")
		game.ui.chapter("", Lines.t("gifts")))
	phase = "magic"


func _magic_start() -> void:
	game.sfx.play("magic")
	game.ui.gold_flash(0.45, 2.2, 3.4, 2.4)
	_cam_to(Vector3(0, 8, 25), Vector3(0, 3, 0), 1.0)
	sparkle = CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = Color(1.0, 0.82, 0.4); m.vertex_color_use_as_albedo = true
	q.material = m
	sparkle.mesh = q; sparkle.amount = 260; sparkle.lifetime = 3.0
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; sparkle.emission_box_extents = Vector3(18, 1, 16)
	sparkle.direction = Vector3.UP; sparkle.spread = 25; sparkle.initial_velocity_min = 1.0; sparkle.initial_velocity_max = 3.0; sparkle.gravity = Vector3(0, 0.6, 0)
	var gr := Gradient.new(); gr.set_color(0, Color(1, 0.9, 0.5, 0)); gr.add_point(0.2, Color(1, 0.85, 0.45, 1)); gr.set_color(gr.get_point_count() - 1, Color(1, 0.7, 0.3, 0))
	sparkle.color_ramp = gr
	sparkle.position = Vector3(0, 0.5, 0); game.add_child(sparkle)
	for s in smoke: (s as CPUParticles3D).emitting = false


var _quads := {}
func _spark_quad(sz: float, col: Color) -> QuadMesh:
	## v42: the glowing particle quads are shared — a new mesh + material for every burst made the finale hitch
	var key := "%s_%s" % [sz, col.to_html()]
	if _quads.has(key): return _quads[key]
	var q := QuadMesh.new(); q.size = Vector2(sz, sz)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = col; m.vertex_color_use_as_albedo = true; q.material = m
	_quads[key] = q
	return q


func _gold_burst(c: Vector3, n := 40) -> void:
	var e := CPUParticles3D.new()
	e.mesh = _spark_quad(0.1, Color(1.0, 0.85, 0.45)); e.one_shot = true; e.amount = n; e.lifetime = 1.4; e.explosiveness = 0.85
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = Vector3(0.35, 0.9, 0.35)
	e.direction = Vector3.UP; e.spread = 50; e.initial_velocity_min = 0.6; e.initial_velocity_max = 2.4; e.gravity = Vector3(0, 1.2, 0)
	e.position = c; game.add_child(e); e.emitting = true
	get_tree().create_timer(2.0).timeout.connect(e.queue_free)


func _dissolve_all() -> void:
	var i := 0
	for u in game.units:
		var uu: Unit = u
		var tw := uu.create_tween()
		tw.tween_interval(0.12 * i)
		tw.tween_callback(func(): _gold_burst(uu.position + Vector3(0, 1.0, 0), 50))
		tw.tween_property(uu, "scale", Vector3(0.02, 1.4, 0.02), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): uu.visible = false; uu.set_meta("gone", true))
		i += 1


func _grow_tree() -> void:
	var w = game.world
	game.sfx.mood("playlist", 3.0)
	w.restore_city(true)
	w.show_tree(true)
	var t: Node3D = w.xtree
	t.scale = Vector3(0.05, 0.02, 0.05)
	_cam_to(Vector3(0, 6.5, 22), Vector3(0, 5.5, 0), 1.2)
	var tw := t.create_tween()
	tw.tween_property(t, "scale", Vector3(0.18, 1.3, 0.18), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "scale", Vector3(1.3, 1.3, 1.3), 1.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(k: float): w.set_tree_lit(k), 0.0, 1.0, 1.6)
	tw.parallel().tween_callback(func(): game.sfx.play("lights"))
	for k in 8:
		get_tree().create_timer(3.1 + k * 0.12).timeout.connect(func():
			if is_instance_valid(game): game._burst(Vector3(randf_range(-2, 2), randf_range(2, 10), randf_range(-2, 2)), 20, 5.0))


func _creator_appear() -> void:
	## v41: the Keeper of the Magic simply walks in from the street with a big sack of presents over his shoulder
	var c := Creator.new(); creator = c; game.add_child(c)
	c.position = Vector3(0, 0, 27.0); c.rotation.y = PI
	c.look_at_pos = Vector3.ZERO
	c.carry_sack(true); c.walk_k = 1.0
	var tw := c.create_tween()
	tw.tween_property(c, "position", Vector3(0, 0.0, 9.5), 4.6)
	tw.tween_callback(func(): c.walk_k = 0.0)
	tw.tween_property(c, "rotation:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _gold_burst(Vector3(0, 1.2, 9.5), 30); c.look_at_pos = Vector3(0, 1.6, 14.0))
	game.sfx.play("lights")
	# from the square: he comes towards us down the street, then a closer look once he stops and turns round
	_cam_to(Vector3(2.6, 1.5, 5.2), Vector3(0, 1.9, 18.0), 1.2)
	get_tree().create_timer(4.4).timeout.connect(func():
		if is_instance_valid(c) and phase == "magic": _cam_to(Vector3(1.1, 2.6, 13.4), Vector3(0, 2.35, 9.5), 1.0))


func _conjure_gifts() -> void:
	## he swings the sack down, it bursts open and the presents tumble into a proper pile
	var c := creator as Creator
	c.raise_staff()
	game.sfx.play("magic", 0.6)
	_cam_to(Vector3(4.6, 3.0, 12.2), Vector3(0, 0.9, 5.6), 1.6)
	pile = Node3D.new(); pile.position = Vector3(0, 0, 5.6); game.add_child(pile)
	var from := pile.position + Vector3(0, 1.2, 0)
	if c.sack:
		from = c.sack.global_position
		var sk := c.sack; c.sack = null
		var keep := sk.global_transform
		sk.get_parent().remove_child(sk); game.add_child(sk); sk.global_transform = keep
		var st := sk.create_tween()
		st.tween_property(sk, "global_position", pile.position + Vector3(0, 0.55, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		st.tween_callback(func(): _gold_burst(pile.position + Vector3(0, 0.6, 0), 70); game.sfx.play("gift", 0.8))
		st.tween_property(sk, "scale", Vector3(1.4, 0.05, 1.4), 0.25)
		st.tween_callback(sk.queue_free)
	# the pile: a ring of big boxes on the snow, a smaller ring on top of them, one on the very top, little ones around
	var slots: Array = []
	var s0 := [0.72, 0.62, 0.68, 0.58, 0.7, 0.6, 0.66]
	for i in 7:
		var a := i * TAU / 7.0 + 0.2
		slots.append([Vector3(cos(a) * 0.82, 0.0, sin(a) * 0.82), s0[i]])
	slots.append([Vector3(0, 0, 0), 0.8])
	var h1 := 0.8 * 0.82
	for i in 4:
		var a := i * TAU / 4.0 + 0.6
		slots.append([Vector3(cos(a) * 0.38, h1 * 0.78, sin(a) * 0.38), 0.5])
	slots.append([Vector3(0.05, h1 * 0.78 + 0.5 * 0.8, 0.0), 0.42])
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		slots.append([Vector3(cos(a) * 1.55, 0.0, sin(a) * 1.4), randf_range(0.3, 0.4)])
	for i in slots.size():
		var g := _gift_mesh(GIFT_COLS[i % GIFT_COLS.size()], slots[i][1])
		pile.add_child(g)
		var dst: Vector3 = slots[i][0]
		g.rotation = Vector3(randf_range(-0.05, 0.05), randf() * TAU, randf_range(-0.05, 0.05))
		g.global_position = from; g.scale = Vector3.ONE * 0.2
		var t2 := g.create_tween(); t2.tween_interval(0.5 + 0.07 * i)
		t2.tween_property(g, "position", dst + Vector3(0, 0.9, 0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t2.parallel().tween_property(g, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
		t2.tween_property(g, "position", dst, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	game.world.colliders.append({"x": 0.0, "z": 5.6, "r": 1.7, "h": 1.6})


func _creator_leave() -> void:
	## his job is done: a bow of the cane, a swirl of gold, and he is gone
	var c := creator as Creator
	if c == null or not is_instance_valid(c): return
	c.raise_staff()
	game.sfx.play("magic", 0.5)
	var tw := c.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func(): _gold_burst(c.global_position + Vector3(0, 1.3, 0), 80))
	tw.tween_property(c, "scale", Vector3(0.05, 1.6, 0.05), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): creator = null; c.queue_free())


var _papers := {}


func _paper(c: Color) -> StandardMaterial3D:
	## wrapping paper: stripes, dots or tiny snowflake-crosses on the box colour
	var key := c.to_html()
	if _papers.has(key): return _papers[key]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var light := c.lightened(0.45); var dark := c.darkened(0.18)
	var kind := int(absf(c.r * 7.0 + c.g * 13.0 + c.b * 5.0)) % 3
	for y in n:
		for x in n:
			var col := c
			match kind:
				0: if ((x + y) / 8) % 2 == 0: col = dark
				1:
					var dx := (x % 16) - 8; var dy := (y % 16) - 8
					if dx * dx + dy * dy < 10: col = light
				2:
					var mx := x % 16; var my := y % 16
					if (mx == 8 and absi(my - 8) < 5) or (my == 8 and absi(mx - 8) < 5) or (absi(mx - 8) == absi(my - 8) and absi(mx - 8) < 4): col = light
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(img); m.roughness = 0.45
	m.uv1_scale = Vector3(3, 2, 1); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_papers[key] = m
	return m


func _gift_mesh(c: Color, s: float) -> Node3D:
	## v32: a wrapped present with a lid, ribbons both ways, a two-loop bow with tails and a tag
	var n := Node3D.new()
	var paper := _paper(c)
	var bm := BoxMesh.new(); bm.size = Vector3(s * 0.96, s * 0.66, s * 0.96)
	_mesh(n, bm, paper, Vector3(0, s * 0.33, 0))
	var lid := BoxMesh.new(); lid.size = Vector3(s * 1.04, s * 0.17, s * 1.04)
	_mesh(n, lid, paper, Vector3(0, s * 0.735, 0))
	var rc := Color(1.0, 0.82, 0.3) if c.g < 0.7 or c.r < 0.5 else Color(0.85, 0.1, 0.2)
	if c.r > 0.9 and c.g > 0.9: rc = Color(0.85, 0.1, 0.2)
	var rk := "rib" + rc.to_html()                  # v42: one ribbon / tag material per colour, not per present
	if not _papers.has(rk):
		var rm := _mat(rc, 0.25); rm.metallic = 0.35; rm.roughness = 0.3; _papers[rk] = rm
	var rib: StandardMaterial3D = _papers[rk]
	if not _papers.has("tag"): _papers["tag"] = _mat(Color(0.97, 0.94, 0.86))
	for d in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var r1 := BoxMesh.new(); r1.size = Vector3(s * 0.98, s * 0.67, s * 0.16) if d.x > 0 else Vector3(s * 0.16, s * 0.67, s * 0.98)
		_mesh(n, r1, rib, Vector3(0, s * 0.33, 0))
		var r2 := BoxMesh.new(); r2.size = Vector3(s * 1.06, s * 0.18, s * 0.17) if d.x > 0 else Vector3(s * 0.17, s * 0.18, s * 1.06)
		_mesh(n, r2, rib, Vector3(0, s * 0.735, 0))
	var loop := TorusMesh.new(); loop.inner_radius = s * 0.075; loop.outer_radius = s * 0.15; loop.rings = 16; loop.ring_segments = 8
	for sx in [-1.0, 1.0]:
		var lp := _mesh(n, loop, rib, Vector3(sx * s * 0.12, s * 0.9, 0), Vector3(PI / 2, 0, sx * 0.55))
		lp.scale = Vector3(1.0, 1.0, 0.55)
	var knot := SphereMesh.new(); knot.radius = s * 0.07; knot.height = s * 0.11
	_mesh(n, knot, rib, Vector3(0, s * 0.86, 0))
	for sx in [-1.0, 1.0]:
		var tail := BoxMesh.new(); tail.size = Vector3(s * 0.09, s * 0.012, s * 0.32)
		_mesh(n, tail, rib, Vector3(sx * s * 0.07, s * 0.835, s * 0.16), Vector3(0.25, sx * 0.45, 0))
	var tag := BoxMesh.new(); tag.size = Vector3(s * 0.16, s * 0.1, s * 0.01)
	_mesh(n, tag, _papers["tag"], Vector3(s * 0.38, s * 0.62, s * 0.53), Vector3(0.1, 0.5, 0.35))
	return n


func _all_return() -> void:
	## everybody is back, together on the festive square, in a ring facing the tree
	var p: Unit = game.player
	var list: Array = game.units.duplicate()
	var others: Array = list.filter(func(u): return u != p)
	others.shuffle()
	for i in others.size():
		var u: Unit = others[i]
		var a := -PI * 0.95 + (i + 0.5) / others.size() * PI * 1.9 + PI / 2      # leave the south (the street) open
		var r := 11.0 + (i % 2) * 2.2
		u.position = Vector3(cos(a) * r, 0, sin(a) * r * 0.85 - 1.0)
		if u == boss: u.position = Vector3(-6.0, 0, -9.0)
		u.floor_y = 0.0; u.in_crouch = false; u.won = false
		if u.is_frozen(): u.unfreeze()
		_face(u, Vector3.ZERO)
		u.remove_meta("goto"); u.remove_meta("stroll"); u.remove_meta("follow")
	p.position = Vector3(0, 0, 13.0); _face(p, Vector3(0, 0, 0))
	var i := 0
	for u in list:
		var uu: Unit = u
		uu.visible = true; uu.remove_meta("gone"); uu.scale = Vector3(0.02, 1.4, 0.02)
		var tw := uu.create_tween(); tw.tween_interval(0.07 * i)
		tw.tween_callback(func(): _gold_burst(uu.position + Vector3(0, 1.0, 0), 40))
		tw.tween_property(uu, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	if sparkle: sparkle.emitting = false
	game.cam_yaw = PI; game.cam_pitch = -0.12
	game.cam.global_position = p.position + Vector3(0, 2.2, 3.4)
	game.cam_pos = game.cam.global_position
	_cam_to(p.position + Vector3(0.7, 2.3, 3.4), p.position + Vector3(0, 1.6, -4.0), 2.0)
	game.ui.ammo_visible(false)
	for u in _recipients(): _marker(u)
	_more_givers()


func _more_givers() -> void:
	## v41: townsfolk come out to share presents too — three more mice from the alleys, two more Nutcrackers from the street
	var spots := [[Vector3(-27, 0, 0.5), "mouse", "private"], [Vector3(27, 0, -0.5), "mouse", "scout"], [Vector3(-26, 0, -1.5), "mouse", "drummer"],
		[Vector3(-1.5, 0, 22.0), "nut", "snow"], [Vector3(1.5, 0, 23.0), "nut", "candy"]]
	for i in spots.size():
		var sp: Array = spots[i]
		var u: Unit
		if sp[1] == "mouse": u = _mouse(sp[2], sp[0])
		else:
			u = game._spawn(0, "nut", "", {"skin": sp[2]}); u.position = sp[0]
			u.name_txt = G.t("nut")
		u.snow = 0; u.set_meta("helper", true)
		var a := atan2(u.position.z, u.position.x)
		_walk_to(u, Vector3(cos(a) * 9.0, 0, sin(a) * 8.0)); u.set_meta("stroll", true)
		npc_gift[u.get_instance_id()] = {"st": "idle", "t": 3.0 + i * 0.8, "to": null}


# ================================================================ 6: give the magic
func _recipients() -> Array:
	return game.units.filter(func(u): return u != game.player and not u.has_meta("helper"))


func _gift_goal() -> int:
	return mini(GIFT_GOAL, _recipients().size())


func _tick_npc_gifts(dt: float) -> void:
	## everybody joins in: walk to the pile, take a present, carry it to someone and hand it over
	var busy := 0
	for v in npc_gift.values(): if v["st"] != "idle": busy += 1
	for u in game.units.filter(func(o): return o != game.player):
		var id: int = u.get_instance_id()
		if not npc_gift.has(id): npc_gift[id] = {"st": "idle", "t": randf_range(0.3, 3.5), "to": null}
		var g: Dictionary = npc_gift[id]
		match g["st"]:
			"idle":
				g["t"] -= dt
				if g["t"] <= 0.0 and busy < 9 and not u.has_meta("held_gift"):      # v41: more of them at once (was 5)
					busy += 1
					var a := randf() * TAU
					g["st"] = "to_pile"; g["t"] = 9.0
					_walk_to(u, pile.position + Vector3(cos(a), 0, sin(a)) * 1.9); u.set_meta("stroll", true)
			"to_pile":
				g["t"] -= dt
				if not u.has_meta("goto") or g["t"] <= 0.0:
					u.remove_meta("goto")
					var gift := _gift_mesh(GIFT_COLS[randi() % GIFT_COLS.size()], 0.42 * u.height / 1.75)
					game.add_child(gift); u.set_meta("held_gift", gift)
					u.play_gesture("scoop", 0.7)
					var cands: Array = game.units.filter(func(o): return o != u and not o.has_meta("gone"))
					var to: Unit = cands[randi() % cands.size()]
					g["to"] = to; g["st"] = "to_target"; g["t"] = 12.0
			"to_target":
				g["t"] -= dt
				var to: Unit = g["to"]
				if not is_instance_valid(to): g["st"] = "idle"; continue
				var d := Vector2(to.position.x - u.position.x, to.position.z - u.position.z)
				if d.length() > 1.7 and g["t"] > 0.0:
					if not u.has_meta("goto") or (u.get_meta("goto") as Vector3).distance_to(to.position) > 1.6:
						var dn := d.normalized()
						_walk_to(u, to.position - Vector3(dn.x, 0, dn.y) * 1.3)
				else:
					u.remove_meta("goto")
					_npc_hand_over(u, to)
					g["st"] = "idle"; g["t"] = randf_range(3.0, 7.0)


func _npc_hand_over(from: Unit, to: Unit) -> void:
	var gift = from.get_meta("held_gift") if from.has_meta("held_gift") else null
	from.remove_meta("held_gift")
	_face(from, to.position); _face(to, from.position)
	var give: Array = Lines.t("give_npc")
	_bubble(from, give[randi() % give.size()])
	from.play_gesture("wave", 1.2)
	var vol: float = game._vol(to.position)
	game.sfx.play("gift", vol * 0.7)
	if to == game.player:
		game.ui.pop(Lines.t("got_gift"))
		game.sfx.play("gift", 0.8)
		if gift: (gift as Node).queue_free()
		_gold_burst(to.position + Vector3(0, 1.2, 0), 24)
		return
	if to.has_meta("held_gift"):                       # already holding one: the old one goes "into the pocket"
		var old = to.get_meta("held_gift")
		if is_instance_valid(old): (old as Node).queue_free()
	if gift: to.set_meta("held_gift", gift)
	get_tree().create_timer(0.9).timeout.connect(func():
		if not is_instance_valid(to): return
		var line: String
		if to == boss: line = Lines.t("re_king")
		elif to == survivor: line = Lines.t("re_n2")
		else:
			var arr: Array = Lines.t("re_mouse" if to.team == 1 else "re_nut")
			line = arr[randi() % arr.size()]
		_bubble(to, line)
		to.play_gesture("victory" if randf() < 0.5 else "wave", 1.6)
		_gold_burst(to.position + Vector3(0, 1.3, 0), 18))


func _marker(u: Unit) -> void:
	var mk := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.16; sm.height = 0.42; sm.radial_segments = 4; sm.rings = 2
	mk.mesh = sm; mk.material_override = _mat(Color(1.0, 0.8, 0.3), 2.0); mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(mk); markers[u.get_instance_id()] = [mk, u]


func _tick_gifts(dt: float) -> void:
	_tick_npc_gifts(dt)
	var p: Unit = game.player
	var near_pile := Vector2(p.position.x - pile.position.x, p.position.z - pile.position.z).length() < 3.2
	var best: Unit = null; var bd := 2.8
	p.carrying = carried != null
	if carried:
		carried.global_position = _hold_point(p)                  # v41: in both hands, in front of the chest
		carried.rotation.y = p.yaw
		for u in _recipients():
			if gifted.has(u.get_instance_id()): continue
			var d := Vector2(u.position.x - p.position.x, u.position.z - p.position.z).length()
			if d < bd: bd = d; best = u
	for u in _recipients():                     # people turn to look at you as you come close
		if u.position.distance_to(p.position) < 5.0 and not u.has_meta("goto") and npc_gift.get(u.get_instance_id(), {}).get("st", "idle") == "idle": u.face_yaw = atan2(p.position.x - u.position.x, p.position.z - u.position.z)
	if carried == null and near_pile:
		game.ui.interact(Lines.t("take_gift"), -1.0)
		if _hold_e(): _take_gift()
	elif carried and best:
		game.ui.interact(Lines.t("give_gift") + " · " + best.name_txt, -1.0)
		if _hold_e(): _give_gift(best)
	else:
		game.ui.interact("", -1.0)
	interacting = true


func _take_gift() -> void:
	carried = _gift_mesh(GIFT_COLS[randi() % GIFT_COLS.size()], 0.5)
	game.add_child(carried)
	game.sfx.play("tick")


func _give_gift(u: Unit) -> void:
	var g := carried; carried = null
	gifted[u.get_instance_id()] = true
	var tw := g.create_tween()
	tw.tween_property(g, "global_position", _hold_point(u), 0.35).set_trans(Tween.TRANS_QUAD)
	if u.has_meta("held_gift"):
		var old = u.get_meta("held_gift")
		if is_instance_valid(old): (old as Node).queue_free()
	u.set_meta("held_gift", g)
	var pts := 20 if u == boss else (15 if u.team == 1 else 10)
	kind_pts += pts
	game.ui.pop(Lines.t("kind", {"k": pts}))
	game.sfx.play("gift")
	_gold_burst(u.position + Vector3(0, 1.4, 0), 30)
	u.play_gesture("victory" if randf() < 0.6 else "wave", 2.0)
	var line: String
	if u == boss: line = Lines.t("re_king")
	elif u == survivor: line = Lines.t("re_n2")
	else:
		var arr: Array = Lines.t("re_mouse" if u.team == 1 else "re_nut")
		line = arr[randi() % arr.size()]
	_bubble(u, line)
	var id := u.get_instance_id()
	if markers.has(id): (markers[id][0] as Node).queue_free(); markers.erase(id)
	obj_vars = {"n": mini(gifted.size(), _gift_goal()), "t": _gift_goal()}; _obj()
	if gifted.size() == _gift_goal():
		game.ui.interact("", -1.0)
		get_tree().create_timer(2.2).timeout.connect(func(): if is_instance_valid(self): _scene_final())


func _bubble(u: Unit, text: String) -> void:
	var l := Label3D.new(); l.text = text; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true
	l.font_size = 40; l.pixel_size = 0.0045; l.outline_size = 12; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.width = 560.0; l.modulate = Color(1, 0.97, 0.88); l.outline_modulate = Color(0.08, 0.06, 0.15, 0.9)
	game.add_child(l); l.global_position = u.position + Vector3(0, u.height + 0.5, 0)
	bubbles.append([l, u, 2.8])


func _tick_bubbles(dt: float) -> void:
	for b in bubbles.duplicate():
		b[2] -= dt
		var l: Label3D = b[0]; var u: Unit = b[1]
		if is_instance_valid(u): l.global_position = u.position + Vector3(0, u.height + 0.5 + (2.8 - b[2]) * 0.12, 0)
		l.modulate.a = clampf(b[2] / 0.6, 0.0, 1.0)
		if b[2] <= 0.0: l.queue_free(); bubbles.erase(b)
	for u in game.units:
		if u == game.player: continue
		var held: bool = u.has_meta("held_gift") and is_instance_valid(u.get_meta("held_gift"))
		u.carrying = held
		if held:
			var g: Node3D = u.get_meta("held_gift")
			g.global_position = _hold_point(u); g.rotation.y = u.yaw


func _hold_point(u: Unit) -> Vector3:
	## where both hands meet in the "carry" pose
	var fwd := Vector3(sin(u.yaw), 0, cos(u.yaw))
	return u.position + fwd * 0.36 * u.scale_k / 0.8 + Vector3(0, u.height * 0.47, 0)


func _scene_final() -> void:
	## everyone gathers round the tree and celebrates; the closing line
	phase = "final"; pt = 0.0
	game.ui.set_objective("")
	cutscene = true
	orbit_a = 0.0
	_cam_to(Vector3(0, 6.5, 17.0), Vector3(0, 4.0, 0), 0.8)
	var list: Array = game.units.duplicate()
	for i in list.size():
		var u: Unit = list[i]
		var a := (i + 0.5) / list.size() * TAU
		var r := 5.4 + (i % 2) * 1.5
		var g := Vector3(cos(a) * r, 0, sin(a) * r)
		if Vector2(g.x, g.z - 5.6).length() < 2.2: g += Vector3(cos(a), 0, sin(a)) * 2.0
		u.set_meta("goto", g); u.set_meta("stroll", true)
		u.set_meta("face", atan2(-g.x, -g.z))
	for m in markers.values(): (m[0] as Node).queue_free()
	markers.clear()
	get_tree().create_timer(4.5).timeout.connect(func():
		if not is_instance_valid(self): return
		for u in game.units: u.won = true
		game.sfx.play("win"))
	get_tree().create_timer(5.5).timeout.connect(func(): if is_instance_valid(self): game.ui.caption(Lines.t("final"), 6.0))
	get_tree().create_timer(15.5).timeout.connect(func():
		if not is_instance_valid(self): return
		var st: Dictionary = game._stats(game.player); st["kind"] = kind_pts
		game.end_story())


func _firework() -> void:
	var c := Vector3(randf_range(-16, 16), randf_range(13, 20), randf_range(-14, 6))
	var col: Color = [Color(1, 0.3, 0.35), Color(1, 0.85, 0.3), Color(0.4, 0.75, 1), Color(0.5, 1, 0.55), Color(1, 0.5, 1)][randi() % 5]
	_firework_at(c, col, 70)
	game.sfx.play("thud", 0.35)


func _firework_at(c: Vector3, col: Color, n: int) -> void:
	var e := CPUParticles3D.new()
	e.mesh = _spark_quad(0.25, Color.WHITE); e.color = col; e.one_shot = true; e.amount = n; e.lifetime = 1.8; e.explosiveness = 1.0
	e.direction = Vector3.UP; e.spread = 180; e.initial_velocity_min = 5.0; e.initial_velocity_max = 7.5; e.gravity = Vector3(0, -3.5, 0)
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); e.color_ramp = gr
	e.position = c; game.add_child(e); e.emitting = true
	get_tree().create_timer(2.5).timeout.connect(e.queue_free)


# ================================================================ hooks from the game
func bot(u: Unit, dt: float) -> bool:
	## returns true when the story drives this unit itself
	if u.has_meta("goto"): return true
	if u.has_meta("amb") and (u.has_meta("idle") or cutscene):
		u.in_move = Vector2.ZERO; u.aiming = false
		if u.charging: u.cancel_charge()
		if not cutscene: _face(u, game.player.position)
		return true
	if u == survivor and not has_bag and phase in ["reach", "intro", "amb_talk", "amb", "amb_done"]:
		u.in_move = Vector2.ZERO; u.aiming = false
		return true
	if phase in ["house", "hearth", "magic", "gifts", "final", "defeat", "pre_boss", "pick"] or (cutscene and (u == survivor or u == boss)):
		u.in_move = Vector2.ZERO; u.aiming = false
		if u.charging: u.cancel_charge()
		return true
	if u == boss:
		if phase == "boss" and not u.is_frozen(): boss_ai(u, dt)
		else: u.in_move = Vector2.ZERO
		return true
	if phase == "boss" and u != survivor and not u.has_meta("summon"):
		u.in_move = Vector2.ZERO; u.aiming = false
		_face(u, boss.position if is_instance_valid(boss) else Vector3.ZERO)
		return true
	return false


func can_target(u: Unit, e: Unit) -> bool:
	if e.has_meta("gone"): return false
	if u.has_meta("amb"): return e == game.player or (e == survivor and survivor.has_meta("follow"))
	if e.has_meta("amb"): return u == survivor and survivor.has_meta("follow") and not e.has_meta("idle")
	match phase:
		"battle":
			return e != boss
		"reach", "hearth", "house", "to_square", "arrive", "intro", "amb", "amb_talk", "amb_done":
			# the armies already fight on the square; you two are not in it yet
			if u == survivor: return false
			return e != game.player and e != survivor and e != boss
		"boss":
			if u == survivor: return e == boss
			if u.has_meta("summon"): return e == game.player or e == survivor
			return false
	return false


func idle_move(u: Unit) -> Vector2:
	if u.team == 0 and u.has_meta("follow"):
		var p: Unit = game.player
		var d := Vector2(p.position.x - u.position.x, p.position.z - u.position.z)
		if d.length() > 3.5:
			u.in_sprint = d.length() > 9.0 and u.stamina > 0.4
			var r: Vector2 = game.world.route(u.position, p.position)
			u.face_yaw = atan2(r.x, r.y)
			return r
		return Vector2.ZERO
	return Vector2.ZERO


func can_hit(u: Unit) -> bool:
	if u == game.player: return not (inv_t > 0.0 or game.has_meta("god") or cutscene or phase in ["house", "hearth", "reach", "to_square", "intro", "amb_done"])
	if u == boss: return phase == "boss"
	if u.has_meta("amb"): return not u.has_meta("idle") and not cutscene
	if phase in ["magic", "gifts", "final", "defeat", "pre_boss"]: return false
	return true


func on_hit(u: Unit, by: Unit) -> void:
	if u == game.player:
		game.cam_shake = maxf(game.cam_shake, 0.6)
		game.sfx.play("hitme")
		game.ui.damage_flash()
	if phase == "battle" and is_instance_valid(by) and by.team != u.team:
		game.S["score"][by.team] += 1


func on_freeze(u: Unit, _by: Unit) -> void:
	if u == game.player:
		u.frozen_t = PLAYER_THAW
		return
	if u == boss and phase == "boss":
		u.frozen_t = 1e9
		_boss_defeated()
		return
	if u.has_meta("summon") or u.has_meta("amb") or (phase == "battle" and u.has_meta("wave")):
		u.frozen_t = 1e9
		get_tree().create_timer(2.2).timeout.connect(_shatter_id.bind(u.get_instance_id()))
		if u.has_meta("amb") and phase == "amb": _amb_obj()


func on_thaw(u: Unit) -> void:
	if u == game.player: inv_t = 2.0


func _shatter_id(id: int) -> void:
	var u = instance_from_id(id)
	if u is Unit: _shatter(u)


func _shatter(u: Unit) -> void:
	if not is_instance_valid(u) or not is_instance_valid(game) or not game.units.has(u): return
	game._burst(u.position + Vector3(0, 0.9, 0), 30, 4.5)
	game.sfx.play("thud", game._vol(u.position))
	game.remove_unit(u)


func _burst_ring(c: Vector3) -> void:
	for i in 8:
		var a := i * TAU / 8.0
		game._burst(c + Vector3(cos(a), 0, sin(a)) * 0.8, 8, 3.0)


func cleanup() -> void:
	game.remove_meta("cam_lock")
	if ability: ability.stop()
	Engine.time_scale = 1.0
	_trail_clear()
	AbilityArt.close_cards(game.ui)
	game.sfx.set_duck(false)
	game.ui.dialog_hide()
	game.ui.battle_plate(false)
	if game.world.in_city:
		game.world.show_tree(true); game.world.restore_city(false)
		if game.world.xtree: game.world.xtree.scale = Vector3.ONE
	for c in game.world.colliders.duplicate():
		if c["x"] == 0.0 and c["z"] == 5.6: game.world.colliders.erase(c)
	for n in [beacon, ring, tele, sack, creator, pile, carried, sparkle]:
		if is_instance_valid(n): n.queue_free()
	for n in smoke: if is_instance_valid(n): n.queue_free()
	for m in markers.values(): if is_instance_valid(m[0]): m[0].queue_free()
	for b in bubbles: if is_instance_valid(b[0]): b[0].queue_free()
