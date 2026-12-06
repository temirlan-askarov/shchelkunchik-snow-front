class_name AbilityArt
extends Control
## v32: crisp vector art for the two story abilities (drawn, so it stays sharp at any size):
##  kind "sword" — the Nutcracker's ice sword, "slow" — the snow hourglass (slow motion),
##  kind "overlay" — the full-screen card picker (keys 1 / 2), the HUD slot uses cd / act fractions.

var kind := "sword"
var cd := 0.0            # 0..1 still recharging
var act := 0.0           # 0..1 active time left
var ready_pulse := 0.0
var on_pick := Callable()
var picked := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE if kind != "overlay" else Control.MOUSE_FILTER_STOP


func _process(dt: float) -> void:
	if kind == "overlay": return
	ready_pulse += dt / maxf(Engine.time_scale, 0.05)
	if cd > 0.0 or act > 0.0 or (get_meta("hud", false) and cd <= 0.0): queue_redraw()


func _input(e: InputEvent) -> void:
	if kind != "overlay" or picked or not visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = (e as InputEventKey).keycode
		if k == KEY_1 or k == KEY_2:
			get_viewport().set_input_as_handled()
			pick(k - KEY_1)


func pick(i: int) -> void:
	if picked: return
	picked = true
	var hb: Control = get_node_or_null("V/Cards")
	if hb:
		for j in hb.get_child_count():
			var c: Control = hb.get_child(j)
			var tw := c.create_tween().set_parallel()
			if j == i:
				tw.tween_property(c, "scale", Vector2(1.08, 1.08), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(c, "modulate", Color(1.5, 1.4, 1.2), 0.25)
			else:
				tw.tween_property(c, "modulate:a", 0.15, 0.3)
	var tw2 := create_tween()
	tw2.tween_interval(0.75)
	tw2.tween_property(self, "modulate:a", 0.0, 0.35)
	tw2.tween_callback(func():
		var cb := on_pick
		queue_free()
		if cb.is_valid(): cb.call(i))


# ================================================================ the picker
static func cards(ui, cb: Callable) -> void:
	close_cards(ui)
	var root := AbilityArt.new(); root.kind = "overlay"; root.name = "AbilityCards"; root.on_pick = cb
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	var dim := ColorRect.new(); dim.color = Color(0.015, 0.025, 0.06, 0.78); dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(dim)
	var v := VBoxContainer.new(); v.name = "V"; v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	var t: Label = ui.lbl(str(Lines.t("ab_title")).to_upper(), 40, ui.IVORY, 900, 2)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_constant_override("outline_size", 10); t.add_theme_color_override("font_outline_color", Color(ui.NAVY, 0.7))
	v.add_child(t)
	var r: ColorRect = ui.rule(260); r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(r)
	var sub: Label = ui.lbl(str(Lines.t("ab_sub")), 17, Color(ui.IVORY, 0.7), 500, 0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(sub)
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 16); v.add_child(gap)
	var hb := HBoxContainer.new(); hb.name = "Cards"; hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 46); v.add_child(hb)
	for i in 2: hb.add_child(_card(ui, root, i))
	root.modulate.a = 0.0
	root.create_tween().tween_property(root, "modulate:a", 1.0, 0.45)
	for i in 2:
		var c: Control = hb.get_child(i)
		c.pivot_offset = Vector2(170, 240)
		c.scale = Vector2(0.9, 0.9)
		c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.5).set_delay(0.15 + 0.12 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ui.game.sfx.play("buy", 0.7)


static func _card(ui, root: AbilityArt, i: int) -> Control:
	var k: String = ["sword", "slow"][i]
	var accent: Color = Color(0.45, 0.78, 1.0) if k == "sword" else Color(0.72, 0.58, 1.0)
	var b := Button.new(); b.custom_minimum_size = Vector2(340, 480); b.focus_mode = Control.FOCUS_NONE
	var n: StyleBoxFlat = ui.box(Color(0.06, 0.08, 0.15, 0.97), Color(accent, 0.55), 2, 0, 18)
	n.shadow_color = Color(0, 0, 0, 0.5); n.shadow_size = 18
	var h := n.duplicate() as StyleBoxFlat; h.border_color = ui.GOLD; h.bg_color = Color(0.09, 0.11, 0.2, 0.98); h.set_border_width_all(3)
	h.shadow_color = Color(accent, 0.35); h.shadow_size = 26
	for st in ["normal", "focus"]: b.add_theme_stylebox_override(st, n)
	for st in ["hover", "pressed"]: b.add_theme_stylebox_override(st, h)
	b.mouse_entered.connect(func():
		if root.picked: return
		ui.game.sfx.play("tick", 0.5)
		b.create_tween().tween_property(b, "scale", Vector2(1.04, 1.04), 0.15))
	b.mouse_exited.connect(func(): if not root.picked: b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.15))
	b.pressed.connect(func(): ui.game.sfx.play("click"); root.pick(i))
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 18; v.offset_right = -18; v.offset_top = 18; v.offset_bottom = -18
	v.add_theme_constant_override("separation", 10); v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var art := AbilityArt.new(); art.kind = k; art.custom_minimum_size = Vector2(304, 250)
	v.add_child(art)
	var num: Label = ui.lbl(str(i + 1), 13, Color(accent, 0.9), 800, 3)
	num.position = Vector2(14, 10); b.add_child(num)
	var nm: Label = ui.lbl(str(Lines.t("ab_" + k)).to_upper(), 26, ui.IVORY, 900, 2)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(nm)
	var rr: ColorRect = ui.rule(120, Color(accent, 0.7), 2.0); rr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(rr)
	var d: Label = ui.lbl(str(Lines.t("ab_" + k + "_d")), 15, Color(ui.IVORY, 0.82), 500, 0)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.custom_minimum_size = Vector2(300, 0); v.add_child(d)
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(sp)
	var key: Label = ui.lbl(str(Lines.t("ab_" + k + "_k")).to_upper(), 12, ui.GOLD, 800, 2)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(key)
	return b


