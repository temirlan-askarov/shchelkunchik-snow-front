extends CanvasLayer
class_name TouchPad
## v44: on-screen controls for phones and tablets.
## Left half: a floating stick (push it all the way to run). Right half: drag to turn the camera.
## Buttons on the right press the same input actions as the keyboard, so the rest of the game needs no changes.

const BTNS := [
	# action, label, x from the right edge, y from the bottom edge, radius
	["throw", "Бросок", 170.0, 200.0, 92.0],
	["scoop", "Снег / E", 370.0, 120.0, 66.0],
	["jump", "Прыжок", 120.0, 410.0, 58.0],
	["ability", "Замедл.", 330.0, 330.0, 58.0],
]
const STICK_R := 120.0

var game
var pad: Control
var stick_id := -1
var stick_o := Vector2.ZERO
var stick_p := Vector2.ZERO
var look_id := -1
var look_last := Vector2.ZERO
var btn_id := {}          # touch index -> action
var font: Font
var got_touch := false
const MOUSE_ID := 100
var js := false                # v44: on the web the touches are read straight from the browser (Safari on iPhone
                               # did not pass finger drags through to the engine reliably)
var js_held := {}

const JS_PAD := """(function(){ if (window.tp) return 1;
var T = window.tp = {on:false, VW:1, VH:1, btns:[], stick:null, look:null, lx:0, ly:0, held:{}};
function cv(){ return document.getElementById('canvas') || document.querySelector('canvas'); }
function vp(t){ var r = cv().getBoundingClientRect(); return [(t.clientX - r.left) * T.VW / r.width, (t.clientY - r.top) * T.VH / r.height]; }
function hit(x, y){ for (var i = 0; i < T.btns.length; i++){ var b = T.btns[i], dx = x - b[1], dy = y - b[2]; if (dx*dx + dy*dy < b[3]*b[3]*1.4) return b[0]; } return null; }
function start(e){ if (!T.on) return; for (var i = 0; i < e.changedTouches.length; i++){ var t = e.changedTouches[i], p = vp(t), b = hit(p[0], p[1]);
  if (b) T.held[t.identifier] = b;
  else if (p[0] < T.VW * 0.5 && !T.stick) T.stick = {id:t.identifier, ox:p[0], oy:p[1], px:p[0], py:p[1]};
  else if (!T.look) T.look = {id:t.identifier, x:p[0], y:p[1]}; } }
function move(e){ if (!T.on) return; for (var i = 0; i < e.changedTouches.length; i++){ var t = e.changedTouches[i], p = vp(t);
  if (T.stick && t.identifier === T.stick.id){ T.stick.px = p[0]; T.stick.py = p[1]; }
  else if (T.look && t.identifier === T.look.id){ T.lx += p[0] - T.look.x; T.ly += p[1] - T.look.y; T.look.x = p[0]; T.look.y = p[1]; } } }
function end(e){ for (var i = 0; i < e.changedTouches.length; i++){ var t = e.changedTouches[i]; delete T.held[t.identifier];
  if (T.stick && t.identifier === T.stick.id) T.stick = null; if (T.look && t.identifier === T.look.id) T.look = null; } }
var o = {capture:true, passive:true};
window.addEventListener('touchstart', start, o); window.addEventListener('touchmove', move, o);
window.addEventListener('touchend', end, o); window.addEventListener('touchcancel', end, o);
T.poll = function(){ var s = T.stick ? [T.stick.ox, T.stick.oy, T.stick.px, T.stick.py] : null;
  var r = JSON.stringify({s:s, lx:T.lx, ly:T.ly, b:Object.values(T.held)}); T.lx = 0; T.ly = 0; return r; };
return 1; })()"""


func setup(g) -> void:
	game = g
	layer = 30
	process_priority = -100     # press the actions BEFORE main.gd reads them this frame (else just_pressed is lost)
	pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	add_child(pad)
	font = ThemeDB.fallback_font
	if OS.has_feature("web"):
		js = int(JavaScriptBridge.eval(JS_PAD, true)) == 1


func _active() -> bool:
	return game != null and game.mode == "play"


func move_vec() -> Vector2:
	if stick_id < 0: return Vector2.ZERO
	return ((stick_p - stick_o) / STICK_R).limit_length(1.0)


func _btn_pos(b: Array) -> Vector2:
	var s := pad.get_viewport_rect().size
	return Vector2(s.x - float(b[2]), s.y - float(b[3]))


func _btn_at(p: Vector2) -> Array:
	for b: Array in BTNS:
		if _btn_on(b) and p.distance_to(_btn_pos(b)) < float(b[4]) * 1.15: return b
	return []


func _input(e: InputEvent) -> void:
	if js: return                  # the browser-side pad handles the fingers
	if not _active():
		if stick_id >= 0 or look_id >= 0 or not btn_id.is_empty(): _release_all()
		return
	if e is InputEventScreenTouch:
		got_touch = true
		var t := e as InputEventScreenTouch
		if t.pressed: _down(t.index, t.position)
		else: _up(t.index)
	elif e is InputEventScreenDrag:
		got_touch = true
		var d := e as InputEventScreenDrag
		_move(d.index, d.position)
	elif not got_touch and e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		# some phones hand the page only the emulated mouse: one finger still drives everything
		var m := e as InputEventMouseButton
		if m.pressed: _down(MOUSE_ID, m.position)
		else: _up(MOUSE_ID)
	elif not got_touch and e is InputEventMouseMotion and (stick_id == MOUSE_ID or look_id == MOUSE_ID):
		_move(MOUSE_ID, (e as InputEventMouseMotion).position)


