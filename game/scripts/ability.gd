class_name Ability
extends Node
## v32: the ability the player picks on reaching the square (story).
##  "sword": F — for 30 s the Nutcracker holds an ice sword, LMB strikes: every mouse hit (around, or in a narrow line ahead) freezes.
##  "slow":  hold F or RMB — time slows down for up to 3 s to aim; the ball flies slowly and speeds up once the button is let go.

const SWORD_T := 30.0
const SWORD_CD := 30.0
const SLOW_T := 3.0
const SLOW_CD := 8.0
const SLOW_SCALE := 0.3

var game
var kind := ""
var active := false
var t := 0.0
var cd := 0.0
var sword: Node3D
var swing_t := -1.0
var swing_cd := 0.0
var hit_done := true
var force_hold := false
var slot: Control
var icon: AbilityArt
var tint: TextureRect
var ice_mat: StandardMaterial3D


func setup(g, k: String) -> void:
	game = g; kind = k
	# HUD slot, bottom right: the card art in a circle + the key
	slot = Control.new(); slot.anchor_left = 1; slot.anchor_right = 1; slot.anchor_top = 1; slot.anchor_bottom = 1
	slot.offset_left = -150; slot.offset_right = -36; slot.offset_top = -168; slot.offset_bottom = -36
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.hud.add_child(slot)
	icon = AbilityArt.new(); icon.kind = k; icon.set_meta("hud", true)
	icon.position = Vector2(8, 0); icon.size = Vector2(98, 98)
	slot.add_child(icon)
	var key: Label = game.ui.lbl("F" if k == "sword" else "F / ПКМ" if G.lang == "ru" else "F / RMB", 13, game.ui.GOLD, 800, 2)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; key.position = Vector2(-20, 104); key.size = Vector2(154, 20)
	key.add_theme_constant_override("outline_size", 6); key.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	slot.add_child(key)
	slot.modulate.a = 0.0; slot.create_tween().tween_property(slot, "modulate:a", 1.0, 0.6)
	if k == "slow":
		tint = TextureRect.new(); tint.set_anchors_preset(Control.PRESET_FULL_RECT); tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.05, 0.5)
		var gr := Gradient.new(); gr.set_color(0, Color(0.5, 0.75, 1.0, 0.0)); gr.set_color(1, Color(0.35, 0.55, 1.0, 0.55)); gr.add_point(0.55, Color(0.5, 0.75, 1.0, 0.05))
		gt.gradient = gr; gt.width = 256; gt.height = 256
		tint.texture = gt; tint.stretch_mode = TextureRect.STRETCH_SCALE; tint.modulate.a = 0.0
		game.ui.hud.add_child(tint); game.ui.hud.move_child(tint, 0)
	_warm.call_deferred()


func _warm() -> void:
	## v42: the sword, its ice and glow are drawn once, tiny, in front of the camera right when the card is picked —
	## their shaders compiled the first time F was pressed in battle, which froze the game for a moment
	if not is_instance_valid(game) or game.cam == null: return
	var h := Node3D.new(); game.cam.add_child(h); h.position = Vector3(0, 0, -2.0); h.scale = Vector3.ONE * 0.02
	h.add_child(_build_sword())
	var ice := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.material = _ice(); ice.mesh = cm; h.add_child(ice)
	var arc := MeshInstance3D.new(); var bm := BoxMesh.new(); arc.mesh = bm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; arc.material_override = m; h.add_child(arc)
	for i in 3: await get_tree().process_frame
	h.queue_free()


func usable() -> bool:
	var st = game.story
	return game.mode == "play" and st != null and st.phase in ["battle", "boss"] and not st.cutscene and not game.player.is_frozen()


func sword_on() -> bool:
	return kind == "sword" and active


