extends Node3D
## Match flow, player controller, over-the-shoulder camera, snowballs, bots, effects.

const G_BALL := 14.0
const SCORE_LIMIT := 30
const MATCH_TIME := 180.0
const BALL_R := 0.13

var world: World
var ui: GameUI
var sfx: Sfx
var cam: Camera3D
var units: Array = []
var player: Unit
var balls: Array = []
var fx: Array = []
var mode := "menu"            # menu | play | pause | over | story
var S := {}
var cam_yaw := PI / 2
var cam_pitch := -0.08
var cam_pos := Vector3.ZERO
var cam_shake := 0.0
var aim_point := Vector3.ZERO
var aim_on_enemy := false
var aim_unit: Unit = null
var traj: MultiMeshInstance3D
var ball_mesh: SphereMesh
var burst_mat: StandardMaterial3D
var menu_t := 0.0
var preview: Unit
var studio: Node3D
var stand: Node3D
var yaw_vel := 0.0
var yaw_goal = null
var dragging := false
var zoom := 1.0
const STUDIO := Vector3(0, 0, 320)
const PODIUM_H := 0.16
const DEFAULT_YAW := 0.42
var title3d: Node3D
var keys_down := {}
var story: StoryRun = null
var touch: TouchPad = null     # v44: on-screen controls on phones and tablets


func _ready() -> void:
	_input_map()
	world = World.new(); add_child(world); world.build()
	cam = Camera3D.new(); cam.fov = 62; cam.near = 0.08; cam.far = 400; add_child(cam); cam.current = true
	ball_mesh = SphereMesh.new(); ball_mesh.radius = BALL_R; ball_mesh.height = BALL_R * 2; ball_mesh.radial_segments = 12; ball_mesh.rings = 6
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.97, 0.98, 1.0); bm.roughness = 0.7; bm.emission_enabled = true; bm.emission = Color(0.25, 0.3, 0.4)
	ball_mesh.material = bm
	burst_mat = StandardMaterial3D.new(); burst_mat.albedo_color = Color(1, 1, 1); burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; burst_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst_mat.vertex_color_use_as_albedo = true
	sfx = Sfx.new(); add_child(sfx)
	ui = GameUI.new(); add_child(ui); ui.setup(self)
	if _is_phone() or OS.get_cmdline_user_args().has("--touch"):
		touch = TouchPad.new(); add_child(touch); touch.setup(self)
		# a tap must not throw by itself: the throw and ability buttons on screen do that
		for a in ["throw", "ability"]:
			for ev in InputMap.action_get_events(a):
				if ev is InputEventMouseButton: InputMap.action_erase_event(a, ev)
	_menu_scene()
	to_menu()
	if OS.has_feature("web"): web_perf = str(JavaScriptBridge.eval("location.search")).contains("perf")
	if OS.has_feature("web"): web_noauto = str(JavaScriptBridge.eval("location.search")).contains("noauto") or str(JavaScriptBridge.eval("location.search")).contains("wq=")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test="):
			var at = load("res://scripts/autotest.gd").new(); at.game = self; at.dir = a.substr(7); add_child(at)
		if a.begins_with("--chars="):
			var ce = load("res://scripts/char_export.gd").new(); ce.dir = a.substr(8); add_child(ce)


func _input_map() -> void:
	var m := {
		"fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C], "jump": [KEY_SPACE], "scoop": [KEY_E], "wall": [KEY_Q], "ability": [KEY_F],
		"pause": [KEY_ESCAPE, KEY_P], "mute": [KEY_M],
	}
	for a in m:
		if not InputMap.has_action(a): InputMap.add_action(a)
		for k in m[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	if not InputMap.has_action("throw"): InputMap.add_action("throw")
	var mb := InputEventMouseButton.new(); mb.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("throw", mb)
	var mr := InputEventMouseButton.new(); mr.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("ability", mr)


# ================================================================ menu scene
func _menu_scene() -> void:
	## menu and shop live in a cozy night living room far away from the arena, at toy scale: the nutcracker stands on a
	## velvet stand in front of a crackling fireplace, a window onto the snowy street and a big decorated tree,
	## and mice sneak about in the background. The nutcracker can be turned on his stand.
	studio = Node3D.new(); studio.name = "Studio"; add_child(studio); studio.position = STUDIO
	_build_room()
	var pod := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.92; cy.bottom_radius = 0.98; cy.height = PODIUM_H; cy.radial_segments = 72
	var pmat := StandardMaterial3D.new(); pmat.albedo_color = Color(0.17, 0.075, 0.035); pmat.roughness = 0.32
	cy.material = pmat; pod.mesh = cy; pod.position.y = PODIUM_H * 0.5; studio.add_child(pod)
	var top := MeshInstance3D.new(); var tc := CylinderMesh.new(); tc.top_radius = 0.86; tc.bottom_radius = 0.86; tc.height = 0.01; tc.radial_segments = 72
	var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color(0.34, 0.03, 0.05); tmat.roughness = 0.92
	tc.material = tmat; top.mesh = tc; top.position.y = PODIUM_H + 0.003; studio.add_child(top)
	var ring := MeshInstance3D.new(); var tr := TorusMesh.new(); tr.inner_radius = 0.865; tr.outer_radius = 0.905; tr.rings = 96; tr.ring_segments = 8
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.93, 0.72, 0.34); gm.metallic = 0.9; gm.roughness = 0.25
	gm.emission_enabled = true; gm.emission = Color(0.93, 0.66, 0.25); gm.emission_energy_multiplier = 0.35
	tr.material = gm; ring.mesh = tr; ring.position.y = PODIUM_H; ring.scale.y = 0.5; studio.add_child(ring)
	var key := SpotLight3D.new(); studio.add_child(key); key.position = Vector3(2.4, 4.4, 3.4); key.look_at(STUDIO + Vector3(0, 0.9, 0))
	key.light_color = Color(1, 0.9, 0.76); key.light_energy = 5.0; key.spot_angle = 26; key.spot_range = 12; key.spot_attenuation = 0.6; key.shadow_enabled = true
	var rim := SpotLight3D.new(); studio.add_child(rim); rim.position = Vector3(-2.2, 3.4, -3.0); rim.look_at(STUDIO + Vector3(0, 1.1, 0))
	rim.light_color = Color(0.55, 0.7, 1.0); rim.light_energy = 9.0; rim.spot_angle = 24; rim.spot_range = 10
	var fill := OmniLight3D.new(); studio.add_child(fill); fill.position = Vector3(-2.5, 1.4, 3.5)
	fill.light_color = Color(0.7, 0.78, 1.0); fill.light_energy = 0.7; fill.omni_range = 9
	stand = Node3D.new(); studio.add_child(stand); stand.position.y = PODIUM_H
	title3d = Node3D.new(); add_child(title3d)
	rebuild_preview()


const ROOM_SHADERS := {"Wallpaper": "res://shaders/room_wall.gdshader", "Parquet": "res://shaders/room_floor.gdshader",
	"Flame": "res://shaders/fire.gdshader", "WindowView": "res://shaders/window_view.gdshader"}
var fire_light: OmniLight3D
var tree_light: OmniLight3D
var room_mice: Array = []


