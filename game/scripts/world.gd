class_name World
extends Node3D
## The battlefield: Blender map (arena.glb), night lighting, floodlights, falling snow, snow piles, walls.

const AX := 29.3
const AZ := 19.3
const STATIC_WALLS := [
	[-22, -7, -22, -3], [-22, 3, -22, 7], [-15, -15, -11, -15], [-15, 15, -11, 15],
	[-13, -4.5, -10, -1.5], [-13, 4.5, -10, 1.5], [-6, -10.5, -4, -7.5], [-6, 10.5, -4, 7.5], [-18, -11, -18, -8], [-18, 11, -18, 8],
]
const PILES := [[-26, 0], [-16, -6], [-16, 6], [-7, -15.5], [-7, 15.5]]

var env: Environment
var moon: DirectionalLight3D
const USE_ARENA := false        # v39: team mode removed
var arena: Node3D
var xtree: Node3D
var spots: Array[SpotLight3D] = []
var snow: GPUParticles3D
var walls: Array = []                 # SnowWall (static + built)
var piles: Array = []                 # {pos, amount, max, mesh}
var colliders: Array = []             # {x, z, r, h}
var fog_base := 0.011
const SNOW_MATS := ["Snow", "SnowBoulder", "SnowTrampled", "SnowRoad"]
var snow_cache := {}
# ---- story map (the ruined town); the arena's lists are swapped out while it is in use
var city: Node3D
var layout := {}
var walk: Array = []                  # [x0, z0, x1, z1] rects the units may stand in (empty = arena bounds)
var boxes: Array = []                 # [x0, z0, x1, z1, h] solid blocks (houses) for snowballs / aim / camera
var tree_light: OmniLight3D
var tree_mats: Array = []             # [material, lit energy]
var city_lights: Array = []           # [light, base energy, phase] (fires flicker)
var arena_lists := {}
var in_city := false
var lit_k := 1.0
var hero_light: OmniLight3D
var burnt_pairs: Array = []          # [burnt material, its clean texture] (the town is restored in the finale)
var dead_lamps: Array = []
var restored := false
var tree_col := {}
var fill: DirectionalLight3D          # soft shadowless back light in the city: no pitch-black facades
var hearth_light: Array = []          # the city_lights entry of the survivor's hearth
var hearth_fire: Node3D               # its flames (HearthFire in city.glb)
var hearth_k := 1.0                   # 0 = cold ashes .. 1 = a full fire
var room_lights: Array = []           # only switched on while the camera is near the cabin
var room_k := 1.0                     # v35: 0 = the room is frozen, 1 = warm and cosy
var room_frost: ShaderMaterial
var room_ice_mats: Array = []         # [material, base albedo]
var room_bulbs: Array = []            # [material, base emission energy]
var room_candles: Node3D
var room_ice: Node3D
var room_dust: CPUParticles3D


func _snow_for(m: BaseMaterial3D) -> Material:
	var n := m.resource_name
	if not snow_cache.has(n):
		match n:
			"SnowTrampled": snow_cache[n] = snow_material(m.albedo_texture, 0.6, 0.09, 0.25)
			"SnowRoad": snow_cache[n] = snow_material(m.albedo_texture, 0.8, 0.09, 0.2)
			"SnowBoulder": snow_cache[n] = snow_material(null, 0.0, 0.12, 0.22); snow_cache[n].set_shader_parameter("variation", 0.3)
			_: snow_cache[n] = snow_material(null, 0.0, 0.2, 0.3)
	return snow_cache[n]
var pile_mat: Material
static var snow_shader: Shader
static var noise_t: NoiseTexture2D
static var nrm_t: NoiseTexture2D


static func snow_material(detail: Texture2D = null, detail_mix := 0.0, sc := 0.14, nrm := 0.35) -> ShaderMaterial:
	if snow_shader == null:
		snow_shader = load("res://shaders/snow.gdshader")
		var fn := FastNoiseLite.new(); fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; fn.frequency = 0.012
		fn.fractal_octaves = 3
		noise_t = NoiseTexture2D.new(); noise_t.width = 512; noise_t.height = 512; noise_t.seamless = true; noise_t.noise = fn
		noise_t.generate_mipmaps = true
		var fn2 := FastNoiseLite.new(); fn2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; fn2.frequency = 0.02; fn2.fractal_octaves = 2
		nrm_t = NoiseTexture2D.new(); nrm_t.width = 512; nrm_t.height = 512; nrm_t.seamless = true; nrm_t.as_normal_map = true
		nrm_t.bump_strength = 4.0; nrm_t.noise = fn2; nrm_t.generate_mipmaps = true
	var m := ShaderMaterial.new(); m.shader = snow_shader
	m.set_shader_parameter("noise_tex", noise_t); m.set_shader_parameter("nrm_tex", nrm_t)
	m.set_shader_parameter("scale", sc); m.set_shader_parameter("nrm_strength", nrm)
	if detail:
		m.set_shader_parameter("detail_tex", detail); m.set_shader_parameter("detail_mix", detail_mix)
	return m