static func choose(ui, i: int) -> void:
	var r = ui.get_node_or_null("AbilityCards")
	if r: (r as AbilityArt).pick(i)


static func close_cards(ui) -> void:
	if ui == null: return
	var r = ui.get_node_or_null("AbilityCards")
	if r: r.queue_free()


# ================================================================ drawing
func _draw() -> void:
	if kind == "overlay": return
	var s := minf(size.x, size.y) / 100.0
	var o := (size - Vector2(100, 100) * s) * 0.5
	draw_set_transform(o, 0.0, Vector2(s, s))
	if kind == "sword": _draw_sword()
	else: _draw_slow()
	draw_set_transform(Vector2.ZERO)
	if get_meta("hud", false): _draw_hud_state(s, o)


func _disc(c: Vector2, r: float, inner: Color, outer: Color) -> void:
	var n := 28
	for i in n:
		var f := 1.0 - float(i) / n
		draw_circle(c, r * f, outer.lerp(inner, 1.0 - f))


func _flake(c: Vector2, r: float, col: Color, w := 1.0) -> void:
	for k in 6:
		var a := k * TAU / 6.0 + 0.26
		var d := Vector2(cos(a), sin(a))
		draw_line(c, c + d * r, col, w, true)
		for f in [0.5, 0.75]:
			var b: Vector2 = c + d * r * f
			draw_line(b, b + d.rotated(0.75) * r * 0.3, col, w * 0.8, true)
			draw_line(b, b + d.rotated(-0.75) * r * 0.3, col, w * 0.8, true)


func _sparkle(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.22, -r * 0.22), c + Vector2(r, 0), c + Vector2(r * 0.22, r * 0.22),
		c + Vector2(0, r), c + Vector2(-r * 0.22, r * 0.22), c + Vector2(-r, 0), c + Vector2(-r * 0.22, -r * 0.22)]), col)