func tick(dt: float) -> void:
	if game == null: return
	var rdt := dt / maxf(Engine.time_scale, 0.05)
	cd = maxf(0.0, cd - rdt)
	var auto: bool = game.has_meta("autotest_dlg")          # autotests drive it themselves (stray real input ignored)
	var just := Input.is_action_just_pressed("ability") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not auto
	if kind == "sword":
		if active:
			t -= rdt; swing_cd -= rdt
			_sword_pose(rdt)
			if t <= 0.0 or not usable(): _sword_off()
		elif just:
			if cd <= 0.0 and usable(): _sword_on()
			elif usable(): game.ui.toast(Lines.t("ab_wait")); game.sfx.play("deny")
		icon.act = t / SWORD_T if active else 0.0
		icon.cd = cd / SWORD_CD
	else:
		var held := (Input.is_action_pressed("ability") and not auto) or force_hold
		if active:
			t -= rdt
			if not held or t <= 0.0 or not usable():
				_slow_off()
		elif just or (force_hold and cd <= 0.0):
			if cd <= 0.0 and usable(): _slow_on()
			elif usable() and just: game.ui.toast(Lines.t("ab_wait")); game.sfx.play("deny")
		var want := SLOW_SCALE if active else 1.0
		Engine.time_scale = move_toward(Engine.time_scale, want, rdt * 4.0)
		game.player.charge_k = 1.0 / Engine.time_scale
		tint.modulate.a = (1.0 - Engine.time_scale) / (1.0 - SLOW_SCALE)
		icon.act = t / SLOW_T if active else 0.0
		icon.cd = cd / SLOW_CD
	slot.visible = game.story != null and not game.story.cutscene and game.story.phase in ["battle", "battle_won", "boss"]


func stop() -> void:
	if kind == "sword" and active: _sword_off()
	if kind == "slow":
		active = false; force_hold = false
		Engine.time_scale = 1.0
		if is_instance_valid(game.player): game.player.charge_k = 1.0
		if tint: tint.queue_free()
	if slot: slot.queue_free()


# ================================================================ slow motion
func _slow_on() -> void:
	active = true; t = SLOW_T
	game.sfx.play("freeze", 0.45)
	game.ui.pop(str(Lines.t("ab_slow")).to_upper())


func _slow_off() -> void:
	active = false; force_hold = false
	cd = SLOW_CD
	game.sfx.play("throw", 0.5)