func build() -> void:
	_environment()
	# v39: the team-vs-team mode is gone, so its yard (arena.glb, ~190k triangles) is no longer loaded at all:
	# an empty node stands in for it, the rest of the code keeps working unchanged
	arena = load("res://models/arena.glb").instantiate() if USE_ARENA else Node3D.new()
	add_child(arena)
	for mi in arena.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		var far := n.begins_with("Far") or n in ["Terrikons", "CityBlocks", "MineHeadframe", "Teplotrassa"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if (far or n == "Ground" or n == "Roads") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if m and m.emission_enabled:
				m.emission_energy_multiplier = 2.6
			if m and m.resource_name in SNOW_MATS:
				mi.set_surface_override_material(i, _snow_for(m))
	var sp := arena.find_child("SnowPiles", true, false)
	if sp: sp.visible = false
	var old_tree := arena.find_child("ChristmasTree", true, false) as Node3D
	if old_tree: old_tree.visible = false
	var tree: Node3D = load("res://models/xmas_tree.glb").instantiate(); add_child(tree); xtree = tree
	for mi in tree.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if m and m.emission_enabled: m.emission_energy_multiplier = 3.0; tree_mats.append([m, 3.0])
			if m and m.resource_name == "Snow": mi.set_surface_override_material(i, snow_material(null, 0.0, 0.6, 0.2))
	for e in arena.find_children("FloodLamp*", "", true, false):
		var s := SpotLight3D.new(); add_child(s)
		s.global_position = (e as Node3D).global_position
		s.look_at(Vector3(s.global_position.x * 0.2, 0, s.global_position.z * 0.2))
		s.spot_range = 90.0; s.spot_angle = 38.0; s.spot_attenuation = 0.6
		s.light_color = Color(1.0, 0.95, 0.85); s.light_energy = 4.0
		spots.append(s)
	var tl := OmniLight3D.new(); tl.position = Vector3(0, 4, 0); tl.light_color = Color(1, 0.75, 0.45); tl.omni_range = 16; tl.light_energy = 3.0
	add_child(tl); tree_light = tl
	for n in ["Snowman0", "Snowman1", "Snowman2"]:
		var o := arena.find_child(n, true, false) as Node3D
		if o: colliders.append({"x": o.global_position.x, "z": o.global_position.z, "r": 0.9, "h": 2.2})
	colliders.append({"x": 0.0, "z": 0.0, "r": 1.9, "h": 7.0})          # christmas tree
	pile_mat = snow_material(null, 0.0, 0.45, 0.3)
	SnowWall.snow_mat = snow_material(null, 0.0, 0.9, 0.25)
	# v41: the yard's walls and snow piles belong to the arena only — they used to stay in the story city
	# as snow mounds in the middle of the square
	if USE_ARENA:
		for w in STATIC_WALLS:
			_static_wall(w[0], w[1], w[2], w[3]); _static_wall(-w[0], w[1], -w[2], w[3])
		_static_wall(-1.6, -16, 1.6, -16); _static_wall(-1.6, 16, 1.6, 16)
		for p in PILES:
			_pile(p[0], p[1]); _pile(-p[0], p[1])
		_pile(0, -9); _pile(0, 9)
	_snowfall()
	apply_quality()
	if OS.has_feature("web"): get_viewport().size_changed.connect(apply_quality)


func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sky.sky_material = sm; env.sky = sky
	sm.sky_top_color = Color(0.02, 0.03, 0.09); sm.sky_horizon_color = Color(0.16, 0.19, 0.33)
	sm.ground_bottom_color = Color(0.02, 0.02, 0.04); sm.ground_horizon_color = Color(0.16, 0.19, 0.33)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 0.92
	env.glow_enabled = true; env.glow_intensity = 0.8; env.glow_bloom = 0.06
	env.fog_enabled = true; env.fog_light_color = Color(0.12, 0.14, 0.26); env.fog_density = fog_base
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	moon = DirectionalLight3D.new(); add_child(moon)
	moon.rotation_degrees = Vector3(-42, -35, 0)
	moon.light_color = Color(0.62, 0.72, 1.0); moon.light_energy = 0.45
	moon.shadow_enabled = true; moon.directional_shadow_max_distance = 60.0


func apply_quality() -> void:
	var hi: bool = G.settings["q"] == "high"
	if OS.has_feature("web"):
		_apply_web(hi); return
	moon.shadow_enabled = hi
	for s in spots: s.shadow_enabled = hi
	snow.amount = 6000 if hi else 2000
	get_viewport().msaa_3d = Viewport.MSAA_2X if hi else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0 if hi else 0.75


## ---- browser (HTML) only: WebGL is slower and single-threaded, and Retina screens double the canvas.
## The canvas keeps the screen's full (HiDPI) resolution so menus and text stay sharp, while the 3D scene is
## rendered into a pixel budget and upscaled. Quality steps (highest first): budget of 3D pixels, MSAA, FXAA, snow.
## Only the moon casts shadows. web_level is raised by the game when the measured FPS is low.
var web_init := false
var web_level := 0          # 0 = best web quality, higher = auto-lowered
## [3D pixel budget, MSAA, FXAA, falling flakes]
const WEB_LEVELS := [
	[2300000.0, Viewport.MSAA_2X, false, 3500],
	[1600000.0, Viewport.MSAA_2X, false, 2500],
	[1150000.0, Viewport.MSAA_DISABLED, true, 1800],
	[800000.0, Viewport.MSAA_DISABLED, true, 1200],
	[540000.0, Viewport.MSAA_DISABLED, false, 700],
]


func _apply_web(hi: bool) -> void:
	## shadows are only decided once (switching them later makes WebGL recompile shaders = long freezes);
	## auto-lowering only touches the 3D resolution, anti-aliasing and the amount of falling snow
	if not web_init:
		web_init = true
		moon.shadow_enabled = hi
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		moon.directional_shadow_max_distance = 50.0
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
		for s in spots: s.shadow_enabled = false
		var q := str(JavaScriptBridge.eval("location.search"))
		var at := q.find("wq=")
		if at >= 0: web_level = clampi(int(q.substr(at + 3, 1)), 0, WEB_LEVELS.size() - 1)   # ?wq=N: force a level (testing)
	elif moon.shadow_enabled != hi:
		moon.shadow_enabled = hi            # only when the player changes the setting in the menu
	var L: Array = WEB_LEVELS[mini(web_level + (0 if hi else 2), WEB_LEVELS.size() - 1)]
	snow.amount = L[3]
	var vp := get_viewport()
	vp.msaa_3d = L[1]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if L[2] else Viewport.SCREEN_SPACE_AA_DISABLED
	var ws := DisplayServer.window_get_size()
	vp.scaling_3d_scale = clampf(sqrt(L[0] / maxf(float(ws.x * ws.y), 1.0)), 0.3, 1.0)


func web_lower() -> bool:
	## called by the game when the measured frame rate is too low; returns false when nothing is left to lower
	if web_level >= WEB_LEVELS.size() - 1: return false
	web_level += 1; apply_quality(); return true


func _snowfall() -> void:
	snow = GPUParticles3D.new()
	snow.amount = 6000; snow.lifetime = 9.0; snow.preprocess = 9.0
	snow.visibility_aabb = AABB(Vector3(-50, -40, -50), Vector3(100, 60, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(40, 1, 32)
	pm.direction = Vector3(0.15, -1, 0); pm.spread = 12.0
	pm.initial_velocity_min = 1.2; pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(0, -0.4, 0)
	snow.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.07, 0.07)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_color = Color(1, 1, 1, 0.85); qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = qm; snow.draw_pass_1 = q
	snow.position = Vector3(0, 22, 0)
	add_child(snow)


var drift: GPUParticles3D


func _aurora() -> void:
	## v32: northern lights over the far end of town: a wavy ribbon of light, slowly rippling
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64
	for band in 2:
		var r := 230.0 + band * 40.0; var a0 := -1.15 + band * 0.5; var a1 := 0.6 + band * 0.55
		var y0 := 42.0 + band * 12.0; var hh := 70.0 - band * 15.0
		for i in n:
			var f0 := float(i) / n; var f1 := float(i + 1) / n
			var aa0 := lerpf(a0, a1, f0); var aa1 := lerpf(a0, a1, f1)
			var w0 := sin(f0 * 23.0 + band) * 9.0; var w1 := sin(f1 * 23.0 + band) * 9.0
			var p0 := Vector3(sin(aa0) * (r + w0), 0, -cos(aa0) * (r + w0)); var p1 := Vector3(sin(aa1) * (r + w1), 0, -cos(aa1) * (r + w1))
			var q := [[p0 + Vector3(0, y0, 0), Vector2(f0, 1)], [p0 + Vector3(0, y0 + hh, 0), Vector2(f0, 0)], [p1 + Vector3(0, y0 + hh, 0), Vector2(f1, 0)], [p1 + Vector3(0, y0, 0), Vector2(f1, 1)]]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_uv(q[idx][1]); st.add_vertex(q[idx][0])
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/aurora.gdshader"); mi.material_override = m
	mi.extra_cull_margin = 400.0
	city.add_child(mi)


func _drift() -> void:
	## v32: wind-blown snow wisps skimming over the ground around the player
	drift = GPUParticles3D.new()
	drift.amount = 140; drift.lifetime = 2.6; drift.preprocess = 2.6
	drift.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 6, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(16, 0.25, 16)
	pm.direction = Vector3(1, 0.05, 0.25); pm.spread = 8.0
	pm.initial_velocity_min = 2.5; pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, 0, 0)
	pm.scale_min = 0.6; pm.scale_max = 1.4
	var cr := Curve.new(); cr.add_point(Vector2(0, 0.2)); cr.add_point(Vector2(0.3, 1.0)); cr.add_point(Vector2(1, 0.0))
	var ct := CurveTexture.new(); ct.curve = cr; pm.scale_curve = ct
	drift.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(1.4, 0.22)
	var qm := StandardMaterial3D.new(); qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.32)); gr.set_color(1, Color(1, 1, 1, 0.0)); gt.gradient = gr
	qm.albedo_texture = gt; qm.albedo_color = Color(0.92, 0.95, 1.0, 1.0)
	q.material = qm; drift.draw_pass_1 = q
	drift.position.y = 0.3
	add_child(drift)