func _build_room() -> void:
	var room: Node3D = load("res://models/room.glb").instantiate(); studio.add_child(room)
	var mats := {}
	for k in ROOM_SHADERS:
		var m := ShaderMaterial.new(); m.shader = load(ROOM_SHADERS[k]); mats[k] = m
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		m3.layers = 2
		m3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m3.mesh.get_surface_count():
			var sm := m3.mesh.surface_get_material(i)
			if sm and mats.has(sm.resource_name): m3.set_surface_override_material(i, mats[sm.resource_name])
	var tree: Node3D = load("res://models/xmas_tree_indoor.glb").instantiate(); studio.add_child(tree)
	tree.position = Vector3(4.4, 0, -3.8); tree.scale = Vector3.ONE * 1.25; tree.rotation.y = 0.6
	for mi in tree.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = 2; (mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# WebGL (compatibility renderer) draws every mesh once more for each light touching it, so the character rig
	# (key / rim / fill) only lights the characters and the stand; the room gets the fire, the tree and the window
	for l in studio.get_children():
		if l is Light3D: (l as Light3D).light_cull_mask = 1
	world.moon.light_cull_mask &= ~2          # moonlight comes only through the window, not through the roof
	fire_light = OmniLight3D.new(); studio.add_child(fire_light); fire_light.position = Vector3(-3.4, 0.9, -4.9)
	fire_light.light_color = Color(1.0, 0.52, 0.2); fire_light.light_energy = 3.5; fire_light.omni_range = 10.0; fire_light.omni_attenuation = 1.4
	tree_light = OmniLight3D.new(); studio.add_child(tree_light); tree_light.position = Vector3(3.6, 2.2, -2.6)
	tree_light.light_color = Color(1.0, 0.74, 0.45); tree_light.light_energy = 1.6; tree_light.omni_range = 6.5
	var win := SpotLight3D.new(); studio.add_child(win); win.position = Vector3(2.6, 5.5, -7.5)
	win.look_at(STUDIO + Vector3(1.6, 0, -1.0)); win.light_color = Color(0.55, 0.66, 1.0); win.light_energy = 4.0
	win.spot_range = 14.0; win.spot_angle = 24.0; win.spot_attenuation = 0.8
	_room_mice()


func _room_mice() -> void:
	## mice living in the room: one scurries out of the hole in the skirting board and dives under the tree, one peeks
	## over the big present, one sneaks up to warm its paws at the fire. Steps: [go, pos, speed] [wait, s] [face, yaw]
	## ["face_cam"] [crouch, bool] [at, pos] [show, bool]
	var defs := [
		["scout", [["show", false], ["wait", 3.0], ["at", Vector3(-0.3, 0, -7.8)], ["face", 0.0], ["show", true], ["go", Vector3(-0.3, 0, -5.2), 3.4],
			["face_cam"], ["wait", 1.2], ["go", Vector3(1.4, 0, -5.4), 4.6], ["go", Vector3(3.8, 0, -5.4), 4.6], ["show", false], ["wait", 6.0],
			["at", Vector3(3.8, 0, -5.4)], ["show", true], ["go", Vector3(-0.3, 0, -5.2), 4.6], ["go", Vector3(-0.3, 0, -7.8), 3.4], ["show", false], ["wait", 4.0]]],
		# v41: the crouching peeker and the mouse sneaking up to the fire are gone (no sneaking mice in the menu)
		# v35: one drags a present it "found" under the tree across the room, proudly showing it off on the way
		["private", [["show", false], ["wait", 5.0], ["at", Vector3(4.4, 0, -4.7)], ["carry", true], ["show", true], ["go", Vector3(0.9, 0, -3.3), 1.4],
			["face_cam"], ["hop"], ["wait", 1.4], ["go", Vector3(-3.0, 0, -3.0), 1.4], ["go", Vector3(-6.2, 0, -2.4), 1.4], ["show", false], ["carry", false], ["wait", 12.0]]],
	]
	for d in defs:
		var u := Unit.new(); studio.add_child(u); u.setup(1, "mouse", d[0], {"mskin": _rand_mskin()})
		room_mice.append({"u": u, "steps": d[1], "i": 0, "t": 0.0, "face": 0.0, "crouch": false, "hop": 0.0, "gift": null})
		u.position = Vector3(0, 0, -30)


func _menu_gift() -> Node3D:
	## a wrapped present a menu mouse carries over its head
	var g := Node3D.new()
	var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.42, 0.32, 0.36)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.78, 0.1, 0.16); m.roughness = 0.5; bm.material = m; b.mesh = bm; g.add_child(b)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(1.0, 0.78, 0.3); gm.metallic = 0.6; gm.roughness = 0.3
	for sz in [Vector3(0.43, 0.33, 0.07), Vector3(0.07, 0.33, 0.37)]:
		var r := MeshInstance3D.new(); var rm := BoxMesh.new(); rm.size = sz; rm.material = gm; r.mesh = rm; g.add_child(r)
	for sx in [-1.0, 1.0]:
		var bow := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.03; tm.outer_radius = 0.08; tm.material = gm; bow.mesh = tm
		bow.position = Vector3(sx * 0.07, 0.2, 0); bow.rotation = Vector3(0, 0, PI / 2 - sx * 0.5); g.add_child(bow)
	return g


func _tick_room(dt: float) -> void:
	var t := menu_t
	fire_light.light_energy = 3.4 + 0.5 * sin(t * 13.0) + 0.35 * sin(t * 7.3 + 1.0) + 0.25 * sin(t * 23.0 + 2.0)
	tree_light.light_energy = 1.5 + 0.25 * sin(t * 1.7)
	var cam_l := cam.global_position - STUDIO
	world.env.fog_density = 0.0015; world.env.ambient_light_energy = 0.3     # indoors: no street haze, dimmer sky light
	cam.far = 40.0                     # the arena lies far behind the room's back wall: don't draw it
	for m in room_mice:
		var u: Unit = m["u"]
		var st: Array = m["steps"][m["i"]]
		var speed := 0.0
		var done := true
		match st[0]:
			"go":
				var to: Vector3 = st[1]; var d := to - u.position; d.y = 0.0
				var v: float = st[2]
				if d.length() > v * dt:
					u.position += d.normalized() * v * dt; speed = v; m["face"] = atan2(d.x, d.z); done = false
				else: u.position = to
			"wait":
				m["t"] += dt; done = m["t"] >= st[1]
			"face": m["face"] = st[1]
			"face_cam": m["face"] = atan2(cam_l.x - u.position.x, cam_l.z - u.position.z)
			"crouch": m["crouch"] = st[1]
			"at": u.position = st[1]
			"show": u.visible = st[1]
			"face_to": m["face"] = atan2((st[1] as Vector3).x - u.position.x, (st[1] as Vector3).z - u.position.z)
			"hop": m["hop"] = 0.45
			"nut":
				if preview and ui.menu.visible: preview.play_gesture(st[1], 1.6)
			"carry":
				if st[1] and m["gift"] == null:
					m["gift"] = _menu_gift(); u.add_child(m["gift"]); (m["gift"] as Node3D).position = Vector3(0, u.height + 0.18, 0.05)
				elif not st[1] and m["gift"] != null:
					(m["gift"] as Node).queue_free(); m["gift"] = null
		if done: m["i"] = (m["i"] + 1) % m["steps"].size(); m["t"] = 0.0
		if m["hop"] > 0.0:
			m["hop"] = maxf(0.0, m["hop"] - dt)
			u.position.y = sin((1.0 - m["hop"] / 0.45) * PI) * 0.32
		u.crouch_amt = move_toward(u.crouch_amt, 1.0 if m["crouch"] else 0.0, dt * 5.0)
		u.yaw = u.yaw + clampf(angle_difference(u.yaw, m["face"]), -9.0 * dt, 9.0 * dt)
		u.rotation.y = u.yaw
		u._animate(dt, speed)


func _shader_mat(code: String) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = code
	var m := ShaderMaterial.new(); m.shader = sh
	return m


func rebuild_preview() -> void:
	var y := DEFAULT_YAW
	if preview: y = preview.yaw; preview.queue_free()
	preview = Unit.new(); stand.add_child(preview); preview.setup(0, "nut", "", ui.preview_outfit())
	preview.yaw = y; preview.rotation.y = y


func turn_preview(dx: float) -> void:
	if preview == null: return
	preview.yaw = wrapf(preview.yaw + dx, -PI, PI)
	yaw_vel = clampf(dx * 40.0, -9.0, 9.0)


func reset_preview_yaw() -> void:
	yaw_vel = 0.0; yaw_goal = DEFAULT_YAW


func to_menu() -> void:
	mode = "menu"
	Engine.time_scale = 1.0
	_end_story_run()
	_clear_units()
	world.use_arena()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	preview.visible = true
	studio.visible = true
	ui.show_menu()
	sfx.music(false)