func _frame_ring(c1: Color) -> void:
	draw_arc(Vector2(50, 50), 47.5, 0, TAU, 96, Color(0.95, 0.76, 0.38), 1.6, true)
	draw_arc(Vector2(50, 50), 45.2, 0, TAU, 96, Color(c1, 0.55), 0.8, true)
	for k in 4:
		var a := k * TAU / 4.0 - PI / 4
		_sparkle(Vector2(50, 50) + Vector2(cos(a), sin(a)) * 47.5, 2.6, Color(1.0, 0.86, 0.5))


func _draw_sword() -> void:
	_disc(Vector2(50, 50), 47, Color(0.22, 0.5, 0.82), Color(0.03, 0.06, 0.15))
	# soft frost rays behind the blade
	for k in 12:
		var a := k * TAU / 12.0 + 0.13
		draw_line(Vector2(50, 50), Vector2(50, 50) + Vector2(cos(a), sin(a)) * 44, Color(0.6, 0.85, 1.0, 0.07), 6.0, true)
	_flake(Vector2(22, 27), 5.5, Color(0.85, 0.95, 1.0, 0.55), 0.9)
	_flake(Vector2(79, 72), 6.5, Color(0.85, 0.95, 1.0, 0.5), 0.9)
	_flake(Vector2(27, 73), 3.5, Color(0.85, 0.95, 1.0, 0.4), 0.7)
	_flake(Vector2(76, 30), 3.0, Color(0.85, 0.95, 1.0, 0.4), 0.7)
	# the sword, tip to the upper right
	draw_set_transform(Vector2(50, 50) * _sc() + _off(), PI / 4, Vector2(_sc(), _sc()))
	for w in [14.0, 9.0, 5.0]:
		draw_line(Vector2(0, 6), Vector2(0, -38), Color(0.55, 0.85, 1.0, 0.1), w, true)
	var bl := PackedVector2Array([Vector2(-6, 7), Vector2(-6.5, -27), Vector2(0, -41), Vector2(0, 7)])
	draw_polygon(bl, PackedColorArray([Color(0.78, 0.92, 1.0), Color(0.93, 0.98, 1.0), Color(1, 1, 1), Color(0.7, 0.88, 1.0)]))
	var br := PackedVector2Array([Vector2(0, 7), Vector2(0, -41), Vector2(6.5, -27), Vector2(6, 7)])
	draw_polygon(br, PackedColorArray([Color(0.36, 0.62, 0.92), Color(0.6, 0.82, 1.0), Color(0.42, 0.68, 0.96), Color(0.24, 0.48, 0.82)]))
	draw_polyline(PackedVector2Array([Vector2(-6, 7), Vector2(-6.5, -27), Vector2(0, -41), Vector2(6.5, -27), Vector2(6, 7)]), Color(1, 1, 1, 0.9), 0.9, true)
	draw_line(Vector2(0, 4), Vector2(0, -33), Color(1, 1, 1, 0.95), 1.3, true)
	# frost cracks / facets on the blade
	for f in [[-4.5, -6, -1.5, -11], [-4.6, -16, -1.2, -20], [4.6, -3, 1.6, -8], [4.8, -19, 1.4, -24], [-3.2, -29, -0.8, -34]]:
		draw_line(Vector2(f[0], f[1]), Vector2(f[2], f[3]), Color(1, 1, 1, 0.55), 0.6, true)
	# ice crystals growing from the guard
	for c in [[-4.0, 4.0, -8.0, -4.0], [4.0, 4.0, 8.5, -3.0]]:
		draw_colored_polygon(PackedVector2Array([Vector2(c[0] - 1.6, c[1]), Vector2(c[2], c[3]), Vector2(c[0] + 1.6, c[1])]), Color(0.75, 0.92, 1.0, 0.9))
	# guard (gold, curved), gem, grip, pommel
	var gd := PackedVector2Array([Vector2(-19, 12.5), Vector2(-16, 7.5), Vector2(-6, 8.5), Vector2(6, 8.5), Vector2(16, 7.5), Vector2(19, 12.5), Vector2(14, 12.8), Vector2(5, 13.2), Vector2(-5, 13.2), Vector2(-14, 12.8)])
	draw_colored_polygon(gd, Color(0.96, 0.76, 0.32))
	draw_polyline(PackedVector2Array([Vector2(-16, 7.5), Vector2(-6, 8.5), Vector2(6, 8.5), Vector2(16, 7.5)]), Color(1.0, 0.95, 0.7), 0.8, true)
	draw_polyline(gd + PackedVector2Array([gd[0]]), Color(0.45, 0.28, 0.08), 0.7, true)
	for e in [Vector2(-20, 11), Vector2(20, 11)]:
		draw_colored_polygon(PackedVector2Array([e + Vector2(0, -3.2), e + Vector2(2.2, 0), e + Vector2(0, 3.2), e + Vector2(-2.2, 0)]), Color(0.7, 0.9, 1.0))
	draw_circle(Vector2(0, 10.8), 3.4, Color(0.45, 0.25, 0.08))
	draw_circle(Vector2(0, 10.8), 2.7, Color(0.25, 0.55, 1.0))
	draw_circle(Vector2(-0.9, 9.9), 0.9, Color(0.9, 0.97, 1.0))
	draw_rect(Rect2(-2.6, 13.2, 5.2, 16.5), Color(0.3, 0.12, 0.16))
	for k in 5:
		var y := 14.5 + k * 3.2
		draw_line(Vector2(-2.6, y + 1.6), Vector2(2.6, y), Color(0.95, 0.76, 0.35), 0.8, true)
	draw_circle(Vector2(0, 32.4), 4.0, Color(0.96, 0.76, 0.32))
	draw_circle(Vector2(0, 32.4), 2.3, Color(0.62, 0.86, 1.0))
	draw_circle(Vector2(-0.7, 31.7), 0.7, Color(1, 1, 1))
	draw_set_transform(_off(), 0.0, Vector2(_sc(), _sc()))
	_sparkle(Vector2(73, 24), 4.0, Color(1, 1, 1, 0.95))
	_sparkle(Vector2(62, 18), 2.0, Color(1, 1, 1, 0.8))
	_frame_ring(Color(0.55, 0.85, 1.0))


