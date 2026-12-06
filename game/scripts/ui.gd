class_name GameUI
extends CanvasLayer
## All 2D interface, built in code with one restrained visual language:
## midnight navy, ivory text, a single gold accent, hairline rules, uppercase tracking — no emoji, no pills.

const NAVY := Color(0.035, 0.045, 0.09)
const IVORY := Color(0.95, 0.93, 0.88)
const DIM := Color(0.95, 0.93, 0.88, 0.55)
const GOLD := Color(0.93, 0.74, 0.36)
const CRIMSON := Color(0.86, 0.2, 0.26)
const MINT := Color(0.55, 0.86, 0.66)
const TEAM_COL := [Color(1.0, 0.56, 0.6), Color(0.62, 0.88, 0.7)]

var game
var font: FontFile
var fonts := {}
var menu: Control
var shop: Control
var howto: Control
var settings: Control
var hud: Control
var pause_ui: Control
var over: Control
var coins_lbl: Label
var screens: Array = []
# hud
var sc_a: Label
var sc_b: Label
var timer_lbl: Label
var bar_a: ColorRect
var bar_b: ColorRect
var bliz_lbl: Label
var snow_pips: Array = []
var stam_bar: ColorRect
var stam_box: Control
var cross: Crosshair
var hint_lbl: Label
var toast_lbl: Label
var big_lbl: Label
var pop_lbl: Label
var feed_box: VBoxContainer
var frozen_box: Control
var frozen_lbl: Label
var frozen_sub: Label
var action_lbl: Label
var big_t := 0.0
var pop_t := 0.0
var toast_t := 0.0
# shop
var shop_tab := "skin"
var sel := {}                # shop selection: {kind: item|set|chest, id, slot}
var shop_grid: GridContainer
var shop_tabs: HFlowContainer
var shop_info: Label
var shop_btn: Button
var shop_title: Label
var shop_price: Label
var cam_offset := 0.16
var ach_ui: Control
var ach_body: VBoxContainer
var toast_root: Control
var ach_queue: Array = []
var ach_busy := false
var shop_rar: Label
var icons: IconBaker
var shop_sub: Label
var shop_pill: PanelContainer
var shop_foot: PanelContainer
var modal: Control
var cur: Control
var cam_shot := "menu"
var tick_t := 0.0
var shown_coins := -1
var modes: Control
var score_plate: Control
var ammo_box: Control
var dlg_box: PanelContainer
var dlg_name: Label
var dlg_text: Label
var dlg_hint: Label
var dlg_opts: VBoxContainer
var dlg_tw: Tween
var cap_lbl: Label
var gold_rect: ColorRect
var curtain_rect: ColorRect
var story_box: Control
var obj_lbl: Label
var obj_dist: Label
var obj_panel: PanelContainer
var hearts: Array = []
var boss_box: Control
var boss_fill: ColorRect
var boss_hp_lbl: Label
var chap_box: Control
var flash_rect: ColorRect
var frost_rect: ColorRect
var frost_amt := 0.0
var frost_pulse := 0.0
var frost_hold := false
var inter_text := ""
var inter_prog := -1.0
var last_hp := 3
var story_ui: Control


func setup(g) -> void:
	game = g
	layer = 5
	font = load("res://fonts/Inter.woff2")
	var th := Theme.new(); th.default_font = _f(500); th.default_font_size = 18
	var root := Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.theme = th
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	menu = _build_menu(); root.add_child(menu)
	shop = _build_shop(); root.add_child(shop)
	howto = _build_howto(); root.add_child(howto)
	settings = _build_settings(); root.add_child(settings)
	modes = _build_modes(); root.add_child(modes)
	story_ui = full(); var sdim := ColorRect.new(); sdim.color = Color(0.07, 0.04, 0.1); sdim.set_anchors_preset(Control.PRESET_FULL_RECT); story_ui.add_child(sdim); root.add_child(story_ui)
	hud = _build_hud(); root.add_child(hud)
	pause_ui = _build_pause(); root.add_child(pause_ui)
	over = Control.new(); over.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(over)
	var ps := _panel_screen("achievements", "achievements"); ach_ui = ps[0]; ach_body = ps[1]; root.add_child(ach_ui)
	screens = [menu, shop, howto, settings, hud, pause_ui, over, ach_ui, modes, story_ui]
	var tl := CanvasLayer.new(); tl.layer = 20; add_child(tl)
	toast_root = Control.new(); toast_root.set_anchors_preset(Control.PRESET_FULL_RECT); toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(toast_root)
	tl.add_child(_fs_button())
	G.ach_unlocked.connect(func(id): ach_queue.append(id); if not ach_busy: _next_ach())
	G.lang_changed.connect(_relang)
	G.coins_changed.connect(_coins)


# ================================================================ fullscreen toggle (small, top-right corner)
var fs_btn: Button
var fs_ic: MenuIcon

func _is_fs() -> bool:
	if OS.has_feature("web"):
		return int(JavaScriptBridge.eval("(document.fullscreenElement||document.webkitFullscreenElement)?1:0", true)) == 1
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func toggle_fullscreen() -> void:
	if OS.has_feature("web"):
		# fullscreen the whole page, not just the canvas: the story comic is an iframe on top of the canvas and must stay visible
		JavaScriptBridge.eval("""(function(){var d=document,e=d.documentElement;
if(d.fullscreenElement||d.webkitFullscreenElement){(d.exitFullscreen||d.webkitExitFullscreen).call(d);}
else{var r=e.requestFullscreen||e.webkitRequestFullscreen;if(r){var p=r.call(e);if(p&&p.catch)p.catch(function(){});}}})()""", true)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _is_fs() else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if game and game.sfx: game.sfx.play("tab")
	get_tree().create_timer(0.25).timeout.connect(_fs_sync)


func _fs_sync() -> void:
	if fs_ic:
		fs_ic.kind = "fs_off" if _is_fs() else "fs_on"; fs_ic.queue_redraw()
	if fs_btn:
		fs_btn.tooltip_text = {"ru": "Полноэкранный режим (F11)", "kk": "Толық экран (F11)", "en": "Fullscreen (F11)"}.get(G.lang, "Fullscreen (F11)")


func _fs_button() -> Button:
	var b := Button.new(); fs_btn = b
	b.anchor_left = 1; b.anchor_right = 1; b.offset_left = -38; b.offset_right = -10; b.offset_top = 8; b.offset_bottom = 36
	b.focus_mode = Control.FOCUS_NONE; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in [["normal", 0.28, 0.14], ["hover", 0.55, 0.5], ["pressed", 0.7, 0.7]]:
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(NAVY, st[1]); sb.set_corner_radius_all(7)
		sb.border_color = Color(GOLD, st[2]); sb.set_border_width_all(1)
		b.add_theme_stylebox_override(st[0], sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	fs_ic = MenuIcon.new("fs_on", 16.0, Color(IVORY, 0.8)); fs_ic.set_anchors_preset(Control.PRESET_CENTER)
	fs_ic.offset_left = -8; fs_ic.offset_right = 8; fs_ic.offset_top = -8; fs_ic.offset_bottom = 8
	b.add_child(fs_ic)
	b.mouse_entered.connect(func(): fs_ic.col = GOLD; fs_ic.queue_redraw())
	b.mouse_exited.connect(func(): fs_ic.col = Color(IVORY, 0.8); fs_ic.queue_redraw())
	b.pressed.connect(toggle_fullscreen)
	G.lang_changed.connect(func(_l = null): _fs_sync())
	get_tree().root.size_changed.connect(_fs_sync)
	_fs_sync.call_deferred()
	return b


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	if e.keycode == KEY_F11:
		toggle_fullscreen(); get_viewport().set_input_as_handled(); return
	if comic_root:
		match e.keycode:
			KEY_RIGHT, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_PAGEDOWN: _comic_go(comic_i + 1)
			KEY_LEFT, KEY_PAGEUP: _comic_go(comic_i - 1)
			KEY_ESCAPE: _comic_finish()
			_: return
		get_viewport().set_input_as_handled()


# ================================================================ primitives
func _f(w: int, spacing := 0) -> FontVariation:
	var k := "%d_%d" % [w, spacing]
	if fonts.has(k): return fonts[k]
	var fv := FontVariation.new(); fv.base_font = font
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	fv.spacing_glyph = spacing
	fonts[k] = fv
	return fv


func lbl(text: String, size := 18, col := IVORY, w := 500, spacing := 0, upper := false) -> Label:
	var l := Label.new()
	l.text = text.to_upper() if upper else text
	l.add_theme_font_override("font", _f(w, spacing)); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.set_meta("upper", upper)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func tr_lbl(key: String, size := 18, col := IVORY, w := 500, spacing := 0, upper := false) -> Label:
	var l := lbl(G.t(key), size, col, w, spacing, upper)
	l.set_meta("key", key)
	return l


func rule(width: float, col := Color(GOLD, 0.55), h := 1.0) -> ColorRect:
	var r := ColorRect.new(); r.color = col; r.custom_minimum_size = Vector2(width, h); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func box(bg: Color, border := Color(0, 0, 0, 0), bw := 0, pad := 0, radius := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg
	s.border_color = border; s.set_border_width_all(bw); s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


func plain_btn(key: String, cb: Callable, primary := false) -> Button:
	var b := Button.new(); b.text = G.t(key).to_upper(); b.set_meta("key", key); b.set_meta("upper", true)
	b.add_theme_font_override("font", _f(700, 2)); b.add_theme_font_size_override("font_size", 16)
	var fg := NAVY if primary else IVORY
	b.add_theme_color_override("font_color", fg); b.add_theme_color_override("font_hover_color", fg if primary else GOLD)
	b.add_theme_color_override("font_focus_color", fg if primary else GOLD); b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", Color(IVORY, 0.35))
	var n := box(GOLD if primary else Color(0, 0, 0, 0), Color(IVORY, 0.4), 0 if primary else 1, 0, 1)
	n.content_margin_left = 26; n.content_margin_right = 26; n.content_margin_top = 12; n.content_margin_bottom = 12
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = GOLD.lightened(0.15) if primary else Color(1, 1, 1, 0.05); h.border_color = GOLD
	var d := n.duplicate() as StyleBoxFlat; d.bg_color = Color(1, 1, 1, 0.06); d.border_color = Color(IVORY, 0.15)
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h); b.add_theme_stylebox_override("pressed", h); b.add_theme_stylebox_override("disabled", d)
	b.pressed.connect(func(): game.sfx.play("click"); cb.call())
	return b


const COIN_TEX := preload("res://textures/coin.png")


func coin_icon(sz := 14.0) -> Control:
	## the game's currency: a gold coin with a mouse on it (rendered by scripts/coin_icon.py)
	var c := TextureRect.new(); c.texture = COIN_TEX
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	c.custom_minimum_size = Vector2(sz, sz) * 1.6; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func shade_left(width := 760.0) -> TextureRect:
	## dark gradient behind a left column so text reads over the 3D scene
	var g := Gradient.new()
	g.set_color(0, Color(NAVY, 0.94)); g.set_color(1, Color(NAVY, 0.0))
	g.add_point(0.55, Color(NAVY, 0.78))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 256; gt.height = 4
	var tr := TextureRect.new(); tr.texture = gt; tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.anchor_bottom = 1.0; tr.offset_right = width; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func full() -> Control:
	var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func title_block(size := 84) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0)
	var t := tr_lbl("title", size, IVORY, 900, -2, true); v.add_child(t)
	var sub := HBoxContainer.new(); sub.add_theme_constant_override("separation", 14)
	sub.add_child(tr_lbl("subtitle", 24, GOLD, 700, 8, true))
	var r := rule(110); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sub.add_child(r)
	v.add_child(sub)
	return v


func menu_item(key: String, cb: Callable, icon := "", primary := false) -> Button:
	## a large left-aligned entry: drawn icon + label; hover/focus slides it right, lights a gold bar and a soft glow
	var b := Button.new(); b.set_meta("menu_item", true)
	b.custom_minimum_size = Vector2(470, 70 if primary else 54)
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]: b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	if primary:   # a slow breathing glow behind the main action
		var rg := Gradient.new(); rg.set_color(0, Color(GOLD, 0.26)); rg.set_color(1, Color(GOLD, 0.0))
		var rt := GradientTexture2D.new(); rt.gradient = rg; rt.fill = GradientTexture2D.FILL_RADIAL
		rt.fill_from = Vector2(0.5, 0.5); rt.fill_to = Vector2(1.0, 0.5); rt.width = 256; rt.height = 64
		var glow := TextureRect.new(); glow.texture = rt; glow.stretch_mode = TextureRect.STRETCH_SCALE; glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.position = Vector2(-60, -22); glow.size = Vector2(420, 114); b.add_child(glow)
		var gtw := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		gtw.tween_property(glow, "modulate:a", 0.3, 1.5); gtw.tween_property(glow, "modulate:a", 1.0, 1.5)
	var g := Gradient.new(); g.set_color(0, Color(GOLD, 0.2 if primary else 0.13)); g.set_color(1, Color(GOLD, 0.0))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 128; gt.height = 4
	var bg := TextureRect.new(); bg.texture = gt; bg.stretch_mode = TextureRect.STRETCH_SCALE; bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; bg.modulate.a = 0.0; b.add_child(bg)
	var bar := ColorRect.new(); bar.color = GOLD; bar.anchor_bottom = 1; bar.offset_right = 3; bar.offset_top = 9; bar.offset_bottom = -9
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; bar.modulate.a = 0.0; b.add_child(bar)
	var row := HBoxContainer.new(); row.anchor_bottom = 1; row.offset_left = 18; row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(row)
	var ic := MenuIcon.new(icon, 32.0 if primary else 24.0, GOLD if primary else IVORY); ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lb := tr_lbl(key, 40 if primary else 28, GOLD if primary else IVORY, 840 if primary else 760, 2, true)
	lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic); row.add_child(lb)
	var dim := 1.0 if primary else 0.72
	ic.modulate.a = dim; lb.modulate.a = dim
	b.set_meta("parts", {"row": row, "bg": bg, "bar": bar, "ic": ic, "lb": lb, "dim": dim})
	b.mouse_entered.connect(func():
		game.sfx.play("hover"); b.grab_focus()
		if primary and game.preview and game.mode == "menu": game.preview.play_gesture("salute", 99.0))
	b.mouse_exited.connect(func():
		b.release_focus()
		if primary and game.preview and game.preview.gesture == "salute": game.preview.gesture_t = 0.0)
	b.focus_entered.connect(func(): _hi(b, true))
	b.focus_exited.connect(func(): _hi(b, false))
	b.pressed.connect(func(): game.sfx.play("click"); cb.call())
	return b


func _hi(b: Button, on: bool) -> void:
	var p: Dictionary = b.get_meta("parts")
	var old = b.get_meta("tw") if b.has_meta("tw") else null
	if old is Tween and (old as Tween).is_valid(): (old as Tween).kill()
	var tw := b.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p["row"], "position:x", 32.0 if on else 18.0, 0.24)
	tw.tween_property(p["bg"], "modulate:a", 1.0 if on else 0.0, 0.24)
	tw.tween_property(p["bar"], "modulate:a", 1.0 if on else 0.0, 0.18)
	for k in ["ic", "lb"]: tw.tween_property(p[k], "modulate:a", 1.0 if on else float(p["dim"]), 0.18)
	b.set_meta("tw", tw)


func _intro(root: Control) -> void:
	## menu entries slide in from the left one after another
	var i := 0
	for b in root.find_children("*", "Button", true, false):
		if not b.has_meta("parts"): continue
		var r: Control = b.get_meta("parts")["row"]
		r.position.x = -34.0
		r.create_tween().tween_property(r, "position:x", 18.0, 0.5).set_delay(0.1 + i * 0.06).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		i += 1


func _coin_pill(sz: float) -> PanelContainer:
	var pill := PanelContainer.new(); var pst := box(Color(NAVY, 0.55), Color(GOLD, 0.38), 1, 0, 22)
	pst.content_margin_left = 12; pst.content_margin_right = 20; pst.content_margin_top = 6; pst.content_margin_bottom = 6
	pill.add_theme_stylebox_override("panel", pst); pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cc := HBoxContainer.new(); cc.add_theme_constant_override("separation", 10)
	var ci := coin_icon(sz); ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER; cc.add_child(ci)
	var cl := lbl(str(G.coins), int(sz + 3), IVORY, 800); cl.set_meta("coins", true); cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cc.add_child(cl); pill.add_child(cc)
	pill.set_meta("label", cl)
	return pill


func _build_menu() -> Control:
	var m := full()
	m.add_child(shade_left())
	var col := VBoxContainer.new(); col.position = Vector2(84, 92); col.add_theme_constant_override("separation", 4)
	col.set_meta("stagger", true); m.add_child(col)
	col.add_child(title_block())
	col.add_child(_spacer(34))
	col.add_child(menu_item("play", func(): _show(modes); game.start_story(), "play", true))   # v39: team mode removed — Play goes straight into the story
	col.add_child(_spacer(8))
	col.add_child(menu_item("shop", func(): show_shop(), "shop"))
	col.add_child(menu_item("howto", func(): _show(howto), "howto"))
	col.add_child(menu_item("settings", func(): _show(settings), "settings"))
	col.add_child(menu_item("achievements", func(): show_achievements(), "achievements"))
	# bottom-left: languages; top-right: coins
	var langs := HBoxContainer.new(); langs.add_theme_constant_override("separation", 8)
	langs.anchor_top = 1; langs.anchor_bottom = 1; langs.position = Vector2(84, -80)
	var gl := MenuIcon.new("lang", 13.0, Color(IVORY, 0.45)); gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; langs.add_child(gl)
	langs.add_child(lbl("ЯЗЫК / TIL / LANGUAGE", 11, Color(IVORY, 0.4), 600, 3))
	m.add_child(langs)
	var lrow := HBoxContainer.new(); lrow.anchor_top = 1; lrow.anchor_bottom = 1; lrow.position = Vector2(78, -58)
	for lg in [["ru", "Русский"], ["kk", "Қазақша"], ["en", "English"]]:
		var b := Button.new(); b.text = lg[1]; b.set_meta("lang", lg[0]); b.flat = true; b.toggle_mode = true
		b.add_theme_font_override("font", _f(600)); b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", Color(IVORY, 0.5)); b.add_theme_color_override("font_pressed_color", GOLD)
		b.add_theme_color_override("font_hover_color", IVORY); b.add_theme_color_override("font_hover_pressed_color", GOLD)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var lang_code: String = lg[0]
		b.pressed.connect(func(): game.sfx.play("tab"); G.set_lang(lang_code))
		lrow.add_child(b)
	m.add_child(lrow)
	var pill := _coin_pill(22); pill.anchor_left = 1; pill.anchor_right = 1; pill.offset_left = -48; pill.offset_right = -48
	pill.offset_top = 40; pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	coins_lbl = pill.get_meta("label")
	m.add_child(pill)
	return m


func _spacer(h: float) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(0, h); return c


func _panel_screen(key: String, icon := "", width := 640.0) -> Array:
	## left column screen with an icon heading and a back button; returns [root, content vbox]
	var m := full()
	m.add_child(shade_left(width + 300))
	var col := VBoxContainer.new(); col.position = Vector2(84, 66); col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(width, 0); col.set_meta("stagger", true)
	m.add_child(col)
	var small := HBoxContainer.new(); small.add_theme_constant_override("separation", 12)
	var r := rule(36); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; small.add_child(r)
	small.add_child(tr_lbl("title", 12, Color(GOLD, 0.85), 600, 4, true))
	col.add_child(small)
	var hh := HBoxContainer.new(); hh.add_theme_constant_override("separation", 18)
	if icon != "":
		var ic := MenuIcon.new(icon, 40.0, GOLD); ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hh.add_child(ic)
	hh.add_child(tr_lbl(key, 54, IVORY, 900, -1, true))
	col.add_child(hh)
	col.add_child(_spacer(4))
	var body := VBoxContainer.new(); body.add_theme_constant_override("separation", 12); body.set_meta("stagger", true); col.add_child(body)
	col.add_child(_spacer(16))
	var back := plain_btn("back", func(): show_menu()); back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(back)
	return [m, body]


func card(key: String, icon: String) -> Array:
	## a soft framed section with a gold icon heading; returns [panel, content vbox]
	var p := PanelContainer.new()
	var st := box(Color(1, 1, 1, 0.035), Color(IVORY, 0.09), 1, 0, 10)
	st.content_margin_left = 20; st.content_margin_right = 20; st.content_margin_top = 14; st.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	var hh := HBoxContainer.new(); hh.add_theme_constant_override("separation", 10)
	var ic := MenuIcon.new(icon, 18.0, GOLD); ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hh.add_child(ic)
	hh.add_child(tr_lbl(key, 12, GOLD, 700, 3, true))
	var rr := rule(10, Color(GOLD, 0.22)); rr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hh.add_child(rr)
	v.add_child(hh)
	return [p, v]