# ================================================================ story
func start_story() -> void:
	## the story prologue is the HTML comic, shown in a full-window iframe over the canvas; it sets window.__comicDone when closed
	if has_meta("skip_comic"):
		begin_story_level(); return
	if not OS.has_feature("web") or has_meta("native_comic"):
		# Mac app: the comic pages are pre-rendered pictures shown by the UI itself
		mode = "story"; dragging = false
		ui.show_comic(func(): if mode == "story": begin_story_level())
		return
	var f := FileAccess.open("res://story/prologue.html", FileAccess.READ)
	if f == null: begin_story_level(); return
	var html := f.get_as_text().replace("%%SKIP%%", G.t("m_skip")).replace("%%EXIT%%", G.t("m_start"))
	mode = "story"; dragging = false
	ui.show_story()
	JavaScriptBridge.eval("""(function(h){var o=document.getElementById('storyFrame');if(o)o.remove();window.__comicDone=0;
var f=document.createElement('iframe');f.id='storyFrame';f.setAttribute('allow','fullscreen');
f.style.cssText='position:fixed;left:0;top:0;width:100vw;height:100vh;border:0;z-index:1000;background:#120a1a;opacity:0;transition:opacity .6s';
f.onload=function(){f.style.opacity=1;try{f.contentWindow.focus()}catch(e){}};f.srcdoc=h;
var fe=document.fullscreenElement||document.webkitFullscreenElement;
if(fe&&fe!==document.documentElement&&fe!==document.body){
 /* only the canvas is fullscreen, so an iframe in the page would be hidden behind it: put the whole page in fullscreen instead */
 var e=document.documentElement,r=e.requestFullscreen||e.webkitRequestFullscreen;
 if(r){var p=r.call(e);if(p&&p.catch)p.catch(function(){(document.exitFullscreen||document.webkitExitFullscreen).call(document);});}
 else{(document.exitFullscreen||document.webkitExitFullscreen).call(document);}
}
document.body.appendChild(f);})(%s)""" % JSON.stringify(html), true)


func _poll_story() -> void:
	if int(JavaScriptBridge.eval("window.__comicDone|0", true)) != 1: return
	JavaScriptBridge.eval("(function(){var f=document.getElementById('storyFrame');if(f)f.remove();window.__comicDone=0;var c=document.querySelector('canvas');if(c)c.focus();})()", true)
	begin_story_level()


func begin_story_level() -> void:
	## chapter 1 in the ruined town
	_end_story_run()
	_clear_units()
	world.use_city()
	preview.visible = false; studio.visible = false; cam.fov = 62.0; cam.h_offset = 0.0
	world.env.fog_density = world.fog_base; world.env.ambient_light_energy = 1.05; cam.far = 400.0
	S = {"time": 0.0, "score": [0, 0], "countdown": 0.0, "last_count": 0, "blizzard": 0.0, "next_bliz": 1e9,
		"regen": 0.0, "ended": false, "frozen_by": null, "tut": -1, "tut_t": 0.0, "story": true}
	player = _spawn(0, "nut", "", G.outfit, true)
	player.name_txt = G.t("you")
	story = StoryRun.new(); add_child(story); story.begin(self)
	mode = "play"
	ui.show_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sfx.music(true)


func _end_story_run() -> void:
	if story:
		story.cleanup(); story.queue_free(); story = null
		ui.story_hud(false)


func end_story() -> void:
	if S.is_empty() or S["ended"]: return
	S["ended"] = true
	player.won = true
	if story and is_instance_valid(story.survivor) and not story.survivor.is_frozen(): story.survivor.won = true
	await get_tree().create_timer(1.8).timeout
	if mode != "play" and mode != "pause": return
	mode = "over"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var st: Dictionary = player.get_meta("stats", {"score": 0, "freezes": 0, "midairs": 0})
	var earned: int = 150 + int(st["freezes"]) * 2 + int(st.get("kind", 0)) / 2
	G.add_coins(earned); G.ach_add("victory")
	G.story_done = true; G.ach_add("story"); G.save_game()
	sfx.play("win"); sfx.music(false)
	var tsec: float = S.get("play_t", 0.0)
	_end_story_run()
	studio.visible = true; preview.visible = true; preview.won = true; reset_preview_yaw()
	ui.show_story_over(st, earned, tsec)


func remove_unit(u: Unit) -> void:
	## a defeated story mouse shatters: drop it and everything that still points at it
	for b in balls.duplicate():
		if b["owner"] == u: b["mesh"].queue_free(); balls.erase(b)
	for o in units:
		if o.has_meta("ai") and o.get_meta("ai")["target"] == u: o.get_meta("ai")["target"] = null
	if S.get("frozen_by") == u: S["frozen_by"] = null
	units.erase(u); u.queue_free()


# ================================================================ match
func _clear_units() -> void:
	for u in units: u.queue_free()
	units.clear(); player = null
	for b in balls: b["mesh"].queue_free()
	balls.clear()
	world.clear_built()


func start_match() -> void:
	_end_story_run()
	_clear_units()
	world.use_arena()
	preview.visible = false; studio.visible = false; cam.fov = 62.0; cam.h_offset = 0.0
	world.env.fog_density = world.fog_base; world.env.ambient_light_energy = 0.5; cam.far = 400.0
	S = {"time": MATCH_TIME, "score": [0, 0], "countdown": 3.5, "last_count": 4, "blizzard": 0.0, "next_bliz": randf_range(45, 60),
		"regen": 0.0, "ended": false, "frozen_by": null, "tut": 0 if not G.tut_done else -1, "tut_t": 0.0}
	player = _spawn(0, "nut", "", G.outfit, true)
	player.name_txt = G.t("you")
	for i in 5:
		var u := _spawn(0, "nut", "", G.ally_outfit(G.ALLY_OUTFITS[i], i))
		u.name_txt = G.ally_name(G.ALLY_OUTFITS[i]) if G.ally_name(G.ALLY_OUTFITS[i]) != "" else G.t("nut") + " " + str(i + 1)
	var k := _spawn(1, "king", "general", {"mskin": _rand_mskin()})
	k.name_txt = G.t("king")
	var vs: Array = G.MOUSE_VARIANTS.duplicate(); vs.shuffle()
	for v in vs:
		var u := _spawn(1, "mouse", v, {"mskin": _rand_mskin()})
		u.name_txt = G.t("m_" + v)
	var ia := 0; var ib := 0
	for u in units:
		var i: int = ia if u.team == 0 else ib
		if u.team == 0: ia += 1
		else: ib += 1
		var sx := -23.5 if u.team == 0 else 23.5
		u.position = Vector3(sx + randf_range(-0.8, 0.8), 0, (i - 2.5) * 3.4)
		u.yaw = PI / 2 if u.team == 0 else -PI / 2; u.rotation.y = u.yaw
	player.position = Vector3(-23.5, 0, 3.0)
	cam_yaw = PI / 2; cam_pitch = -0.08
	cam_pos = player.position + Vector3(-4, 2.2, 0)
	mode = "play"
	ui.show_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sfx.mood("battle")


func _rand_mskin() -> String:
	## v41: plain mice, told apart by their colours (no hats, bags or costume pieces)
	return G.MOUSE_COLOURS[randi() % G.MOUSE_COLOURS.size()]


func _spawn(team: int, kind: String, variant: String, outfit: Dictionary, is_player := false) -> Unit:
	var u := Unit.new(); add_child(u); u.setup(team, kind, variant, outfit)
	u.is_player = is_player
	u.threw.connect(_on_threw)
	if not is_player:
		u.set_meta("ai", {"think": 0.0, "throw_t": randf_range(1.0, 2.5), "target": null, "pile": null, "strafe": 1.0 if randf() < 0.5 else -1.0,
			"last": Vector3.ZERO, "stuck": 0.0, "unstick": 0.0, "u": Vector2.ZERO, "charge_for": 0.0, "aim": Vector3.ZERO, "crouch_t": 0.0, "build_cd": randf_range(8, 20)})
	units.append(u)
	return u


func end_match() -> void:
	if S["ended"]: return
	S["ended"] = true
	var sc: Array = S["score"]
	var r := "win" if sc[0] > sc[1] else ("lose" if sc[0] < sc[1] else "draw")
	for u in units:
		if (r == "win" and u.team == 0) or (r == "lose" and u.team == 1): u.won = true
	await get_tree().create_timer(1.6).timeout
	if mode != "play" and mode != "pause": return
	mode = "over"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var st: Dictionary = player.get_meta("stats", {"score": 0, "freezes": 0, "midairs": 0})
	if r == "win": st["score"] += 500; G.ach_add("victory")
	var earned: int = int(round(st["score"] / 25.0)) + (40 if r == "win" else (20 if r == "draw" else 10))
	G.add_coins(earned)
	var is_best: bool = st["score"] > G.best
	if is_best: G.best = st["score"]; G.save_game()
	sfx.play("lose" if r == "lose" else "win")
	sfx.music(false)
	studio.visible = true; preview.visible = true; preview.won = r == "win"; reset_preview_yaw()
	ui.show_over(r, sc, st, earned, is_best)