func _draw_slow() -> void:
	_disc(Vector2(50, 50), 47, Color(0.4, 0.3, 0.75), Color(0.05, 0.03, 0.12))
	# clock face
	draw_arc(Vector2(50, 50), 37, 0, TAU, 96, Color(0.92, 0.9, 1.0, 0.55), 1.0, true)
	for k in 60:
		var a := k * TAU / 60.0
		var d := Vector2(cos(a), sin(a))
		var big := k % 5 == 0
		draw_line(Vector2(50, 50) + d * (37.0 if not big else 35.5), Vector2(50, 50) + d * 39.5, Color(0.95, 0.92, 1.0, 0.85 if big else 0.4), 1.2 if big else 0.5, true)
	# a slow arc: echoes of a flying snowball
	for k in 7:
		var a := -2.3 + k * 0.2
		var p := Vector2(50, 50) + Vector2(cos(a), sin(a)) * 30.5
		draw_circle(p, 1.6 + k * 0.38, Color(0.85, 0.95, 1.0, 0.1 + k * 0.1))
	var ball := Vector2(50, 50) + Vector2(cos(-0.9), sin(-0.9)) * 30.5
	draw_circle(ball, 4.6, Color(0.96, 0.98, 1.0))
	draw_circle(ball + Vector2(-1.2, -1.3), 1.5, Color(1, 1, 1))
	draw_arc(ball, 4.6, 0.3, 2.0, 12, Color(0.6, 0.72, 0.95), 0.9, true)
	# the hourglass
	var c := Vector2(50, 52)
	var glass_l := PackedVector2Array(); var glass_r := PackedVector2Array()
	for i in 21:
		var t := float(i) / 20.0
		var y := lerpf(-24.0, 24.0, t)
		var w := 2.2 + 11.5 * pow(absf(y) / 24.0, 0.65)
		glass_l.append(c + Vector2(-w, y)); glass_r.append(c + Vector2(w, y))
	var body := glass_l.duplicate()
	var rr := glass_r.duplicate(); rr.reverse(); body.append_array(rr)
	draw_colored_polygon(body, Color(0.75, 0.85, 1.0, 0.18))
	# snow left on top, snow pile below, a thin falling stream
	var top := PackedVector2Array()
	for i in range(4, 11): top.append(glass_l[i])
	for i in range(10, 3, -1): top.append(glass_r[i])
	draw_colored_polygon(top, Color(0.93, 0.96, 1.0))
	var pile := PackedVector2Array([glass_l[20], glass_l[16], c + Vector2(-4, 13), c + Vector2(0, 11.5), c + Vector2(4, 13), glass_r[16], glass_r[20]])
	draw_colored_polygon(pile, Color(0.97, 0.98, 1.0))
	for k in 5:
		draw_circle(c + Vector2(0, -0.5 + k * 2.6), 0.75, Color(1, 1, 1, 0.9))
	_flake(c + Vector2(-5.5, 19), 2.2, Color(0.6, 0.72, 0.95), 0.5)
	_flake(c + Vector2(5, -13.5), 2.0, Color(0.6, 0.72, 0.95), 0.5)
	draw_polyline(glass_l, Color(1, 1, 1, 0.85), 1.0, true)
	draw_polyline(glass_r, Color(1, 1, 1, 0.85), 1.0, true)
	draw_line(c + Vector2(-9.5, -19), c + Vector2(-7.5, -10), Color(1, 1, 1, 0.6), 1.2, true)
	# gold frame
	for y in [-27.5, 24.5]:
		draw_rect(Rect2(c.x - 17, c.y + y, 34, 3.2), Color(0.96, 0.76, 0.32))
		draw_line(Vector2(c.x - 17, c.y + y), Vector2(c.x + 17, c.y + y), Color(1.0, 0.95, 0.7), 0.7, true)
	for x in [-15.5, 15.5]:
		draw_line(c + Vector2(x, -24.5), c + Vector2(x, 24.5), Color(0.85, 0.64, 0.25), 1.8, true)
		draw_circle(c + Vector2(x, -24.5), 1.4, Color(0.96, 0.76, 0.32))
		draw_circle(c + Vector2(x, 24.5), 1.4, Color(0.96, 0.76, 0.32))
	_sparkle(Vector2(24, 26), 3.0, Color(1, 1, 1, 0.9))
	_sparkle(Vector2(78, 74), 3.6, Color(1, 1, 1, 0.9))
	_frame_ring(Color(0.75, 0.62, 1.0))


func _sc() -> float:
	return minf(size.x, size.y) / 100.0


func _off() -> Vector2:
	return (size - Vector2(100, 100) * _sc()) * 0.5


func _draw_hud_state(s: float, o: Vector2) -> void:
	var c := o + Vector2(50, 50) * s
	var r := 47.0 * s
	if cd > 0.0:
		var pts := PackedVector2Array([c])
		var n := 48
		for i in n + 1:
			var a := -PI / 2 + TAU * cd * float(i) / n
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_circle(c, r, Color(0.02, 0.03, 0.07, 0.45))
		if pts.size() > 2: draw_colored_polygon(pts, Color(0.02, 0.03, 0.07, 0.55))
	elif act > 0.0:
		draw_arc(c, r + 3.0, -PI / 2, -PI / 2 + TAU * act, 64, Color(0.6, 0.9, 1.0), 3.0, true)
	else:
		var k := 0.5 + 0.5 * sin(ready_pulse * 4.0)
		draw_arc(c, r + 2.5 + k * 2.0, 0, TAU, 64, Color(0.95, 0.8, 0.4, 0.4 + 0.5 * k), 2.0, true)