func _static_wall(ax: float, az: float, bx: float, bz: float) -> void:
	var w := SnowWall.new(); w.setup_static(ax, az, bx, bz); add_child(w); walls.append(w)


func _pile(x: float, z: float) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new(); s.radius = 1.3; s.height = 2.6; s.is_hemisphere = true; s.radial_segments = 40; s.rings = 14
	s.material = pile_mat; m.mesh = s
	m.position = Vector3(x, 0, z); add_child(m)
	var p := {"pos": Vector3(x, 0, z), "amount": 6, "max": 8, "mesh": m}
	piles.append(p); update_pile(p)


func update_pile(p: Dictionary) -> void:
	var s: float = 0.3 + 0.7 * float(p["amount"]) / float(p["max"])
	(p["mesh"] as MeshInstance3D).scale = Vector3(s, s * 0.75, s)


func add_built_wall(center: Vector3, yaw: float, who) -> SnowWall:
	var w := SnowWall.new(); add_child(w); w.setup_built(center, yaw, who); walls.append(w)
	return w


func remove_wall(w: SnowWall) -> void:
	walls.erase(w); w.queue_free()


func clear_built() -> void:
	for w in walls.duplicate():
		if w.built: remove_wall(w)
	for p in piles:
		p["amount"] = 6; update_pile(p)