func _stats(u: Unit) -> Dictionary:
	if not u.has_meta("stats"): u.set_meta("stats", {"score": 0, "freezes": 0, "midairs": 0})
	return u.get_meta("stats")


# ================================================================ input
func _is_phone() -> bool:
	## phones and tablets (an iPad says "Macintosh" but has a touch screen); laptops with a touch screen keep the mouse
	if OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"): return true
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("(/Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent) || (navigator.maxTouchPoints > 1 && /Macintosh/.test(navigator.userAgent))) ? 1 : 0", true)
		return int(r) == 1
	return false


func looking() -> bool:
	## the player is in control of the camera: mouse captured, or a touch screen
	return touch != null or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if mode == "play" and touch and e is InputEventMouse:
		pass                                  # v44: on a touch screen the pad turns the camera, taps only press buttons
	elif mode == "play":
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var s: float = 0.0023 * G.settings["sens"] / 100.0
			cam_yaw -= e.relative.x * s
			cam_pitch = clampf(cam_pitch - e.relative.y * s, -0.75, 0.55)
		elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled(); return
		if e.is_action_pressed("pause") and not has_meta("autotest_dlg"):
			pause(); return
		if e.is_action_pressed("wall") and _active() and not player.is_frozen() and not (story and not story.has_bag):
			if player.snow < Unit.WALL_COST: ui.toast(G.t("wallNo")); sfx.play("deny")
			elif player.start_build(self): sfx.play("build_start"); _tut_event("wall")
			else: sfx.play("deny")
	elif mode == "menu" or mode == "over":
		if e is InputEventMouseButton:
			var mb := e as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT: dragging = mb.pressed; yaw_goal = null
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = clampf(zoom - 0.07, 0.62, 1.2)
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = clampf(zoom + 0.07, 0.62, 1.2)
		elif e is InputEventMouseMotion and dragging:
			turn_preview((e as InputEventMouseMotion).relative.x * 0.011)
	elif mode == "pause" and e.is_action_pressed("pause"):
		resume()
	if e.is_action_pressed("mute"):
		G.settings["mute"] = not G.settings["mute"]; G.save_game(); sfx.apply_volume()


func pause() -> void:
	if mode != "play": return
	mode = "pause"; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; ui.show_pause()
	Engine.time_scale = 1.0


func resume() -> void:
	mode = "play"; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; ui.show_hud()


func _active() -> bool:
	return mode == "play" and S["countdown"] <= 0.0 and not S["ended"] and not (story and story.cutscene)


func _world_active() -> bool:
	## the others keep fighting during story cutscenes on the square
	return mode == "play" and S["countdown"] <= 0.0 and not S["ended"]


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "play" and not has_meta("autotest_dlg"): pause()


# ================================================================ frame
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if mode == "story" and OS.has_feature("web") and not has_meta("native_comic"): _poll_story()
	if mode == "menu" or mode == "over" or mode == "story":
		_menu_cam(dt)
		if preview and preview.visible: _idle_preview(dt); _tick_room(dt)
		_web_auto_quality(dt)
		return
	if mode == "pause":
		return
	_match_clock(dt)
	_web_auto_quality(dt)
	var act := _active()
	# --- player
	var p := player
	if has_meta("autopilot") and get_meta("autopilot"):
		if act: _bot(p, dt)
		cam_yaw = lerp_angle(cam_yaw, p.yaw, dt * 3)
	elif has_meta("autopilot"):
		p.in_move = Vector2.ZERO; p.in_jump = false; p.scooping = has_meta("force_scoop")
	elif not p.is_frozen():
		var f := Input.get_axis("back", "fwd"); var s := Input.get_axis("left", "right")
		var tsprint := false
		if touch:
			var mv := touch.move_vec()
			if mv.length() > 0.05: f = -mv.y; s = mv.x; tsprint = mv.length() > 0.97
		var fwd := Vector2(sin(cam_yaw), cos(cam_yaw)); var rgt := Vector2(-cos(cam_yaw), sin(cam_yaw))
		p.in_move = (fwd * f + rgt * s).limit_length(1.0) if act else Vector2.ZERO
		p.in_sprint = Input.is_action_pressed("sprint") or tsprint
		p.in_crouch = Input.is_action_pressed("crouch")
		p.in_jump = act and Input.is_action_just_pressed("jump")
		if not (story and story.cutscene): p.face_yaw = cam_yaw
		p.scooping = act and Input.is_action_pressed("scoop") and p.building == null and not (story and (story.interacting or not story.armed))
		var sword: bool = story != null and story.ability != null and story.ability.sword_on()
		if act and sword and looking():
			if Input.is_action_just_pressed("throw"): story.ability.swing()
		elif act and looking() and not (story and not story.armed):
			if Input.is_action_just_pressed("throw"):
				if p.snow <= 0: ui.toast(G.t("noammo")); sfx.play("deny")
				elif p.start_charge(): sfx.play("charge")
			if Input.is_action_just_released("throw") and p.charging:
				p.release_throw(aim_point)
		if p.in_sprint and p.sprinting: _tut_event("sprint")
		if p.crouch: _tut_event("crouch")
	var wact := _world_active()
	var t0 := Time.get_ticks_usec()
	for u in units:
		if u != p and wact: _bot(u, dt)
		elif u == p: pass
		elif u != p:
			u.in_move = Vector2.ZERO; u.scooping = false
	var t1 := Time.get_ticks_usec()
	if story: story.tick(dt)
	var t2 := Time.get_ticks_usec()
	if world.in_city: world.tick_city(dt, player.position)
	for u in units: u.tick(dt, self)
	var t3 := Time.get_ticks_usec()
	_unit_separation()
	_update_balls(dt)
	_update_fx(dt)
	_camera(dt / maxf(Engine.time_scale, 0.05))
	var t4 := Time.get_ticks_usec()
	_aim()
	var t5 := Time.get_ticks_usec()
	ui.update_hud(dt)
	var t6 := Time.get_ticks_usec()
	if has_meta("spawn_timing") and t6 - t0 > 40000:
		print("SLOWPROC bots=%.1f story=%.1f units=%.1f fx_cam=%.1f aim=%.1f hud=%.1f" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0, (t5 - t4) / 1000.0, (t6 - t5) / 1000.0])
	if has_meta("prof"):
		var pr: Array = get_meta("prof")
		var d := [t1 - t0, t2 - t1, t3 - t2, t4 - t3, t5 - t4, t6 - t5]
		for i in d.size(): pr[i] += d[i]
		pr[6] += 1


func _idle_preview(dt: float) -> void:
	preview.in_move = Vector2.ZERO
	preview.rotation.y = preview.yaw
	if yaw_goal != null:
		var d := angle_difference(preview.yaw, yaw_goal)
		preview.yaw += d * minf(1.0, dt * 7.0)
		if absf(d) < 0.01: yaw_goal = null
	elif not dragging and absf(yaw_vel) > 0.01:
		preview.yaw = wrapf(preview.yaw + yaw_vel * dt, -PI, PI); yaw_vel *= exp(-dt * 3.5)
	preview.tick(dt, self)


var fps_t := 0.0
var fps_n := 0
var web_noauto := false
var web_perf := false
var perf_t := 0.0