# ================================================================ mode select
func _build_modes() -> Control:
	var a := _panel_screen("modes", "play", 740.0); var body: VBoxContainer = a[1]
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 18); body.add_child(row)
	row.add_child(_mode_card("m_story", "m_story_d", "howto", true, func(): game.start_story()))
	return a[0]


func _mode_card(key: String, dkey: String, icon: String, rec: bool, cb: Callable) -> Button:
	## a tall clickable card; the recommended one is gold-framed with a ribbon
	var b := Button.new(); b.custom_minimum_size = Vector2(360, 330); b.focus_mode = Control.FOCUS_ALL
	var accent: Color = GOLD if rec else Color(0.62, 0.78, 1.0)
	var bgc := Color(NAVY.lerp(accent, 0.08 if rec else 0.04), 0.9)
	var st_n := box(bgc, Color(accent, 0.6 if rec else 0.25), 2 if rec else 1, 0, 14)
	var st_h := box(Color(NAVY.lerp(accent, 0.16), 0.94), Color(accent, 0.95), 2, 0, 14)
	for k in ["normal", "disabled"]: b.add_theme_stylebox_override(k, st_n)
	for k in ["hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, st_h)
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 26; v.offset_right = -26; v.offset_top = 26; v.offset_bottom = -22
	v.add_theme_constant_override("separation", 12); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v)
	var top := HBoxContainer.new(); top.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(top)
	var ic := MenuIcon.new(icon, 54.0, accent); top.add_child(ic)
	if rec:
		var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(sp)
		var tag := PanelContainer.new(); tag.mouse_filter = Control.MOUSE_FILTER_IGNORE; tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var ts := box(GOLD, Color(0, 0, 0, 0), 0, 0, 12); ts.content_margin_left = 12; ts.content_margin_right = 12; ts.content_margin_top = 4; ts.content_margin_bottom = 4
		tag.add_theme_stylebox_override("panel", ts)
		var tl := HBoxContainer.new(); tl.add_theme_constant_override("separation", 6); tl.mouse_filter = Control.MOUSE_FILTER_IGNORE; tag.add_child(tl)
		var star := MenuIcon.new("other", 12.0, NAVY); star.size_flags_vertical = Control.SIZE_SHRINK_CENTER; tl.add_child(star)
		tl.add_child(tr_lbl("m_rec", 11, NAVY, 850, 2, true)); top.add_child(tag)
		var ttw := tag.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		ttw.tween_property(tag, "modulate", Color(1.15, 1.15, 1.15), 0.9); ttw.tween_property(tag, "modulate", Color(1, 1, 1), 0.9)
	v.add_child(_spacer(4))
	v.add_child(tr_lbl(key, 34, accent if rec else IVORY, 900, -1, true))
	var d := tr_lbl(dkey, 16, DIM, 450); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size = Vector2(300, 0); v.add_child(d)
	var fill := Control.new(); fill.size_flags_vertical = Control.SIZE_EXPAND_FILL; fill.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(fill)
	var go := HBoxContainer.new(); go.add_theme_constant_override("separation", 10); go.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(go)
	go.add_child(tr_lbl("m_start", 18, accent, 800, 3, true))
	var arrow := MenuIcon.new("continue", 14.0, accent); arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER; go.add_child(arrow)
	b.pivot_offset = b.custom_minimum_size * 0.5
	b.mouse_entered.connect(func():
		game.sfx.play("hover"); b.grab_focus()
		b.create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.18).set_trans(Tween.TRANS_CUBIC)
		b.create_tween().tween_property(go, "position:x", 10.0, 0.2))
	b.mouse_exited.connect(func():
		b.release_focus()
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC)
		b.create_tween().tween_property(go, "position:x", 0.0, 0.2))
	b.pressed.connect(func(): game.sfx.play("click"); cb.call())
	return b


func show_story() -> void:
	_show(story_ui)


# ================================================================ story comic inside Godot (Mac app; the browser build uses the HTML comic)
const COMIC_N := 5
var comic_root: Control
var comic_img: TextureRect
var comic_old: TextureRect          # v41: the page being turned away (cross-fade, no hard cut)
var comic_dir := 1
var comic_tw: Tween
var comic_kb: Tween
var comic_lbl: Label
var comic_next: Button
var comic_prev: Button
var comic_i := 0
var comic_done: Callable
var comic_tex: Array = []


func _comic_btn(t: String, cb: Callable, gold := false) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _f(800, 1)); b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", NAVY if gold else IVORY); b.add_theme_color_override("font_hover_color", NAVY if gold else GOLD)
	b.add_theme_color_override("font_pressed_color", NAVY if gold else GOLD); b.add_theme_color_override("font_disabled_color", Color(IVORY, 0.25))
	for st in [["normal", 0.0], ["hover", 0.12], ["pressed", 0.2], ["disabled", -0.5]]:
		var sb := StyleBoxFlat.new(); sb.set_corner_radius_all(22)
		sb.bg_color = (GOLD.lightened(st[1]) if gold else Color(1, 1, 1, 0.08 + maxf(st[1], 0.0))) if st[1] >= 0 else Color(1, 1, 1, 0.03)
		sb.border_color = Color(GOLD, 0.0 if gold else 0.5); sb.set_border_width_all(0 if gold else 1)
		sb.content_margin_left = 22; sb.content_margin_right = 22; sb.content_margin_top = 8; sb.content_margin_bottom = 9
		b.add_theme_stylebox_override(st[0], sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func(): if game and game.sfx: game.sfx.play("click"); cb.call())
	return b


func show_comic(done: Callable) -> void:
	_show(story_ui)
	comic_done = done; comic_i = 0
	if comic_tex.is_empty():
		for i in COMIC_N: comic_tex.append(load("res://story/comic/comic%d.jpg" % (i + 1)))
	if comic_root: comic_root.queue_free()
	var r := full(); comic_root = r; story_ui.add_child(r)
	var bg := ColorRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.color = Color(0.07, 0.04, 0.1); r.add_child(bg)
	var glow := TextureRect.new(); glow.set_anchors_preset(Control.PRESET_FULL_RECT); glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.3); gt.fill_to = Vector2(1.1, 1.0)
	var gr := Gradient.new(); gr.set_color(0, Color(0.17, 0.09, 0.22)); gr.set_color(1, Color(0.07, 0.04, 0.1)); gt.gradient = gr
	glow.texture = gt; glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; glow.stretch_mode = TextureRect.STRETCH_SCALE; r.add_child(glow)
	var snow := CPUParticles2D.new(); snow.amount = 90; snow.lifetime = 14.0; snow.preprocess = 14.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; snow.direction = Vector2(0.15, 1); snow.spread = 12
	snow.gravity = Vector2.ZERO; snow.initial_velocity_min = 30; snow.initial_velocity_max = 70; snow.scale_amount_min = 1.5; snow.scale_amount_max = 4.0
	snow.color = Color(1, 1, 1, 0.55); r.add_child(snow)
	var fit := func(): var vs := r.size; snow.position = Vector2(vs.x * 0.5, -10); snow.emission_rect_extents = Vector2(vs.x * 0.6, 4)
	r.resized.connect(fit); fit.call_deferred()
	comic_old = TextureRect.new(); comic_old.set_anchors_preset(Control.PRESET_FULL_RECT)
	comic_old.offset_left = 40; comic_old.offset_right = -40; comic_old.offset_top = 24; comic_old.offset_bottom = -84
	comic_old.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; comic_old.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	comic_old.mouse_filter = Control.MOUSE_FILTER_IGNORE; comic_old.modulate.a = 0.0
	r.add_child(comic_old)
	comic_img = TextureRect.new(); comic_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	comic_img.offset_left = 40; comic_img.offset_right = -40; comic_img.offset_top = 24; comic_img.offset_bottom = -84
	comic_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; comic_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	comic_img.mouse_filter = Control.MOUSE_FILTER_STOP; comic_img.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	comic_img.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _comic_go(comic_i + 1))
	r.add_child(comic_img)
	var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation", 18)
	bar.anchor_left = 0.5; bar.anchor_right = 0.5; bar.anchor_top = 1; bar.anchor_bottom = 1
	bar.offset_top = -66; bar.offset_bottom = -22; bar.grow_horizontal = Control.GROW_DIRECTION_BOTH; bar.alignment = BoxContainer.ALIGNMENT_CENTER
	comic_prev = _comic_btn("‹", func(): _comic_go(comic_i - 1)); bar.add_child(comic_prev)
	comic_lbl = lbl("", 16, Color(IVORY, 0.75), 700, 2); comic_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	comic_lbl.custom_minimum_size = Vector2(70, 0); comic_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bar.add_child(comic_lbl)
	comic_next = _comic_btn("›", func(): _comic_go(comic_i + 1), true); bar.add_child(comic_next)
	r.add_child(bar)
	var skip := _comic_btn(G.t("m_skip") + "  ✕", _comic_finish); skip.add_theme_font_size_override("font_size", 14)
	skip.anchor_left = 1; skip.anchor_right = 1; skip.anchor_top = 1; skip.anchor_bottom = 1
	skip.offset_left = -40; skip.offset_right = -40; skip.offset_top = -64; skip.offset_bottom = -24; skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	r.add_child(skip)
	r.modulate.a = 0.0; create_tween().tween_property(r, "modulate:a", 1.0, 0.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_comic_show()


func _comic_show() -> void:
	## v41: smooth page turns — the old page glides away and fades while the new one glides in, then a slow drift
	var base := Vector2(40, 24)
	if comic_tw: comic_tw.kill()
	if comic_kb: comic_kb.kill()
	if comic_img.texture != null:
		comic_old.texture = comic_img.texture
		comic_old.position = comic_img.position; comic_old.scale = comic_img.scale; comic_old.pivot_offset = comic_img.size * 0.5
		comic_old.modulate.a = comic_img.modulate.a
	comic_img.texture = comic_tex[comic_i]
	comic_lbl.text = "%d / %d" % [comic_i + 1, COMIC_N]
	comic_prev.disabled = comic_i == 0
	comic_next.text = (G.t("m_start") + "  ›") if comic_i == COMIC_N - 1 else "›"
	comic_img.pivot_offset = comic_img.size * 0.5
	comic_img.modulate.a = 0.0; comic_img.scale = Vector2(0.985, 0.985)
	comic_img.position = base + Vector2(70.0 * comic_dir, 0)
	var tw := create_tween().set_parallel(); comic_tw = tw
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(comic_img, "modulate:a", 1.0, 0.75)
	tw.tween_property(comic_img, "position", base, 0.85)
	tw.tween_property(comic_img, "scale", Vector2.ONE, 0.85)
	if comic_old.texture != null:
		tw.tween_property(comic_old, "modulate:a", 0.0, 0.6)
		tw.tween_property(comic_old, "position", base - Vector2(70.0 * comic_dir, 0), 0.85)
	tw.chain().tween_callback(func():
		# a very slow drift while the page is read (like a camera breathing over the drawing)
		comic_kb = create_tween(); comic_kb.set_loops()
		comic_kb.tween_property(comic_img, "scale", Vector2(1.022, 1.022), 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		comic_kb.tween_property(comic_img, "scale", Vector2.ONE, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))


func _comic_go(i: int) -> void:
	if not comic_root: return
	if i >= COMIC_N: _comic_finish(); return
	i = clampi(i, 0, COMIC_N - 1)
	if i == comic_i: return
	comic_dir = 1 if i > comic_i else -1
	comic_i = i; if game and game.sfx: game.sfx.play("tab")
	_comic_show()


func _comic_finish() -> void:
	if not comic_root: return
	var r := comic_root; comic_root = null
	if comic_kb: comic_kb.kill()
	var tw := create_tween(); tw.tween_property(r, "modulate:a", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): r.queue_free(); if comic_done.is_valid(): comic_done.call())


# ================================================================ how to play
func keycap(t: String) -> Control:
	var p := PanelContainer.new()
	var s := box(Color(1, 1, 1, 0.07), Color(IVORY, 0.45), 1, 0, 4); s.content_margin_left = 9; s.content_margin_right = 9
	s.content_margin_top = 3; s.content_margin_bottom = 4; s.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.add_child(lbl(t, 14, IVORY, 700, 1)); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


func _build_howto() -> Control:
	var a := _panel_screen("howto", "howto"); var body: VBoxContainer = a[1]
	var goal := tr_lbl("goal", 16, DIM, 400); goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; goal.custom_minimum_size = Vector2(640, 0)
	body.add_child(goal)
	var secs := [["sec_move", "move", [[["W", "A", "S", "D"], "k_move"], [["SHIFT"], "k_sprint"], [["CTRL", "C"], "k_crouch"], [["SPACE"], "k_jump"]]],
		["sec_fight", "fight", [[["LMB"], "k_throw"], [["E"], "k_scoop"], [["Q"], "k_wall"]]],
		["sec_other", "other", [[["ESC"], "k_pause"]]]]
	for s in secs:
		var c := card(s[0], s[1]); body.add_child(c[0])
		for r in s[2]:
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6)
			var keys := HBoxContainer.new(); keys.custom_minimum_size = Vector2(190, 0); keys.add_theme_constant_override("separation", 5)
			for k in r[0]: keys.add_child(keycap(k))
			h.add_child(keys)
			var l := tr_lbl(r[1], 16, IVORY, 500); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(l); (c[1] as VBoxContainer).add_child(h)
	return a[0]


# ================================================================ settings
func _build_settings() -> Control:
	var a := _panel_screen("settings", "settings", 760.0); var body: VBoxContainer = a[1]
	var grid := GridContainer.new(); grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14); grid.add_theme_constant_override("v_separation", 14)
	body.add_child(grid)
	var cards := []
	var c := card("sec_sound", "sound"); cards.append(c)
	c[1].add_child(_slider_row("volume", "vol", 0, 100, func(v): G.settings["vol"] = v; game.sfx.apply_volume()))
	c[1].add_child(_slider_row("music_vol", "music", 0, 100, func(v): G.settings["music"] = v; game.sfx.apply_volume()))
	c[1].add_child(_choice_row("sound", [[false, "on"], [true, "off"]], "mute", func(): game.sfx.apply_volume()))
	c = card("sec_ctrl", "ctrl"); cards.append(c)
	c[1].add_child(_slider_row("sens", "sens", 30, 250, func(v): G.settings["sens"] = v))
	c = card("sec_gfx", "gfx"); cards.append(c)
	c[1].add_child(_choice_row("quality", [["high", "q_high"], ["low", "q_low"]], "q", func(): game.world.apply_quality()))
	c = card("sec_lang", "lang"); cards.append(c)
	c[1].add_child(_lang_row())
	for k in cards:
		(k[0] as Control).custom_minimum_size = Vector2(373, 0); grid.add_child(k[0])
	return a[0]


func _row(key: String) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8)
	v.add_child(tr_lbl(key, 13, Color(IVORY, 0.62), 600, 1))
	return v


func _slider_row(key: String, skey: String, lo: float, hi: float, cb: Callable) -> Control:
	var v := _row(key)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = 1; s.value = G.settings[skey]
	s.custom_minimum_size = Vector2(0, 26); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := box(Color(IVORY, 0.14), Color(0, 0, 0, 0), 0, 0, 3); track.content_margin_top = 3; track.content_margin_bottom = 3
	var fill := box(GOLD, Color(0, 0, 0, 0), 0, 0, 3); fill.content_margin_top = 3; fill.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", track); s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill); s.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var gi := _grabber_tex(); s.add_theme_icon_override("grabber", gi); s.add_theme_icon_override("grabber_highlight", gi)
	var pill := PanelContainer.new(); var ps := box(Color(1, 1, 1, 0.06), Color(GOLD, 0.3), 1, 0, 10)
	ps.content_margin_left = 10; ps.content_margin_right = 10; ps.content_margin_top = 2; ps.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", ps); pill.custom_minimum_size = Vector2(56, 0); pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var vl := lbl(str(int(s.value)), 15, IVORY, 750); vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; pill.add_child(vl)
	s.value_changed.connect(func(x): vl.text = str(int(x)); cb.call(int(x)); G.save_game())
	s.drag_ended.connect(func(_c): game.sfx.play("tab"))
	h.add_child(s); h.add_child(pill)
	return v


func _grabber_tex() -> ImageTexture:
	const N := 24
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := Vector2(x - 11.5, y - 11.5).length()
			var sh := Vector2(x - 11.5, y - 12.8).length()
			var c := Color(0, 0, 0, clampf((11.8 - sh) * 0.25, 0, 0.35))                 # soft shadow
			if d < 9.6: c = Color(IVORY, clampf(9.6 - d, 0, 1))                          # ivory ring
			if d < 6.6: c = GOLD.lerp(Color(1, 0.88, 0.6), clampf((6.6 - d) / 6.6, 0, 1) * 0.5)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _seg_btn(text_key: String, text: String, group: ButtonGroup) -> Button:
	var b := Button.new(); b.toggle_mode = true; b.button_group = group
	if text_key != "": b.text = G.t(text_key).to_upper(); b.set_meta("key", text_key); b.set_meta("upper", true)
	else: b.text = text
	b.add_theme_font_override("font", _f(700, 1)); b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(IVORY, 0.55)); b.add_theme_color_override("font_pressed_color", NAVY)
	b.add_theme_color_override("font_hover_color", IVORY); b.add_theme_color_override("font_hover_pressed_color", NAVY)
	var n := box(Color(1, 1, 1, 0.03), Color(IVORY, 0.22), 1, 0, 14); n.content_margin_left = 16; n.content_margin_right = 16
	n.content_margin_top = 7; n.content_margin_bottom = 7
	var hv := n.duplicate() as StyleBoxFlat; hv.border_color = Color(GOLD, 0.7)
	var p := n.duplicate() as StyleBoxFlat; p.bg_color = GOLD; p.border_color = GOLD
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", p); b.add_theme_stylebox_override("hover_pressed", p); b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _choice_row(key: String, opts: Array, skey: String, cb: Callable) -> Control:
	var v := _row(key)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	var group := ButtonGroup.new()
	for o in opts:
		var b := _seg_btn(o[1], "", group)
		b.button_pressed = G.settings[skey] == o[0]
		var val = o[0]
		b.pressed.connect(func(): game.sfx.play("tab"); G.settings[skey] = val; G.save_game(); cb.call())
		h.add_child(b)
	return v


func _lang_row() -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for lg in [["ru", "Русский"], ["kk", "Қазақша"], ["en", "English"]]:
		var b := _seg_btn("", lg[1], group); b.set_meta("lang", lg[0]); b.button_pressed = G.lang == lg[0]
		var code: String = lg[0]
		b.pressed.connect(func(): game.sfx.play("tab"); G.set_lang(code))
		h.add_child(b)
	return h


# ================================================================ shop (wardrobe)
const SHOP_TABS := ["deals", "sets", "looks", "skin", "hat", "neck", "face", "back", "hands", "balls", "chests"]
const RARS := ["r_common", "r_rare", "r_epic", "r_legend"]
const BULBS := [Color(1.0, 0.3, 0.3), Color(1.0, 0.8, 0.35), Color(0.4, 0.9, 0.5), Color(0.45, 0.7, 1.0), Color(0.85, 0.5, 1.0)]
# v34 shop extras
var shop_filter := "f_all"
var shop_sort := ""
var shop_filters: HBoxContainer
var shop_icon: TextureRect
var shop_icon_frame: Panel
var shop_btn2: Button
var stage_name: Label
var stage_rar: Label
var stage_plate: VBoxContainer
var cam_focus := Vector2(0, 1)
var btn_tw: Tween
var ball_tex_cache := {}
var shown_ball = null
var was_back := false
const RAR_COL := {"r_common": Color(0.72, 0.76, 0.86), "r_rare": Color(0.42, 0.68, 1.0), "r_epic": Color(0.74, 0.5, 1.0), "r_legend": Color(0.93, 0.74, 0.36)}
const CHEST_COL := {"wood": Color(0.86, 0.6, 0.34), "royal": Color(0.86, 0.3, 0.4)}