# ================================================================ story map
func use_city() -> void:
	if in_city: return
	if city == null: _build_city()
	arena_lists = {"walls": walls, "piles": piles, "colliders": colliders}
	walls = []; piles = []; colliders = []
	arena.visible = false; for s2 in spots: s2.visible = false
	city.visible = true
	for c in layout["colliders"]: colliders.append({"x": c[0], "z": c[1], "r": c[2], "h": c[3]})
	colliders.append({"x": 0.0, "z": 0.0, "r": 1.9, "h": 7.0})
	for p in layout["piles"]: _pile(p[0], p[1])
	for w in layout["walls"]:
		var a := Vector2(w[0], w[1]); var b := Vector2(w[2], w[3])
		var c := (a + b) * 0.5; var d := b - a
		var sw := add_built_wall(Vector3(c.x, 0, c.y), atan2(d.y, -d.x), null)
		sw.placed = SnowWall.STEPS; sw.progress = 1.0; sw.shown = 1.0; sw._refresh()
	walk = layout["walk"]; boxes = layout["boxes"]
	in_city = true
	set_tree_lit(0.0)
	env.ambient_light_energy = 1.05; moon.light_energy = 0.6
	hero_light.visible = true; fill.visible = true


func use_arena() -> void:
	if not in_city: return
	for w in walls: w.queue_free()
	for p in piles: (p["mesh"] as Node).queue_free()
	walls = arena_lists["walls"]; piles = arena_lists["piles"]; colliders = arena_lists["colliders"]
	walk = []; boxes = []
	arena.visible = true; for s2 in spots: s2.visible = true
	city.visible = false
	if drift: drift.visible = false
	in_city = false
	restore_city(false); show_tree(true)
	set_tree_lit(1.0)
	env.ambient_light_energy = 0.5; moon.light_energy = 0.45
	hero_light.visible = false; fill.visible = false
	snow.visible = true
	snow.position = Vector3(0, 22, 0)