func _web_auto_quality(dt: float) -> void:
	if web_perf:
		var now := Time.get_ticks_msec() / 1000.0
		if now - perf_t > 3.0:
			perf_t = now
			print("PERF mode=%s fps=%d draws=%d objects=%d prims=%d" % [mode, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	## browser only: average the frame rate over 4 s of play; below 45 FPS step the 3D resolution and snow down (up to 3 times).
	## Shadows/glow are never toggled here: on WebGL that recompiles shaders and stalls for seconds. ?noauto disables it.
	if not OS.has_feature("web") or not _active() or web_noauto: return
	fps_t += dt; fps_n += 1
	if fps_t < 4.0: return
	var fps := fps_n / fps_t
	fps_t = 0.0; fps_n = 0
	if fps < 45.0 and world.web_lower(): print("web quality lowered to ", world.web_level, " at ", snappedf(fps, 0.1), " fps")


func _match_clock(dt: float) -> void:
	if S["countdown"] > 0.0:
		S["countdown"] -= dt
		var n := int(ceil(S["countdown"]))
		if n != S["last_count"]:
			S["last_count"] = n
			if n > 0: ui.big(str(n) if n <= 3 else G.t("ready")); sfx.play("beep")
			else: ui.big(G.t("go"), 0.9); sfx.play("go")
	elif not S["ended"]:
		if S.has("story"): S["play_t"] = S.get("play_t", 0.0) + dt
		else:
			S["time"] -= dt
			if S["time"] <= 0.0: S["time"] = 0.0; end_match()
	if _active() and not S.has("story"):
		S["next_bliz"] -= dt
		if S["next_bliz"] <= 0.0:
			S["blizzard"] = 14.0; S["next_bliz"] = randf_range(55, 70); ui.big(G.t("blizzard"), 2.5); sfx.play("wind")
		if S["tut"] >= 0: _tutorial(dt)
	if _active() and S.has("story") and S["tut"] >= 0: _tutorial(dt)
	S["blizzard"] = maxf(0.0, S["blizzard"] - dt)
	S["regen"] -= dt
	if S["regen"] <= 0.0:
		S["regen"] = 0.8 if S["blizzard"] > 0 else 3.0
		for pl in world.piles:
			if pl["amount"] < pl["max"] and randf() < 0.5: pl["amount"] += 1; world.update_pile(pl)
	var fog_t := 0.034 if S["blizzard"] > 0 else world.fog_base
	world.env.fog_density = lerpf(world.env.fog_density, fog_t, dt * 1.5)
	(world.snow.process_material as ParticleProcessMaterial).direction = Vector3(1.4 if S["blizzard"] > 0 else 0.15, -1, 0.3 if S["blizzard"] > 0 else 0)


# ---------------- tutorial: short contextual hints in the first match
const TUT := ["hint_go", "hint_throw", "hint_sprint", "hint_crouch", "hint_scoop", "hint_wall"]
const TUT_EV := ["", "throw", "sprint", "crouch", "scoop", "wall"]

func _tutorial(dt: float) -> void:
	S["tut_t"] += dt
	var i: int = S["tut"]
	if i >= TUT.size(): S["tut"] = -1; G.tut_done = true; G.save_game(); ui.hint(""); return
	ui.hint(G.t(TUT[i]))
	if i == 0 and S["tut_t"] > 4.0: _tut_next()
	elif S["tut_t"] > 14.0: _tut_next()


func _tut_event(ev: String) -> void:
	if S.is_empty() or S["tut"] < 0 or S["tut"] >= TUT_EV.size(): return
	if TUT_EV[S["tut"]] == ev and S["tut_t"] > 0.8: _tut_next()


func _tut_next() -> void:
	S["tut"] += 1; S["tut_t"] = 0.0; sfx.play("tick")


# ================================================================ camera & aim
## camera shots for the side screens: [eye, look target] in studio space, fov, where the target sits on screen
const SHOTS := {
	"settings": [Vector3(-0.5, 2.5, 1.9), Vector3(2.6, 3.3, -6.0), 44.0, 0.2],      # the frosty window
	"howto": [Vector3(-0.4, 1.7, 1.3), Vector3(-3.4, 1.25, -5.6), 42.0, 0.2],       # the fireplace
	"ach": [Vector3(1.2, 2.5, 3.4), Vector3(3.0, 2.3, -4.6), 52.0, 0.0],            # the tree
}
var cam_look := Vector3.ZERO
var focus_cur := Vector2(0, 1)
var stage_ball: Node3D
var stage_light: OmniLight3D
var glow_col := Color(0, 0, 0, 0)


func show_ball(id) -> void:
	## v34: the selected snowball skin floats and circles next to the nutcracker on his stand
	if stage_ball: stage_ball.queue_free(); stage_ball = null
	if id == null: return
	stage_ball = Node3D.new(); studio.add_child(stage_ball)
	var mi := MeshInstance3D.new(); mi.mesh = ball_mesh_of(id); mi.scale = Vector3.ONE * (0.16 / BALL_R); stage_ball.add_child(mi)
	var d := G.ball_def(id)
	if d.has("trail"):
		_trail(mi, d["trail"])
		var pe := mi.get_child(0) as CPUParticles3D
		pe.amount = 40; pe.lifetime = 0.8; (pe.mesh as QuadMesh).size = Vector2(0.028, 0.028)


func _stage_fx(dt: float) -> void:
	if stage_light == null:
		stage_light = OmniLight3D.new(); studio.add_child(stage_light); stage_light.position = Vector3(0, PODIUM_H + 0.35, 1.15)
		stage_light.omni_range = 2.8; stage_light.light_energy = 0.0
	var on := ui.shop.visible and glow_col.a > 0.0
	stage_light.light_energy = move_toward(stage_light.light_energy, 1.3 if on else 0.0, dt * 2.5)
	if on: stage_light.light_color = stage_light.light_color.lerp(Color(glow_col, 1.0), minf(1.0, dt * 4.0))
	if stage_ball:
		stage_ball.visible = ui.shop.visible
		var t := menu_t * 1.7
		stage_ball.position = Vector3(0.78 + cos(t) * 0.12, PODIUM_H + 1.0 + sin(menu_t * 2.3) * 0.06, 0.35 + sin(t) * 0.12)
		stage_ball.rotation.y += dt * 1.4; stage_ball.rotation.x += dt * 0.6


func _menu_cam(dt: float) -> void:
	menu_t += dt
	if has_meta("cam_lock"): return
	var shot: String = ui.cam_shot
	var target := STUDIO + Vector3(0, PODIUM_H + 0.8, 0)
	var want: Vector3
	var fov := 30.0
	var frac: float = ui.menu_cam_offset()
	if SHOTS.has(shot):
		var sh: Array = SHOTS[shot]
		var sway := Vector3(sin(menu_t * 0.17) * 0.06, sin(menu_t * 0.23) * 0.03, 0)
		want = STUDIO + sh[0] + sway; target = STUDIO + sh[1]; fov = sh[2]; frac = sh[3]
	else:
		var a := sin(menu_t * 0.13) * 0.05
		# v34: in the shop the camera moves in on the part the selected thing is worn on
		var fz: Vector2 = ui.cam_focus if ui.shop.visible else Vector2(0, 1)
		focus_cur = focus_cur.lerp(fz, minf(1.0, dt * 2.6))
		target += Vector3(0, focus_cur.x, 0)
		var d := 6.4 * zoom * focus_cur.y
		want = target + Vector3(sin(a) * d, 0.5 * focus_cur.y + sin(menu_t * 0.21) * 0.03, cos(a) * d)
	_stage_fx(dt)
	var far := cam.global_position.distance_to(want) > 14.0 or cam.fov > 60.0
	var k := minf(1.0, dt * 3.2)
	cam.global_position = want if far else cam.global_position.lerp(want, k)
	cam_look = target if far else cam_look.lerp(target, k)
	cam.look_at(cam_look)
	cam.fov = fov if far else lerpf(cam.fov, fov, k)
	# ui gives where the subject should stand as a fraction of screen width from centre (+ = right)
	var vis_w := 2.0 * cam.global_position.distance_to(cam_look) * tan(deg_to_rad(cam.fov) * 0.5) * get_viewport().get_visible_rect().size.aspect()
	cam.h_offset = lerpf(cam.h_offset, -frac * vis_w, k)


func _camera(dt: float) -> void:
	if has_meta("cam_lock"): return
	var p := player
	var crouch_drop := 0.45 * p.crouch_amt
	var piv := p.position + Vector3(0, 1.62 * p.scale_k / 0.78 - crouch_drop, 0)
	var fwd := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch))
	var rgt := Vector3(-cos(cam_yaw), 0, sin(cam_yaw))
	var zoom := 3.4 - 0.7 * (p.charge if p.charging else 0.0)
	if p.sprinting: zoom += 0.5
	var want := piv - fwd * zoom + rgt * 0.72 + Vector3(0, 0.25, 0)
	# keep the camera out of walls: pull in towards the pivot
	for w in world.walls:
		var r: Array = w.seg_dist(want.x, want.z)
		if r[0] < 0.4 and want.y < w.h + 0.2:
			want.y = maxf(want.y, w.h + 0.35)
	want.y = maxf(want.y, 0.35)
	var k := 0
	if world.in_room(p.position):
		want = world.room_clamp(want)
	else:
		while world.in_box(want) and k < 12: want = want.lerp(piv, 0.18); k += 1
	cam_pos = cam_pos.lerp(want, minf(1.0, dt * 18))
	cam.h_offset = 0
	cam.global_position = cam_pos
	cam.look_at(cam_pos + fwd)
	var target_fov := 70.0 if p.sprinting else (56.0 if p.charging else 62.0)
	cam.fov = lerpf(cam.fov, target_fov, dt * 5)
	if cam_shake > 0.0:
		cam_shake = maxf(0.0, cam_shake - dt * 2.5)
		cam.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * cam_shake * 0.08


