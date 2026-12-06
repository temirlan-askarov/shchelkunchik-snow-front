extends Node
## Debug only: `Godot --path . -- --chars=<dir>` exports every character exactly as the game dresses it
## (all nutcracker uniforms, shop sets, story allies, every mouse type × mouse skin, the Mouse King, the Creator)
## to <dir>/<group>/<name>.glb plus a preview PNG next to each, then quits.

var dir := ""
var vp: SubViewport
var cam: Camera3D
var stage: Node3D


func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(640, 820); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.transparent_bg = false
	add_child(vp)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.13, 0.15, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.78, 0.9); env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env; vp.add_child(we)
	var key := DirectionalLight3D.new(); key.rotation_degrees = Vector3(-35, 30, 0); key.light_energy = 1.0; key.shadow_enabled = true; vp.add_child(key)
	var rim := DirectionalLight3D.new(); rim.rotation_degrees = Vector3(-20, 200, 0); rim.light_energy = 0.6; rim.light_color = Color(0.7, 0.8, 1.0); vp.add_child(rim)
	cam = Camera3D.new(); cam.fov = 30; vp.add_child(cam)
	stage = Node3D.new(); vp.add_child(stage)
	if OS.get_cmdline_user_args().has("--faces-only"): _faces.call_deferred()
	elif OS.get_cmdline_user_args().has("--creator-only"): _creator.call_deferred()
	elif OS.get_cmdline_user_args().has("--items"): _items.call_deferred()
	else: _run.call_deferred()


func _configs() -> Array:
	var out := []
	for id in G.SKINS: out.append(["nutcracker_skins", "nut_" + id, "nut", "", {"skin": id}])
	for s in G.SETS: out.append(["nutcracker_sets", "set_" + s["id"], "nut", "", s["of"]])
	var i := 1
	for of in G.ALLY_OUTFITS: out.append(["story_allies", "ally_%d" % i, "nut", "", of]); i += 1
	for v in G.MOUSE_VARIANTS:
		for ms in G.MOUSE_SKINS:
			if ms == "king": continue
			out.append(["mice", "mouse_%s_%s" % [v, ms], "mouse", v, {"mskin": ms}])
	out.append(["mouse_king", "mouse_king", "king", "general", {"mskin": "king"}])
	out.append(["mouse_king", "mouse_general_base", "mouse", "general", {"mskin": "base"}])
	out.append(["creator", "creator", "creator", "", {}])
	return out


func _run() -> void:
	var cfgs := _configs()
	var ok := 0
	for c in cfgs:
		DirAccess.make_dir_recursive_absolute(dir.path_join(c[0]))
		var model: Node3D
		var u: Node3D
		if c[2] == "creator":
			u = Creator.new(); stage.add_child(u); model = u
		else:
			var unit := Unit.new(); stage.add_child(unit); unit.setup(1 if c[2] != "nut" else 0, c[2], c[3], c[4])
			if c[2] == "king": unit.make_boss(1.0)
			u = unit; model = unit.model
		await get_tree().process_frame
		await get_tree().process_frame
		# export: the dressed model only (skeleton, meshes, worn accessories / crown); no gameplay helpers
		# drop hidden parts (other mouse-skin detail sets, the hat under a worn hat): the GLB holds only what is seen
		for n in model.find_children("*", "Node3D", true, false):
			if is_instance_valid(n) and not (n as Node3D).visible:
				n.get_parent().remove_child(n); n.free()
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		var err := doc.append_from_scene(model, st)
		if err == OK: err = doc.write_to_filesystem(st, dir.path_join(c[0]).path_join(c[1] + ".glb"))
		if err == OK: ok += 1
		print("CHAR ", c[1], " err ", err)
		# preview: 3/4 front view
		var bb := _bounds(model)
		var ctr := bb.get_center()
		var size: float = maxf(bb.size.y, maxf(bb.size.x, bb.size.z) * 1.1)
		var dist := size * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) * 1.18 + bb.size.z * 0.5
		cam.position = ctr + Vector3(0.42, 0.12, 0.9).normalized() * dist
		cam.look_at(ctr)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(dir.path_join(c[0]).path_join(c[1] + ".png"))
		u.queue_free()
		await get_tree().process_frame
	print("CHARS DONE ", ok, "/", cfgs.size())
	get_tree().quit()