func _build_shop() -> Control:
	## left: the stage with a turntable strip under the character; right: a solid wardrobe panel
	var m := full()
	var g := Gradient.new(); g.set_color(0, Color(NAVY, 0.0)); g.set_color(1, Color(NAVY, 0.55))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 4; gt.height = 128; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	var vign := TextureRect.new(); vign.texture = gt; vign.stretch_mode = TextureRect.STRETCH_SCALE; vign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vign.anchor_top = 1; vign.anchor_bottom = 1; vign.anchor_right = 1; vign.offset_top = -260; m.add_child(vign)
	var sh := VBoxContainer.new(); sh.position = Vector2(56, 44); sh.add_theme_constant_override("separation", 14); m.add_child(sh)
	var back := Button.new(); back.text = "‹  " + G.t("back").to_upper(); back.flat = true
	back.add_theme_font_override("font", _f(700, 2)); back.add_theme_font_size_override("font_size", 14)
	back.add_theme_color_override("font_color", Color(IVORY, 0.7)); back.add_theme_color_override("font_hover_color", GOLD)
	back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back.pressed.connect(func(): game.sfx.play("click"); sel = {}; game.rebuild_preview(); show_menu())
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sh.add_child(back)
	var tz := VBoxContainer.new(); tz.anchor_top = 1; tz.anchor_bottom = 1; tz.add_theme_constant_override("separation", 8)
	tz.position = Vector2(170, -118); tz.custom_minimum_size = Vector2(440, 0); m.add_child(tz)
	var cap := HBoxContainer.new(); cap.add_theme_constant_override("separation", 10)
	cap.add_child(tr_lbl("rotate", 11, Color(GOLD, 0.9), 700, 4, true))
	var c2 := tr_lbl("rot_hint", 12, Color(IVORY, 0.45), 500); c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; cap.add_child(c2)
	tz.add_child(cap)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); tz.add_child(row)
	row.add_child(_turn_btn("‹", 1.0))
	var tt := Turntable.new(); tt.game = game; tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(tt)
	row.add_child(_turn_btn("›", -1.0))
	# right panel
	var panel := Panel.new(); panel.anchor_left = 1; panel.anchor_right = 1; panel.anchor_bottom = 1; panel.offset_left = -824
	var ps := box(Color(0.045, 0.055, 0.1, 0.97)); ps.border_color = Color(GOLD, 0.22); ps.border_width_left = 1; ps.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", ps); m.add_child(panel)
	_panel_dressing(panel)
	var col := VBoxContainer.new(); col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 46; col.offset_right = -46; col.offset_top = 40; col.offset_bottom = -32
	col.add_theme_constant_override("separation", 12); panel.add_child(col)
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation", 16)
	var hic := MenuIcon.new("shop", 40.0, GOLD); hic.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(hic)
	var hv := VBoxContainer.new(); hv.add_theme_constant_override("separation", 0); hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(tr_lbl("wardrobe", 12, Color(GOLD, 0.9), 700, 4, true))
	hv.add_child(tr_lbl("shop", 42, IVORY, 900, -1, true))
	head.add_child(hv)
	shop_pill = _coin_pill(19); shop_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(shop_pill)
	col.add_child(head)
	shop_tabs = HFlowContainer.new(); shop_tabs.add_theme_constant_override("h_separation", 6); shop_tabs.add_theme_constant_override("v_separation", 6)
	col.add_child(shop_tabs)
	var subrow := HBoxContainer.new(); subrow.add_theme_constant_override("separation", 6); col.add_child(subrow)
	shop_sub = lbl("", 13, Color(IVORY, 0.6), 500); shop_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL; shop_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER; subrow.add_child(shop_sub)
	shop_filters = HBoxContainer.new(); shop_filters.add_theme_constant_override("separation", 5); subrow.add_child(shop_filters)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_grid = GridContainer.new(); shop_grid.columns = 3
	shop_grid.add_theme_constant_override("h_separation", 14); shop_grid.add_theme_constant_override("v_separation", 14)
	sc.add_child(shop_grid); col.add_child(sc)
	shop_foot = PanelContainer.new(); var fst := box(Color(1, 1, 1, 0.04), Color(IVORY, 0.1), 1, 18, 8); shop_foot.add_theme_stylebox_override("panel", fst)
	var fh := HBoxContainer.new(); fh.add_theme_constant_override("separation", 14); shop_foot.add_child(fh)
	shop_icon_frame = Panel.new(); shop_icon_frame.custom_minimum_size = Vector2(78, 78); shop_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fh.add_child(shop_icon_frame)
	shop_icon = TextureRect.new(); shop_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; shop_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shop_icon.set_anchors_preset(Control.PRESET_FULL_RECT); shop_icon.offset_left = 5; shop_icon.offset_top = 5; shop_icon.offset_right = -5; shop_icon.offset_bottom = -5
	shop_icon_frame.add_child(shop_icon)
	var info := VBoxContainer.new(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; info.add_theme_constant_override("separation", 2)
	shop_rar = lbl("", 11, GOLD, 700, 3); info.add_child(shop_rar)
	shop_title = lbl("", 24, IVORY, 800); info.add_child(shop_title)
	shop_info = lbl("", 13, DIM, 400); shop_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; info.add_child(shop_info)
	fh.add_child(info)
	shop_btn2 = plain_btn("look_over", func(): if sel.get("kind", "") == "look": _save_look(int(sel["id"])))
	shop_btn2.size_flags_vertical = Control.SIZE_SHRINK_CENTER; shop_btn2.visible = false; fh.add_child(shop_btn2)
	shop_btn = plain_btn("equip", func(): _shop_action(), true); shop_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shop_btn.custom_minimum_size = Vector2(220, 0)
	fh.add_child(shop_btn)
	col.add_child(shop_foot)
	# the name plate under the stage: what you're looking at, in its rarity colour
	stage_plate = VBoxContainer.new(); stage_plate.anchor_top = 1; stage_plate.anchor_bottom = 1; stage_plate.position = Vector2(170, -232)
	stage_plate.custom_minimum_size = Vector2(440, 0); stage_plate.add_theme_constant_override("separation", 0); stage_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_rar = lbl("", 12, GOLD, 800, 4); stage_rar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; stage_plate.add_child(stage_rar)
	stage_name = lbl("", 30, IVORY, 900); stage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_name.add_theme_constant_override("outline_size", 10); stage_name.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.85))
	stage_rar.add_theme_constant_override("outline_size", 8); stage_rar.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.85))
	stage_plate.add_child(stage_name); m.add_child(stage_plate)
	icons = IconBaker.new(); add_child(icons)
	icons.baked.connect(func(): if shop.visible: _shop_refresh())
	icons.start.call_deferred()
	return m


func _panel_dressing(panel: Control) -> void:
	## v34: the wardrobe panel is a winter night — a soft gradient, slowly falling snow and a twinkling garland on top
	var g := Gradient.new(); g.set_color(0, Color(0.09, 0.1, 0.19)); g.set_color(1, Color(0.025, 0.03, 0.065))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 4; gt.height = 256; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	var bg := TextureRect.new(); bg.texture = gt; bg.stretch_mode = TextureRect.STRETCH_SCALE; bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 1; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; panel.add_child(bg)
	var rg := Gradient.new(); rg.set_color(0, Color(GOLD, 0.10)); rg.set_color(1, Color(GOLD, 0.0))
	var rt := GradientTexture2D.new(); rt.gradient = rg; rt.fill = GradientTexture2D.FILL_RADIAL; rt.fill_from = Vector2(0.5, 0.0); rt.fill_to = Vector2(0.5, 1.0)
	var halo := TextureRect.new(); halo.texture = rt; halo.stretch_mode = TextureRect.STRETCH_SCALE; halo.position = Vector2(0, 0); halo.size = Vector2(824, 260)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE; panel.add_child(halo)
	var sn := CPUParticles2D.new(); panel.add_child(sn)
	sn.position = Vector2(412, -10); sn.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; sn.emission_rect_extents = Vector2(420, 4)
	sn.amount = 46; sn.lifetime = 16.0; sn.preprocess = 16.0; sn.direction = Vector2(0.15, 1); sn.spread = 12
	sn.gravity = Vector2.ZERO; sn.initial_velocity_min = 40; sn.initial_velocity_max = 80; sn.scale_amount_min = 1.5; sn.scale_amount_max = 3.5
	sn.color = Color(1, 1, 1, 0.16)
	# garland: a sagging wire with bulbs that twinkle one after another
	var wire := Line2D.new(); wire.width = 1.5; wire.default_color = Color(0.1, 0.25, 0.15, 0.9); panel.add_child(wire)
	var n := 22
	for i in n + 1:
		var x := 8.0 + i * (808.0 / n)
		var y := 10.0 + sin(float(i % 4) / 4.0 * PI) * 9.0
		wire.add_point(Vector2(x, y))
		if i == 0 or i == n: continue
		var c: Color = BULBS[i % BULBS.size()]
		var bl := Panel.new(); bl.size = Vector2(8, 11); bl.position = Vector2(x - 4, y); bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := box(c, c.lightened(0.4), 1, 0, 5); st.shadow_color = Color(c, 0.6); st.shadow_size = 5
		bl.add_theme_stylebox_override("panel", st); panel.add_child(bl)
		var tw := bl.create_tween().set_loops()
		tw.tween_interval(randf_range(0.0, 1.6))
		tw.tween_property(bl, "modulate", Color(0.45, 0.45, 0.45), 0.5)
		tw.tween_property(bl, "modulate", Color(1.25, 1.25, 1.25), 0.4)
		tw.tween_interval(randf_range(0.6, 1.8))


func _chip(text: String, on: bool, cb: Callable, accent := GOLD) -> Button:
	var b := Button.new(); b.text = text.to_upper()
	b.add_theme_font_override("font", _f(700, 1)); b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", NAVY if on else Color(IVORY, 0.6)); b.add_theme_color_override("font_hover_color", NAVY if on else IVORY)
	var n := box(accent if on else Color(1, 1, 1, 0.03), accent if on else Color(IVORY, 0.14), 1, 0, 12)
	n.content_margin_left = 10; n.content_margin_right = 10; n.content_margin_top = 4; n.content_margin_bottom = 4
	var h := n.duplicate() as StyleBoxFlat
	if not on: h.border_color = Color(accent, 0.8)
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func(): game.sfx.play("tab"); cb.call())
	return b


func _pips(n: int, c: Color) -> Control:
	## rarity as 1..4 small diamonds
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 1); hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		var cell := Control.new(); cell.custom_minimum_size = Vector2(11, 11); cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var d := ColorRect.new(); d.size = Vector2(6.5, 6.5); d.position = Vector2(2.25, 2.25); d.pivot_offset = Vector2(3.25, 3.25); d.rotation = PI / 4
		d.color = c if i < n else Color(IVORY, 0.12); d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(d); hb.add_child(cell)
	return hb


func _ball_tex(d: Dictionary) -> Texture2D:
	## a shaded 2D snowball for the cards (the same colours and pattern as the 3D one)
	var id: String = d["id"]
	if ball_tex_cache.has(id): return ball_tex_cache[id]
	var N := 150; var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var Ld := Vector3(-0.45, -0.6, 0.66).normalized(); var H := (Ld + Vector3(0, 0, 1)).normalized()
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var stars: Array = []
	for k in 22: stars.append([Vector2(rng.randf_range(-0.85, 0.85), rng.randf_range(-0.85, 0.85)), rng.randf_range(0.025, 0.055)])
	var shiny: bool = d.get("rough", 0.6) < 0.4
	var em: Color = d.get("e", Color(0, 0, 0))
	for y in N:
		for x in N:
			var u := (x + 0.5) / N * 2.0 - 1.0; var v := (y + 0.5) / N * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			if r > 1.0: continue
			var nz := sqrt(maxf(0.0, 1.0 - r * r)); var nv := Vector3(u, v, nz)
			var base: Color = d["c"]
			match d.get("pat", ""):
				"stripes": if posmod(int(floor((u + v * 0.7 + nz * 0.4) * 4.0)), 2) == 0: base = d["c2"]
				"stars":
					for st in stars:
						if Vector2(u, v).distance_to(st[0]) < st[1]: base = d["c2"]
			var diff := maxf(0.0, nv.dot(Ld))
			var spec := pow(maxf(0.0, nv.dot(H)), 70.0 if shiny else 14.0) * (0.9 if shiny else 0.22)
			var rim := pow(1.0 - nz, 2.0)
			var c := base * (0.3 + 0.78 * diff) + em * (0.25 + 0.5 * rim) + Color(spec, spec, spec)
			c.a = clampf((1.0 - r) * N * 0.5, 0.0, 1.0)
			img.set_pixel(x, y, c)
	var t := ImageTexture.create_from_image(img); ball_tex_cache[id] = t
	return t


func _turn_btn(t: String, d: float) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(44, 56)
	b.add_theme_font_override("font", _f(500)); b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(IVORY, 0.75)); b.add_theme_color_override("font_hover_color", GOLD)
	var n := box(Color(1, 1, 1, 0.04), Color(IVORY, 0.14), 1, 0, 6); var h := n.duplicate() as StyleBoxFlat; h.border_color = GOLD
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		game.sfx.play("hover")
		if game.preview: game.yaw_vel = 0.0; game.yaw_goal = wrapf(game.preview.yaw + d * PI / 4.0, -PI, PI))
	return b


func _worn(slot: String):
	return G.outfit.get(slot, "classic" if slot == "skin" else null)


func _set_worn(st: Dictionary) -> bool:
	for k in st["of"]:
		if _worn(k) != st["of"][k]: return false
	return true


func preview_outfit() -> Dictionary:
	var of: Dictionary = G.outfit.duplicate()
	if sel.is_empty(): return of
	if sel["kind"] == "item":
		if sel["id"] == null: of.erase(sel["slot"])
		else: of[sel["slot"]] = sel["id"]
	elif sel["kind"] == "set":
		var st := G.set_def(sel["id"])
		for k in st["of"]: of[k] = st["of"][k]
	elif sel["kind"] == "look" and G.looks[int(sel["id"])] != null:
		return (G.looks[int(sel["id"])] as Dictionary).duplicate()
	return of


func show_shop() -> void:
	shop_tab = "deals"; sel = {}
	cam_offset = -0.255
	game.rebuild_preview()
	_show(shop); _shop_refresh()


func _tab_ids(tab: String) -> Array:
	match tab:
		"deals": return G.deals()
		"sets": return G.SETS.map(func(s): return s["id"])
		"chests": return G.CHESTS.map(func(c): return c["id"])
		"balls": return G.BALLS.map(func(b): return b["id"])
		"looks": return [0, 1, 2]
		"skin": return G.SKINS.keys()
	var ids: Array = [null]
	for id in G.ITEMS:
		if G.ITEMS[id]["slot"] == tab: ids.append(id)
	return ids


func _default_sel(tab: String) -> Dictionary:
	match tab:
		"deals": return {}
		"sets": return {"kind": "set", "id": G.SETS[0]["id"]}
		"chests": return {"kind": "chest", "id": G.CHESTS[0]["id"]}
		"balls": return {"kind": "ball", "id": G.outfit.get("ball", "ball_snow")}
		"looks": return {"kind": "look", "id": 0}
	return {"kind": "item", "id": _worn(tab), "slot": tab}


func _select(d: Dictionary) -> void:
	game.sfx.play("tab")
	var kind_was: String = sel.get("kind", "")
	sel = d
	if d["kind"] != "chest" or kind_was != "chest": game.rebuild_preview()
	_shop_refresh()


func _hms(s: int) -> String:
	return "%02d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


func _shop_refresh() -> void:
	for c in shop_tabs.get_children(): c.queue_free()
	for tab in SHOP_TABS:
		var on: bool = tab == shop_tab
		var n_ids := _tab_ids(tab).size() - (1 if tab in G.SLOTS else 0)
		var b := Button.new(); b.text = "%s  %d" % [G.t("s_" + tab).to_upper(), n_ids]
		b.add_theme_font_override("font", _f(700, 1)); b.add_theme_font_size_override("font_size", 12)
		var special: bool = tab in ["deals", "sets", "chests", "balls", "looks"]
		var accent: Color = GOLD
		match tab:
			"deals": accent = CRIMSON.lightened(0.2)
			"chests": accent = Color(0.74, 0.5, 1.0)
			"balls": accent = Color(0.5, 0.8, 1.0)
			"looks": accent = MINT
		b.add_theme_color_override("font_color", NAVY if on else (Color(accent, 0.95) if special else Color(IVORY, 0.62)))
		b.add_theme_color_override("font_hover_color", NAVY if on else IVORY)
		b.add_theme_color_override("font_pressed_color", NAVY if on else IVORY)
		var n := box(accent if on else Color(0, 0, 0, 0), accent if on else (Color(accent, 0.45) if special else Color(IVORY, 0.16)), 1, 0, 16)
		n.content_margin_left = 14; n.content_margin_right = 14; n.content_margin_top = 8; n.content_margin_bottom = 8
		var h := n.duplicate() as StyleBoxFlat
		if not on: h.border_color = Color(accent, 0.85); h.bg_color = Color(1, 1, 1, 0.04)
		b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var tb: String = tab
		b.pressed.connect(func():
			if shop_tab == tb: return
			game.sfx.play("tab"); shop_tab = tb
			var was_kind: String = sel.get("kind", "")
			sel = _default_sel(tb)
			if not (was_kind in ["", "chest"] and sel.get("kind", "chest") == "chest"): game.rebuild_preview()
			_shop_refresh(); _stagger_grid())
		shop_tabs.add_child(b)
	shop_sub.visible = shop_tab in ["deals", "sets", "balls", "looks"]
	if shop_tab == "deals": shop_sub.text = G.t("deals_t", {"t": _hms(G.secs_to_midnight())})
	elif shop_tab == "sets": shop_sub.text = G.t("set_hint")
	elif shop_tab == "balls": shop_sub.text = G.t("ball_hint")
	elif shop_tab == "looks": shop_sub.text = G.t("looks_hint")
	# filters: all / not owned / mine, and a sort
	for c in shop_filters.get_children(): c.queue_free()
	var filt: bool = shop_tab in ["skin", "balls"] + G.SLOTS
	shop_filters.visible = filt
	if filt:
		for f in ["f_all", "f_new", "f_mine"]:
			var ff: String = f
			shop_filters.add_child(_chip(G.t(f), shop_filter == f, func(): shop_filter = ff; _shop_refresh(); _stagger_grid()))
		var gap := Control.new(); gap.custom_minimum_size = Vector2(6, 0); shop_filters.add_child(gap)
		for so in ["sort_price", "sort_rar"]:
			var sso: String = so
			shop_filters.add_child(_chip(G.t(so), shop_sort == so, func(): shop_sort = "" if shop_sort == sso else sso; _shop_refresh(); _stagger_grid(), Color(0.5, 0.8, 1.0)))
	for c in shop_grid.get_children(): c.queue_free()
	match shop_tab:
		"sets":
			for st in G.SETS: shop_grid.add_child(_set_card(st))
		"chests":
			for c in G.CHESTS: shop_grid.add_child(_chest_card(c))
		"deals":
			shop_grid.add_child(_daily_card())
			for id in G.deals(): shop_grid.add_child(_card(id, G.slot_of(id)))
		"balls":
			var bids := _filtered(_tab_ids("balls"), func(id): return G.ball_owned(id), func(id): return int(G.ball_def(id)["price"]))
			for id in bids: shop_grid.add_child(_ball_card(G.ball_def(id)))
		"looks":
			for i in 3: shop_grid.add_child(_look_card(i))
		_:
			for id in _filtered(_tab_ids(shop_tab), func(id): return G.is_owned(id), func(id): return G.base_price(id)):
				shop_grid.add_child(_card(id, shop_tab))
	_shop_footer()
	_stage_update()


func _filtered(ids: Array, owned_f: Callable, price_f: Callable) -> Array:
	var out: Array = []
	for id in ids:
		if id == null:
			if shop_filter == "f_all": out.append(id)
			continue
		var o: bool = owned_f.call(id)
		if (shop_filter == "f_new" and o) or (shop_filter == "f_mine" and not o): continue
		out.append(id)
	var has_none := out.has(null)
	out.erase(null)
	if shop_sort == "sort_price": out.sort_custom(func(a, b): return int(price_f.call(a)) < int(price_f.call(b)))
	elif shop_sort == "sort_rar": out.sort_custom(func(a, b): return int(price_f.call(a)) > int(price_f.call(b)))
	if has_none: out.push_front(null)
	return out


func _stage_update() -> void:
	## v34: the stage follows the selection — a rarity-coloured light, the camera moves in on the slot, the name plate,
	## a floating snowball for snowball skins, and the back is turned to the camera for things worn on the back
	var kind: String = sel.get("kind", "")
	var bid = null
	if kind == "ball": bid = sel["id"]
	elif shop_tab == "balls": bid = G.outfit.get("ball", "ball_snow")
	if bid != shown_ball: shown_ball = bid; game.show_ball(bid)
	var gc := Color(0, 0, 0, 0); var nm_t := ""; var rar_t := ""
	match kind:
		"item":
			if sel["id"] != null:
				gc = RAR_COL[G.rarity_key(sel["id"])]; nm_t = G.nm(G.entry(sel["id"])); rar_t = G.t(G.rarity_key(sel["id"]))
		"set": gc = GOLD; nm_t = G.nm(G.set_def(sel["id"])); rar_t = G.t("s_sets")
		"ball":
			var bd := G.ball_def(sel["id"]); var rk := G.rarity_of_price(int(bd["price"]))
			gc = RAR_COL[rk] if int(bd["price"]) > 0 else Color(0.6, 0.8, 1.0); nm_t = G.nm(bd); rar_t = G.t("s_balls") + " · " + G.t(rk)
		"look": gc = MINT; nm_t = G.t("look_n", {"n": int(sel["id"]) + 1}); rar_t = G.t("s_looks")
	game.glow_col = gc
	stage_plate.visible = nm_t != ""
	stage_name.text = nm_t; stage_rar.text = rar_t.to_upper(); stage_rar.add_theme_color_override("font_color", Color(gc, 1.0) if gc.a > 0 else GOLD)
	var slot: String = sel.get("slot", "") if kind == "item" else ""
	match slot:
		"hat", "face": cam_focus = Vector2(0.62, 0.56)
		"neck": cam_focus = Vector2(0.45, 0.62)
		"hands": cam_focus = Vector2(0.05, 0.78)
		"back": cam_focus = Vector2(0.3, 0.82)
		_: cam_focus = Vector2(0.15, 0.86) if kind == "ball" else Vector2(0, 1)
	if slot == "back" and not was_back: game.yaw_vel = 0.0; game.yaw_goal = wrapf(0.42 + PI, -PI, PI)
	elif slot != "back" and was_back: game.yaw_vel = 0.0; game.yaw_goal = 0.42
	was_back = slot == "back"