func _aim() -> void:
	var o := cam.global_position
	var d := -cam.global_transform.basis.z
	var best := 90.0
	aim_on_enemy = false
	# ground
	if d.y < -0.001: best = minf(best, -o.y / d.y)
	# walls (vertical strips) and props
	for w in world.walls:
		var t := _ray_wall(o, d, w)
		if t > 0.3 and t < best: best = t
	for c in world.colliders:
		var t := _ray_cyl(o, d, Vector3(c["x"], 0, c["z"]), c["r"], c["h"])
		if t > 0.3 and t < best: best = t
	var tb := world.ray_boxes(o, d)
	if tb > 0.3 and tb < best: best = tb
	for u in units:
		if u == player: continue
		var t := _ray_cyl(o, d, u.position, u.hit_r + 0.1, u.hit_h())
		if t > 0.3 and t < best:
			best = t; aim_on_enemy = u.team != player.team and not u.is_frozen()
	aim_point = o + d * best
	aim_unit = null
	# v32: gentle aim assist — an enemy a hair off the crosshair (and not behind cover) gets the ball, with a little lead
	if not aim_on_enemy and player:
		var bd := 1e9
		for u in units:
			if u.team == player.team or u.is_frozen() or u.has_meta("gone") or not u.visible: continue
			if story and not story.can_hit(u): continue
			var c: Vector3 = u.position + Vector3(0, u.hit_h() * 0.6, 0)
			var v := c - o; var dist := v.length()
			if dist > 48.0 or dist > best + 1.5: continue
			var tol := maxf(deg_to_rad(3.0), atan2(0.95 + u.hit_r, dist))       # v40: a touch more forgiving
			var ang := v.angle_to(d)
			if ang < tol and ang < bd: bd = ang; aim_unit = u
		if aim_unit:
			aim_on_enemy = true
	elif aim_on_enemy:
		for u in units:
			if u != player and u.team != player.team and _ray_cyl(o, d, u.position, u.hit_r + 0.1, u.hit_h()) > 0.0: aim_unit = u; break
	if aim_unit and player:
		var c2: Vector3 = aim_unit.position + Vector3(0, aim_unit.hit_h() * 0.55, 0)
		if not aim_on_enemy or (c2 - aim_point).length() < 2.5:
			# v40: lead the target by the ball's real flight time (same ballistics as the throw), refined twice
			var from := player.position + Vector3(0, player.height * 0.82, 0) + Vector3(-cos(cam_yaw), 0, sin(cam_yaw)) * 0.25
			var hv2 := Vector3(aim_unit.vel.x, 0, aim_unit.vel.z)
			var tgt := c2
			for _i in 2:
				var spd: float = player.throw_speed(from, tgt, G_BALL)
				var bv := Unit.ballistic(from, tgt, spd, G_BALL)
				var tf := Vector2(tgt.x - from.x, tgt.z - from.z).length() / maxf(Vector2(bv.x, bv.z).length(), 0.1)
				tgt = c2 + hv2 * clampf(tf, 0.0, 1.6) * 0.9
			aim_point = tgt
	_traj_update()


func _traj_update() -> void:
	## v32: a dotted arc shows where the ball goes while winding up
	if traj == null:
		traj = MultiMeshInstance3D.new(); traj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
		var sm := SphereMesh.new(); sm.radius = 0.07; sm.height = 0.14; sm.radial_segments = 8; sm.rings = 4
		var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.vertex_color_use_as_albedo = true; mt.no_depth_test = false
		sm.material = mt; mm.mesh = sm; mm.instance_count = 28; traj.multimesh = mm
		add_child(traj)
	var p := player
	traj.visible = mode == "play" and p != null and p.charging and not p.is_frozen()
	if not traj.visible: return
	var from := p.position + Vector3(0, p.height * 0.82, 0) + Vector3(-cos(cam_yaw), 0, sin(cam_yaw)) * 0.25
	var spd: float = p.throw_speed(from, aim_point, G_BALL)
	var v := Unit.ballistic(from, aim_point, spd, G_BALL)
	var hd := Vector2(aim_point.x - from.x, aim_point.z - from.z).length()
	var hv := maxf(Vector2(v.x, v.z).length(), 0.1)
	var t_end := hd / hv
	var mm := traj.multimesh
	var col := Color(1.0, 0.45, 0.35) if aim_on_enemy else Color(0.45, 0.8, 1.0)
	for i in mm.instance_count:
		var f := float(i + 1) / mm.instance_count
		var t := t_end * f
		var pos := from + v * t + Vector3(0, -0.5 * G_BALL * t * t, 0)
		var sc := lerpf(0.7, 1.25, f) * (1.6 if i == mm.instance_count - 1 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), pos))
		mm.set_instance_color(i, Color(col, (0.45 + 0.5 * f) * (0.6 + 0.4 * p.charge)))


func _ray_cyl(o: Vector3, d: Vector3, c: Vector3, r: float, h: float) -> float:
	var ox := o.x - c.x; var oz := o.z - c.z
	var a := d.x * d.x + d.z * d.z
	if a < 1e-6: return -1.0
	var b := 2.0 * (ox * d.x + oz * d.z)
	var cc := ox * ox + oz * oz - r * r
	var disc := b * b - 4 * a * cc
	if disc < 0: return -1.0
	var t := (-b - sqrt(disc)) / (2 * a)
	var y := o.y + d.y * t
	if y < c.y or y > c.y + h: return -1.0
	return t


func _ray_wall(o: Vector3, d: Vector3, w: SnowWall) -> float:
	if w.h <= 0.05: return -1.0
	var e := w.b - w.a
	var n := Vector2(-e.y, e.x).normalized()
	var dn := d.x * n.x + d.z * n.y
	if absf(dn) < 1e-5: return -1.0
	var t := ((w.a.x - o.x) * n.x + (w.a.y - o.z) * n.y) / dn
	var p := Vector2(o.x + d.x * t, o.z + d.z * t)
	var u := (p - w.a).dot(e) / e.length_squared()
	var y := o.y + d.y * t
	if u < -0.05 or u > 1.05 or y < 0 or y > w.h: return -1.0
	return t


# ================================================================ physics helpers (called by units)
func collide(u: Unit) -> void:
	if u == preview: return
	var r := u.hit_r
	for w in world.walls:
		if u.position.y > w.h - 0.1: continue
		var res: Array = w.seg_dist(u.position.x, u.position.z)
		var dist: float = res[0]
		var lim := r + 0.28
		if dist < lim:
			var c: Vector2 = res[1]
			var n := (Vector2(u.position.x, u.position.z) - c)
			n = n.normalized() if n.length() > 0.001 else Vector2(1, 0)
			u.position.x = c.x + n.x * lim; u.position.z = c.y + n.y * lim
	for c in world.colliders:
		var dx: float = u.position.x - c["x"]; var dz: float = u.position.z - c["z"]
		var dd := sqrt(dx * dx + dz * dz); var lim: float = c["r"] + r
		if dd < lim and dd > 0.001 and u.position.y < c["h"]:
			u.position.x = c["x"] + dx / dd * lim; u.position.z = c["z"] + dz / dd * lim
	for p in world.piles:                                   # snow piles are solid little mounds
		var sc: float = (p["mesh"] as MeshInstance3D).scale.x
		var lim2: float = 1.3 * sc + r * 0.95
		var dx2: float = u.position.x - p["pos"].x; var dz2: float = u.position.z - p["pos"].z
		var d2 := sqrt(dx2 * dx2 + dz2 * dz2)
		if d2 < lim2 and d2 > 0.001 and u.position.y < 0.9 * sc:
			u.position.x = p["pos"].x + dx2 / d2 * lim2; u.position.z = p["pos"].z + dz2 / d2 * lim2
	var cp := world.clamp_walk(u.position, r * 0.6)
	u.position.x = cp.x; u.position.z = cp.z


func _unit_separation() -> void:
	for i in units.size():
		for j in range(i + 1, units.size()):
			var a: Unit = units[i]; var b: Unit = units[j]
			var dx := b.position.x - a.position.x; var dz := b.position.z - a.position.z
			var d := sqrt(dx * dx + dz * dz)
			if d < 0.85 and d > 0.001:
				var push := (0.85 - d) * 0.5
				a.position.x -= dx / d * push; a.position.z -= dz / d * push
				b.position.x += dx / d * push; b.position.z += dz / d * push


