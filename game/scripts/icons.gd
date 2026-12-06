class_name IconBaker
extends Node
## Renders a small studio thumbnail of every shop entry once at start-up: the real accessory model
## (recoloured exactly as it is worn) or the nutcracker in that uniform, on a transparent background.

signal baked

const SIZE := Vector2i(320, 240)
var tex := {}
var done := false
var vp: SubViewport
var cam: Camera3D
var holder: Node3D
var acc_scene: Node3D


func start() -> void:
	vp = SubViewport.new(); vp.size = SIZE; vp.own_world_3d = true; vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	cam = Camera3D.new(); cam.fov = 24; cam.near = 0.02; cam.far = 50; vp.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.62, 0.68, 0.86); env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.05
	cam.environment = env
	for l in [[Vector3(-38, 28, 0), Color(1, 0.92, 0.8), 1.5], [Vector3(-15, 160, 0), Color(0.6, 0.75, 1.0), 1.1], [Vector3(10, -60, 0), Color(0.9, 0.9, 1.0), 0.35]]:
		var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]; vp.add_child(d)
	holder = Node3D.new(); vp.add_child(holder)
	acc_scene = load("res://models/accessories.glb").instantiate()
	_run()


func _run() -> void:
	await get_tree().process_frame
	for id in G.SKINS: await _bake_skin(id)
	for st in G.SETS: await _bake_set(st)
	for id in G.ITEMS: await _bake_item(id)
	done = true
	vp.queue_free(); acc_scene.queue_free()
	baked.emit()


func _clear() -> void:
	for c in holder.get_children(): holder.remove_child(c); c.queue_free()


func _bake_skin(id: String) -> void:
	_clear()
	var u := Unit.new(); holder.add_child(u); u.setup(0, "nut", "", {"skin": id})
	u.rotation.y = 0.0
	await _shot(id, Vector3(0, 1.1, 0), 0.64, Vector3(0.42, 0.12, 1.0))


func _bake_set(st: Dictionary) -> void:
	## the nutcracker wearing the whole outfit
	_clear()
	var u := Unit.new(); holder.add_child(u); u.setup(0, "nut", "", st["of"])
	u.rotation.y = 0.0
	await _shot("set:" + st["id"], Vector3(0, 1.05, 0), 0.78, Vector3(0.5, 0.14, 1.0))


func _bake_item(id: String) -> void:
	_clear()
	var it: Dictionary = G.ITEMS[id]
	var root := Node3D.new(); holder.add_child(root)
	for a in it["acc"]:
		var proto := acc_scene.find_child("Acc_" + a, true, false) as Node3D
		if proto == null: continue
		var xf := Transform3D.IDENTITY
		var n: Node = proto
		while n and n != acc_scene:
			xf = (n as Node3D).transform * xf; n = n.get_parent()
		var c := proto.duplicate() as Node3D
		root.add_child(c); c.transform = xf
		_tint(c, it)
	var box := AABB(); var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		var bb := m3.global_transform * m3.get_aabb()
		box = bb if first else box.merge(bb); first = false
	var slot: String = it["slot"]
	var dir := Vector3(0.62, 0.32, 1.0)
	if slot == "back": dir = Vector3(-0.7, 0.3, -1.0)
	elif slot == "hat": dir = Vector3(0.6, 0.5, 1.0)
	elif slot == "hands": dir = Vector3(0.25, 0.2, 1.0)
	await _shot("i:" + id, box.get_center(), box.size.length() * 0.5, dir)


func _tint(c: Node, it: Dictionary) -> void:
	for mi in c.find_children("*", "MeshInstance3D", true, false) + ([c] if c is MeshInstance3D else []):
		var m3 := mi as MeshInstance3D
		for i in m3.mesh.get_surface_count():
			var mat := m3.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null: continue
			if mat.resource_name == "AccTint" or mat.resource_name == "AccTint2":
				var d := mat.duplicate() as StandardMaterial3D
				d.albedo_color = G.col(it.get("t1" if mat.resource_name == "AccTint" else "t2", 0xffffff))
				m3.set_surface_override_material(i, d)


func _shot(key: String, c: Vector3, r: float, dir: Vector3) -> void:
	var dist := r / sin(deg_to_rad(cam.fov * 0.5)) * 0.92
	cam.position = c + dir.normalized() * dist; cam.look_at(c)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	tex[key] = ImageTexture.create_from_image(img)