func _down(i: int, pos: Vector2) -> void:
	var s := pad.get_viewport_rect().size
	var b: Array = _btn_at(pos)
	if not b.is_empty():
		btn_id[i] = b[0]; Input.action_press(b[0])
	elif pos.x < s.x * 0.5 and stick_id < 0:
		stick_id = i; stick_o = pos; stick_p = pos
	elif look_id < 0:
		look_id = i; look_last = pos
	pad.queue_redraw()


func _up(i: int) -> void:
	if btn_id.has(i): Input.action_release(btn_id[i]); btn_id.erase(i)
	if i == stick_id: stick_id = -1
	if i == look_id: look_id = -1
	pad.queue_redraw()


func _move(i: int, pos: Vector2) -> void:
	if i == stick_id:
		stick_p = pos; pad.queue_redraw()
	elif i == look_id:
		var rel := pos - look_last; look_last = pos
		var k: float = 0.0055 * G.settings["sens"] / 100.0
		game.cam_yaw -= rel.x * k
		game.cam_pitch = clampf(game.cam_pitch - rel.y * k, -0.75, 0.55)


func _btn_on(b: Array) -> bool:
	## only the buttons that do something right now are shown (no snowballs before the sack, no ability before the square)
	return true             # v44: all four buttons always on screen


func _release_all() -> void:
	for i in btn_id: Input.action_release(btn_id[i])
	btn_id.clear(); stick_id = -1; look_id = -1
	pad.queue_redraw()


func _poll_js(on: bool) -> void:
	var s := pad.get_viewport_rect().size
	var bl: Array = []
	for b: Array in BTNS:
		var c := _btn_pos(b); bl.append([b[0], c.x, c.y, b[4]])
	var raw = JavaScriptBridge.eval("tp.on=%s;tp.VW=%f;tp.VH=%f;tp.btns=%s;tp.poll()" % ["true" if on else "false", s.x, s.y, JSON.stringify(bl)], true)
	var d = JSON.parse_string(str(raw)) if raw != null else null
	if typeof(d) != TYPE_DICTIONARY: return
	var st = d.get("s")
	if st is Array and st.size() == 4:
		stick_id = 0; stick_o = Vector2(st[0], st[1]); stick_p = Vector2(st[2], st[3])
	else:
		stick_id = -1
	var lx := float(d.get("lx", 0.0)); var ly := float(d.get("ly", 0.0))
	if on and (lx != 0.0 or ly != 0.0):
		var k: float = 0.0055 * G.settings["sens"] / 100.0
		game.cam_yaw -= lx * k
		game.cam_pitch = clampf(game.cam_pitch - ly * k, -0.75, 0.55)
	var now := {}
	for a in d.get("b", []): now[str(a)] = true
	if not on: now = {}
	for a in now:
		if not js_held.has(a) and on: Input.action_press(a)
	for a in js_held:
		if not now.has(a): Input.action_release(a)
	js_held = now
	btn_id = {}
	var i := 0
	for a in js_held: btn_id[i] = a; i += 1
	pad.queue_redraw()


func _process(_dt: float) -> void:
	var on := _active()
	if js: _poll_js(on)
	if pad.visible != on: pad.visible = on
	if on and Engine.get_process_frames() % 10 == 0: pad.queue_redraw()


func _draw_pad() -> void:
	var s := pad.get_viewport_rect().size
	if s.y > s.x:
		pad.draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.05, 0.12, 0.85))
		pad.draw_string(font, Vector2(0, s.y * 0.5), "Поверните телефон горизонтально", HORIZONTAL_ALIGNMENT_CENTER, s.x, 44)
		return
	# the stick: a faint hint where it lives, the real one where the thumb went down
	var o := stick_o if stick_id >= 0 else Vector2(210, s.y - 210)
	pad.draw_circle(o, STICK_R, Color(1, 1, 1, 0.10 if stick_id >= 0 else 0.06))
	pad.draw_arc(o, STICK_R, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	var k := o + move_vec() * STICK_R
	pad.draw_circle(k, 52, Color(1, 1, 1, 0.38 if stick_id >= 0 else 0.2))
	for b: Array in BTNS:
		if not _btn_on(b): continue
		var c := _btn_pos(b)
		var r: float = b[4]
		var down := btn_id.values().has(b[0])
		pad.draw_circle(c, r, Color(1, 1, 1, 0.32 if down else 0.14))
		pad.draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0, true)
		var fs := 26 if r > 80 else 21
		pad.draw_string(font, c + Vector2(-r, fs * 0.35), str(b[1]), HORIZONTAL_ALIGNMENT_CENTER, r * 2, fs, Color(1, 1, 1, 0.92))