func _build_city() -> void:
	var f := FileAccess.open("res://data/city_layout.json", FileAccess.READ)
	layout = JSON.parse_string(f.get_as_text())
	city = load("res://models/city.glb").instantiate(); add_child(city)
	for mi in city.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name).get_slice("__", 0)          # v33: big meshes come in spatial chunks (Name__i_j)
		var far := n.begins_with("Far") or n == "CityTrees" or n == "SquareProps" or n == "Road" or n == "Pawprints" or n == "Festive"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if (far or n.begins_with("Ground") or n.begins_with("Grid")) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if m == null: continue
			if m.resource_name in SNOW_MATS: mi.set_surface_override_material(i, _snow_for(m)); continue
			if m.resource_name.begins_with("PlasterBurnt") and not burnt_pairs.any(func(e): return e[0] == m): burnt_pairs.append([m, m.albedo_texture, m.resource_name.replace("Burnt", "")])
			if m.resource_name == "LampDead" and not dead_lamps.has(m): dead_lamps.append(m)
			if m.resource_name == "Garland" or m.resource_name.begins_with("GarlandBulb"):
				m.emission_enabled = true; tree_mats.append([m, 4.0 if m.resource_name != "Garland" else 1.5])
			elif m.emission_enabled:
				m.emission_energy_multiplier = 2.6 if m.resource_name == "StreetLamp" else 1.35 if m.resource_name == "WindowLit" else (3.5 if m.resource_name in ["Flame", "Ember", "HearthFlame", "CandleFlame"] else 1.0)
	for fpos in layout["fires"]:
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.5, 0.18); l.omni_range = 11.0; l.light_energy = 2.6
		l.position = Vector3(fpos[0], 1.7, fpos[1]); city.add_child(l); city_lights.append([l, 2.6, randf() * TAU])
		_barrel_fire(Vector3(fpos[0], 0.98, fpos[1]))
	hero_light = OmniLight3D.new(); hero_light.light_color = Color(1.0, 0.85, 0.7); hero_light.omni_range = 5.5; hero_light.light_energy = 0.7
	hero_light.omni_attenuation = 1.4; add_child(hero_light)
	fill = DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-28, 150, 0); fill.light_color = Color(0.7, 0.74, 0.95)
	fill.light_energy = 0.32; fill.shadow_enabled = false; fill.light_specular = 0.1; fill.visible = false; add_child(fill)
	var sv: Array = layout["survivor"]
	var pl := OmniLight3D.new(); pl.light_color = Color(1.0, 0.72, 0.4); pl.omni_range = 7.0; pl.light_energy = 1.2
	var po: Array = layout.get("porch", [sv[0] - 0.6, sv[1] + 1.6])
	pl.position = Vector3(po[0], 2.2, po[1]); city.add_child(pl)
	# the survivor's hearth: a small, low fire
	if layout.has("hearth"):
		var h: Array = layout["hearth"]
		var hl := OmniLight3D.new(); hl.light_color = Color(1.0, 0.55, 0.22); hl.omni_range = 9.0; hl.light_energy = 3.2
		hl.position = Vector3(h[0], 0.9, h[1]); city.add_child(hl); city_lights.append([hl, 3.2, 0.0])
		hearth_light = city_lights[-1]
		hearth_fire = city.find_child("HearthFire", true, false) as Node3D
		set_hearth(0.0)
	# v32: a cosy room — the hanging lantern and the string lights fill it with warm light
	if layout.has("room_lamp"):
		var rl: Array = layout["room_lamp"]
		var ll := OmniLight3D.new(); ll.light_color = Color(1.0, 0.8, 0.55); ll.omni_range = 8.0; ll.light_energy = 1.7
		ll.position = Vector3(rl[0], 2.7, rl[1]); city.add_child(ll)
		var r: Array = layout["room"]
		var fl := OmniLight3D.new(); fl.light_color = Color(1.0, 0.7, 0.5); fl.omni_range = 6.0; fl.light_energy = 0.9
		fl.position = Vector3(r[2] - 1.0, 2.9, r[1] + 1.2); city.add_child(fl)
		room_lights = [ll, fl]
		_room_setup()
	# clean textures for the burnt plaster (restoration)
	for mi in city.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as BaseMaterial3D
			if m == null: continue
			for e in burnt_pairs:
				if m.resource_name == e[2] and e.size() == 3: e.append(m.albedo_texture)
	_city_node("Festive", false)
	_aurora()
	_drift()
	# v39: the street where the hero appears is brighter — one wide warm light over the start (one light, so it stays cheap)
	var st: Array = layout["start"]
	var sl := OmniLight3D.new(); sl.light_color = Color(1.0, 0.86, 0.66); sl.omni_range = 19.0; sl.light_energy = 1.5
	sl.omni_attenuation = 0.9; sl.position = Vector3(st[0], 6.5, st[1] - 5.0); city.add_child(sl)
	# a few street lamps really light the road (the rest only glow): warm pools between the bonfires
	for lp in layout.get("lamp_lights", []):
		var ll := OmniLight3D.new(); ll.light_color = Color(1.0, 0.78, 0.5); ll.omni_range = 9.0; ll.light_energy = 1.3
		ll.omni_attenuation = 1.2; ll.position = Vector3(lp[0], 3.3, lp[1]); city.add_child(ll)


static var _fire_tex: Texture2D


func _fire_mat(col: Color, add: bool) -> StandardMaterial3D:
	if _fire_tex == null:
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.45, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 64; t.height = 64; _fire_tex = t
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	m.albedo_texture = _fire_tex; m.albedo_color = col; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


func _particles(pos: Vector3, n: int, life: float, mat: StandardMaterial3D, size: Vector2, vel: Vector2, spread: float, ramp: Gradient, grow: float) -> GPUParticles3D:
	var e := GPUParticles3D.new(); e.amount = n; e.lifetime = life; e.position = pos; e.randomness = 0.4
	e.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 5, 3))
	var q := QuadMesh.new(); q.size = size; q.center_offset = Vector3(0, size.y * 0.3, 0); q.material = mat; e.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = spread
	pm.direction = Vector3(0, 1, 0); pm.spread = 10.0; pm.gravity = Vector3(0, 0.8, 0)
	pm.initial_velocity_min = vel.x; pm.initial_velocity_max = vel.y
	pm.angle_min = -14; pm.angle_max = 14
	pm.scale_min = 0.6; pm.scale_max = 1.15
	var c := Curve.new(); c.add_point(Vector2(0, 0.5)); c.add_point(Vector2(0.25, 1.0)); c.add_point(Vector2(1, grow))
	var ct := CurveTexture.new(); ct.curve = c; pm.scale_curve = ct
	var gt := GradientTexture1D.new(); gt.gradient = ramp; pm.color_ramp = gt
	pm.turbulence_enabled = true; pm.turbulence_noise_strength = 0.8; pm.turbulence_noise_scale = 1.6; pm.turbulence_influence_min = 0.04; pm.turbulence_influence_max = 0.12
	e.process_material = pm
	city.add_child(e)
	return e