func _daily_card() -> Control:
	var ready := G.daily_ready()
	var b := _shell(sel.is_empty(), GOLD, 3)
	var well := _well(b, GOLD, true, 2 if ready else 0)
	var gb := _gift_box(GIFT_COLS[0]); gb.scale = Vector2(0.74, 0.74); gb.position = Vector2(108 - 63, 14)
	for c in [gb] + gb.find_children("*", "Control", true, false): (c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(gb)
	if ready:
		var tw := gb.create_tween().set_loops()
		tw.tween_property(gb, "rotation", 0.06, 0.12); tw.tween_property(gb, "rotation", -0.06, 0.12); tw.tween_property(gb, "rotation", 0.0, 0.1)
		tw.tween_interval(1.6)
		_tag(well, G.t("daily_card"), MINT, true, true)
	_card_bottom(b, G.t("daily"), G.t("daily_card") if ready else G.t("daily_wait", {"t": _hms(G.secs_to_midnight())}), GOLD, 0)
	b.pressed.connect(func(): game.sfx.play("tab"); sel = {}; game.rebuild_preview(); _shop_refresh())
	return b


func _ball_card(d: Dictionary) -> Control:
	var id: String = d["id"]; var p := int(d["price"])
	var rk := G.rarity_of_price(p); var rc: Color = RAR_COL[rk]; var tier := RARS.find(rk)
	var is_sel: bool = sel.get("kind", "") == "ball" and sel.get("id") == id
	var worn: bool = G.outfit.get("ball", "ball_snow") == id
	var owned := G.ball_owned(id)
	var b := _shell(is_sel, rc, tier)
	var well := _well(b, rc, true, tier)
	_thumb(well, _ball_tex(d), 32.0)
	if worn or owned: _tag(well, G.t("equipped" if worn else "owned"), MINT if worn else Color(IVORY, 0.7), false)
	_card_bottom(b, G.nm(d), G.t(rk), rc, 0 if owned else p, 0, tier)
	b.pressed.connect(func(): _select({"kind": "ball", "id": id}))
	return b


func _look_worn(lk) -> bool:
	if lk == null: return false
	for k in ["skin", "ball"] + G.SLOTS:
		var a = G.outfit.get(k, "classic" if k == "skin" else null); var c = lk.get(k, "classic" if k == "skin" else null)
		if a != c: return false
	return true


func _look_card(i: int) -> Control:
	var lk = G.looks[i]
	var is_sel: bool = sel.get("kind", "") == "look" and int(sel.get("id", -1)) == i
	var b := _shell(is_sel, MINT, 1 if lk != null else 0)
	var well := _well(b, MINT, lk != null, 0)
	if lk == null:
		var x := lbl("+", 64, Color(MINT, 0.45), 300); x.set_anchors_preset(Control.PRESET_FULL_RECT)
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; well.add_child(x)
	else:
		var sk: String = lk.get("skin", "classic")
		if icons and icons.tex.has(sk): _thumb(well, icons.tex[sk], 14.0)
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 3); row.position = Vector2(6, 124); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for slot in G.SLOTS:
			var id = lk.get(slot)
			if id == null or icons == null or not icons.tex.has("i:" + id): continue
			var it := TextureRect.new(); it.texture = icons.tex["i:" + id]; it.custom_minimum_size = Vector2(36, 36)
			it.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; it.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; it.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(it)
		well.add_child(row)
		if _look_worn(lk): _tag(well, G.t("equipped"), MINT, false)
	_card_bottom(b, G.t("look_n", {"n": i + 1}), G.t("look_empty") if lk == null else G.t("s_looks"), MINT, 0)
	b.pressed.connect(func(): _select({"kind": "look", "id": i}))
	return b


func _save_look(i: int) -> void:
	G.looks[i] = G.outfit.duplicate(); G.save_game()
	game.sfx.play("buy"); _flash(shop_foot, MINT); _float_text(G.t("look_saved"), shop_btn)
	if game.preview: game.preview.play_gesture("salute", 1.6)
	_shop_refresh()


func _stagger_grid() -> void:
	var i := 0
	for c in shop_grid.get_children():
		if c.is_queued_for_deletion(): continue
		c.modulate.a = 0.0
		c.create_tween().tween_property(c, "modulate:a", 1.0, 0.25).set_delay(i * 0.035)
		i += 1


func _shell(selected: bool, accent: Color, tier := 0) -> Button:
	## a card: dark glass with a rarity-coloured glow rising from the bottom; it lifts a little under the mouse
	const W := 232.0
	var b := Button.new(); b.custom_minimum_size = Vector2(W, 258)
	var n := box(Color(0.07, 0.08, 0.145, 0.97), Color(accent, 0.16 + 0.08 * tier), 1, 0, 12)
	if selected:
		n.border_color = accent; n.bg_color = Color(0.1, 0.11, 0.19, 0.98); n.set_border_width_all(2)
		n.shadow_color = Color(accent, 0.38); n.shadow_size = 12
	var h := n.duplicate() as StyleBoxFlat; h.bg_color = Color(0.1, 0.115, 0.2, 0.98); h.border_color = accent
	h.shadow_color = Color(accent, 0.3); h.shadow_size = 10
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var g := Gradient.new(); g.set_color(0, Color(accent, 0.0)); g.set_color(1, Color(accent, 0.07 + 0.05 * tier))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 4; gt.height = 64; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	var glow := TextureRect.new(); glow.texture = gt; glow.stretch_mode = TextureRect.STRETCH_SCALE; glow.position = Vector2(2, 120); glow.size = Vector2(W - 4, 136)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(glow)
	b.pivot_offset = Vector2(W * 0.5, 129)
	b.mouse_entered.connect(func():
		game.sfx.play("hover", 0.6)
		b.create_tween().tween_property(b, "scale", Vector2(1.035, 1.035), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.15))
	return b


func _well(b: Control, accent: Color, lit: bool, tier := 0) -> Panel:
	const W := 232.0
	var well := Panel.new(); well.position = Vector2(8, 8); well.size = Vector2(W - 16, 166); well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_theme_stylebox_override("panel", box(Color(0.075, 0.09, 0.16), Color(0, 0, 0, 0), 0, 0, 9)); b.add_child(well)
	well.clip_contents = true
	var rg := Gradient.new(); rg.set_color(0, Color(accent, 0.24 + 0.06 * tier)); rg.set_color(1, Color(accent, 0.0))
	var rt := GradientTexture2D.new(); rt.gradient = rg; rt.fill = GradientTexture2D.FILL_RADIAL; rt.fill_from = Vector2(0.5, 0.55); rt.fill_to = Vector2(0.5, 0.0)
	rt.width = 128; rt.height = 96
	var glow := TextureRect.new(); glow.texture = rt; glow.stretch_mode = TextureRect.STRETCH_SCALE; glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE; well.add_child(glow)
	var bar := ColorRect.new(); bar.color = Color(accent, 0.85 if lit else 0.0); bar.position = Vector2(0, 163); bar.size = Vector2(W - 16, 3)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; well.add_child(bar)
	if tier >= 2: _shine(well)
	if tier >= 3: _sparkles(well, accent)
	return well


func _shine(well: Control) -> void:
	## epic and legendary cards: a glint sweeps across now and then
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 64; gt.height = 4
	var sh := TextureRect.new(); sh.texture = gt; sh.stretch_mode = TextureRect.STRETCH_SCALE; sh.size = Vector2(60, 320)
	sh.position = Vector2(-160, -70); sh.rotation = 0.38; sh.mouse_filter = Control.MOUSE_FILTER_IGNORE; well.add_child(sh)
	var tw := sh.create_tween().set_loops()
	tw.tween_interval(randf_range(0.3, 2.5))
	tw.tween_property(sh, "position:x", 300.0, 1.0).from(-160.0).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(randf_range(2.0, 3.5))


func _sparkles(well: Control, col: Color) -> void:
	## legendary cards: little four-point stars twinkle around the thing
	for i in 6:
		var s := Control.new(); s.size = Vector2(10, 10); s.pivot_offset = Vector2(5, 5); s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.position = Vector2(randf_range(12, 194), randf_range(12, 140))
		for r in [0.0, PI / 2]:
			var ray := ColorRect.new(); ray.size = Vector2(10, 2); ray.position = Vector2(0, 4); ray.pivot_offset = Vector2(5, 1); ray.rotation = r
			ray.color = col.lightened(0.45); ray.mouse_filter = Control.MOUSE_FILTER_IGNORE; s.add_child(ray)
		s.modulate.a = 0.0; well.add_child(s)
		var tw := s.create_tween().set_loops()
		tw.tween_interval(randf_range(0.2, 2.4))
		tw.tween_property(s, "modulate:a", 1.0, 0.35); tw.parallel().tween_property(s, "rotation", PI / 4, 0.7)
		tw.tween_property(s, "modulate:a", 0.0, 0.35)
		tw.tween_property(s, "rotation", 0.0, 0.01)


func _thumb(well: Control, tex: Texture2D, pad := 6.0) -> void:
	var ic := TextureRect.new(); ic.texture = tex; ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = pad; ic.offset_right = -pad; ic.offset_top = pad - 2; ic.offset_bottom = -pad + 2
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; well.add_child(ic)


func _swatch_band(well: Control, cols: Array) -> void:
	var band := HBoxContainer.new(); band.add_theme_constant_override("separation", 6); band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in cols:
		var p := Panel.new(); p.custom_minimum_size = Vector2(26, 26); p.add_theme_stylebox_override("panel", box(c, Color(IVORY, 0.3), 1, 0, 13))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE; band.add_child(p)
	band.position = Vector2(108 - cols.size() * 16, 70); well.add_child(band)


func _swatches(id) -> Array:
	if G.is_skin(id):
		var c: Dictionary = G.SKINS[id]["c"]
		return [G.col(c["Coat"]), G.col(c["Trim"]), G.col(c["Trousers"])]
	var it: Dictionary = G.ITEMS[id]
	var cs: Array = it.get("sw", [it.get("t1", 0x2d3a6b), it.get("t2", it.get("t1", 0x2d3a6b))])
	var out: Array = []
	for c in cs: out.append(G.col(c))
	return out


func _tag(well: Control, text: String, col: Color, filled: bool, right := false) -> void:
	var tag := PanelContainer.new(); tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := box(col if filled else Color(col, 0.16), Color(col, 0.6), 1, 0, 10)
	ts.content_margin_left = 8; ts.content_margin_right = 8; ts.content_margin_top = 2; ts.content_margin_bottom = 2
	tag.add_theme_stylebox_override("panel", ts)
	tag.add_child(lbl(text.to_upper(), 10, NAVY if filled else col, 800, 2))
	if right:
		tag.anchor_left = 1; tag.anchor_right = 1; tag.offset_left = -8; tag.offset_right = -8; tag.offset_top = 8
		tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else: tag.position = Vector2(8, 8)
	well.add_child(tag)


func _strike(text: String) -> Label:
	var l := lbl(text, 12, Color(IVORY, 0.4), 600)
	var ln := ColorRect.new(); ln.color = Color(IVORY, 0.55); ln.anchor_right = 1; ln.anchor_top = 0.55; ln.anchor_bottom = 0.55; ln.offset_bottom = 1.5
	ln.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_child(ln)
	return l


func _card_bottom(b: Control, name_txt: String, sub_txt: String, sub_col: Color, price: int, old_price := 0, tier := -1) -> void:
	const W := 232.0
	var name_l := lbl(name_txt, 15, IVORY, 650); name_l.clip_text = true; name_l.position = Vector2(14, 184)
	name_l.custom_minimum_size = Vector2(0, 0); name_l.size = Vector2(W - 28 - (54 if tier >= 0 else 0), 22)
	if tier >= 0:
		var pp := _pips(tier + 1, sub_col); pp.position = Vector2(W - 58, 189); b.add_child(pp)
	name_l.clip_text = true; name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; b.add_child(name_l)
	var st := HBoxContainer.new(); st.position = Vector2(14, 220); st.size = Vector2(W - 28, 20); st.add_theme_constant_override("separation", 6)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rl := lbl(sub_txt.to_upper(), 10, sub_col, 700, 2); rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; rl.clip_text = true; st.add_child(rl)
	if price > 0:
		if old_price > price:
			var ol := _strike(str(old_price)); ol.size_flags_vertical = Control.SIZE_SHRINK_CENTER; st.add_child(ol)
		var cio := coin_icon(13); cio.size_flags_vertical = Control.SIZE_SHRINK_CENTER; st.add_child(cio)
		st.add_child(lbl(str(price), 15, GOLD if G.coins >= price else Color(CRIMSON, 0.95), 800))
	b.add_child(st)


func _card(id, slot: String) -> Control:
	var rk := G.rarity_key(id); var rc: Color = RAR_COL[rk]
	var accent: Color = rc if id != null else Color(IVORY, 0.5)
	var is_sel: bool = sel.get("kind", "") == "item" and sel.get("id") == id and sel.get("slot") == slot
	var worn = _worn(slot) == id
	var owned := G.is_owned(id)
	var tier := RARS.find(rk) if id != null else 0
	var b := _shell(is_sel, accent if id != null else GOLD, tier)
	var well := _well(b, accent, id != null, tier)
	if id == null:
		var x := lbl("∅", 54, Color(IVORY, 0.22), 300); x.set_anchors_preset(Control.PRESET_FULL_RECT)
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; well.add_child(x)
	else:
		var key: String = id if G.is_skin(id) else "i:" + id
		if icons and icons.tex.has(key): _thumb(well, icons.tex[key])
		else: _swatch_band(well, _swatches(id))
	if worn or (owned and id != null):
		_tag(well, G.t("equipped" if worn else "owned"), MINT if worn else Color(IVORY, 0.7), false)
	var deal: bool = id != null and not owned and G.deals().has(id)
	var rew: bool = G.is_reward(id) and not owned
	if deal: _tag(well, G.t("deal_tag"), CRIMSON.lightened(0.15), true, true)
	if rew: _tag(well, G.t("reward_tag"), GOLD, true, true)
	var nm_txt: String = G.t("none") if id == null else G.nm(G.entry(id))
	var sub := "" if id == null else G.t(rk)
	if shop_tab == "deals" and id != null: sub = G.t("s_" + slot) + " · " + G.t(rk)
	_card_bottom(b, nm_txt, sub, rc, 0 if owned or rew else G.price(id), G.base_price(id) if deal else 0, tier if id != null else -1)
	var sid = id; var sslot := slot
	b.pressed.connect(func(): _select({"kind": "item", "id": sid, "slot": sslot}))
	return b


func _set_card(st: Dictionary) -> Control:
	var id: String = st["id"]
	var is_sel: bool = sel.get("kind", "") == "set" and sel.get("id") == id
	var owned := G.set_owned(st); var worn := _set_worn(st)
	var b := _shell(is_sel, GOLD, 2)
	var well := _well(b, GOLD, true, 2)
	if icons and icons.tex.has("set:" + id): _thumb(well, icons.tex["set:" + id])
	else: _swatch_band(well, _swatches(st["of"]["skin"]))
	if worn: _tag(well, G.t("equipped"), MINT, false)
	elif owned: _tag(well, G.t("owned"), Color(IVORY, 0.7), false)
	else: _tag(well, G.t("set_tag"), GOLD, true, true)
	var full_p := 0; var have := 0
	for k in st["of"]:
		if G.is_owned(st["of"][k]): have += 1
		else: full_p += G.base_price(st["of"][k])
	_card_bottom(b, G.nm(st), "%s %d/%d" % [G.t("s_sets"), have, st["of"].size()], Color(GOLD, 0.85), 0 if owned else G.set_price(st), full_p)
	b.pressed.connect(func(): _select({"kind": "set", "id": id}))
	return b


func _chest_card(c: Dictionary) -> Control:
	var id: String = c["id"]
	var is_sel: bool = sel.get("kind", "") == "chest" and sel.get("id") == id
	var accent: Color = CHEST_COL[id]
	var b := _shell(is_sel, accent, 2 if id == "royal" else 1)
	var well := _well(b, accent, true, 3 if id == "royal" else 1)
	_thumb(well, load(c["icon"]), 14.0)
	_card_bottom(b, G.t("chest_" + id), G.t("r_legend") + " %d%%" % _odds(c).get("r_legend", 0), RAR_COL["r_legend"], int(c["price"]))
	b.pressed.connect(func(): _select({"kind": "chest", "id": id}))
	return b


func _odds(c: Dictionary) -> Dictionary:
	var tot := 0
	for r in c["w"]: tot += int(c["w"][r])
	var o := {}
	for r in c["w"]:
		if int(c["w"][r]) > 0: o[r] = int(round(100.0 * c["w"][r] / tot))
	return o


func _shop_footer() -> void:
	_shop_footer_text()
	shop_btn2.visible = sel.get("kind", "") == "look" and G.looks[int(sel["id"])] != null
	var tx := _sel_tex()
	if sel.is_empty() and G.daily_ready(): tx = null
	shop_icon.texture = tx; shop_icon_frame.visible = tx != null
	var fc: Color = game.glow_col if game.glow_col.a > 0 else GOLD
	shop_icon_frame.add_theme_stylebox_override("panel", box(Color(0.07, 0.085, 0.15), Color(fc, 0.8), 2, 0, 10))
	if btn_tw: btn_tw.kill()
	shop_btn.modulate = Color.WHITE
	if shop_btn.visible and not shop_btn.disabled:
		btn_tw = shop_btn.create_tween().set_loops()
		btn_tw.tween_property(shop_btn, "modulate", Color(1.2, 1.15, 1.05), 0.75).set_trans(Tween.TRANS_SINE)
		btn_tw.tween_property(shop_btn, "modulate", Color.WHITE, 0.75).set_trans(Tween.TRANS_SINE)


