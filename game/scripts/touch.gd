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


func setup(g) -> void:
	game = g
	layer = 30
	pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	add_child(pad)
	font = ThemeDB.fallback_font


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
	var st = game.story
	if st == null: return true
	match str(b[0]):
		"throw": return st.armed
		"scoop": return st.armed or st.phase in ["hearth", "gifts"]
		"ability": return st.ability != null
	return true


func _release_all() -> void:
	for i in btn_id: Input.action_release(btn_id[i])
	btn_id.clear(); stick_id = -1; look_id = -1
	pad.queue_redraw()


func _process(_dt: float) -> void:
	var on := _active()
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