func _bounds(root: Node3D) -> AABB:
	var bb := AABB(); var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.is_visible_in_tree() or m.mesh == null: continue
		var b := m.global_transform * m.get_aabb()
		if first: bb = b; first = false
		else: bb = bb.merge(b)
	return bb


func _faces() -> void:
	## close-ups of every head with each emotion (for checking the face rigs)
	var who := [["nut", "", {"skin": "classic"}], ["mouse", "private", {"mskin": "base"}], ["mouse", "drummer", {"mskin": "base"}],
		["mouse", "grenadier", {"mskin": "base"}], ["mouse", "scout", {"mskin": "base"}], ["mouse", "officer", {"mskin": "base"}], ["king", "general", {"mskin": "king"}]]
	for w in who:
		var u := Unit.new(); stage.add_child(u); u.setup(0, w[0], w[1], w[2])
		if w[0] == "king": u.make_boss(1.0)
		for e in ["", "sly", "happy", "angry", "surprised", "talk"]:
			u.set_emotion("neutral" if e == "" else e, 99.0); u.talking = e == "talk"
			if e == "talk": u.set_emotion("neutral", 99.0)
			for k in 12:
				u._animate(0.05, 0.0)
				await get_tree().process_frame
			var hb := u.skel.find_bone("head")
			var hp: Vector3 = u.skel.global_transform * u.skel.get_bone_global_pose(hb).origin
			var top := hp + Vector3(0, 0.25 * u.scale_k / 0.78, 0)
			cam.position = top + Vector3(0.35, 0.05, 1.25) * u.scale_k / 0.78
			cam.look_at(top)
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(dir.path_join("%s_%s_%s.png" % [w[0], w[1], e if e != "" else "neutral"]))
		u.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _creator() -> void:
	## the Creator from three angles, plus a talking close-up
	var c := Creator.new(); stage.add_child(c)
	for k in 30: await get_tree().process_frame
	var shots := [["front", Vector3(0.0, 1.6, 6.2), Vector3(0, 1.5, 0)], ["three_q", Vector3(3.6, 2.0, 4.6), Vector3(0, 1.5, 0)],
		["back", Vector3(-2.5, 2.0, -5.0), Vector3(0, 1.5, 0)], ["face", Vector3(0.45, 2.55, 1.9), Vector3(0, 2.5, 0)]]
	for s in shots:
		c.talking = s[0] == "face"
		for k in 20: await get_tree().process_frame
		cam.position = s[1]; cam.look_at(s[2])
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(dir.path_join("creator_%s.png" % s[0]))
	c.raise_staff()
	for k in 30: await get_tree().process_frame
	cam.position = Vector3(2.5, 2.2, 6.0); cam.look_at(Vector3(0, 1.9, 0))
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(dir.path_join("creator_raise.png"))
	get_tree().quit()


func _items() -> void:
	## every shop thing worn by the classic nutcracker, framed on the part it sits on (uniforms: full body)
	var ids: Array = G.SKINS.keys() + G.ITEMS.keys()
	for id in ids:
		var slot: String = G.slot_of(id)
		var of := {"skin": id} if slot == "skin" else {"skin": "classic", slot: id}
		var u := Unit.new(); stage.add_child(u); u.setup(0, "nut", "", of)
		for k in 3: await get_tree().process_frame
		var h: float = u.height
		var tgt := Vector3(0, h * 0.5, 0); var off := Vector3(0.9, 0.25, 2.6) * h / 1.6
		match slot:
			"hat": tgt = Vector3(0, h * 1.0, 0); off = Vector3(0.6, 0.18, 1.5) * h / 1.6
			"face": tgt = Vector3(0, h * 0.9, 0); off = Vector3(0.45, 0.1, 1.1) * h / 1.6
			"neck": tgt = Vector3(0, h * 0.68, 0); off = Vector3(0.5, 0.1, 1.3) * h / 1.6
			"back": tgt = Vector3(0, h * 0.62, 0); off = Vector3(1.0, 0.3, -1.9) * h / 1.6
			"hands": tgt = Vector3(0, h * 0.5, 0); off = Vector3(0.8, 0.1, 1.6) * h / 1.6
		cam.position = tgt + off; cam.look_at(tgt)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [slot, id]))
		u.queue_free()
		await get_tree().process_frame
	get_tree().quit()