func _shop_footer_text() -> void:
	shop_btn.visible = true; shop_btn.disabled = false
	if sel.is_empty():
		shop_rar.text = G.t("s_deals").to_upper(); shop_rar.add_theme_color_override("font_color", CRIMSON.lightened(0.2))
		shop_title.text = G.t("deals_t", {"t": _hms(G.secs_to_midnight())}).split("·")[0].strip_edges()
		shop_info.text = G.t("shopHint"); shop_btn.visible = false
		if G.daily_ready():
			shop_rar.text = G.t("daily").to_upper(); shop_rar.add_theme_color_override("font_color", GOLD)
			shop_info.text = G.t("daily_d")
			shop_title.text = G.t("daily")
			shop_btn.visible = true; shop_btn.text = G.t("daily_take").to_upper()
		else:
			shop_info.text = G.t("daily_next", {"t": _hms(G.secs_to_midnight())}) + "  ·  " + G.t("shopHint")
		return
	match sel["kind"]:
		"item":
			var id = sel["id"]; var slot: String = sel["slot"]
			var rk := G.rarity_key(id)
			shop_rar.text = ("%s · %s" % [G.t("s_" + slot), G.t(rk)]).to_upper() if id != null else G.t("s_" + slot).to_upper()
			shop_rar.add_theme_color_override("font_color", RAR_COL[rk] if id != null else Color(GOLD, 0.9))
			shop_title.text = G.t("none") if id == null else G.nm(G.entry(id))
			var worn = _worn(slot) == id
			shop_info.text = G.t("tryOn") + " · " + G.t("shopHint") if not worn else G.t("shopHint")
			if worn: shop_btn.text = G.t("equipped").to_upper(); shop_btn.disabled = true
			elif G.is_owned(id): shop_btn.text = G.t("equip").to_upper()
			elif G.is_reward(id):
				shop_btn.text = G.t("reward_tag").to_upper(); shop_btn.disabled = true
				shop_info.text = G.reward_text(id) + " · " + G.t("tryOn")
			else:
				var p := G.price(id)
				shop_btn.text = "%s · %d" % [G.t("buy").to_upper(), p]
				if G.deals().has(id): shop_info.text = G.t("deals_t", {"t": _hms(G.secs_to_midnight())})
				if G.coins < p: shop_info.text = G.t("notEnough", {"n": p - G.coins})
		"set":
			var st := G.set_def(sel["id"])
			var have := 0
			for k in st["of"]: if G.is_owned(st["of"][k]): have += 1
			shop_rar.text = (G.t("s_sets") + " · " + G.t("set_tag")).to_upper(); shop_rar.add_theme_color_override("font_color", GOLD)
			shop_title.text = G.nm(st)
			shop_info.text = G.t("set_parts", {"n": st["of"].size(), "k": have}) + " · " + G.t("set_hint")
			if _set_worn(st): shop_btn.text = G.t("equipped").to_upper(); shop_btn.disabled = true
			elif G.set_owned(st): shop_btn.text = G.t("equip").to_upper()
			else:
				var p := G.set_price(st)
				shop_btn.text = "%s · %d" % [G.t("buy").to_upper(), p]
				if G.coins < p: shop_info.text = G.t("notEnough", {"n": p - G.coins})
		"chest":
			var c := G.chest_def(sel["id"])
			shop_rar.text = G.t("s_chests").to_upper(); shop_rar.add_theme_color_override("font_color", CHEST_COL[c["id"]])
			shop_title.text = G.t("chest_" + c["id"])
			var parts: Array = []
			var od := _odds(c)
			for r in ["r_common", "r_rare", "r_epic", "r_legend"]:
				if od.has(r): parts.append("%s %d%%" % [G.t(r), od[r]])
			shop_info.text = G.t("chest_" + c["id"] + "_d") + "\n" + G.t("chance") + ": " + " · ".join(parts)
			shop_btn.text = "%s · %d" % [G.t("open").to_upper(), int(c["price"])]
			if G.chest_roll(c) == null: shop_info.text = G.t("chest_empty"); shop_btn.disabled = true
			elif G.coins < int(c["price"]): shop_info.text = G.t("notEnough", {"n": int(c["price"]) - G.coins})
		"ball":
			var d := G.ball_def(sel["id"]); var p := int(d["price"]); var rk := G.rarity_of_price(p)
			shop_rar.text = (G.t("s_balls") + " · " + G.t(rk)).to_upper(); shop_rar.add_theme_color_override("font_color", RAR_COL[rk])
			shop_title.text = G.nm(d)
			shop_info.text = G.t("ball_d") + " · " + G.t("tryOn")
			if G.outfit.get("ball", "ball_snow") == d["id"]: shop_btn.text = G.t("equipped").to_upper(); shop_btn.disabled = true; shop_info.text = G.t("ball_d")
			elif G.ball_owned(d["id"]): shop_btn.text = G.t("equip").to_upper()
			else:
				shop_btn.text = "%s · %d" % [G.t("buy").to_upper(), p]
				if G.coins < p: shop_info.text = G.t("notEnough", {"n": p - G.coins})
		"look":
			var i := int(sel["id"]); var lk = G.looks[i]
			shop_rar.text = G.t("s_looks").to_upper(); shop_rar.add_theme_color_override("font_color", MINT)
			shop_title.text = G.t("look_n", {"n": i + 1})
			if lk == null:
				shop_info.text = G.t("look_empty_d"); shop_btn.text = G.t("look_save").to_upper()
			else:
				var n := 0
				for k in G.SLOTS: if lk.get(k) != null: n += 1
				shop_info.text = G.t("look_d", {"n": n + 1})
				if _look_worn(lk): shop_btn.text = G.t("equipped").to_upper(); shop_btn.disabled = true
				else: shop_btn.text = G.t("wear").to_upper()


func _sel_tex() -> Texture2D:
	if sel.is_empty() or icons == null: return null
	match sel["kind"]:
		"item":
			if sel["id"] == null: return null
			return icons.tex.get(sel["id"] if G.is_skin(sel["id"]) else "i:" + sel["id"])
		"set": return icons.tex.get("set:" + sel["id"])
		"ball": return _ball_tex(G.ball_def(sel["id"]))
		"look":
			var lk = G.looks[int(sel["id"])]
			return icons.tex.get(lk.get("skin", "classic")) if lk != null else null
	return null


func _deny() -> void:
	game.sfx.play("deny"); _flash(shop_foot, CRIMSON)


func _shop_action() -> void:
	if sel.is_empty():
		if G.daily_ready():
			G.daily_day = G.today(); G.save_game()
			_gifts([G.gift_roll(true)], G.t("daily"))
		return
	match sel["kind"]:
		"item":
			var id = sel["id"]; var slot: String = sel["slot"]
			if not G.is_owned(id):
				if G.is_reward(id): _deny(); return
				var p := G.price(id)
				if G.coins < p: _deny(); return
				_confirm(_sel_tex(), G.nm(G.entry(id)), p, func(): _buy([id], p, {slot: id}))
				return
			game.sfx.play("click"); _equip({slot: id})
		"set":
			var st := G.set_def(sel["id"])
			if not G.set_owned(st):
				var p := G.set_price(st)
				if G.coins < p: _deny(); return
				var ids: Array = st["of"].values().filter(func(x): return not G.is_owned(x))
				_confirm(_sel_tex(), G.nm(st), p, func(): _buy(ids, p, st["of"]))
				return
			game.sfx.play("click"); _equip(st["of"])
			if game.preview: game.preview.play_gesture("victory", 2.0)
		"ball":
			var d := G.ball_def(sel["id"]); var id: String = d["id"]
			if not G.ball_owned(id):
				var p := int(d["price"])
				if G.coins < p: _deny(); return
				_confirm(_ball_tex(d), G.nm(d), p, func(): _buy([id], p, {"ball": id}))
				return
			game.sfx.play("click"); _equip({"ball": id})
		"look":
			var i := int(sel["id"]); var lk = G.looks[i]
			if lk == null: _save_look(i); return
			var of := {}
			for k in ["skin", "ball"] + G.SLOTS: of[k] = lk.get(k)
			if of["skin"] == null: of["skin"] = "classic"
			game.sfx.play("click"); _equip(of)
			if game.preview: game.preview.play_gesture("victory", 2.0)
		"chest":
			var c := G.chest_def(sel["id"])
			if G.coins < int(c["price"]): _deny(); return
			_confirm(load(c["icon"]), G.t("chest_" + c["id"]), int(c["price"]), func(): _open_chest(c))


func _equip(of: Dictionary) -> void:
	for k in of:
		if of[k] == null: G.outfit.erase(k)
		else: G.outfit[k] = of[k]
	G.save_game()
	game.rebuild_preview(); _shop_refresh()


func _buy(ids: Array, p: int, of: Dictionary) -> void:
	for id in ids:
		if not G.owned.has(id): G.owned.append(id)
	_coin_fly(shop_pill, shop_btn, 10)
	G.add_coins(-p)
	game.sfx.play("buy")
	_equip(of)
	_flash(shop_foot, GOLD)
	_float_text(G.t("bought"), shop_btn)
	if game.preview: game.preview.play_gesture("victory", 2.4)


# ---------------------------------------------------------------- shop effects
func _bez(a: Vector2, m: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(m, t).lerp(m.lerp(b, t), t)


func _coin_fly(from: Control, to: Control, n := 10) -> void:
	## a little stream of mouse coins along curved paths from one control to another
	var a := from.get_global_rect().get_center(); var b := to.get_global_rect().get_center()
	for i in n:
		var c := coin_icon(14.0); toast_root.add_child(c)
		c.size = c.custom_minimum_size; c.pivot_offset = c.size * 0.5
		var a2 := a + Vector2(randf_range(-16, 16), randf_range(-10, 10))
		var mid := (a + b) * 0.5 + Vector2(randf_range(-90, 90), randf_range(-170, -70))
		c.position = a2 - c.size * 0.5; c.modulate.a = 0.0
		var d := 0.55 + randf() * 0.3
		var tw := c.create_tween()
		tw.tween_interval(i * 0.045)
		tw.tween_property(c, "modulate:a", 1.0, 0.05)
		tw.tween_method(func(t: float): c.position = _bez(a2, mid, b, t) - c.size * 0.5; c.rotation = t * 5.0; c.scale = Vector2.ONE * (1.0 - 0.4 * t), 0.0, 1.0, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func(): if i % 2 == 0: game.sfx.play("coin", 0.5))
		tw.tween_callback(c.queue_free)


func _flash(target: Control, col := Color(1, 1, 1)) -> void:
	var f := Panel.new(); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_stylebox_override("panel", box(Color(col, 0.35), col, 2, 0, 8)); target.add_child(f)
	var tw := f.create_tween(); tw.tween_property(f, "modulate:a", 0.0, 0.55).set_ease(Tween.EASE_OUT); tw.tween_callback(f.queue_free)


func _float_text(t: String, near: Control) -> void:
	var l := lbl(t.to_upper(), 22, GOLD, 850, 2); l.add_theme_constant_override("outline_size", 8); l.add_theme_color_override("font_outline_color", Color(NAVY, 0.8))
	toast_root.add_child(l); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size = Vector2(400, 30)
	var r := near.get_global_rect(); l.position = Vector2(r.get_center().x - 200, r.position.y - 40)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 56, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.chain().tween_callback(l.queue_free)


func _modal() -> Array:
	## dimmed overlay with a centred card; returns [root, content vbox, panel]
	var r := Control.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_STOP
	toast_root.add_child(r)
	var dim := ColorRect.new(); dim.color = Color(0.01, 0.015, 0.04, 0.74); dim.set_anchors_preset(Control.PRESET_FULL_RECT); r.add_child(dim)
	var p := PanelContainer.new()
	var st := box(Color(0.055, 0.065, 0.12, 0.98), Color(GOLD, 0.45), 1, 0, 14)
	st.content_margin_left = 34; st.content_margin_right = 34; st.content_margin_top = 26; st.content_margin_bottom = 28
	st.shadow_color = Color(0, 0, 0, 0.55); st.shadow_size = 30
	p.add_theme_stylebox_override("panel", st)
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.5; p.anchor_bottom = 0.5
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	r.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v)
	r.modulate.a = 0.0
	p.resized.connect(func(): p.pivot_offset = p.size * 0.5)
	p.scale = Vector2(0.92, 0.92)
	var tw := r.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "modulate:a", 1.0, 0.18); tw.tween_property(p, "scale", Vector2.ONE, 0.3)
	game.sfx.play("open")
	if modal and is_instance_valid(modal): modal.queue_free()
	modal = r
	return [r, v, p]


func _close_modal() -> void:
	if modal == null or not is_instance_valid(modal): return
	var r := modal; modal = null
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.sfx.play("close")
	var tw := r.create_tween(); tw.tween_property(r, "modulate:a", 0.0, 0.16); tw.tween_callback(r.queue_free)


func _confirm(tex: Texture2D, title: String, price: int, on_yes: Callable) -> void:
	var m := _modal(); var v: VBoxContainer = m[1]
	v.custom_minimum_size = Vector2(420, 0)
	var ey := tr_lbl("confirm", 12, GOLD, 700, 3, true); ey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(ey)
	if tex:
		var t := TextureRect.new(); t.texture = tex; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(420, 200); v.add_child(t)
	var nl := lbl(title, 26, IVORY, 800); nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nl.custom_minimum_size = Vector2(420, 0); v.add_child(nl)
	var pr := HBoxContainer.new(); pr.alignment = BoxContainer.ALIGNMENT_CENTER; pr.add_theme_constant_override("separation", 10)
	var ci := coin_icon(20); ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER; pr.add_child(ci)
	pr.add_child(lbl(str(price), 30, GOLD, 850)); v.add_child(pr)
	var after := lbl("%d  →  %d" % [G.coins, G.coins - price], 13, DIM, 600); after.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(after)
	v.add_child(_spacer(6))
	var bh := HBoxContainer.new(); bh.alignment = BoxContainer.ALIGNMENT_CENTER; bh.add_theme_constant_override("separation", 12)
	bh.add_child(plain_btn("cancel", func(): _close_modal()))
	var yes := plain_btn("buy", func(): _close_modal(); on_yes.call(), true); bh.add_child(yes)
	v.add_child(bh)


var _rays: ImageTexture
func _rays_tex() -> ImageTexture:
	if _rays: return _rays
	const N := 256
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := Vector2(x - N * 0.5, y - N * 0.5)
			var r := d.length() / (N * 0.5)
			var a := atan2(d.y, d.x)
			var ray := pow(maxf(0.0, cos(a * 9.0)), 6.0)
			var v := (ray * 0.7 + 0.45 * exp(-r * r * 9.0)) * clampf(1.0 - r, 0, 1)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(v, 0, 1)))
	_rays = ImageTexture.create_from_image(img)
	return _rays