func _barrel_fire(pos: Vector3) -> void:
	## v41: a real fire over every burn barrel: tall licking tongues (stretched, tapering), a small hot core,
	## sparks drifting up and a thin smoke
	var fl := Gradient.new()
	fl.set_color(0, Color(1.0, 0.85, 0.45, 0.0)); fl.set_color(1, Color(0.5, 0.06, 0.02, 0.0))
	fl.add_point(0.1, Color(1.0, 0.72, 0.25, 0.55)); fl.add_point(0.45, Color(1.0, 0.38, 0.06, 0.45)); fl.add_point(0.78, Color(0.75, 0.14, 0.03, 0.18))
	_particles(pos, 44, 0.65, _fire_mat(Color(1, 1, 1), true), Vector2(0.34, 0.78), Vector2(1.1, 2.0), 0.26, fl, 0.05)
	var core := Gradient.new()
	core.set_color(0, Color(1, 0.95, 0.75, 0.0)); core.set_color(1, Color(1, 0.55, 0.12, 0.0)); core.add_point(0.2, Color(1, 0.9, 0.6, 0.5))
	_particles(pos + Vector3(0, 0.02, 0), 10, 0.4, _fire_mat(Color(1, 1, 1), true), Vector2(0.3, 0.42), Vector2(0.3, 0.6), 0.16, core, 0.4)
	var sp := Gradient.new()
	sp.set_color(0, Color(1, 0.9, 0.5, 1)); sp.set_color(1, Color(1, 0.3, 0.05, 0))
	var s := _particles(pos + Vector3(0, 0.4, 0), 12, 1.5, _fire_mat(Color(1, 1, 1), true), Vector2(0.05, 0.05), Vector2(1.6, 3.2), 0.22, sp, 0.4)
	(s.process_material as ParticleProcessMaterial).turbulence_influence_max = 0.5
	var sm := Gradient.new()
	sm.set_color(0, Color(0.25, 0.22, 0.22, 0.0)); sm.set_color(1, Color(0.3, 0.3, 0.32, 0.0)); sm.add_point(0.25, Color(0.2, 0.18, 0.18, 0.22))
	var k := _particles(pos + Vector3(0, 1.1, 0), 8, 3.0, _fire_mat(Color(1, 1, 1), false), Vector2(0.9, 0.9), Vector2(0.5, 0.9), 0.2, sm, 2.6)
	k.visibility_aabb = AABB(Vector3(-3, -0.5, -3), Vector3(6, 6, 6))
	(k.process_material as ParticleProcessMaterial).angle_min = -180; (k.process_material as ParticleProcessMaterial).angle_max = 180


func finale_mats() -> Array:
	## v42: materials that first appear only in the finale (garlands, lit lamps) — drawn once early so the web build
	## compiles their shaders during the opening title instead of mid-finale
	var out: Array = []
	if not in_city: return out
	for f in [city.find_child("Festive", true, false), xtree]:
		if f == null: continue
		for mi in (f as Node).find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i)
				if m and not out.has(m): out.append(m)
	for m in dead_lamps:
		var lit := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		lit.emission_enabled = true; lit.emission = Color(1.0, 0.7, 0.35)
		out.append(lit)
	for e in burnt_pairs:
		if e.size() >= 4:
			var clean := (e[0] as BaseMaterial3D).duplicate() as BaseMaterial3D
			clean.albedo_texture = e[3]; out.append(clean)
	return out


func _city_node(nm: String, on: bool) -> void:
	var n := city.find_child(nm, true, false) as Node3D
	if n: n.visible = on


func restore_city(on: bool) -> void:
	## finale: the ruins vanish, burnt walls are clean again, dead lamps light up, garlands appear
	restored = on
	_city_node("Ruins", not on); _city_node("Pawprints", not on); _city_node("Festive", on)
	for e in burnt_pairs:
		if e.size() >= 4: (e[0] as BaseMaterial3D).albedo_texture = e[3] if on else e[1]
	for m in dead_lamps:
		var bm := m as BaseMaterial3D
		bm.emission_enabled = on; bm.emission = Color(1.0, 0.7, 0.35); bm.emission_energy_multiplier = 2.6
		bm.albedo_color = Color(1, 0.85, 0.6) if on else Color(0.25, 0.27, 0.3)


func show_tree(on: bool) -> void:
	xtree.visible = on
	if tree_light: tree_light.visible = on
	if not in_city: return
	if on and not colliders.has(tree_col):
		tree_col = {"x": 0.0, "z": 0.0, "r": 2.3, "h": 9.0}; colliders.append(tree_col)
	elif not on:
		for c in colliders.duplicate():
			if c["x"] == 0.0 and c["z"] == 0.0: colliders.erase(c)


func in_room(p: Vector3) -> bool:
	if not in_city or not layout.has("room"): return false
	var r: Array = layout["room"]
	return p.x > r[0] and p.x < r[2] and p.z > r[1] and p.z < r[3]


func room_clamp(v: Vector3) -> Vector3:
	var r: Array = layout["room"]
	return Vector3(clampf(v.x, r[0] + 0.25, r[2] - 0.25), clampf(v.y, 0.4, 3.2), clampf(v.z, r[1] + 0.25, r[3] - 0.25))