func near_pile(pos: Vector3):
	for p in world.piles:
		if Vector2(pos.x - p["pos"].x, pos.z - p["pos"].z).length() < 2.3 and p["amount"] > 0: return p
	return null


func can_build(c: Vector3) -> bool:
	if absf(c.x) > World.AX - 1 or absf(c.z) > World.AZ - 1: return false
	for w in world.walls:
		if (w.seg_dist(c.x, c.z)[0] as float) < 0.9: return false
	for o in world.colliders:
		if Vector2(c.x - o["x"], c.z - o["z"]).length() < o["r"] + 1.2: return false
	return true


func on_scoop(u: Unit) -> void:
	if u == player: sfx.play("scoop"); _tut_event("scoop")
	_burst(u.position + Vector3(sin(u.yaw), 0.1, cos(u.yaw)) * 0.7, 6, 1.6)


func wall_pack(w: SnowWall) -> void:
	var p := w.top_point()
	_burst(p, 10, 2.0)
	sfx.play("pat", _vol(p))


func on_jump(u: Unit) -> void:
	if u == player: sfx.play("jump")


func on_land(u: Unit) -> void:
	_burst(u.position + Vector3(0, 0.05, 0), 8, 1.4)
	if u == player: sfx.play("land")


func thaw(u: Unit) -> void:
	u.unfreeze(); u.hp = u.max_hp
	u.play_gesture("shake", 0.8)
	if u == player: ui.frost_screen(false)
	_burst(u.position + Vector3(0, 1, 0), 18, 3)
	sfx.play("thaw", _vol(u.position))
	if story: story.on_thaw(u)


func _vol(p: Vector3) -> float:
	if player == null: return 0.5
	return clampf(1.0 - p.distance_to(player.position) / 40.0, 0.08, 1.0)


# ================================================================ snowballs
var ball_cache := {}
func ball_mesh_of(id) -> Mesh:
	## v34: snowball skins (the player's own snowballs)
	if id == null or id == "ball_snow": return ball_mesh
	if not ball_cache.has(id):
		var d := G.ball_def(id)
		if d.is_empty(): return ball_mesh
		var sm := SphereMesh.new(); sm.radius = BALL_R; sm.height = BALL_R * 2; sm.radial_segments = 16; sm.rings = 8
		sm.material = ball_material(d); ball_cache[id] = sm
	return ball_cache[id]


static func ball_material(d: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = d["c"]; m.roughness = d.get("rough", 0.6); m.metallic = d.get("metal", 0.0)
	if d.has("e"):
		m.emission_enabled = true; m.emission = d["e"]; m.emission_energy_multiplier = d.get("ee", 1.0)
	if d.has("pat"):
		m.albedo_color = Color(1, 1, 1)
		var img := Image.create(64, 32, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new(); rng.seed = 7
		for y in 32:
			for x in 64:
				var c: Color = d["c"]
				if d["pat"] == "stripes" and ((x + y * 2) / 6) % 2 == 0: c = d["c2"]
				img.set_pixel(x, y, c)
		if d["pat"] == "stars":
			for k in 26:
				var x := rng.randi() % 64; var y := 3 + rng.randi() % 26
				img.set_pixel(x, y, d["c2"])
				if k % 3 == 0:
					for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						img.set_pixel(posmod(x + o.x, 64), y + o.y, (d["c2"] as Color).lerp(d["c"], 0.4))
		m.albedo_texture = ImageTexture.create_from_image(img)
		if d.has("e"): m.emission_texture = m.albedo_texture; m.emission = Color(1, 1, 1); m.emission_energy_multiplier = d.get("ee", 1.0) * 0.22
	return m


func _on_threw(u: Unit, from: Vector3, v: Vector3) -> void:
	var bid = G.outfit.get("ball") if u == player else null
	var bd: Dictionary = G.ball_def(bid) if bid != null else {}
	var m := MeshInstance3D.new(); m.mesh = ball_mesh_of(bid); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m); m.global_position = from
	if bd.has("trail"): _trail(m, bd["trail"])
	elif u.trail_col.a > 0.0: _trail(m, u.trail_col)
	elif u == player and Engine.time_scale < 0.9: _trail(m, Color(0.55, 0.8, 1.0))
	balls.append({"pos": from, "vel": v, "owner": u, "life": 5.0, "mesh": m})
	sfx.play("throw", 1.0 if u == player else _vol(u.position) * 0.7)
	if u == player: _tut_event("throw")


func _trail(m: Node3D, col: Color) -> void:
	## rare outfits: a glittering trail behind the snowball, in the outfit's colour
	var e := CPUParticles3D.new(); m.add_child(e)
	var q := QuadMesh.new(); q.size = Vector2(0.09, 0.09)
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.albedo_color = col; q.material = mt; e.mesh = q
	e.amount = 28; e.lifetime = 0.45; e.local_coords = false; e.spread = 180; e.initial_velocity_min = 0.05; e.initial_velocity_max = 0.3
	e.gravity = Vector3(0, -0.4, 0)
	var cr := Curve.new(); cr.add_point(Vector2(0, 1.0)); cr.add_point(Vector2(1, 0.0)); e.scale_amount_curve = cr


func _update_balls(dt: float) -> void:
	var keep: Array = []
	for b in balls:
		var hit := false
		var steps := 3
		for _s in steps:
			var h := dt / steps
			b["vel"].y -= G_BALL * h
			b["pos"] += b["vel"] * h
			var p: Vector3 = b["pos"]
			if p.y <= 0.05: _splat(p); hit = true; break
			if world.ball_out(p): hit = true; break
			if world.in_box(p): _splat(p); hit = true; break
			for w in world.walls:
				if p.y < w.h and (w.seg_dist(p.x, p.z)[0] as float) < 0.22 + BALL_R:
					hit = true; _splat(p)
					if w.built and w.damage():
						world.remove_wall(w)
						_burst(p, 22, 3.5)
					sfx.play("thud", _vol(p))
					break
			if hit: break
			for c in world.colliders:
				if p.y < c["h"] and Vector2(p.x - c["x"], p.z - c["z"]).length() < c["r"] * 0.8 + BALL_R:
					hit = true; _splat(p); break
			if hit: break
			for u: Unit in units:
				if u == b["owner"] or u.is_frozen(): continue
				var dx := p.x - u.position.x; var dz := p.z - u.position.z
				var hr: float = u.hit_r + BALL_R + (0.22 if story and b["owner"] == player and u.team == 1 else 0.0)    # v43: a bit more forgiving on mice
				if dx * dx + dz * dz < hr * hr and p.y > u.position.y and p.y < u.position.y + u.hit_h():
					hit = true
					if u.team != b["owner"].team: _hit_unit(u, b["owner"], p)
					else: _splat(p)
					break
			if hit: break
		b["life"] -= dt
		if hit or b["life"] <= 0:
			b["mesh"].queue_free()
		else:
			b["mesh"].global_position = b["pos"]
			keep.append(b)
	balls = keep


func _hit_unit(u: Unit, by: Unit, p: Vector3) -> void:
	if story and not story.can_hit(u): _splat(p); return
	var midair := not u.on_ground
	u.hp -= 1
	if story: story.on_hit(u, by)
	_burst(p, 16, 3)
	if by == player: ui.hitmark(); sfx.play("marker")
	if u.hp <= 0:
		_freeze(u, by, midair)
	else:
		u.hit_t = 0.0
		if u == player: ui.frost_hit()
		if by == player: _stats(by)["score"] += 30; ui.pop(G.t("bossHit") if story else G.t("kingHit"))
		sfx.play("splat", _vol(u.position))


func _freeze(u: Unit, by: Unit, midair: bool) -> void:
	u.freeze()
	if u == player: ui.frost_screen(true)
	_burst(u.position + Vector3(0, 1, 0), 28, 4)
	S["score"][by.team] += 3 if u.kind == "king" else 1
	var st := _stats(by); st["freezes"] += 1
	if by == player and u.team != player.team: G.ach_add("freeze5"); G.ach_add("freeze50")
	if midair: st["midairs"] += 1
	if by == player:
		st["score"] += 300 if u.kind == "king" else 100
		if midair: st["score"] += 50
		if not (story and u.kind == "king"): ui.pop(G.t("kingFreeze") if u.kind == "king" else (G.t("midair") if midair else G.t("freeze")))
	if u == player:
		sfx.play("hitme"); S["frozen_by"] = by; cam_shake = 1.0
	sfx.play("freeze", 1.0 if (u == player or by == player) else _vol(u.position))
	ui.feed(by, u, midair)
	if story: story.on_freeze(u, by); return
	if S["score"][0] >= SCORE_LIMIT or S["score"][1] >= SCORE_LIMIT: end_match()


func _splat(p: Vector3) -> void:
	_burst(p, 9, 2.2)
	sfx.play("splat", _vol(p) * 0.6)


# ================================================================ effects: little snow bursts (pooled CPU particles)
func _burst(p: Vector3, n: int, spd: float) -> void:
	var e := CPUParticles3D.new()
	e.one_shot = true; e.emitting = false; e.amount = n; e.lifetime = 0.7; e.explosiveness = 1.0
	e.direction = Vector3.UP; e.spread = 70; e.initial_velocity_min = spd * 0.4; e.initial_velocity_max = spd
	e.gravity = Vector3(0, -9, 0); e.scale_amount_min = 0.5; e.scale_amount_max = 1.2
	var q := QuadMesh.new(); q.size = Vector2(0.09, 0.09); q.material = burst_mat
	e.mesh = q
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0)); e.color_ramp = g
	add_child(e); e.global_position = p; e.emitting = true
	fx.append({"n": e, "t": 1.0})