func _open_chest(c: Dictionary) -> void:
	var id = G.chest_roll(c)
	if id == null: game.sfx.play("deny"); _shop_refresh(); return
	G.owned.append(id); G.save_game()
	_coin_fly(shop_pill, shop_btn, 10); G.add_coins(-int(c["price"]))
	var slot := G.slot_of(id); var rk := G.rarity_key(id); var rc: Color = RAR_COL[rk]
	var m := _modal(); var root: Control = m[0]; var v: VBoxContainer = m[1]; var p: PanelContainer = m[2]
	p.self_modulate.a = 0.0
	v.custom_minimum_size = Vector2(440, 0)
	var ey := tr_lbl("chest_got", 12, GOLD, 700, 3, true); ey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ey.modulate.a = 0.0; v.add_child(ey)
	var stage := Control.new(); stage.custom_minimum_size = Vector2(440, 280); v.add_child(stage)
	var rays := TextureRect.new(); rays.texture = _rays_tex(); rays.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rays.size = Vector2(460, 460); rays.position = Vector2(-10, -90); rays.pivot_offset = rays.size * 0.5; rays.modulate = Color(rc, 0.0)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE; stage.add_child(rays)
	var chest := TextureRect.new(); chest.texture = load(c["icon"]); chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; chest.size = Vector2(260, 260); chest.position = Vector2(90, 10)
	chest.pivot_offset = Vector2(130, 200); chest.mouse_filter = Control.MOUSE_FILTER_IGNORE; stage.add_child(chest)
	var item := TextureRect.new(); item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var key: String = id if G.is_skin(id) else "i:" + id
	item.texture = icons.tex.get(key) if icons else null
	if item.texture == null: item.texture = load(String(c["icon"]).replace(".png", "_open.png"))
	item.size = Vector2(340, 255); item.position = Vector2(50, 12); item.pivot_offset = item.size * 0.5; item.scale = Vector2.ZERO
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE; stage.add_child(item)
	var reveal := VBoxContainer.new(); reveal.add_theme_constant_override("separation", 6); reveal.modulate.a = 0.0; v.add_child(reveal)
	var rl := lbl((G.t("s_" + slot) + " · " + G.t(rk)).to_upper(), 12, rc, 800, 3); rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; reveal.add_child(rl)
	var nl := lbl(G.nm(G.entry(id)), 30, IVORY, 850); nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; reveal.add_child(nl)
	reveal.add_child(_spacer(8))
	var bh := HBoxContainer.new(); bh.alignment = BoxContainer.ALIGNMENT_CENTER; bh.add_theme_constant_override("separation", 12); reveal.add_child(bh)
	bh.add_child(plain_btn("take", func(): _close_modal(); _shop_refresh()))
	var wear_cb := func():
		_close_modal(); _equip({slot: id})
		if game.preview: game.preview.play_gesture("victory", 2.4)
	bh.add_child(plain_btn("wear", wear_cb, true))
	for b in bh.get_children(): (b as Button).disabled = true
	var fl := ColorRect.new(); fl.color = Color(1, 0.97, 0.88, 0.0); fl.set_anchors_preset(Control.PRESET_FULL_RECT); fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fl)
	# the show: pop in, shake three times, flash, lid open, the thing rises out on a burst of rays
	chest.scale = Vector2(0.5, 0.5)
	var tw := chest.create_tween()
	tw.tween_property(chest, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): game.sfx.play("chest_shake"))
	for k in 6:
		tw.tween_property(chest, "rotation", (0.09 + k * 0.012) * (1 if k % 2 == 0 else -1), 0.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(chest, "rotation", 0.0, 0.08)
	tw.tween_property(chest, "scale", Vector2(1.08, 0.9), 0.12)
	tw.tween_callback(func(): game.sfx.play("chest_open"))
	tw.tween_property(fl, "color:a", 0.85, 0.07)
	tw.tween_callback(func(): chest.texture = load(String(c["icon"]).replace(".png", "_open.png")); chest.scale = Vector2(1.15, 1.15))
	tw.tween_property(fl, "color:a", 0.0, 0.5)
	tw.parallel().tween_property(chest, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(rays, "modulate:a", 0.75, 0.4)
	tw.tween_interval(0.25)
	tw.tween_property(chest, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(chest, "position:y", 60.0, 0.3)
	tw.parallel().tween_property(item, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "self_modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(ey, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(reveal, "modulate:a", 1.0, 0.45)
	tw.tween_callback(func():
		for b in bh.get_children(): (b as Button).disabled = false
		if game.preview: game.preview.play_gesture("victory", 2.0)
		game.sfx.play("ach"))
	var rt := rays.create_tween().set_loops()
	rt.tween_property(rays, "rotation", TAU, 14.0).from(0.0)


# ================================================================ gifts (after a win, and the daily gift)
const GIFT_COLS := [Color(0.78, 0.12, 0.16), Color(0.12, 0.45, 0.25), Color(0.16, 0.32, 0.72), Color(0.55, 0.2, 0.6)]


func _gift_box(col: Color) -> Control:
	## a wrapped present drawn from panels: box, ribbons, a lid and a bow. Children: body, lid
	var root := Control.new(); root.custom_minimum_size = Vector2(170, 190); root.mouse_filter = Control.MOUSE_FILTER_STOP
	var body := Panel.new(); body.name = "body"; body.position = Vector2(25, 80); body.size = Vector2(120, 100)
	body.add_theme_stylebox_override("panel", box(col, col.darkened(0.35), 2, 0, 6)); root.add_child(body)
	var rv := ColorRect.new(); rv.color = GOLD; rv.position = Vector2(50, 0); rv.size = Vector2(20, 100); body.add_child(rv)
	var lid := Control.new(); lid.name = "lid"; lid.position = Vector2(15, 52); lid.size = Vector2(140, 34); root.add_child(lid)
	lid.pivot_offset = Vector2(70, 34)
	var lp := Panel.new(); lp.size = Vector2(140, 34); lp.add_theme_stylebox_override("panel", box(col.lightened(0.08), col.darkened(0.35), 2, 0, 6)); lid.add_child(lp)
	var rl := ColorRect.new(); rl.color = GOLD; rl.position = Vector2(60, 0); rl.size = Vector2(20, 34); lid.add_child(rl)
	for sx in [-1.0, 1.0]:                                                 # bow loops
		var bw := Panel.new(); bw.size = Vector2(44, 28); bw.position = Vector2(70 - 22 + sx * 22, -22); bw.pivot_offset = Vector2(22, 14)
		bw.rotation = 0.35 * sx; bw.add_theme_stylebox_override("panel", box(GOLD, GOLD.darkened(0.3), 2, 0, 14)); lid.add_child(bw)
	var knot := Panel.new(); knot.size = Vector2(20, 20); knot.position = Vector2(60, -16)
	knot.add_theme_stylebox_override("panel", box(GOLD.lightened(0.2), GOLD.darkened(0.3), 2, 0, 10)); lid.add_child(knot)
	return root


func _gifts(list: Array, title: String) -> void:
	## a row of presents; each opens with a shake, the lid pops off and coins or a new thing come tumbling down
	var m := _modal(); var v: VBoxContainer = m[1]
	v.custom_minimum_size = Vector2(maxf(420.0, 250.0 * list.size() + 40.0), 0)
	var ey := lbl(title.to_upper(), 13, GOLD, 800, 4); ey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(ey)
	var hint := tr_lbl("gifts_d", 14, DIM, 500); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(hint)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 30); v.add_child(row)
	var left := [list.size()]
	var take := plain_btn("take_all", func(): _close_modal(); if shop.visible: _shop_refresh(), true)
	take.disabled = true
	for i in list.size():
		var g: Dictionary = list[i]
		var cell := Control.new(); cell.custom_minimum_size = Vector2(220, 330); row.add_child(cell)
		var rays := TextureRect.new(); rays.texture = _rays_tex(); rays.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rays.size = Vector2(300, 300); rays.position = Vector2(-40, -20); rays.pivot_offset = rays.size * 0.5
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE; rays.modulate.a = 0.0; cell.add_child(rays)
		var gb := _gift_box(GIFT_COLS[(i + randi()) % GIFT_COLS.size()]); gb.position = Vector2(25, 60); gb.pivot_offset = Vector2(85, 180); cell.add_child(gb)
		var cap := lbl("", 15, IVORY, 800); cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cap.position = Vector2(0, 262); cap.size = Vector2(220, 24)
		cap.modulate.a = 0.0; cell.add_child(cap)
		var sub := lbl("", 11, GOLD, 700, 2); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sub.position = Vector2(0, 290); sub.size = Vector2(220, 20)
		sub.modulate.a = 0.0; cell.add_child(sub)
		# idle wobble until clicked
		var idle := gb.create_tween().set_loops()
		idle.tween_property(gb, "rotation", 0.05, 0.5 + i * 0.1).set_trans(Tween.TRANS_SINE); idle.tween_property(gb, "rotation", -0.05, 0.5 + i * 0.1).set_trans(Tween.TRANS_SINE)
		var opened := [false]
		gb.gui_input.connect(func(ev):
			if opened[0] or not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT): return
			opened[0] = true; idle.kill()
			G.take_gift(g)
			_open_gift(cell, gb, rays, cap, sub, g)
			left[0] -= 1
			if left[0] <= 0: get_tree().create_timer(1.6).timeout.connect(func(): if is_instance_valid(take): take.disabled = false))
	v.add_child(_spacer(4))
	var bh := HBoxContainer.new(); bh.alignment = BoxContainer.ALIGNMENT_CENTER; bh.add_child(take); v.add_child(bh)


func _open_gift(cell: Control, gb: Control, rays: TextureRect, cap: Label, sub: Label, g: Dictionary) -> void:
	var lid: Control = gb.get_node("lid")
	game.sfx.play("chest_shake")
	var tw := gb.create_tween()
	for k in 5:
		tw.tween_property(gb, "rotation", (0.12 + k * 0.02) * (1 if k % 2 == 0 else -1), 0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(gb, "rotation", 0.0, 0.06)
	tw.tween_property(gb, "scale", Vector2(1.1, 0.88), 0.1)
	tw.tween_callback(func(): game.sfx.play("chest_open"))
	tw.tween_property(gb, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lid, "position", lid.position + Vector2(randf_range(-60, 60), -150), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lid, "rotation", randf_range(-1.2, 1.2), 0.5)
	tw.parallel().tween_property(lid, "modulate:a", 0.0, 0.5)
	var rc := GOLD
	if g.has("id"): rc = RAR_COL[G.rarity_key(g["id"])]
	tw.parallel().tween_property(rays, "modulate", Color(rc, 0.7), 0.4)
	tw.tween_callback(func():
		var rt := rays.create_tween().set_loops(); rt.tween_property(rays, "rotation", TAU, 12.0).from(0.0)
		if g.has("id"): _gift_item(cell, g["id"], cap, sub)
		else: _gift_coins(cell, int(g["coins"]), cap, sub))


func _gift_coins(cell: Control, n: int, cap: Label, sub: Label) -> void:
	## coins burst out of the box and rain down, bouncing into a little pile
	for k in mini(18, 6 + n / 5):
		var c := coin_icon(22.0); cell.add_child(c); c.size = c.custom_minimum_size; c.pivot_offset = c.size * 0.5
		var start := Vector2(110, 150) - c.size * 0.5
		var top := start + Vector2(randf_range(-80, 80), randf_range(-170, -110))
		var land := Vector2(110 + randf_range(-70, 70), 236 + randf_range(-6, 6)) - c.size * 0.5
		c.position = start
		var tw := c.create_tween()
		tw.tween_interval(k * 0.035)
		tw.tween_property(c, "position", top, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(c, "rotation", randf_range(-6, 6), 0.9)
		tw.tween_property(c, "position", land, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		if k % 3 == 0: tw.tween_callback(func(): game.sfx.play("coin", 0.5))
	cap.text = "+" + G.t("gift_coins", {"n": n}); sub.text = G.t("earned").to_upper()
	var t2 := cap.create_tween(); t2.tween_interval(0.6); t2.tween_property(cap, "modulate:a", 1.0, 0.3); t2.parallel().tween_property(sub, "modulate:a", 1.0, 0.3)


func _gift_item(cell: Control, id, cap: Label, sub: Label) -> void:
	## the new thing jumps out of the box, falls back down and lands with a bounce
	var it := TextureRect.new(); it.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; it.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var key: String = id if G.is_skin(id) else "i:" + id
	it.texture = icons.tex.get(key) if icons else null
	it.size = Vector2(200, 150); it.pivot_offset = it.size * 0.5; it.position = Vector2(10, 90); it.scale = Vector2(0.2, 0.2)
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE; cell.add_child(it)
	var tw := it.create_tween()
	tw.tween_property(it, "position:y", -40.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(it, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(it, "rotation", TAU, 0.4)
	tw.tween_property(it, "position:y", 96.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): game.sfx.play("ach"))
	for k in 14:                                                            # confetti in the rarity colour
		var cf := ColorRect.new(); cf.size = Vector2(8, 12); cf.color = RAR_COL[G.rarity_key(id)].lerp(Color.WHITE, randf() * 0.5)
		cf.position = Vector2(110, 120); cf.mouse_filter = Control.MOUSE_FILTER_IGNORE; cell.add_child(cf); cf.modulate.a = 0.0
		var ct := cf.create_tween(); ct.tween_interval(0.35)
		ct.tween_property(cf, "modulate:a", 1.0, 0.05)
		ct.tween_property(cf, "position", Vector2(110 + randf_range(-110, 110), randf_range(-60, 20)), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ct.parallel().tween_property(cf, "rotation", randf_range(-8, 8), 1.4)
		ct.tween_property(cf, "position:y", 300.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ct.parallel().tween_property(cf, "modulate:a", 0.0, 0.9)
		ct.tween_callback(cf.queue_free)
	cap.text = G.nm(G.entry(id)); sub.text = (G.t("gift_new") + " · " + G.t(G.rarity_key(id))).to_upper(); sub.add_theme_color_override("font_color", RAR_COL[G.rarity_key(id)])
	var t2 := cap.create_tween(); t2.tween_interval(0.9); t2.tween_property(cap, "modulate:a", 1.0, 0.3); t2.parallel().tween_property(sub, "modulate:a", 1.0, 0.3)


# ================================================================ achievements
func _ach_icon(id: String, sz: float, locked: bool) -> Control:
	var d := G.ach_def(id)
	var fr := PanelContainer.new(); fr.custom_minimum_size = Vector2(sz, sz)
	var st := box(Color(0, 0, 0, 0.3), Color(GOLD, 0.0 if locked else 0.6), 0 if locked else 2, 0, 6)
	fr.add_theme_stylebox_override("panel", st); fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new(); t.texture = load(d["icon"]); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(sz, sz); t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if locked:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item; void fragment(){ vec4 c = texture(TEXTURE, UV); float g = dot(c.rgb, vec3(0.3, 0.55, 0.15)); COLOR = vec4(vec3(g * 0.45 + 0.04), c.a); }"
		var m := ShaderMaterial.new(); m.shader = sh; t.material = m
	fr.add_child(t)
	return fr


func _bar(w: float, frac: float, h := 6.0, col := GOLD) -> Control:
	var bg := Panel.new(); bg.custom_minimum_size = Vector2(w, h); bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bg.add_theme_stylebox_override("panel", box(Color(1, 1, 1, 0.1), Color(0, 0, 0, 0), 0, 0, int(h / 2)))
	var fg := Panel.new(); fg.size = Vector2(maxf(h, w * clampf(frac, 0, 1)) if frac > 0 else 0.0, h)
	fg.add_theme_stylebox_override("panel", box(col, Color(0, 0, 0, 0), 0, 0, int(h / 2)))
	bg.add_child(fg)
	return bg


func show_achievements() -> void:
	for c in ach_body.get_children(): c.queue_free()
	var got := 0
	for d in G.ACH: if G.ach.has(d["id"]): got += 1
	var tot := card("ach_total", "achievements")
	var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 18)
	th.add_child(lbl("%d / %d" % [got, G.ACH.size()], 30, IVORY, 850))
	var tb := _bar(380, float(got) / maxf(1, G.ACH.size()), 8); th.add_child(tb)
	th.add_child(lbl("%d%%" % int(round(100.0 * got / maxf(1, G.ACH.size()))), 15, GOLD, 750))
	for k in th.get_children(): (k as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tot[1].add_child(th); ach_body.add_child(tot[0])
	for d in G.ACH:
		var id: String = d["id"]; var done := G.ach.has(id)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", box(Color(1, 1, 1, 0.045 if done else 0.025), Color(GOLD, 0.35) if done else Color(IVORY, 0.1), 1, 14, 10))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); row.add_child(h)
		h.add_child(_ach_icon(id, 96, not done))
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.custom_minimum_size = Vector2(440, 0); v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(lbl(G.t("ach_" + id), 22, IVORY if done else Color(IVORY, 0.7), 800))
		v.add_child(lbl(G.t("ach_" + id + "_d"), 15, DIM, 400))
		var goal: int = d["goal"]; var pr: int = goal if done else int(G.ach_prog.get(id, 0))
		if goal > 1 and not done:
			var bar := HBoxContainer.new(); bar.add_theme_constant_override("separation", 10)
			bar.add_child(_bar(240, float(pr) / goal)); bar.add_child(lbl("%d / %d" % [pr, goal], 13, Color(IVORY, 0.6), 700)); v.add_child(bar)
		var stt := lbl((G.t("ach_done") + " · " + Time.get_date_string_from_unix_time(G.ach[id])) if done else G.t("ach_locked"), 12,
			MINT if done else Color(IVORY, 0.4), 700, 2, true)
		v.add_child(stt)
		h.add_child(v)
		ach_body.add_child(row)
	_show(ach_ui)


func _next_ach() -> void:
	if ach_queue.is_empty(): ach_busy = false; return
	ach_busy = true
	var id: String = ach_queue.pop_front()
	game.sfx.play("ach")
	# Steam-style toast: slides up in the bottom-right corner, waits, slides back down
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.09, 0.13, 0.2, 0.97); st.border_color = Color(0.4, 0.55, 0.75, 0.45)
	st.set_border_width_all(1); st.border_width_top = 2; st.border_color = Color(GOLD, 0.8); st.set_corner_radius_all(3)
	st.set_content_margin_all(12); st.shadow_color = Color(0, 0, 0, 0.5); st.shadow_size = 12
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(380, 0)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); p.add_child(h)
	h.add_child(_ach_icon(id, 72, false))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 2); v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(lbl(G.t("ach_got").to_upper(), 11, Color(0.6, 0.78, 1.0), 700, 2))
	v.add_child(lbl(G.t("ach_" + id), 18, IVORY, 800))
	v.add_child(lbl(G.t("ach_" + id + "_d"), 13, Color(IVORY, 0.6), 400))
	h.add_child(v)
	toast_root.add_child(p)
	p.anchor_left = 1; p.anchor_right = 1; p.anchor_top = 1; p.anchor_bottom = 1
	p.offset_left = -404; p.offset_right = -24; p.offset_top = 10; p.offset_bottom = 110
	var tw := create_tween()
	tw.tween_property(p, "offset_top", -124.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "offset_bottom", -24.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(5.0)
	tw.tween_property(p, "offset_top", 10.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(p, "offset_bottom", 110.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): p.queue_free(); _next_ach())


# ================================================================ HUD
func _build_hud() -> Control:
	var h := full()
	# score plate, top centre
	var plate := PanelContainer.new(); plate.anchor_left = 0.5; plate.anchor_right = 0.5; plate.offset_left = -250; plate.offset_right = 250; plate.offset_top = 18
	var ps := box(Color(NAVY, 0.72), Color(GOLD, 0.35), 1, 0, 2); ps.content_margin_left = 22; ps.content_margin_right = 22; ps.content_margin_top = 6; ps.content_margin_bottom = 8
	plate.add_theme_stylebox_override("panel", ps)
	var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 4); plate.add_child(pv)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 0); pv.add_child(row)
	var la := tr_lbl("teamA", 11, Color(TEAM_COL[0], 0.85), 700, 2, true); la.size_flags_horizontal = Control.SIZE_EXPAND_FILL; la.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sc_a = lbl("0", 34, IVORY, 850); sc_a.custom_minimum_size = Vector2(60, 0); sc_a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_lbl = lbl("3:00", 20, GOLD, 700, 1); timer_lbl.custom_minimum_size = Vector2(110, 0); timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sc_b = lbl("0", 34, IVORY, 850); sc_b.custom_minimum_size = Vector2(60, 0)
	var lb := tr_lbl("teamB", 11, Color(TEAM_COL[1], 0.85), 700, 2, true); lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c in [la, sc_a, timer_lbl, sc_b, lb]: row.add_child(c)
	var bars := HBoxContainer.new(); bars.add_theme_constant_override("separation", 6); pv.add_child(bars)
	for i in 2:
		var bg := ColorRect.new(); bg.color = Color(IVORY, 0.1); bg.custom_minimum_size = Vector2(0, 3); bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var fg := ColorRect.new(); fg.color = TEAM_COL[i]; fg.anchor_bottom = 1
		if i == 0: fg.anchor_left = 1; fg.anchor_right = 1
		bg.add_child(fg); bars.add_child(bg)
		if i == 0: bar_a = fg
		else: bar_b = fg
	h.add_child(plate); score_plate = plate
	_build_story_hud(h)
	bliz_lbl = tr_lbl("blizzard", 12, Color(0.7, 0.85, 1), 700, 3, true); bliz_lbl.anchor_left = 0.5; bliz_lbl.anchor_right = 0.5
	bliz_lbl.offset_left = -300; bliz_lbl.offset_right = 300; bliz_lbl.offset_top = 96; bliz_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(bliz_lbl)
	# ammo + breath, bottom left
	var blp := PanelContainer.new(); blp.anchor_top = 1; blp.anchor_bottom = 1; blp.offset_left = 36; blp.offset_top = -40; blp.offset_bottom = -40; blp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var bps := box(Color(NAVY, 0.62), Color(GOLD, 0.25), 1, 0, 2); bps.content_margin_left = 14; bps.content_margin_right = 14; bps.content_margin_top = 10; bps.content_margin_bottom = 12
	blp.add_theme_stylebox_override("panel", bps)
	var bl := VBoxContainer.new(); bl.add_theme_constant_override("separation", 8); blp.add_child(bl)
	bl.add_child(tr_lbl("ammo", 11, Color(IVORY, 0.6), 700, 3, true))
	var pips := HBoxContainer.new(); pips.add_theme_constant_override("separation", 7)
	for i in Unit.MAX_SNOW:
		var p := Panel.new(); p.custom_minimum_size = Vector2(18, 18)
		pips.add_child(p); snow_pips.append(p)
	bl.add_child(pips)
	stam_box = VBoxContainer.new(); stam_box.add_theme_constant_override("separation", 5)
	stam_box.add_child(tr_lbl("stamina", 10, Color(IVORY, 0.5), 700, 3, true))
	var sb := ColorRect.new(); sb.color = Color(IVORY, 0.12); sb.custom_minimum_size = Vector2(194, 3)
	stam_bar = ColorRect.new(); stam_bar.color = IVORY; stam_bar.anchor_bottom = 1; sb.add_child(stam_bar)
	stam_box.add_child(sb); bl.add_child(stam_box)
	h.add_child(blp); ammo_box = blp
	cross = Crosshair.new(); cross.anchor_left = 0.5; cross.anchor_right = 0.5; cross.anchor_top = 0.5; cross.anchor_bottom = 0.5
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(cross)
	action_lbl = lbl("", 11, Color(IVORY, 0.8), 700, 3); action_lbl.anchor_left = 0.5; action_lbl.anchor_right = 0.5; action_lbl.anchor_top = 0.5; action_lbl.anchor_bottom = 0.5
	action_lbl.offset_left = -200; action_lbl.offset_right = 200; action_lbl.offset_top = 46; action_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(action_lbl)
	hint_lbl = _center_lbl(h, 17, IVORY, 500, -110)
	toast_lbl = _center_lbl(h, 15, Color(1, 0.75, 0.7), 650, -150)
	big_lbl = lbl("", 72, IVORY, 900, -1); big_lbl.anchor_left = 0.5; big_lbl.anchor_right = 0.5; big_lbl.anchor_top = 0.32; big_lbl.anchor_bottom = 0.32
	big_lbl.offset_left = -700; big_lbl.offset_right = 700; big_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_lbl.add_theme_constant_override("outline_size", 10); big_lbl.add_theme_color_override("font_outline_color", Color(NAVY, 0.6))
	h.add_child(big_lbl)
	pop_lbl = lbl("", 22, GOLD, 800, 2); pop_lbl.anchor_left = 0.5; pop_lbl.anchor_right = 0.5; pop_lbl.anchor_top = 0.5; pop_lbl.anchor_bottom = 0.5
	pop_lbl.offset_left = -400; pop_lbl.offset_right = 400; pop_lbl.offset_top = -90; pop_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pop_lbl.add_theme_constant_override("outline_size", 6); pop_lbl.add_theme_color_override("font_outline_color", Color(NAVY, 0.7))
	h.add_child(pop_lbl)
	feed_box = VBoxContainer.new(); feed_box.anchor_left = 1; feed_box.anchor_right = 1; feed_box.offset_left = -420; feed_box.offset_right = -36; feed_box.offset_top = 26
	feed_box.add_theme_constant_override("separation", 4); h.add_child(feed_box)
	# frozen overlay
	frozen_box = full()
	var fr := ColorRect.new(); fr.color = Color(0.55, 0.78, 1.0, 0.16); fr.set_anchors_preset(Control.PRESET_FULL_RECT); fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frozen_box.add_child(fr)
	frozen_lbl = lbl("", 46, Color(0.85, 0.95, 1), 900, 1); frozen_lbl.anchor_left = 0.5; frozen_lbl.anchor_right = 0.5; frozen_lbl.anchor_top = 0.4; frozen_lbl.anchor_bottom = 0.4
	frozen_lbl.offset_left = -600; frozen_lbl.offset_right = 600; frozen_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frozen_lbl.add_theme_constant_override("outline_size", 10); frozen_lbl.add_theme_color_override("font_outline_color", Color(NAVY, 0.75))
	frozen_box.add_child(frozen_lbl)
	frozen_sub = lbl("", 17, IVORY, 500); frozen_sub.anchor_left = 0.5; frozen_sub.anchor_right = 0.5; frozen_sub.anchor_top = 0.4; frozen_sub.anchor_bottom = 0.4
	frozen_sub.offset_left = -600; frozen_sub.offset_right = 600; frozen_sub.offset_top = 64; frozen_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frozen_sub.add_theme_constant_override("outline_size", 6); frozen_sub.add_theme_color_override("font_outline_color", Color(NAVY, 0.75))
	frozen_box.add_child(frozen_sub)
	frost_rect = ColorRect.new(); frost_rect.set_anchors_preset(Control.PRESET_FULL_RECT); frost_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new(); fm.shader = preload("res://shaders/frost_screen.gdshader"); frost_rect.material = fm; frost_rect.visible = false
	h.add_child(frost_rect)
	h.add_child(frozen_box)
	return h


func _center_lbl(parent: Control, size: int, col: Color, w: int, off: float) -> Label:
	var l := lbl("", size, col, w); l.anchor_left = 0.5; l.anchor_right = 0.5; l.anchor_top = 1; l.anchor_bottom = 1
	l.offset_left = -600; l.offset_right = 600; l.offset_top = off; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(NAVY, 0.65))
	parent.add_child(l)
	return l


func update_hud(dt: float) -> void:
	if game.player == null or game.S.is_empty(): return
	var S: Dictionary = game.S
	var p: Unit = game.player
	sc_a.text = str(S["score"][0]); sc_b.text = str(S["score"][1])
	var t := int(ceil(S["time"])); timer_lbl.text = "%d:%02d" % [t / 60, t % 60]
	timer_lbl.add_theme_color_override("font_color", CRIMSON if t <= 20 else GOLD)
	bar_a.anchor_left = 1.0 - minf(1.0, S["score"][0] / float(game.SCORE_LIMIT))
	bar_b.anchor_right = minf(1.0, S["score"][1] / float(game.SCORE_LIMIT))
	bliz_lbl.visible = S["blizzard"] > 0
	for i in snow_pips.size():
		(snow_pips[i] as Panel).visible = i < p.snow_max
		var full_pip: bool = i < p.snow
		var s := box(Color(0.95, 0.97, 1.0) if full_pip else Color(1, 1, 1, 0.04), Color(IVORY, 0.9 if full_pip else 0.3), 1, 0, 9)
		(snow_pips[i] as Panel).add_theme_stylebox_override("panel", s)
	stam_box.modulate.a = lerpf(stam_box.modulate.a, 1.0 if p.stamina < 0.99 else 0.0, dt * 5)
	stam_bar.anchor_right = p.stamina
	stam_bar.color = CRIMSON if p.winded else IVORY
	cross.charge = p.charge if p.charging else 0.0
	cross.enemy = game.aim_on_enemy
	cross.build = p.building.progress if p.building else -1.0
	cross.scoop = p.scoop_t / (Unit.SCOOP_PILE if game.near_pile(p.position) else Unit.SCOOP_GROUND) if p.scooping and p.scoop_t > 0 else -1.0
	cross.queue_redraw()
	if p.building: action_lbl.text = G.t("building").to_upper()
	elif p.scooping and p.snow >= p.snow_max and p.snow_max < Unit.MAX_SNOW: action_lbl.text = str(Lines.t("cap2")).to_upper()
	elif p.scooping and p.snow < p.snow_max: action_lbl.text = G.t("near_pile" if game.near_pile(p.position) else "scoop_ground").to_upper()
	else: action_lbl.text = ""
	if game.story: _update_story(dt, p)
	big_t -= dt; pop_t -= dt; toast_t -= dt
	big_lbl.modulate.a = clampf(big_t * 3, 0, 1)
	pop_lbl.modulate.a = clampf(pop_t * 3, 0, 1)
	toast_lbl.modulate.a = clampf(toast_t * 3, 0, 1)
	frozen_box.visible = p.is_frozen()
	if p.is_frozen():
		frozen_lbl.text = G.t("frozen").to_upper()
		var by = S.get("frozen_by")
		frozen_sub.text = (G.t("frozenBy", {"n": by.name_txt}) + "   ·   " if by and is_instance_valid(by) else "") + G.t("respawn", {"s": int(ceil(p.frozen_t))})
		if game.story: frozen_sub.text = G.t("warm_up") + "  " + str(int(ceil(p.frozen_t)))


# ================================================================ story HUD
func _build_story_hud(h: Control) -> void:
	story_box = full(); story_box.visible = false; h.add_child(story_box)
	# v42: a dark curtain behind the story HUD — the game warms its shaders up under it before the first frame is seen
	curtain_rect = ColorRect.new(); curtain_rect.color = Color(0.03, 0.03, 0.06, 0.0); curtain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; story_box.add_child(curtain_rect)
	# objective, top left
	var col := VBoxContainer.new(); col.position = Vector2(36, 28); col.add_theme_constant_override("separation", 10); story_box.add_child(col)
	obj_panel = PanelContainer.new()
	var ps := box(Color(NAVY, 0.7), Color(GOLD, 0.0), 0, 0, 3); ps.border_width_left = 3; ps.border_color = GOLD
	ps.content_margin_left = 16; ps.content_margin_right = 18; ps.content_margin_top = 9; ps.content_margin_bottom = 11
	obj_panel.add_theme_stylebox_override("panel", ps); obj_panel.custom_minimum_size = Vector2(330, 0)
	var ov := VBoxContainer.new(); ov.add_theme_constant_override("separation", 3); obj_panel.add_child(ov)
	var cap := HBoxContainer.new(); cap.add_theme_constant_override("separation", 10); ov.add_child(cap)
	cap.add_child(tr_lbl("objective", 10, GOLD, 800, 3, true))
	obj_dist = lbl("", 10, Color(IVORY, 0.55), 700, 2); cap.add_child(obj_dist)
	obj_lbl = lbl("", 17, IVORY, 650); obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; obj_lbl.custom_minimum_size = Vector2(300, 0); ov.add_child(obj_lbl)
	col.add_child(obj_panel)
	var hr := HBoxContainer.new(); hr.add_theme_constant_override("separation", 6); col.add_child(hr)
	for i in 3:
		var ic := MenuIcon.new("heart", 30.0, Color(0.95, 0.25, 0.32)); hr.add_child(ic); hearts.append(ic)
		ic.pivot_offset = Vector2(15, 15)
	# boss bar, top centre
	boss_box = VBoxContainer.new(); boss_box.anchor_left = 0.5; boss_box.anchor_right = 0.5; boss_box.offset_left = -300; boss_box.offset_right = 300
	boss_box.offset_top = 26; boss_box.add_theme_constant_override("separation", 6); boss_box.visible = false; story_box.add_child(boss_box)
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 10); bh.alignment = BoxContainer.ALIGNMENT_CENTER; boss_box.add_child(bh)
	var crown := MenuIcon.new("achievements", 18.0, GOLD); crown.size_flags_vertical = Control.SIZE_SHRINK_CENTER; bh.add_child(crown)
	bh.add_child(tr_lbl("boss", 15, GOLD, 850, 4, true))
	boss_hp_lbl = lbl("", 12, Color(IVORY, 0.6), 700, 1); boss_hp_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; bh.add_child(boss_hp_lbl)
	var bg := PanelContainer.new(); var bst := box(Color(0.05, 0.03, 0.08, 0.8), Color(GOLD, 0.5), 1, 0, 3); bg.add_theme_stylebox_override("panel", bst)
	bg.custom_minimum_size = Vector2(600, 14); boss_box.add_child(bg)
	var inner := Control.new(); inner.custom_minimum_size = Vector2(600, 14); bg.add_child(inner)
	boss_fill = ColorRect.new(); boss_fill.color = Color(0.86, 0.12, 0.22); boss_fill.anchor_bottom = 1; boss_fill.anchor_right = 1
	boss_fill.offset_left = 2; boss_fill.offset_top = 2; boss_fill.offset_bottom = -2; boss_fill.offset_right = -2; inner.add_child(boss_fill)
	# chapter title card
	chap_box = VBoxContainer.new(); chap_box.anchor_left = 0.5; chap_box.anchor_right = 0.5; chap_box.anchor_top = 0.26; chap_box.anchor_bottom = 0.26
	chap_box.offset_left = -500; chap_box.offset_right = 500; chap_box.alignment = BoxContainer.ALIGNMENT_CENTER; chap_box.modulate.a = 0.0
	story_box.add_child(chap_box)
	# dialogue panel, bottom centre
	dlg_box = PanelContainer.new(); dlg_box.anchor_left = 0.5; dlg_box.anchor_right = 0.5; dlg_box.anchor_top = 1; dlg_box.anchor_bottom = 1
	dlg_box.offset_left = -540; dlg_box.offset_right = 540; dlg_box.offset_top = -52; dlg_box.offset_bottom = -52; dlg_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var dsb := box(Color(NAVY, 0.86), Color(GOLD, 0.0), 0, 0, 4); dsb.border_width_left = 4; dsb.border_color = GOLD
	dsb.content_margin_left = 30; dsb.content_margin_right = 30; dsb.content_margin_top = 16; dsb.content_margin_bottom = 16
	dlg_box.add_theme_stylebox_override("panel", dsb); dlg_box.visible = false; dlg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 8); dlg_box.add_child(dv)
	dlg_name = lbl("", 14, GOLD, 850, 4); dv.add_child(dlg_name)
	dlg_text = lbl("", 22, IVORY, 550); dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dlg_text.custom_minimum_size = Vector2(1000, 0); dlg_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING; dv.add_child(dlg_text)
	dlg_opts = VBoxContainer.new(); dlg_opts.add_theme_constant_override("separation", 6); dv.add_child(dlg_opts)
	dlg_hint = lbl("", 11, Color(IVORY, 0.45), 700, 2); dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; dv.add_child(dlg_hint)
	story_box.add_child(dlg_box)
	# the final caption
	cap_lbl = lbl("", 40, IVORY, 700, 0); cap_lbl.anchor_left = 0.5; cap_lbl.anchor_right = 0.5; cap_lbl.anchor_top = 0.4; cap_lbl.anchor_bottom = 0.4
	cap_lbl.offset_left = -640; cap_lbl.offset_right = 640; cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_lbl.add_theme_constant_override("outline_size", 12); cap_lbl.add_theme_color_override("font_outline_color", Color(NAVY, 0.7))
	cap_lbl.modulate.a = 0.0; story_box.add_child(cap_lbl)
	# golden glow for the magic
	gold_rect = ColorRect.new(); gold_rect.color = Color(1.0, 0.82, 0.45, 0.0); gold_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	gold_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; story_box.add_child(gold_rect)
	# damage flash
	flash_rect = ColorRect.new(); flash_rect.color = Color(0.9, 0.1, 0.15, 0.0); flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; story_box.add_child(flash_rect)


func story_hud(on: bool) -> void:
	if story_box == null: return
	story_box.visible = on; score_plate.visible = not on; ammo_box.visible = true
	if curtain_rect and not on: curtain_rect.color.a = 0.0
	if dlg_box: dialog_hide(); cap_lbl.modulate.a = 0.0; gold_rect.color.a = 0.0
	boss_box.visible = false; inter_text = ""; inter_prog = -1.0; last_hp = 3
	for hh in hearts: (hh as Control).modulate = Color.WHITE; (hh as Control).scale = Vector2.ONE


func chapter(cap: String, name: String) -> void:
	for c in chap_box.get_children(): c.queue_free()
	var a := lbl(cap.to_upper(), 16, GOLD, 800, 8); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; chap_box.add_child(a)
	var b := lbl(name.to_upper(), 64, IVORY, 900, -1); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("outline_size", 10); b.add_theme_color_override("font_outline_color", Color(NAVY, 0.6)); chap_box.add_child(b)
	var r := rule(220); r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; chap_box.add_child(r)
	var tw := chap_box.create_tween()
	tw.tween_property(chap_box, "modulate:a", 1.0, 0.8).set_delay(0.3)
	tw.tween_interval(2.6)
	tw.tween_property(chap_box, "modulate:a", 0.0, 1.0)


func dialog_line(who: String, col: Color, text: String, auto := false) -> void:
	dlg_box.visible = true
	dlg_name.text = who.to_upper(); dlg_name.add_theme_color_override("font_color", col)
	dlg_text.text = text; dlg_text.visible_ratio = 0.0
	for c in dlg_opts.get_children(): c.queue_free()
	dlg_opts.visible = false
	dlg_hint.text = "" if auto else G.t("d_next").to_upper()
	if dlg_tw: dlg_tw.kill()
	dlg_tw = dlg_text.create_tween()
	dlg_tw.tween_property(dlg_text, "visible_ratio", 1.0, maxf(0.3, text.length() / 52.0))
	dlg_box.modulate.a = 1.0


func dialog_typing() -> bool:
	return dlg_box.visible and dlg_text.visible_ratio < 1.0


func dialog_finish() -> void:
	if dlg_tw: dlg_tw.kill()
	dlg_text.visible_ratio = 1.0


func dialog_choices(opts: Array, cb: Callable) -> void:
	dialog_finish()
	dlg_hint.text = G.t("d_choose").to_upper()
	dlg_opts.visible = true
	for c in dlg_opts.get_children(): c.queue_free()
	for i in opts.size():
		var b := Button.new(); b.text = "%d.   %s" % [i + 1, opts[i]]; b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", _f(650, 0)); b.add_theme_font_size_override("font_size", 19)
		b.add_theme_color_override("font_color", IVORY); b.add_theme_color_override("font_hover_color", GOLD); b.add_theme_color_override("font_focus_color", GOLD)
		var n := box(Color(1, 1, 1, 0.04), Color(IVORY, 0.18), 1, 0, 2); n.content_margin_left = 16; n.content_margin_top = 8; n.content_margin_bottom = 8
		var hv := n.duplicate() as StyleBoxFlat; hv.bg_color = Color(GOLD, 0.14); hv.border_color = GOLD
		b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", hv); b.add_theme_stylebox_override("focus", hv); b.add_theme_stylebox_override("pressed", hv)
		b.pressed.connect(func(): game.sfx.play("click"); cb.call(i))
		dlg_opts.add_child(b)
		b.modulate.a = 0.0; b.create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)