func set_tree_lit(k: float) -> void:
	## 0 = dark tree and garlands (story start), 1 = fully lit
	lit_k = k
	for e in tree_mats:
		(e[0] as BaseMaterial3D).emission_energy_multiplier = e[1] * k
	if tree_light: tree_light.light_energy = 3.0 * k


func tick_city(dt: float, focus: Vector3) -> void:
	for e in city_lights:
		e[2] += dt * 9.0
		(e[0] as OmniLight3D).light_energy = e[1] * (0.82 + 0.12 * sin(e[2]) + 0.08 * sin(e[2] * 2.7 + 1.0))
	snow.position = Vector3(focus.x, 22, focus.z)
	snow.visible = not in_room(focus)
	if drift:
		drift.position = Vector3(focus.x, 0.3, focus.z)
		drift.visible = snow.visible
	hero_light.position = focus + Vector3(0, 2.4, 0)
	# v33: the cabin's lights are only needed near it (shadowless omnis would otherwise be evaluated for the whole street)
	if room_lights.size() > 0:
		var rl := room_lights[0] as OmniLight3D
		var cam := get_viewport().get_camera_3d()
		var cp := cam.global_position if cam else focus
		var near := Vector2(cp.x - rl.position.x, cp.z - rl.position.z).length() < 22.0
		for l in room_lights: (l as Light3D).visible = near
		if hearth_light.size() > 0: (hearth_light[0] as Light3D).visible = near


func _room_setup() -> void:
	## v35: everything inside the cabin can be frozen over (frost overlay, icicles, snow, cold light) and thawed again
	room_frost = ShaderMaterial.new(); room_frost.shader = load("res://shaders/frost_room.gdshader")
	room_frost.set_shader_parameter("noise_tex", noise_t)
	var inside := city.find_child("RoomInside", true, false)
	if inside:
		for mi in [inside] + inside.find_children("*", "MeshInstance3D", true, false):
			if not mi is MeshInstance3D: continue
			(mi as MeshInstance3D).material_overlay = room_frost
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i) as BaseMaterial3D
				if m and m.resource_name.begins_with("CozyBulb") and not room_bulbs.any(func(e): return e[0] == m):
					room_bulbs.append([m, m.emission_energy_multiplier])
	room_ice = city.find_child("RoomIce", true, false) as Node3D
	if room_ice:
		for mi in [room_ice] + room_ice.find_children("*", "MeshInstance3D", true, false):
			if not mi is MeshInstance3D: continue
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i) as BaseMaterial3D
				if m == null: continue
				var d := m.duplicate() as BaseMaterial3D; d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				(mi as MeshInstance3D).set_surface_override_material(i, d); room_ice_mats.append([d, d.albedo_color])
	room_candles = city.find_child("RoomCandles", true, false) as Node3D
	# glittering frost dust hanging in the cold air
	var r: Array = layout["room"]
	room_dust = CPUParticles3D.new(); city.add_child(room_dust)
	room_dust.position = Vector3((r[0] + r[2]) * 0.5, 1.8, (r[1] + r[3]) * 0.5)
	room_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	room_dust.emission_box_extents = Vector3(absf(r[2] - r[0]) * 0.45, 1.6, absf(r[3] - r[1]) * 0.45)
	room_dust.amount = 70; room_dust.lifetime = 5.0; room_dust.preprocess = 5.0; room_dust.gravity = Vector3(0, -0.04, 0)
	room_dust.direction = Vector3.UP; room_dust.spread = 180; room_dust.initial_velocity_min = 0.02; room_dust.initial_velocity_max = 0.08
	var q := QuadMesh.new(); q.size = Vector2(0.025, 0.025)
	var qm := StandardMaterial3D.new(); qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; qm.albedo_color = Color(0.7, 0.85, 1.0); q.material = qm; room_dust.mesh = q
	var cr := Curve.new(); cr.add_point(Vector2(0, 0)); cr.add_point(Vector2(0.5, 1)); cr.add_point(Vector2(1, 0)); room_dust.scale_amount_curve = cr


func set_room_warm(k: float) -> void:
	## v35: 0 = frozen (hoarfrost, icicles, snow, dark garland, cold blue light), 1 = the cosy room of v32
	room_k = k
	if room_frost: room_frost.set_shader_parameter("amount", 1.0 - k)
	for e in room_ice_mats:
		var c: Color = e[1]; c.a = clampf(1.0 - k * 1.25, 0.0, 1.0); (e[0] as BaseMaterial3D).albedo_color = c
	if room_ice: room_ice.visible = k < 0.8
	for e in room_bulbs: (e[0] as BaseMaterial3D).emission_energy_multiplier = e[1] * smoothstep(0.35, 0.9, k)
	if room_candles: room_candles.visible = k > 0.55
	if room_dust: room_dust.emitting = k < 0.6; room_dust.visible = k < 0.95
	if room_lights.size() == 2:
		var ll := room_lights[0] as OmniLight3D; var fl := room_lights[1] as OmniLight3D
		ll.light_color = Color(0.55, 0.7, 1.0).lerp(Color(1.0, 0.8, 0.55), k); ll.light_energy = lerpf(0.55, 1.7, k)
		fl.light_color = Color(0.5, 0.65, 1.0).lerp(Color(1.0, 0.7, 0.5), k); fl.light_energy = lerpf(0.35, 0.9, k)