# ================================================================ ice sword
func _sword_on() -> void:
	active = true; t = SWORD_T
	sword = _build_sword(); game.add_child(sword)
	sword.scale = Vector3.ONE * 0.01
	sword.create_tween().tween_property(sword, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	game.player.speed_k = 1.25
	game.sfx.play("freeze")
	game._burst(game.player.hand_pos(), 24, 3.0)
	game.ui.pop(str(Lines.t("ab_sword")).to_upper())


func _sword_off() -> void:
	active = false; cd = SWORD_CD; swing_t = -1.0
	if is_instance_valid(game.player): game.player.speed_k = 1.0
	if is_instance_valid(sword):
		var s := sword; sword = null
		game._burst(s.global_position, 18, 2.5)
		var tw := s.create_tween(); tw.tween_property(s, "scale", Vector3.ONE * 0.01, 0.3); tw.tween_callback(s.queue_free)


func swing() -> void:
	if not active or swing_cd > 0.0 or not usable(): return
	swing_cd = 0.36; swing_t = 0.0; hit_done = false
	var p: Unit = game.player
	var fwd := Vector3(sin(game.cam_yaw), 0, cos(game.cam_yaw))
	p.face_yaw = game.cam_yaw; p.yaw = game.cam_yaw
	p.vel += fwd * 8.5
	if p.tree: p.tree.set("parameters/upper/transition_request", "throw")
	game.sfx.play("throw")
	_arc_fx(p, fwd)


func _sword_pose(rdt: float) -> void:
	if not is_instance_valid(sword): return
	var p: Unit = game.player
	var ang := 0.55
	var roll := -0.25
	if swing_t >= 0.0:
		swing_t += rdt
		var f := clampf(swing_t / 0.26, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - f, 3.0)
		ang = lerpf(-1.3, 2.0, e) if f < 1.0 else lerpf(2.0, 0.55, clampf((swing_t - 0.26) / 0.2, 0.0, 1.0))
		roll = lerpf(-0.9, 0.6, e)
		if not hit_done and swing_t > 0.09: hit_done = true; _sword_hit()
		if swing_t > 0.5: swing_t = -1.0
	var b := Basis(Vector3.UP, p.yaw) * Basis(Vector3(0, 0, 1), roll) * Basis(Vector3(1, 0, 0), ang)
	sword.global_transform = Transform3D(b, p.hand_pos())
	if sword.get_child_count() > 0:
		var l := sword.get_node_or_null("Glow") as OmniLight3D
		if l: l.light_energy = 1.0 + 0.3 * sin(Time.get_ticks_msec() * 0.01)


func _sword_hit() -> void:
	var p: Unit = game.player
	var fwd := Vector3(sin(game.cam_yaw), 0, cos(game.cam_yaw))
	var n := 0
	for u in game.units.duplicate():
		if u == p or u.team == p.team or u.is_frozen() or u.has_meta("gone"): continue
		if game.story and not game.story.can_hit(u): continue
		var d: Vector3 = u.position - p.position; d.y = 0.0
		var dist := d.length()
		var ang := rad_to_deg(fwd.angle_to(d / dist)) if dist > 0.05 else 0.0
		if (dist < 3.8 and ang < 80.0) or (dist < 9.5 and ang < 15.0):
			var hp_at: Vector3 = u.position + Vector3(0, u.hit_h() * 0.6, 0)
			if u.kind == "king":
				game._hit_unit(u, p, hp_at)
				if u.hp > 0 and not u.is_frozen(): game._hit_unit(u, p, hp_at)
			else:
				u.hp = 1
				game._hit_unit(u, p, hp_at)
			_ice_fx(u.position)
			n += 1
	# a frost wave runs ahead along the ground
	for k in 5:
		var pos: Vector3 = p.position + fwd * (2.0 + k * 1.7) + Vector3(0, 0.15, 0)
		game._burst(pos, 4, 1.6)
	if n > 0: game.cam_shake = maxf(game.cam_shake, 0.35)


func _ice_fx(at: Vector3) -> void:
	## a ring of ice spikes bursts up around a frozen mouse
	var root := Node3D.new(); game.add_child(root); root.global_position = at
	var cm := CylinderMesh.new(); cm.top_radius = 0.0; cm.bottom_radius = 0.12; cm.height = 0.7; cm.radial_segments = 5
	cm.material = _ice()
	for k in 7:
		var a := k * TAU / 7.0 + randf() * 0.4
		var mi := MeshInstance3D.new(); mi.mesh = cm; root.add_child(mi)
		mi.position = Vector3(cos(a) * 0.55, 0.25, sin(a) * 0.55)
		mi.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
		mi.scale = Vector3(1, 0.01, 1) * randf_range(0.8, 1.3)
	var tw := root.create_tween()
	for mi in root.get_children():
		tw.parallel().tween_property(mi, "scale:y", (mi as Node3D).scale.x, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(root.queue_free)


func _arc_fx(p: Unit, fwd: Vector3) -> void:
	## a glowing crescent left by the blade
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	for i in n:
		var a0 := lerpf(-1.25, 1.25, float(i) / n); var a1 := lerpf(-1.25, 1.25, float(i + 1) / n)
		var w0 := sin(float(i) / n * PI); var w1 := sin(float(i + 1) / n * PI)
		var r_in0 := 1.5 + 0.5 * (1.0 - w0); var r_in1 := 1.5 + 0.5 * (1.0 - w1)
		var v := [Vector3(sin(a0) * r_in0, 0, cos(a0) * r_in0), Vector3(sin(a0) * 2.3, 0, cos(a0) * 2.3),
			Vector3(sin(a1) * 2.3, 0, cos(a1) * 2.3), Vector3(sin(a1) * r_in1, 0, cos(a1) * r_in1)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP); st.add_vertex(v[idx])
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.55, 0.85, 1.0, 0.9)
	mi.material_override = m
	game.add_child(mi)
	mi.global_position = p.position + Vector3(0, 1.05, 0)
	mi.global_basis = Basis(Vector3.UP, atan2(fwd.x, fwd.z)) * Basis(Vector3(0, 0, 1), -0.35)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_property(mi, "scale", Vector3(1.25, 1, 1.25), 0.3)
	tw.chain().tween_callback(mi.queue_free)


func _ice() -> StandardMaterial3D:
	if ice_mat: return ice_mat
	ice_mat = StandardMaterial3D.new()
	ice_mat.albedo_color = Color(0.72, 0.9, 1.0, 0.82); ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice_mat.roughness = 0.08; ice_mat.metallic = 0.25; ice_mat.metallic_specular = 0.9
	ice_mat.emission_enabled = true; ice_mat.emission = Color(0.35, 0.7, 1.0); ice_mat.emission_energy_multiplier = 1.4
	ice_mat.rim_enabled = true; ice_mat.rim = 0.8; ice_mat.rim_tint = 0.2
	return ice_mat


func _build_sword() -> Node3D:
	var n := Node3D.new()
	var gold := StandardMaterial3D.new(); gold.albedo_color = Color(1.0, 0.76, 0.3); gold.metallic = 0.6; gold.roughness = 0.3
	gold.emission_enabled = true; gold.emission = Color(1.0, 0.6, 0.15); gold.emission_energy_multiplier = 0.25
	var grip := StandardMaterial3D.new(); grip.albedo_color = Color(0.22, 0.08, 0.12); grip.roughness = 0.7
	# blade: a diamond-section prism, tapering to a point (along +Y)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := 0.14; var y1 := 1.02; var y2 := 1.2
	var sec := [Vector3(0.055, 0, 0), Vector3(0, 0, 0.018), Vector3(-0.055, 0, 0), Vector3(0, 0, -0.018)]
	for i in 4:
		var a: Vector3 = sec[i]; var b: Vector3 = sec[(i + 1) % 4]
		var q := [a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b * 0.85 + Vector3(0, y1, 0), a * 0.85 + Vector3(0, y1, 0)]
		for idx in [0, 1, 2, 0, 2, 3]: st.add_vertex(q[idx])
		for v in [a * 0.85 + Vector3(0, y1, 0), b * 0.85 + Vector3(0, y1, 0), Vector3(0, y2, 0)]: st.add_vertex(v)
	st.generate_normals()
	var blade := MeshInstance3D.new(); blade.mesh = st.commit(); blade.material_override = _ice(); n.add_child(blade)
	var core := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.012, 0.9, 0.04); core.mesh = bm
	var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.albedo_color = Color(0.85, 0.97, 1.0)
	core.material_override = cm; core.position.y = 0.6; n.add_child(core)
	# guard with ice crystals, grip with gold rings, an ice pommel
	var gm := MeshInstance3D.new(); var gb := BoxMesh.new(); gb.size = Vector3(0.3, 0.045, 0.07); gm.mesh = gb; gm.material_override = gold
	gm.position.y = 0.12; n.add_child(gm)
	for sx in [-1.0, 1.0]:
		var cr := MeshInstance3D.new(); var cc := CylinderMesh.new(); cc.top_radius = 0.0; cc.bottom_radius = 0.035; cc.height = 0.12; cc.radial_segments = 6
		cr.mesh = cc; cr.material_override = _ice(); cr.position = Vector3(sx * 0.17, 0.13, 0); cr.rotation.z = -sx * PI / 2; n.add_child(cr)
		var cr2 := MeshInstance3D.new(); cr2.mesh = cc; cr2.material_override = _ice(); cr2.position = Vector3(sx * 0.06, 0.2, 0); cr2.rotation.z = -sx * 0.4; cr2.scale = Vector3.ONE * 0.8; n.add_child(cr2)
	var gem := MeshInstance3D.new(); var gs := SphereMesh.new(); gs.radius = 0.03; gs.height = 0.06; gem.mesh = gs
	var gmm := StandardMaterial3D.new(); gmm.albedo_color = Color(0.25, 0.55, 1.0); gmm.emission_enabled = true; gmm.emission = Color(0.3, 0.6, 1.0); gmm.emission_energy_multiplier = 2.0
	gem.material_override = gmm; gem.position = Vector3(0, 0.12, 0.04); n.add_child(gem)
	var hg := MeshInstance3D.new(); var hc := CylinderMesh.new(); hc.top_radius = 0.022; hc.bottom_radius = 0.025; hc.height = 0.2; hg.mesh = hc
	hg.material_override = grip; hg.position.y = 0.0; n.add_child(hg)
	for k in 3:
		var rg := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.022; tm.outer_radius = 0.032; rg.mesh = tm
		rg.material_override = gold; rg.position.y = -0.07 + k * 0.07; n.add_child(rg)
	var pm := MeshInstance3D.new(); var ps := SphereMesh.new(); ps.radius = 0.04; ps.height = 0.08; pm.mesh = ps; pm.material_override = _ice()
	pm.position.y = -0.13; n.add_child(pm)
	var l := OmniLight3D.new(); l.name = "Glow"; l.light_color = Color(0.5, 0.8, 1.0); l.omni_range = 3.5; l.light_energy = 1.2; l.position.y = 0.6
	n.add_child(l)
	var e := CPUParticles3D.new(); e.amount = 26; e.lifetime = 0.8; e.local_coords = false
	var q := QuadMesh.new(); q.size = Vector2(0.05, 0.05)
	var qm := StandardMaterial3D.new(); qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; qm.albedo_color = Color(0.7, 0.9, 1.0); q.material = qm; e.mesh = q
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = Vector3(0.05, 0.45, 0.02); e.position.y = 0.6
	e.gravity = Vector3(0, -0.6, 0); e.initial_velocity_min = 0.05; e.initial_velocity_max = 0.25; e.spread = 180
	var cr3 := Curve.new(); cr3.add_point(Vector2(0, 1)); cr3.add_point(Vector2(1, 0)); e.scale_amount_curve = cr3
	n.add_child(e)
	return n