func dialog_hide() -> void:
	if dlg_tw: dlg_tw.kill()
	dlg_box.visible = false
	for c in dlg_opts.get_children(): c.queue_free()


func caption(text: String, dur: float) -> void:
	cap_lbl.text = text
	var tw := cap_lbl.create_tween()
	tw.tween_property(cap_lbl, "modulate:a", 1.0, 1.6)
	tw.tween_interval(dur)
	tw.tween_property(cap_lbl, "modulate:a", 0.0, 1.4)


func curtain(a: float, t := 0.0) -> void:
	if curtain_rect == null: return
	if t <= 0.0: curtain_rect.color.a = a; return
	curtain_rect.create_tween().tween_property(curtain_rect, "color:a", a, t).set_trans(Tween.TRANS_SINE)


func gold_flash(peak: float, t_in: float, hold: float, t_out: float) -> void:
	var tw := gold_rect.create_tween()
	tw.tween_property(gold_rect, "color:a", peak, t_in).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(hold)
	tw.tween_property(gold_rect, "color:a", 0.0, t_out).set_trans(Tween.TRANS_SINE)


func ammo_visible(on: bool) -> void:
	if ammo_box.visible == on: return
	ammo_box.visible = on
	if on:
		ammo_box.modulate = Color(2.0, 1.7, 1.0); ammo_box.create_tween().tween_property(ammo_box, "modulate", Color.WHITE, 1.2)


func battle_plate(on: bool) -> void:
	score_plate.visible = on


func set_objective(t: String) -> void:
	obj_panel.visible = t != ""
	if obj_lbl.text == t: return
	obj_lbl.text = t
	if t != "":
		obj_panel.modulate = Color(1.6, 1.4, 1.0)
		obj_panel.create_tween().tween_property(obj_panel, "modulate", Color.WHITE, 0.7)
		game.sfx.play("tick")


func set_objective_dist(d: float) -> void:
	obj_dist.text = "· " + G.t("m_dist", {"d": int(round(d))}) if d > 0 else ""


func interact(t: String, prog: float) -> void:
	inter_text = t; inter_prog = prog


func boss_bar(on: bool) -> void:
	boss_box.visible = on
	if on:
		boss_box.modulate.a = 0.0; boss_box.create_tween().tween_property(boss_box, "modulate:a", 1.0, 0.8)


func damage_flash() -> void:
	flash_rect.color.a = 0.32
	flash_rect.create_tween().tween_property(flash_rect, "color:a", 0.0, 0.5)


func _update_story(_dt: float, p: Unit) -> void:
	if inter_text != "" or inter_prog >= 0.0:
		action_lbl.text = inter_text.to_upper()
		if inter_prog >= 0.0: cross.build = inter_prog
	var hp: int = p.hp if not p.is_frozen() else 0
	for i in hearts.size():
		var on := i < hp
		var hh: Control = hearts[i]
		hh.modulate = Color.WHITE if on else Color(0.35, 0.45, 0.6, 0.55)
		if i < last_hp and not on:              # a heart just broke
			hh.scale = Vector2(1.5, 1.5); hh.create_tween().tween_property(hh, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	last_hp = hp
	var b: Unit = game.story.boss
	if boss_box.visible and is_instance_valid(b):
		var k := clampf(float(b.hp) / float(b.max_hp), 0.0, 1.0)
		boss_fill.anchor_right = lerpf(boss_fill.anchor_right, k, 0.2)
		boss_hp_lbl.text = "%d / %d" % [maxi(b.hp, 0), b.max_hp]


func show_story_over(st: Dictionary, earned: int, tsec: float) -> void:
	for c in over.get_children(): c.queue_free()
	if game.preview: game.preview.gesture_t = 0.0
	over.add_child(shade_left(980))
	var col := VBoxContainer.new(); col.position = Vector2(84, 100); col.add_theme_constant_override("separation", 8)
	col.set_meta("stagger", true); over.add_child(col)
	var small := HBoxContainer.new(); small.add_theme_constant_override("separation", 12)
	var rr := rule(36); rr.size_flags_vertical = Control.SIZE_SHRINK_CENTER; small.add_child(rr)
	small.add_child(lbl((G.t("ch1") + " · " + G.t("ch1_name")).to_upper(), 12, Color(GOLD, 0.85), 600, 4)); col.add_child(small)
	var hh := HBoxContainer.new(); hh.add_theme_constant_override("separation", 20)
	var tro := MenuIcon.new("achievements", 64.0, GOLD); tro.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hh.add_child(tro)
	hh.add_child(lbl(G.t("story_win").to_upper(), 76, GOLD, 900, -2)); col.add_child(hh)
	var tx := lbl(G.t("story_win_t"), 17, DIM, 400); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.custom_minimum_size = Vector2(560, 0); col.add_child(tx)
	col.add_child(_spacer(14))
	var big_score := HBoxContainer.new(); big_score.add_theme_constant_override("separation", 26)
	var t := int(tsec)
	var tb := _stat_block(G.t("st_time"), "%d:%02d" % [t / 60, t % 60], IVORY); big_score.add_child(tb)
	var fb := _stat_block(G.t("st_freezes"), "0", Color(0.62, 0.78, 1.0)); big_score.add_child(fb)
	_count(fb.get_meta("val"), int(st["freezes"]), 0.3)
	if st.has("kind"):
		var kb := _stat_block(G.t("st_kind"), "0", Color(1.0, 0.55, 0.65)); big_score.add_child(kb)
		_count(kb.get_meta("val"), int(st["kind"]), 0.4)
	var sb := _stat_block(G.t("yourScore"), "0", GOLD); big_score.add_child(sb)
	_count(sb.get_meta("val"), int(st["score"]), 0.45)
	col.add_child(big_score)
	col.add_child(_spacer(8)); col.add_child(rule(560, Color(IVORY, 0.14)))
	var eh := HBoxContainer.new(); eh.add_theme_constant_override("separation", 8)
	var ea := lbl(G.t("earned"), 15, DIM, 500); ea.custom_minimum_size = Vector2(300, 0); eh.add_child(ea)
	var ci := coin_icon(15); ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER; eh.add_child(ci)
	var el := lbl("+0", 22, GOLD, 850); eh.add_child(el); col.add_child(eh)
	_count(el, earned, 0.7, "+", 0.9)
	col.add_child(rule(560, Color(IVORY, 0.14))); col.add_child(_spacer(18))
	var btns := HBoxContainer.new(); btns.add_theme_constant_override("separation", 12)
	btns.add_child(plain_btn("again_story", func(): game.begin_story_level(), true))
	btns.add_child(plain_btn("menu", func(): game.to_menu()))
	col.add_child(btns)
	var pill := _coin_pill(22); pill.anchor_left = 1; pill.anchor_right = 1; pill.offset_left = -48; pill.offset_right = -48
	pill.offset_top = 40; pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN; over.add_child(pill)
	var pl: Label = pill.get_meta("label"); pl.remove_meta("coins")
	var before := G.coins - earned; pl.text = str(before)
	cam_offset = 0.16
	_show(over)
	get_tree().create_timer(1.5).timeout.connect(func():
		if not over.visible or not is_instance_valid(el): return
		_coin_fly(el, pill, 10)
		var tw := pl.create_tween(); tw.tween_interval(0.5)
		tw.tween_method(func(v: float): pl.text = str(int(round(v))), float(before), float(G.coins), 0.7)
		_flash(pill, GOLD))


func big(t: String, dur := 1.0) -> void:
	big_lbl.text = t.to_upper(); big_t = dur


func pop(t: String) -> void:
	pop_lbl.text = t.to_upper(); pop_t = 1.3


func toast(t: String) -> void:
	toast_lbl.text = t; toast_t = 1.6


func hint(t: String) -> void:
	hint_lbl.text = t


func hitmark() -> void:
	cross.hit_t = 0.18


func feed(by: Unit, u: Unit, midair: bool) -> void:
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF; r.custom_minimum_size = Vector2(384, 0)
	r.add_theme_font_override("normal_font", _f(600)); r.add_theme_font_override("bold_font", _f(800))
	r.add_theme_font_size_override("normal_font_size", 14); r.add_theme_font_size_override("bold_font_size", 14)
	r.add_theme_constant_override("outline_size", 4); r.add_theme_color_override("font_outline_color", Color(NAVY, 0.7))
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var na := "[b][color=%s]%s[/color][/b]" % [TEAM_COL[by.team].to_html(false), by.name_txt]
	var nb := "[b][color=%s]%s[/color][/b]" % [TEAM_COL[u.team].to_html(false), u.name_txt]
	r.text = "[right]%s  [color=#9fd6ff]—✕—[/color]  %s%s[/right]" % [na, nb, "  [color=#eebd5c]AIR[/color]" if midair else ""]
	feed_box.add_child(r); feed_box.move_child(r, 0)
	while feed_box.get_child_count() > 6: feed_box.get_child(feed_box.get_child_count() - 1).queue_free(); break
	get_tree().create_timer(5.0).timeout.connect(r.queue_free)


# ================================================================ pause / results
func _build_pause() -> Control:
	var m := full()
	var dim := ColorRect.new(); dim.color = Color(NAVY, 0.6); dim.set_anchors_preset(Control.PRESET_FULL_RECT); m.add_child(dim)
	m.add_child(shade_left())
	var col := VBoxContainer.new(); col.position = Vector2(84, 140); col.add_theme_constant_override("separation", 4)
	col.set_meta("stagger", true); m.add_child(col)
	var small := HBoxContainer.new(); small.add_theme_constant_override("separation", 12)
	var r := rule(36); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; small.add_child(r)
	small.add_child(tr_lbl("title", 12, Color(GOLD, 0.85), 600, 4, true))
	col.add_child(small)
	col.add_child(tr_lbl("pause", 64, IVORY, 900, -1, true)); col.add_child(_spacer(22))
	col.add_child(menu_item("continue", func(): game.resume(), "continue", true))
	col.add_child(_spacer(6))
	col.add_child(menu_item("settings", func(): _show(settings); settings.set_meta("from_pause", true), "settings"))
	col.add_child(menu_item("menu", func(): game.to_menu(), "menu"))
	return m


func _count(l: Label, to: int, delay: float, prefix := "", dur := 0.8) -> void:
	l.text = prefix + "0"
	var tw := l.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float): l.text = prefix + str(int(round(v))), 0.0, float(to), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func show_over(r: String, sc: Array, st: Dictionary, earned: int, is_best: bool) -> void:
	for c in over.get_children(): c.queue_free()
	if game.preview: game.preview.gesture_t = 0.0
	over.add_child(shade_left(980))
	var col := VBoxContainer.new(); col.position = Vector2(84, 100); col.add_theme_constant_override("separation", 8)
	col.set_meta("stagger", true); over.add_child(col)
	var small := HBoxContainer.new(); small.add_theme_constant_override("separation", 12)
	var rr := rule(36); rr.size_flags_vertical = Control.SIZE_SHRINK_CENTER; small.add_child(rr)
	small.add_child(lbl(G.t("team").to_upper(), 12, Color(GOLD, 0.85), 600, 4)); col.add_child(small)
	var hh := HBoxContainer.new(); hh.add_theme_constant_override("separation", 20)
	var rcol: Color = GOLD if r == "win" else (CRIMSON if r == "lose" else IVORY)
	if r == "win":
		var tro := MenuIcon.new("achievements", 64.0, GOLD); tro.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hh.add_child(tro)
	hh.add_child(lbl(G.t(r).to_upper(), 92, rcol, 900, -2)); col.add_child(hh)
	var tx := lbl(G.t(r + "_t"), 17, DIM, 400); tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tx.custom_minimum_size = Vector2(560, 0); col.add_child(tx)
	col.add_child(_spacer(14))
	var big_score := HBoxContainer.new(); big_score.add_theme_constant_override("separation", 26)
	var blocks := [[G.t("teamA"), sc[0], TEAM_COL[0]], [G.t("teamB"), sc[1], TEAM_COL[1]], [G.t("yourScore"), st["score"], GOLD]]
	for i in blocks.size():
		var bl := _stat_block(blocks[i][0], "0", blocks[i][2]); big_score.add_child(bl)
		_count(bl.get_meta("val"), int(blocks[i][1]), 0.25 + i * 0.15)
	col.add_child(big_score)
	col.add_child(_spacer(8)); col.add_child(rule(560, Color(IVORY, 0.14)))
	for row in [[G.t("freezes"), str(st["freezes"])], [G.t("midairs"), str(st["midairs"])], [G.t("best"), str(G.best) + ("   " + G.t("newbest") if is_best else "")]]:
		var h := HBoxContainer.new()
		var a := lbl(row[0], 15, DIM, 500); a.custom_minimum_size = Vector2(300, 0); h.add_child(a)
		h.add_child(lbl(row[1], 15, GOLD if row[0] == G.t("best") and is_best else IVORY, 700)); col.add_child(h)
	var eh := HBoxContainer.new(); eh.add_theme_constant_override("separation", 8)
	var ea := lbl(G.t("earned"), 15, DIM, 500); ea.custom_minimum_size = Vector2(300, 0); eh.add_child(ea)
	var ci := coin_icon(15); ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER; eh.add_child(ci)
	var el := lbl("+0", 22, GOLD, 850); eh.add_child(el); col.add_child(eh)
	_count(el, earned, 0.7, "+", 0.9)
	col.add_child(rule(560, Color(IVORY, 0.14))); col.add_child(_spacer(18))
	var btns := HBoxContainer.new(); btns.add_theme_constant_override("separation", 12)
	btns.add_child(plain_btn("again", func(): game.start_match(), true))
	btns.add_child(plain_btn("shop", func(): game.to_menu(); show_shop()))
	btns.add_child(plain_btn("menu", func(): game.to_menu()))
	col.add_child(btns)
	# wallet, top right: the match's coins fly into it
	var pill := _coin_pill(22); pill.anchor_left = 1; pill.anchor_right = 1; pill.offset_left = -48; pill.offset_right = -48
	pill.offset_top = 40; pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN; over.add_child(pill)
	var pl: Label = pill.get_meta("label"); pl.remove_meta("coins")
	var before := G.coins - earned; pl.text = str(before)
	cam_offset = 0.16
	_show(over)
	if r == "win":
		get_tree().create_timer(3.4).timeout.connect(func():
			if over.visible: _gifts([G.gift_roll(), G.gift_roll()], G.t("gifts")))
	if earned > 0:
		get_tree().create_timer(1.5).timeout.connect(func():
			if not over.visible or not is_instance_valid(el): return
			_coin_fly(el, pill, clampi(3 + earned / 8, 4, 14))
			var tw := pl.create_tween(); tw.tween_interval(0.5)
			tw.tween_method(func(v: float): pl.text = str(int(round(v))), float(before), float(G.coins), 0.7)
			_flash(pill, GOLD))