func set_hearth(k: float) -> void:
	## v33: 0 = only a few embers glow (the survivor froze), 1 = the fire roars again
	hearth_k = k
	if hearth_light.size() > 0:
		hearth_light[1] = lerpf(0.25, 3.2, k)
	if hearth_fire:
		hearth_fire.visible = k > 0.02
		hearth_fire.scale = Vector3(1, maxf(k, 0.05), 1)
		hearth_fire.position.y = 0.16 * (1.0 - maxf(k, 0.05))     # grow from the logs, not from the ground


func walkable(p: Vector3, m := 0.6) -> bool:
	for w in walk:
		if p.x > w[0] + m and p.x < w[2] - m and p.z > w[1] + m and p.z < w[3] - m: return true
	return false


func _path_seg(p: Vector3) -> int:
	var path: Array = layout["path"]
	var bi := 0; var bd := 1e9
	for i in path.size() - 1:
		var a := Vector2(path[i][0], path[i][1]); var b := Vector2(path[i + 1][0], path[i + 1][1])
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b)
		var d := q.distance_squared_to(Vector2(p.x, p.z))
		if d < bd: bd = d; bi = i
	return bi


func route(from: Vector3, to: Vector3) -> Vector2:
	## direction to walk from -> to; in the zigzag city it goes round the corners along the street's centre line
	var d := Vector2(to.x - from.x, to.z - from.z)
	if not in_city or not layout.has("path"): return d.normalized()
	if layout.has("room") and in_room(from) and in_room(to): return d.normalized()
	if layout.has("room") and in_room(from) != in_room(to):
		var di := Vector3(layout["door_in"][0], 0, layout["door_in"][1]); var dout := Vector3(layout["door_out"][0], 0, layout["door_out"][1])
		if in_room(from):
			var g := dout if Vector2(from.x - di.x, from.z - di.z).length() < 0.7 else di
			return Vector2(g.x - from.x, g.z - from.z).normalized()
		if Vector2(from.x - dout.x, from.z - dout.z).length() > 0.7: return route(from, dout)
		return Vector2(di.x - from.x, di.z - from.z).normalized()
	var n := int(d.length() / 1.5)
	var clear := true
	for i in range(1, n):
		if not walkable(from.lerp(to, float(i) / n), 0.4): clear = false; break
	if clear: return d.normalized()
	var path: Array = layout["path"]
	var sf := _path_seg(from); var st := _path_seg(to)
	var c: Array = path[sf + 1] if st > sf else path[sf]
	if st == sf: return d.normalized()
	var v := Vector2(c[0] - from.x, c[1] - from.z)
	if v.length() < 1.2:                    # at the corner already: head for the next one
		c = path[mini(sf + 2, path.size() - 1)] if st > sf else path[maxi(sf - 1, 0)]
		v = Vector2(c[0] - from.x, c[1] - from.z)
	return v.normalized()


func clamp_walk(p: Vector3, r: float) -> Vector3:
	## keep a point inside the walkable rects (story map); arena: the yard bounds
	if walk.is_empty():
		p.x = clampf(p.x, -AX, AX); p.z = clampf(p.z, -AZ, AZ); return p
	var best := p; var bd := 1e9
	for w in walk:
		var q := Vector3(clampf(p.x, w[0] + r, w[2] - r), p.y, clampf(p.z, w[1] + r, w[3] - r))
		var d := Vector2(q.x - p.x, q.z - p.z).length_squared()
		if d < 1e-6: return p
		if d < bd: bd = d; best = q
	return best


func in_box(p: Vector3) -> bool:
	for b in boxes:
		if p.x > b[0] and p.x < b[2] and p.z > b[1] and p.z < b[3] and p.y < b[4]: return true
	return false


func ray_boxes(o: Vector3, d: Vector3) -> float:
	## nearest hit distance of a ray with the solid blocks (slab test), -1 if none
	var best := -1.0
	for b in boxes:
		var t0 := 0.0; var t1 := 1e9
		var ok := true
		for ax in 3:
			var lo: float = b[0] if ax == 0 else (0.0 if ax == 1 else b[1])
			var hi: float = b[2] if ax == 0 else (b[4] if ax == 1 else b[3])
			var oo: float = o[ax]; var dd: float = d[ax]
			if absf(dd) < 1e-6:
				if oo < lo or oo > hi: ok = false; break
			else:
				var a1 := (lo - oo) / dd; var a2 := (hi - oo) / dd
				if a1 > a2: var tmp := a1; a1 = a2; a2 = tmp
				t0 = maxf(t0, a1); t1 = minf(t1, a2)
				if t0 > t1: ok = false; break
		if ok and (best < 0 or t0 < best): best = t0
	return best


func ball_out(p: Vector3) -> bool:
	if in_city: return absf(p.x) > 60 or p.z > 100 or p.z < -40
	return absf(p.x) > 45 or absf(p.z) > 40