func _update_fx(dt: float) -> void:
	var keep: Array = []
	for f in fx:
		f["t"] -= dt
		if f["t"] <= 0: f["n"].queue_free()
		else: keep.append(f)
	fx = keep


# ================================================================ bots
func _bot(u: Unit, dt: float) -> void:
	if u.is_frozen() or u.won: u.in_move = Vector2.ZERO; return
	if story and story.bot(u, dt): return
	var ai: Dictionary = u.get_meta("ai")
	ai["think"] -= dt; ai["throw_t"] -= dt; ai["build_cd"] -= dt
	var jump := false
	if ai["think"] <= 0.0:
		ai["think"] = randf_range(0.25, 0.45)
		var best: Unit = null; var bd := 1e9
		for e in units:
			if e.team == u.team or e.is_frozen(): continue
			if story and not story.can_target(u, e): continue
			var d: float = u.position.distance_to(e.position) + (-3.0 if e.is_player else 0.0)
			if d < bd: bd = d; best = e
		ai["target"] = best
		if u.snow == 0 or (u.snow < 2 and best == null): ai["pile"] = _nearest_pile(u)
		elif u.snow >= 5: ai["pile"] = null
		if randf() < 0.25: ai["strafe"] *= -1
		if randf() < 0.04 and u.on_ground and not u.charging and u.building == null: jump = true
		if (ai["last"] as Vector3).distance_to(u.position) < 0.25 and not u.scooping and u.building == null: ai["stuck"] += 0.35
		else: ai["stuck"] = 0.0
		ai["last"] = u.position
		if ai["stuck"] > 0.7:
			ai["unstick"] = 1.0; var a := randf() * TAU; ai["u"] = Vector2(cos(a), sin(a)); ai["stuck"] = 0.0
		# take cover: crouch for a moment when an enemy is winding up nearby and there's a wall in between
		if best and best.charging and _wall_between(u.position, best.position) and randf() < 0.6: ai["crouch_t"] = randf_range(0.8, 1.6)
	u.in_jump = jump
	var w := Vector2.ZERO
	var need_snow: bool = u.snow == 0 or (ai["pile"] != null and u.snow < 5)
	u.scooping = false
	u.in_sprint = false
	var tg: Unit = ai["target"]
	if u.building:
		w = Vector2.ZERO
	elif ai["unstick"] > 0.0:
		ai["unstick"] -= dt; w = ai["u"]
	elif need_snow:
		var pl = ai["pile"]
		if pl and pl["amount"] > 0:
			var d := Vector2(pl["pos"].x - u.position.x, pl["pos"].z - u.position.z)
			if d.length() > 1.9: w = world.route(u.position, pl["pos"]); u.in_sprint = d.length() > 9 and u.stamina > 0.5
			else: u.scooping = true
		else: u.scooping = true
	elif tg:
		var d := Vector2(tg.position.x - u.position.x, tg.position.z - u.position.z)
		var dist := d.length(); var n := d / maxf(dist, 0.01)
		var want := 14.0 if u.kind == "king" else (9.0 if story and u.team == 1 else 16.0)    # v43: story mice come closer — easier to hit
		var k := 1.0 if dist > want + 4 else (-1.0 if dist < want - 5 else 0.0)
		w = n * k + Vector2(-n.y, n.x) * ai["strafe"] * 0.8
		if story and k > 0.0 and not story.no_route:
			var rd := world.route(u.position, tg.position)
			if rd.dot(n) < 0.98: w = rd + Vector2(-rd.y, rd.x) * ai["strafe"] * 0.25
		u.in_sprint = dist > want + 12 and u.stamina > 0.6
		u.face_yaw = atan2(n.x, n.y); u.aiming = true
		# build a wall facing the enemy now and then
		if ai["build_cd"] <= 0.0 and u.snow >= Unit.WALL_COST + 2 and dist > 10 and dist < 24 and not u.charging:
			ai["build_cd"] = randf_range(18, 32)
			u.yaw = atan2(n.x, n.y)
			u.start_build(self)
	elif story:
		w = story.idle_move(u)
	else:
		w = Vector2(1 if u.team == 0 else -1, 0)
	if tg == null: u.aiming = false
	u.in_move = w.limit_length(1.0) * (0.0 if u.scooping else (0.85 if u.kind == "king" else 1.0))
	if story and u.team == 1 and u.kind != "king":
		# v43: story mice are slow and steady — no sprint, no hops, little side-stepping — so they are easy to hit
		u.in_jump = false; u.in_sprint = false
		if tg and not need_snow and ai["unstick"] <= 0.0:
			var d2 := Vector2(tg.position.x - u.position.x, tg.position.z - u.position.z).normalized()
			var side := Vector2(-d2.y, d2.x)
			u.in_move -= side * u.in_move.dot(side) * 0.75
		u.in_move *= 0.5
	ai["crouch_t"] = maxf(0.0, ai["crouch_t"] - dt)
	u.in_crouch = ai["crouch_t"] > 0.0
	# throwing: wind up, then release at a led, slightly noisy aim point
	if u.charging:
		ai["charge_for"] -= dt
		if ai["charge_for"] <= 0.0 and tg:
			var dist := u.position.distance_to(tg.position)
			var flight := dist / ((19.0 + 14.0 * u.charge) * 0.85)
			var lead := flight if randf() < 0.5 else 0.0
			var err := 0.6 + dist * 0.09
			var aim := Vector3(tg.position.x + tg.vel.x * lead + randf_range(-err, err), tg.position.y + tg.hit_h() * 0.55 + randf_range(-err, err) * 0.4,
				tg.position.z + tg.vel.z * lead + randf_range(-err, err))
			u.face_yaw = atan2(aim.x - u.position.x, aim.z - u.position.z)
			u.release_throw(aim)
			ai["throw_t"] = randf_range(1.4, 2.4) if u.kind == "king" else randf_range(1.9, 3.4)
		elif tg == null: u.cancel_charge()
	elif tg and u.snow > 0 and ai["throw_t"] <= 0.0 and not u.scooping and u.building == null and u.cooldown <= 0.0:
		var dist := u.position.distance_to(tg.position)
		if dist < 30:
			if u.start_charge(): ai["charge_for"] = clampf(dist / 30.0, 0.15, 0.85) * 0.9 + randf_range(0.0, 0.15)
			ai["crouch_t"] = 0.0


func _nearest_pile(u: Unit):
	var best = null; var bd := 1e9
	for p in world.piles:
		if p["amount"] <= 0: continue
		var d: float = u.position.distance_to(p["pos"])
		if d < bd: bd = d; best = p
	return best


func _wall_between(a: Vector3, b: Vector3) -> bool:
	for w in world.walls:
		if w.h < 0.9: continue
		var r: Array = w.seg_dist(a.x, a.z)
		if r[0] < 1.6:
			var c: Vector2 = r[1]
			if (Vector2(b.x, b.z) - c).dot(c - Vector2(a.x, a.z)) > 0: return true
	return false