func _stat_block(cap: String, val: String, col: Color) -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0)
	v.add_child(lbl(cap.to_upper(), 11, Color(col, 0.8), 700, 3))
	var vl := lbl(val, 56, IVORY, 850, -1); v.add_child(vl); v.set_meta("val", vl)
	v.custom_minimum_size = Vector2(160, 0)
	return v


# ================================================================ screens
func _show(s: Control) -> void:
	var prev := cur
	for c in screens: c.visible = c == s
	cur = s
	if s == shop: cam_shot = "shop"
	elif s == settings: cam_shot = "settings"
	elif s == howto: cam_shot = "howto"
	elif s == ach_ui: cam_shot = "ach"
	else: cam_shot = "menu"
	if s == hud: return
	if prev != null and prev != s and prev != hud and s != hud and prev != pause_ui: game.sfx.play("whoosh", 0.6)
	s.modulate.a = 0.0
	s.create_tween().tween_property(s, "modulate:a", 1.0, 0.28)
	_stagger(s)
	if s == menu or s == pause_ui: _intro(s)


func _stagger(s: Control) -> void:
	## columns marked "stagger" slide in and their rows fade in one after another
	var i := 0
	for c in s.find_children("*", "Container", true, false):
		if not c.has_meta("stagger"): continue
		if not (c.get_parent() is Container):
			var x0: float = c.get_meta("x0", c.position.x); c.set_meta("x0", x0)
			c.position.x = x0 - 28.0
			c.create_tween().tween_property(c, "position:x", x0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for ch in c.get_children():
			if not (ch is CanvasItem) or ch.is_queued_for_deletion(): continue
			(ch as CanvasItem).modulate.a = 0.0
			ch.create_tween().tween_property(ch, "modulate:a", 1.0, 0.32).set_delay(0.04 + i * 0.045)
			i += 1


func show_menu() -> void:
	if settings.has_meta("from_pause") and settings.visible and game.mode == "pause":
		settings.remove_meta("from_pause"); _show(pause_ui); return
	cam_offset = 0.16
	var was := cur
	_show(menu); _relang()
	if game.preview and was != menu: game.preview.play_gesture("wave", 1.8)


func show_hud() -> void:
	_show(hud); hint(""); feed_box.get_children().map(func(c): c.queue_free())


func show_pause() -> void:
	_show(pause_ui)


func menu_cam_offset() -> float:
	return cam_offset


func frost_hit() -> void:
	## a snowball hit the player: frost flashes in from the screen edges and melts away
	frost_pulse = 1.0


func frost_screen(on: bool) -> void:
	## the player is frozen: the screen stays iced over until the thaw
	frost_hold = on
	if on: frost_pulse = 1.0


func _frost_tick(dt: float) -> void:
	if frost_hold and not (is_instance_valid(game.player) and game.player.is_frozen()): frost_hold = false
	frost_pulse = maxf(0.0, frost_pulse - dt * 1.1)
	var want := 0.85 if frost_hold else frost_pulse * 0.75
	frost_amt = move_toward(frost_amt, want, dt * (5.0 if want > frost_amt else 1.4))
	frost_rect.visible = frost_amt > 0.002
	if frost_rect.visible: (frost_rect.material as ShaderMaterial).set_shader_parameter("amount", frost_amt)


func _process(dt: float) -> void:
	_frost_tick(dt)
	tick_t -= dt
	if tick_t <= 0.0:
		tick_t = 1.0
		if shop.visible and shop_tab == "deals":
			shop_sub.text = G.t("deals_t", {"t": _hms(G.secs_to_midnight())})
			if sel.is_empty() and not G.daily_ready(): shop_title.text = G.t("deals_t", {"t": _hms(G.secs_to_midnight())}).split("·")[0].strip_edges()


func _coins() -> void:
	if shown_coins < 0: shown_coins = G.coins
	var from := shown_coins; shown_coins = G.coins
	if from == G.coins: _set_coin_text(G.coins); return
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(v: float): _set_coin_text(int(round(v))), float(from), float(G.coins), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_coin_text(v: int) -> void:
	for root in [menu, shop]:
		for l in root.find_children("*", "Label", true, false):
			if l.has_meta("coins"): (l as Label).text = str(v)


func _relang() -> void:
	for root in screens:
		for n in root.find_children("*", "", true, false):
			if not n.has_meta("key"): continue
			var txt := G.t(n.get_meta("key"))
			if n is Button:
				(n as Button).text = txt.to_upper()
			elif n is Label:
				(n as Label).text = txt.to_upper() if n.get_meta("upper", false) else txt
	for root in [menu, settings]:
		for b in root.find_children("*", "Button", true, false):
			if b.has_meta("lang"): (b as Button).set_pressed_no_signal(b.get_meta("lang") == G.lang)
	_coins()
	if shop.visible: _shop_refresh()



class Crosshair extends Control:
	## four ticks that open with the throw charge, turn crimson over an enemy, and an arc for building/scooping progress
	var charge := 0.0
	var enemy := false
	var build := -1.0
	var scoop := -1.0
	var hit_t := 0.0

	func _process(dt: float) -> void:
		if hit_t > 0.0: hit_t -= dt; queue_redraw()

	func _draw() -> void:
		var c := Color(0.86, 0.2, 0.26) if enemy else Color(0.95, 0.93, 0.88, 0.92)
		var gap := 7.0 + 9.0 * charge
		var ln := 9.0
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(d * gap + Vector2(1, 1), d * (gap + ln) + Vector2(1, 1), Color(0, 0, 0, 0.4), 2.0)
			draw_line(d * gap, d * (gap + ln), c, 2.0)
		draw_circle(Vector2.ZERO, 1.6, c)
		if charge > 0.0:
			draw_arc(Vector2.ZERO, 26, -PI / 2, -PI / 2 + TAU * charge, 48, Color(0.93, 0.74, 0.36, 0.9), 2.5)
		var prog := build if build >= 0.0 else scoop
		if prog >= 0.0:
			draw_arc(Vector2.ZERO, 34, 0, TAU, 64, Color(1, 1, 1, 0.15), 4.0)
			draw_arc(Vector2.ZERO, 34, -PI / 2, -PI / 2 + TAU * clampf(prog, 0, 1), 64, Color(0.95, 0.93, 0.88, 0.95), 4.0)
		if hit_t > 0.0:
			var a := hit_t / 0.18
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(d.normalized() * 12, d.normalized() * 22, Color(1, 1, 1, a), 2.0)


class Turntable extends Control:
	## a ruler that scrolls with the character's heading; drag it (or the stage) to spin, double-click to face front
	var game
	var drag := false

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 56); mouse_default_cursor_shape = Control.CURSOR_DRAG

	func _process(_dt: float) -> void:
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := e as InputEventMouseButton
			if mb.double_click: game.reset_preview_yaw()
			drag = mb.pressed; game.dragging = mb.pressed
			if mb.pressed: game.yaw_goal = null
			accept_event()
		elif e is InputEventMouseMotion and drag:
			game.turn_preview((e as InputEventMouseMotion).relative.x * 0.011); accept_event()

	func _draw() -> void:
		var w := size.x; var h := size.y
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(1, 1, 1, 0.045 if not drag else 0.08); sb.set_corner_radius_all(6)
		sb.border_color = Color(0.93, 0.74, 0.36, 0.7 if drag else 0.18); sb.set_border_width_all(1)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var yaw: float = game.preview.yaw if game.preview else 0.0
		var step := deg_to_rad(10.0); var px := 13.0
		var base := yaw / step
		var k0 := int(floor(base))
		for k in range(-20, 22):
			var idx := k0 + k
			var x := w * 0.5 + (idx - base) * px
			if x < 10 or x > w - 10: continue
			var fade := 1.0 - absf(x - w * 0.5) / (w * 0.5)
			var major := posmod(idx, 9) == 0
			var th := 18.0 if major else 9.0
			draw_line(Vector2(x, h * 0.5 - th * 0.5), Vector2(x, h * 0.5 + th * 0.5), Color(0.95, 0.93, 0.88, (0.75 if major else 0.35) * fade), 2.0 if major else 1.0)
		var c := Vector2(w * 0.5, 7)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -2), c + Vector2(6, -2), c + Vector2(0, 7)]), Color(0.93, 0.74, 0.36))
		draw_line(Vector2(w * 0.5, 12), Vector2(w * 0.5, h - 8), Color(0.93, 0.74, 0.36, 0.9), 2.0)


class MenuIcon extends Control:
	## small line-art pictograms drawn in code (24-unit grid), so they stay crisp at any size and take the UI colour
	var kind := ""
	var col := Color(0.95, 0.93, 0.88)

	func _init(k := "", sz := 24.0, c := Color(0.95, 0.93, 0.88)) -> void:
		kind = k; col = c; custom_minimum_size = Vector2(sz, sz); mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _p(c: Vector2, u: float, pts: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for q in pts: o.append(c + Vector2(q[0], q[1]) * u)
		return o

	func _draw() -> void:
		var u := minf(size.x, size.y) / 24.0
		var c := size * 0.5
		var w := maxf(1.5, 1.9 * u)
		match kind:
			"play", "fight":     # a snowball with motion streaks
				draw_circle(c + Vector2(3, 0) * u, 7.5 * u, col)
				draw_circle(c + Vector2(0.5, -2.5) * u, 2.2 * u, Color(1, 1, 1, 0.45))
				for i in 3:
					var y := -4.5 + i * 4.5
					draw_line(c + Vector2(-12, y) * u, c + Vector2(-6.5 + absf(y) * 0.3, y) * u, Color(col, 0.75), w, true)
			"shop":             # coat hanger
				draw_arc(c + Vector2(0, -6.5) * u, 2.8 * u, PI, TAU + 1.0, 14, col, w, true)
				draw_polyline(_p(c, u, [[0, -3.5], [-11, 6], [11, 6], [0, -3.5]]), col, w, true)
			"howto":            # an open book
				draw_polyline(_p(c, u, [[0, -6], [-4, -8], [-11, -8], [-11, 7], [-4, 7], [0, 9], [4, 7], [11, 7], [11, -8], [4, -8], [0, -6], [0, 9]]), col, w, true)
				for i in 3:
					draw_line(c + Vector2(-8.5, -4.5 + i * 3.5) * u, c + Vector2(-3, -4.5 + i * 3.5) * u, Color(col, 0.6), w * 0.7)
					draw_line(c + Vector2(3, -4.5 + i * 3.5) * u, c + Vector2(8.5, -4.5 + i * 3.5) * u, Color(col, 0.6), w * 0.7)
			"settings":         # gear
				for i in 8:
					var a := i * TAU / 8.0
					var d := Vector2(cos(a), sin(a)); var t := Vector2(-d.y, d.x)
					draw_colored_polygon(PackedVector2Array([c + (d * 7.0 - t * 2.0) * u, c + (d * 10.5 - t * 1.5) * u, c + (d * 10.5 + t * 1.5) * u, c + (d * 7.0 + t * 2.0) * u]), col)
				draw_arc(c, 5.6 * u, 0, TAU, 32, col, 3.4 * u, true)
			"achievements":     # trophy
				draw_colored_polygon(_p(c, u, [[-7, -9], [7, -9], [6, -1], [3, 2.5], [0, 3.5], [-3, 2.5], [-6, -1]]), col)
				draw_arc(c + Vector2(-7, -5) * u, 3.4 * u, PI * 0.5, PI * 1.5, 12, col, w, true)
				draw_arc(c + Vector2(7, -5) * u, 3.4 * u, -PI * 0.5, PI * 0.5, 12, col, w, true)
				draw_line(c + Vector2(0, 3) * u, c + Vector2(0, 7.5) * u, col, w * 1.3)
				draw_rect(Rect2(c + Vector2(-5.5, 7) * u, Vector2(11, 3) * u), col)
			"heart":
				draw_circle(c + Vector2(-4.6, -3.0) * u, 5.6 * u, col)
				draw_circle(c + Vector2(4.6, -3.0) * u, 5.6 * u, col)
				draw_colored_polygon(_p(c, u, [[-10.0, -1.2], [10.0, -1.2], [0, 10.0]]), col)
				draw_circle(c + Vector2(-5.5, -4.5) * u, 1.8 * u, Color(1, 1, 1, 0.45))
			"continue":         # play triangle
				draw_colored_polygon(_p(c, u, [[-6, -9], [9, 0], [-6, 9]]), col)
			"menu":             # house
				draw_polyline(_p(c, u, [[-11, 0], [0, -9.5], [11, 0]]), col, w, true)
				draw_polyline(_p(c, u, [[-7.5, -2.5], [-7.5, 9], [7.5, 9], [7.5, -2.5]]), col, w, true)
				draw_rect(Rect2(c + Vector2(-2, 3) * u, Vector2(4, 6) * u), col)
			"move":             # four-way arrows
				for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					var t := Vector2(-d.y, d.x)
					draw_line(c + d * 2.5 * u, c + d * 10.0 * u, col, w)
					draw_colored_polygon(PackedVector2Array([c + d * 11.5 * u, c + (d * 7.0 + t * 3.5) * u, c + (d * 7.0 - t * 3.5) * u]), col)
			"other":            # star
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI / 2 + i * PI / 5.0
					pts.append(c + Vector2(cos(a), sin(a)) * (10.0 if i % 2 == 0 else 4.3) * u)
				draw_colored_polygon(pts, col)
			"sound":            # speaker with waves
				draw_colored_polygon(_p(c, u, [[-10, -3.5], [-5, -3.5], [1, -9], [1, 9], [-5, 3.5], [-10, 3.5]]), col)
				draw_arc(c + Vector2(1, 0) * u, 5.5 * u, -0.8, 0.8, 10, col, w, true)
				draw_arc(c + Vector2(1, 0) * u, 9.5 * u, -0.8, 0.8, 12, col, w, true)
			"ctrl":             # mouse
				draw_arc(c + Vector2(0, -3) * u, 6.5 * u, PI, TAU, 14, col, w, true)
				draw_arc(c + Vector2(0, 3) * u, 6.5 * u, 0, PI, 14, col, w, true)
				draw_line(c + Vector2(-6.5, -3) * u, c + Vector2(-6.5, 3) * u, col, w)
				draw_line(c + Vector2(6.5, -3) * u, c + Vector2(6.5, 3) * u, col, w)
				draw_line(c + Vector2(0, -9.5) * u, c + Vector2(0, -4) * u, col, w)
				draw_line(c + Vector2(-6.5, -3) * u, c + Vector2(6.5, -3) * u, Color(col, 0.6), w * 0.7)
			"gfx":              # monitor with a sparkle
				draw_rect(Rect2(c + Vector2(-11, -8.5) * u, Vector2(22, 14) * u), col, false, w)
				draw_line(c + Vector2(0, 5.5) * u, c + Vector2(0, 9) * u, col, w)
				draw_line(c + Vector2(-5, 9.5) * u, c + Vector2(5, 9.5) * u, col, w)
				draw_colored_polygon(_p(c, u, [[0, -6], [1.3, -2.8], [4.5, -1.5], [1.3, -0.2], [0, 3], [-1.3, -0.2], [-4.5, -1.5], [-1.3, -2.8]]), col)
			"fs_on", "fs_off":  # four corner brackets: pointing out = enter, pointing in = leave
				var k := 1.0 if kind == "fs_on" else -1.0
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						var tip := c + Vector2(sx, sy) * (9.0 if k > 0 else 3.0) * u
						var dx := Vector2(-sx * k * 6.0, 0) * u
						var dy := Vector2(0, -sy * k * 6.0) * u
						draw_polyline(PackedVector2Array([tip + dx, tip, tip + dy]), col, w * 1.15, true)
			"lang":             # globe
				draw_arc(c, 10 * u, 0, TAU, 32, col, w, true)
				draw_set_transform(c, 0, Vector2(0.45, 1)); draw_arc(Vector2.ZERO, 10 * u, 0, TAU, 32, col, w / 0.6, true); draw_set_transform(Vector2.ZERO)
				draw_line(c + Vector2(-10, 0) * u, c + Vector2(10, 0) * u, col, w)
				draw_line(c + Vector2(-8.5, -5) * u, c + Vector2(8.5, -5) * u, Color(col, 0.7), w * 0.8)
				draw_line(c + Vector2(-8.5, 5) * u, c + Vector2(8.5, 5) * u, Color(col, 0.7), w * 0.8)
