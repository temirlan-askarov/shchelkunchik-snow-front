class_name Unit
extends Node3D
## One fighter (nutcracker or mouse): the rigged Blender model, an AnimationTree with a lower-body / upper-body split,
## and the movement model (acceleration, turning, crouch, sprint with breath, jump), snow ammo, throwing, wall building.

signal threw(unit, from: Vector3, vel: Vector3)

const UPPER_BONES := ["spine", "head", "upperarm.L", "forearm.L", "hand.L", "upperarm.R", "forearm.R", "hand.R"]
const BASE_ANIMS := ["idle", "walk", "run", "sprint", "crouch_idle", "crouch_walk", "jump", "scoop", "build", "frozen", "hit", "victory"]
const ONCE := ["throw", "hit", "victory", "shake", "bow", "boss_appear", "boss_attack", "boss_summon", "boss_defeat"]
# speeds (m/s, model at scale 1, leg length k = 1) at which each clip's feet do not slide
const NATURAL := {"walk": 0.97, "run": 5.13, "sprint": 9.1, "crouch_walk": 0.95}

const RUN := 5.0
const SPRINT := 7.4
const CROUCH := 2.3
const BUILD_TIME := 2.8
const WALL_COST := 3
const MAX_SNOW := 8
const SCOOP_PILE := 0.42        # v32: faster scooping (was 0.6 / 1.25)
const SCOOP_GROUND := 0.5        # v41: no snow piles any more — the ground is the only source
const MAX_WALLS := 3
const GRAV := 22.0
const JUMP_V := 7.4
const FREEZE_T := 3.0
const R := 0.42

var team := 0                 # 0 nutcrackers, 1 mice
var kind := "nut"             # nut | mouse | king
var is_player := false
var carrying := false               # v41: holding a present in front with both hands (upper-body "carry" clip)
var _up_carry := false
var name_txt := ""
var trail_col := Color(0, 0, 0, 0)   # snowball trail of rare outfits (alpha 0 = none)
var win_anim := "victory"            # legendary outfits dance when they win
var model: Node3D
var skel: Skeleton3D
var tree: AnimationTree
var hand_bone := -1
var scale_k := 0.78
var leg_k := 1.0
var height := 1.75

# movement state
var vel := Vector3.ZERO
var yaw := 0.0                # facing (rad), forward = (sin, 0, cos)
var on_ground := true
var crouch := false
var crouch_amt := 0.0
var sprinting := false
var stamina := 1.0
var winded := false           # ran out of breath: no sprint until 35 %
var lean := 0.0

# combat
var snow := 3
var charge := 0.0
var charging := false
var throw_t := -1.0           # time since release (-1 none)
var throw_pending := false
var throw_aim := Vector3.ZERO
var cooldown := 0.0
var scoop_t := 0.0
var scooping := false
var snow_max := MAX_SNOW        # v32: the story caps it at 2 until the sack is found
var speed_k := 1.0             # v32: the ice sword makes the Nutcracker quicker
var charge_k := 1.0             # v32: slow-motion keeps the wind-up in real time
var building: SnowWall = null
var my_walls: Array = []
var frozen_t := 0.0
var hit_t := -1.0
var hp := 1
var hit_r := R
var floor_y := 0.0           # ground height under this unit (the Mouse King's dais)              # body radius for snowballs / pushing (the boss is bigger)
var max_hp := 1
var hits := 0
const FROST_SHADER := preload("res://shaders/frost_body.gdshader")
var frost_mat: ShaderMaterial
var frost_amt := 0.0
var frost_on := false
var base_state := "idle"
var won := false
var gesture := ""             # menu gestures on top of everything: wave / salute / victory, for gesture_t seconds
var gesture_t := 0.0
var anim_list: Array = []
var lids: Array[int] = []
var blink_t := 2.0
var blink_ph := -1.0
var hand_ball: MeshInstance3D
# face: jaw / brows / ears are posed by code on top of the clips (talking, "crack", emotions)
var face_b := {}              # bone name -> index
var jaw_amt := 0.0
var crack_t := -1.0
var talking := false
var talk_t := 0.0             # seconds of speech left (dialogue lines)
var talk_ph := 0.0
var emotion := ""             # "" | happy | angry | surprised | sly | sad
var emotion_t := 0.0
var brow_amt := Vector2.ZERO  # x = raise, y = inner-down (anger)
var squint := 0.0
var ear_amt := 0.0
var scoop_pile = null

# set by controller each frame
var in_move := Vector2.ZERO   # desired planar direction (world x, z), length 0..1
var in_sprint := false
var in_crouch := false
var in_jump := false
var face_yaw := 0.0           # yaw to face while aiming
var aiming := false

static var acc_scene: Node3D
static var mat_cache := {}
static var scene_cache := {}


func setup(p_team: int, p_kind: String, variant: String, outfit: Dictionary) -> void:
	team = p_team; kind = p_kind
	# v39: mice use the light, more minimal models (~8k instead of ~28k triangles, same rig and animations; tools: scripts/mouse_lo.gd)
	var path := "res://models/nutcracker.glb" if kind == "nut" else "res://models/lo/mouse_%s.scn" % ("king" if kind == "king" else variant)
	if not scene_cache.has(path): scene_cache[path] = load(path)     # v42: kept, so a new wave never re-reads a model
	model = (scene_cache[path] as PackedScene).instantiate()
	add_child(model)
	scale_k = (1.12 if kind == "king" else (0.78 if kind == "nut" else 0.85)) * float(outfit.get("h", 1.0))
	leg_k = 1.0 if kind == "nut" else 0.87
	model.scale = Vector3.ONE * scale_k
	height = (2.05 if kind == "nut" else 1.9) * scale_k
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	hand_bone = skel.find_bone("hand.R")
	if kind == "king": max_hp = 3
	hp = max_hp
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if kind == "nut": dress(outfit)
	else: mouse_skin(outfit.get("mskin", "base"))
	for b in ["lid.L", "lid.R"]:
		var i := skel.find_bone(b)
		if i >= 0: lids.append(i)
	for b in ["jaw", "brow.L", "brow.R", "ear.L", "ear.R"]:
		var i := skel.find_bone(b)
		if i >= 0: face_b[b] = i
	blink_t = randf_range(0.5, 4.0)
	_build_tree()
	hand_ball = MeshInstance3D.new()
	var hb := SphereMesh.new(); hb.radius = 0.12; hb.height = 0.24; hb.radial_segments = 14; hb.rings = 8
	hb.material = SnowWall.snow_mat if SnowWall.snow_mat else null
	hand_ball.mesh = hb; hand_ball.visible = false; hand_ball.top_level = true
	add_child(hand_ball)
	# frozen look: a frost overlay that creeps up the body (replaces the old ice block)
	frost_mat = ShaderMaterial.new(); frost_mat.shader = FROST_SHADER
	frost_mat.set_shader_parameter("top", height / scale_k * 1.05)


func make_boss(k: float) -> void:
	## the Mouse King: a scaled-up general with a gold crown
	scale_k *= k; model.scale = Vector3.ONE * scale_k; height *= k; hit_r = R * k
	var gold := StandardMaterial3D.new(); gold.albedo_color = Color(1.0, 0.76, 0.22); gold.metallic = 1.0; gold.roughness = 0.28
	gold.emission_enabled = true; gold.emission = Color(1.0, 0.6, 0.15); gold.emission_energy_multiplier = 0.35
	var gem := StandardMaterial3D.new(); gem.albedo_color = Color(0.9, 0.05, 0.15); gem.emission_enabled = true; gem.emission = Color(1, 0.1, 0.2); gem.emission_energy_multiplier = 1.5
	var root := Node3D.new()
	var band := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.19; cm.bottom_radius = 0.16; cm.height = 0.12; cm.radial_segments = 20
	cm.material = gold; band.mesh = cm; root.add_child(band)
	for i in 6:
		var a := i * TAU / 6.0
		var sp := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.0; pm.bottom_radius = 0.05; pm.height = 0.16; pm.radial_segments = 6
		pm.material = gold; sp.mesh = pm; sp.position = Vector3(cos(a) * 0.17, 0.13, sin(a) * 0.17); root.add_child(sp)
		var g := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.028; sm.height = 0.056; sm.material = gem; g.mesh = sm
		g.position = Vector3(cos(a) * 0.19, 0.0, sin(a) * 0.19); root.add_child(g)
	root.scale = Vector3.ONE * 1.25
	var att := BoneAttachment3D.new(); att.bone_name = "head"; skel.add_child(att)
	att.add_child(root)
	# a soft red aura so he reads in the dark
	var aura := OmniLight3D.new(); aura.light_color = Color(1.0, 0.35, 0.3); aura.omni_range = 4.5; aura.light_energy = 1.2
	aura.position = Vector3(0, height * 0.6, 1.2); add_child(aura)
	var hb := skel.find_bone("head")
	var top := skel.get_bone_global_rest(hb).origin + Vector3(0, float(get_meta("crown_y", 0.6)), 0.0)
	root.transform = skel.get_bone_global_rest(hb).affine_inverse() * Transform3D(Basis.IDENTITY.rotated(Vector3.RIGHT, -0.15), top)
	set_meta("crown", root)


# ---------------------------------------------------------------- outfit
func mouse_skin(id: String) -> void:
	var pal: Dictionary = G.MOUSE_SKINS.get(id, {})
	for n in model.find_children("Skin_*", "", true, false):
		(n as Node3D).visible = String(n.name) == "Skin_" + id
	if pal.is_empty(): return
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for i in m3.mesh.get_surface_count():
			var mat := m3.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or not pal.has(mat.resource_name): continue
			var key := "m|%s|%s" % [mat.resource_name, id]
			if not mat_cache.has(key):
				var d := mat.duplicate() as StandardMaterial3D; d.albedo_color = pal[mat.resource_name]; mat_cache[key] = d
			m3.set_surface_override_material(i, mat_cache[key])


func dress(of: Dictionary) -> void:
	var skin: Dictionary = G.SKINS.get(of.get("skin", "classic"), G.SKINS["classic"])
	var base: Dictionary = G.SKINS["classic"]["c"]
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for i in m3.mesh.get_surface_count():
			var mat := m3.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null: continue
			var n := mat.resource_name
			var c = skin["c"].get(n, base.get(n))
			if n == "Hair" and of.has("hair"): c = of["hair"]          # story allies: their own hair / moustache colour
			if c == null: continue
			var mx: Dictionary = skin.get("mat", {}).get(n, {})
			var key := "%s|%s|%s" % [n, c, str(mx)]
			if not mat_cache.has(key):
				var d := mat.duplicate() as StandardMaterial3D
				d.albedo_color = G.col(c)
				if mx.has("metal"): d.metallic = mx["metal"]
				if mx.has("rough"): d.roughness = mx["rough"]
				if mx.has("emit"):
					d.emission_enabled = true; d.emission = G.col(c); d.emission_energy_multiplier = mx["emit"]
				mat_cache[key] = d
			m3.set_surface_override_material(i, mat_cache[key])
	if acc_scene == null:
		acc_scene = load("res://models/accessories.glb").instantiate()
	for slot in G.SLOTS:
		var id = of.get(slot)
		if id == null or not G.ITEMS.has(id): continue
		var it: Dictionary = G.ITEMS[id]
		if slot == "hat":
			var h := model.find_child("Hat", true, false)
			if h: h.visible = false
		for a in it["acc"]:
			_wear(a, it)
	_outfit_fx(of)


func _outfit_fx(of: Dictionary) -> void:
	## rare outfits stand out: epic - a few sparkles and a coloured snowball trail; legendary - glow, a sparkle aura,
	## a golden trail and a dance when they win. Some things have their own effect (ice, royal, rocket flames).
	var old := get_node_or_null("OutfitFx")
	if old: old.free()
	trail_col = Color(0, 0, 0, 0); win_anim = "victory"
	var best := 0; var fx: Array = []
	for slot in ["skin"] + G.SLOTS:
		var id = of.get(slot, "classic" if slot == "skin" else null)
		if id == null or not (G.SKINS.has(id) or G.ITEMS.has(id)): continue
		best = maxi(best, ["r_common", "r_rare", "r_epic", "r_legend"].find(G.rarity_key(id)))
		var f = G.entry(id).get("fx")
		if f: fx.append(f)
	if best < 2 and fx.is_empty(): return
	var root := Node3D.new(); root.name = "OutfitFx"; add_child(root)
	var col := Color(0.78, 0.6, 1.0) if best == 2 else Color(1.0, 0.82, 0.4)
	if fx.has("frost"): col = Color(0.6, 0.88, 1.0)
	elif fx.has("sparkle"): col = Color(1.0, 0.6, 0.85)
	trail_col = col
	if best >= 3 or fx.has("royal") or fx.has("gold"): win_anim = "dance"
	var e := CPUParticles3D.new(); root.add_child(e)
	var q := QuadMesh.new(); q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = col; m.vertex_color_use_as_albedo = false
	q.material = m; e.mesh = q
	e.amount = 10 if best == 2 else 22; e.lifetime = 1.6; e.local_coords = false
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; e.emission_box_extents = Vector3(0.35, height * 0.45, 0.3)
	e.position = Vector3(0, height * 0.5, 0)
	e.direction = Vector3.UP; e.spread = 20; e.gravity = Vector3(0, 0.25, 0); e.initial_velocity_min = 0.05; e.initial_velocity_max = 0.2
	var cr := Curve.new(); cr.add_point(Vector2(0, 0.0)); cr.add_point(Vector2(0.3, 1.0)); cr.add_point(Vector2(1, 0.0)); e.scale_amount_curve = cr
	if best >= 3 or fx.has("royal") or fx.has("frost"):
		var l := OmniLight3D.new(); l.light_color = col; l.light_energy = 0.55; l.omni_range = 1.8; l.position = Vector3(0, height * 0.6, 0.4)
		root.add_child(l)
	if fx.has("rocket"):                         # flickering flames under the rocket pack nozzles
		var spine := skel.find_bone("spine")
		var att := BoneAttachment3D.new(); att.bone_name = "spine"; skel.add_child(att); att.name = "RocketFx"
		root.tree_exiting.connect(func(): if is_instance_valid(att): att.queue_free())
		for sx in [-1.0, 1.0]:
			var f := CPUParticles3D.new(); att.add_child(f)
			var fq := QuadMesh.new(); fq.size = Vector2(0.08, 0.08)
			var fm := m.duplicate() as StandardMaterial3D; fm.albedo_color = Color(1.0, 0.55, 0.15); fq.material = fm; f.mesh = fq
			f.amount = 14; f.lifetime = 0.35; f.local_coords = false; f.direction = Vector3.DOWN; f.spread = 12
			f.initial_velocity_min = 0.6; f.initial_velocity_max = 1.0; f.gravity = Vector3.ZERO; f.scale_amount_curve = cr
			var rest := skel.get_bone_global_rest(spine)
			f.transform = rest.affine_inverse() * _skel_from_model() * Transform3D(Basis(), Vector3(-0.12 * sx, 0.9, -(0.3 * 0.86 + 0.15)))


func _wear(a: String, it: Dictionary) -> void:
	var proto := acc_scene.find_child("Acc_" + a, true, false) as Node3D
	if proto == null: return
	var xf := Transform3D.IDENTITY
	var n: Node = proto
	while n and n != acc_scene:
		xf = (n as Node3D).transform * xf; n = n.get_parent()
	var bone := "head"
	match a:
		"Scarf", "Cape", "Backpack", "Wings", "Snood", "Garland", "OrderSash", "FurBoa", "Mantle", "GiftSack", "RocketPack", "FirTree", "KnightShield": bone = "spine"
		"MittenL", "FurGloveL", "IceGauntletL": bone = "hand.L"
		"MittenR", "FurGloveR", "IceGauntletR": bone = "hand.R"
	var att := BoneAttachment3D.new(); att.bone_name = bone; skel.add_child(att)
	var c := proto.duplicate() as Node3D
	att.add_child(c)
	var sk_from_model := _skel_from_model()
	c.transform = skel.get_bone_global_rest(skel.find_bone(bone)).affine_inverse() * sk_from_model * xf
	for mi in c.find_children("*", "MeshInstance3D", true, false) + ([c] if c is MeshInstance3D else []):
		var m3 := mi as MeshInstance3D
		m3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in m3.mesh.get_surface_count():
			var mat := m3.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null: continue
			var mn := mat.resource_name
			if mn == "AccTint" or mn == "AccTint2":
				var col = it.get("t1" if mn == "AccTint" else "t2", 0xffffff)
				var key := "acc|%s" % col
				if not mat_cache.has(key):
					var d := mat.duplicate() as StandardMaterial3D; d.albedo_color = G.col(col); mat_cache[key] = d
				m3.set_surface_override_material(i, mat_cache[key])


func _skel_from_model() -> Transform3D:
	## transform taking model-root space into skeleton space (the armature node may carry a transform)
	var xf := Transform3D.IDENTITY
	var n: Node = skel
	while n and n != model:
		xf = (n as Node3D).transform * xf; n = n.get_parent()
	return xf.affine_inverse()


# ---------------------------------------------------------------- animation tree
func _build_tree() -> void:
	var ap := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for nm in ap.get_animation_list():
		var an := ap.get_animation(nm)
		an.loop_mode = Animation.LOOP_NONE if nm in ONCE else Animation.LOOP_LINEAR
		for k in range(an.get_track_count() - 1, -1, -1):          # eyelids belong to the blink code, not the clips
			var tp := an.track_get_path(k)
			if tp.get_subname_count() > 0:
				var bn := String(tp.get_subname(0))
				if bn.begins_with("lid.") or bn == "jaw" or bn.begins_with("brow.") or bn.begins_with("ear."): an.remove_track(k)
	tree = AnimationTree.new()
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(ap)
	var bt := AnimationNodeBlendTree.new()
	var base := AnimationNodeTransition.new()
	base.xfade_time = 0.18
	var i := 0
	anim_list = BASE_ANIMS.duplicate()
	for g in ["wave", "salute", "dance", "shake", "bow", "boss_appear", "boss_attack", "boss_summon", "boss_defeat"]:
		if ap.has_animation(g): anim_list.append(g)
	for nm in anim_list:
		base.add_input(nm)
		base.set_input_reset(i, nm in ["jump", "hit", "victory", "build", "scoop"])
		var a := AnimationNodeAnimation.new(); a.animation = nm
		bt.add_node("a_" + nm, a)
		i += 1
	bt.add_node("base", base)
	for j in anim_list.size(): bt.connect_node("base", j, "a_" + anim_list[j])
	var ts := AnimationNodeTimeScale.new(); bt.add_node("ts", ts); bt.connect_node("ts", 0, "base")
	var up := AnimationNodeTransition.new(); up.xfade_time = 0.06
	up.add_input("charge"); up.add_input("throw"); up.set_input_reset(0, true); up.set_input_reset(1, true)
	var ac := AnimationNodeAnimation.new(); ac.animation = "throw_charge"; bt.add_node("a_charge", ac)
	var at := AnimationNodeAnimation.new(); at.animation = "throw"; bt.add_node("a_throw", at)
	bt.add_node("upper", up); bt.connect_node("upper", 0, "a_charge"); bt.connect_node("upper", 1, "a_throw")
	if ap.has_animation("carry"):
		up.add_input("carry")
		var acr := AnimationNodeAnimation.new(); acr.animation = "carry"; bt.add_node("a_carry", acr)
		bt.connect_node("upper", 2, "a_carry")
	var layer := AnimationNodeBlend2.new(); layer.filter_enabled = true
	var thr := ap.get_animation("throw")
	for k in thr.get_track_count():
		var p := thr.track_get_path(k)
		if p.get_subname_count() > 0 and String(p.get_subname(0)) in UPPER_BONES:
			layer.set_filter_path(p, true)
	bt.add_node("layer", layer); bt.connect_node("layer", 0, "ts"); bt.connect_node("layer", 1, "upper")
	bt.connect_node("output", 0, "layer")
	tree.tree_root = bt
	tree.active = true
	_set_base("idle")


var _anims_cache: PackedStringArray


func anim_names() -> PackedStringArray:
	if _anims_cache.is_empty():
		var ap := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		_anims_cache = ap.get_animation_list()
	return _anims_cache


func _set_base(s: String) -> void:
	if s == base_state: return
	base_state = s
	tree.set("parameters/base/transition_request", s)


# ---------------------------------------------------------------- per-frame
func play_gesture(g: String, dur: float) -> void:
	if g == gesture and gesture_t > 0.0: gesture_t = maxf(gesture_t, dur); return
	gesture = g; gesture_t = dur


func is_frozen() -> bool:
	return frozen_t > 0.0


func hit_h() -> float:
	return height * lerpf(1.0, 0.66, crouch_amt)


func tick(dt: float, game) -> void:
	cooldown = maxf(0.0, cooldown - dt)
	if frozen_t > 0.0:
		frozen_t -= dt
		vel = Vector3.ZERO
		if frozen_t <= 0.0: game.thaw(self)
		_animate(dt, 0.0)
		return
	if won:
		vel.x = 0; vel.z = 0; _set_base("victory"); _animate(dt, 0.0); return
	# ---- building a wall: stand still and pack snow ball by ball
	if building:
		if in_move.length() > 0.3 or in_jump or not on_ground:
			building = null              # interrupted: what is packed stays
		else:
			vel = vel.move_toward(Vector3.ZERO, 30 * dt)
			if building.grow(dt / BUILD_TIME): game.wall_pack(building)
			if building.is_done(): building = null
	# ---- scooping snow
	var busy := building != null
	if scooping and not busy and snow < snow_max and on_ground and in_move.length() < 0.3:
		var pile = game.near_pile(position)
		scoop_pile = pile
		var need := SCOOP_PILE if pile else SCOOP_GROUND
		scoop_t += dt
		vel = vel.move_toward(Vector3.ZERO, 30 * dt)
		if scoop_t >= need:
			scoop_t = 0.0
			if pile:
				if pile["amount"] > 0: pile["amount"] -= 1; game.world.update_pile(pile); snow += 1
			else: snow += 1
			game.on_scoop(self)
		busy = true
	else:
		scoop_t = 0.0; scoop_pile = null
	# ---- stance
	crouch = in_crouch and on_ground and not busy
	crouch_amt = move_toward(crouch_amt, 1.0 if crouch else 0.0, dt * 6.0)
	var want := in_move.limit_length(1.0)
	sprinting = in_sprint and not crouch and not winded and want.length() > 0.5 and not charging and on_ground and not busy
	if sprinting:
		stamina = maxf(0.0, stamina - dt * 0.28)
		if stamina <= 0.0: winded = true
	else:
		stamina = minf(1.0, stamina + dt * (0.12 if want.length() > 0.1 else 0.22))
		if stamina > 0.35: winded = false
	var top: float = (SPRINT if sprinting else (CROUCH if crouch else RUN)) * speed_k
	if charging: top = minf(top, 3.2)
	if busy: top = 0.0
	var target := Vector3(want.x, 0, want.y) * top
	var hv := Vector3(vel.x, 0, vel.z)
	var acc := 26.0 if target.length() > hv.length() else 20.0
	if not on_ground: acc = 4.0
	hv = hv.move_toward(target, acc * dt)
	vel.x = hv.x; vel.z = hv.z
	# ---- jump / gravity
	if in_jump and on_ground and not busy and not crouch:
		vel.y = JUMP_V; on_ground = false; game.on_jump(self)
	if not on_ground:
		vel.y -= GRAV * dt
	position += vel * dt
	if position.y <= floor_y:
		if not on_ground and vel.y < -3: game.on_land(self)
		position.y = floor_y; vel.y = 0.0; on_ground = true
	elif on_ground and position.y > floor_y + 0.01:
		on_ground = false
	game.collide(self)
	# ---- facing: turn towards the run direction, or the aim while throwing
	var speed := Vector2(vel.x, vel.z).length()
	var face := yaw
	if scooping and scoop_pile != null and scoop_t > 0.0:
		face = atan2(scoop_pile["pos"].x - position.x, scoop_pile["pos"].z - position.z)
	elif aiming or charging or throw_t >= 0.0 and throw_t < 0.5: face = face_yaw
	elif speed > 0.4: face = atan2(vel.x, vel.z)
	var turn := angle_difference(yaw, face)
	var rate := (14.0 if speed < 5.5 else 8.0) * dt
	var dy: float = clampf(turn, -rate, rate)
	yaw = wrapf(yaw + dy, -PI, PI)
	lean = lerpf(lean, clampf(-dy / maxf(dt, 0.001) * 0.035 * clampf(speed / 6.0, 0, 1), -0.22, 0.22), minf(1.0, dt * 8))
	rotation = Vector3(0, yaw, 0)
	if not has_meta("pose_lock"): model.rotation = Vector3(0, 0, lean)
	# ---- throwing
	if charging: charge = minf(1.0, charge + dt * charge_k / 0.7)
	if throw_t >= 0.0:
		throw_t += dt
		if throw_pending and throw_t >= 0.13:
			throw_pending = false
			_release(game)
	_animate(dt, speed)


func start_charge() -> bool:
	if charging or cooldown > 0.0 or snow <= 0 or is_frozen() or building or won: return false
	charging = true; charge = 0.0; scooping = false
	tree.set("parameters/upper/transition_request", "charge")
	return true


func release_throw(aim_point: Vector3) -> void:
	if not charging: return
	charging = false
	throw_aim = aim_point
	throw_t = 0.0; throw_pending = true; cooldown = 0.42
	if kind == "nut": crack()
	tree.set("parameters/upper/transition_request", "throw")


func cancel_charge() -> void:
	charging = false; charge = 0.0


func hand_pos() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(hand_bone).origin


func _release(game) -> void:
	if snow <= 0: return
	snow -= 1
	var from := hand_pos()
	var spd := throw_speed(from, throw_aim, game.G_BALL)
	threw.emit(self, from, ballistic(from, throw_aim, spd, game.G_BALL))
	charge = 0.0


func throw_speed(from: Vector3, to: Vector3, g: float) -> float:
	if not is_player: return 19.0 + 14.0 * charge
	# v32: the player's ball always reaches the crosshair (a quick tap still flies true, a full charge flies flatter)
	var dd := to - from
	var need_v := sqrt(g * maxf(Vector2(dd.x, dd.z).length(), 0.1) * 1.08 + maxf(dd.y, 0.0) * g * 2.0)
	return clampf(maxf(24.0 + 14.0 * charge, need_v), 0.0, 46.0)


static func ballistic(from: Vector3, to: Vector3, spd: float, g: float) -> Vector3:
	## launch velocity of speed spd that lands on `to` along the low arc (or the longest throw if out of reach)
	var d := to - from
	var hd := Vector2(d.x, d.z)
	var x := hd.length()
	var dir2 := hd.normalized() if x > 0.01 else Vector2(0, 1)
	var y := d.y
	var v2 := spd * spd
	var disc := v2 * v2 - g * (g * x * x + 2 * y * v2)
	var ang := PI / 4
	if disc >= 0.0 and x > 0.01:
		ang = atan((v2 - sqrt(disc)) / (g * x))
	return Vector3(dir2.x * cos(ang) * spd, sin(ang) * spd, dir2.y * cos(ang) * spd)


func start_build(game) -> bool:
	if building or is_frozen() or not on_ground or charging or won: return false
	if snow < WALL_COST: return false
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var c := position + fwd * 0.9
	if not game.can_build(c): return false
	snow -= WALL_COST
	my_walls = my_walls.filter(func(w): return is_instance_valid(w))
	if my_walls.size() >= MAX_WALLS: game.world.remove_wall(my_walls.pop_front())
	building = game.world.add_built_wall(c, yaw, self)
	my_walls.append(building)
	vel = Vector3.ZERO; scooping = false
	return true


func freeze() -> void:
	frozen_t = FREEZE_T
	charging = false; building = null; scooping = false; throw_pending = false; throw_t = -1.0
	tree.set("parameters/layer/blend_amount", 0.0)


func unfreeze() -> void:
	frozen_t = 0.0


func _blink(dt: float) -> void:
	if lids.is_empty(): return
	var closed := 0.0
	if is_frozen(): closed = 0.0
	elif hit_t >= 0.0 and hit_t < 0.3: closed = 1.0
	else:
		blink_t -= dt
		if blink_t <= 0.0 and blink_ph < 0.0: blink_ph = 0.0
		if blink_ph >= 0.0:
			if not has_meta("hold_blink"): blink_ph += dt
			var d := 0.15
			closed = 1.0 - absf(blink_ph / d * 2.0 - 1.0)
			if blink_ph >= d:
				blink_ph = -1.0
				blink_t = 0.18 if randf() < 0.15 else randf_range(2.0, 5.5)     # sometimes a quick double blink
	if not is_frozen(): closed = maxf(closed, squint)
	var sc := Vector3(1.0, lerpf(0.03, 1.0, clampf(closed, 0.0, 1.0)), 1.0)
	for i in lids: skel.set_bone_pose_scale(i, sc)


func _hand_ball() -> void:
	## the snowball being formed sits between the palms while scooping
	var need := SCOOP_PILE if scoop_pile else SCOOP_GROUND
	var f := scoop_t / need if (scooping and scoop_t > 0.0) else -1.0
	hand_ball.visible = f > 0.3
	if not hand_ball.visible: return
	var l := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand.L")).origin
	var r := skel.global_transform * skel.get_bone_global_pose(hand_bone).origin
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	hand_ball.global_position = (l + r) * 0.5 + fwd * 0.07 * scale_k / 0.78 + Vector3(0, -0.05, 0)
	hand_ball.scale = Vector3.ONE * lerpf(0.35, 1.0, clampf((f - 0.3) / 0.6, 0.0, 1.0)) * scale_k / 0.78


func _animate(dt: float, speed: float) -> void:
	var st := "idle"
	var tscale := 1.0
	var k := scale_k * leg_k
	if gesture_t > 0.0:
		gesture_t -= dt
		if gesture in anim_list: st = gesture
	if st != "idle": pass
	elif is_frozen(): st = "frozen"
	elif won: st = win_anim if win_anim in anim_list else "victory"
	elif hit_t >= 0.0 and hit_t < 0.45: st = "hit"
	elif not on_ground: st = "jump"
	elif building: st = "build"
	elif scooping and scoop_t > 0.0: st = "scoop"; tscale = 1.2 / (SCOOP_PILE if scoop_pile else SCOOP_GROUND)
	elif crouch_amt > 0.5:
		if speed > 0.25: st = "crouch_walk"; tscale = speed / (NATURAL["crouch_walk"] * k)
		else: st = "crouch_idle"
	elif speed > 6.0: st = "sprint"; tscale = speed / (NATURAL["sprint"] * k)
	elif speed > 2.0: st = "run"; tscale = speed / (NATURAL["run"] * k)
	elif speed > 0.25: st = "walk"; tscale = speed / (NATURAL["walk"] * k)
	if hit_t >= 0.0: hit_t += dt
	_set_base(st)
	tree.set("parameters/ts/scale", clampf(tscale, 0.6, 2.6))
	_face(dt)
	_frost(dt)
	_blink(dt)
	_hand_ball()
	var up_target := 0.0
	if charging: up_target = 1.0; _up_carry = false
	elif throw_t >= 0.0 and throw_t < 0.62: up_target = 1.0; _up_carry = false
	elif throw_t >= 0.62: throw_t = -1.0
	if up_target == 0.0 and carrying and "carry" in anim_names():
		up_target = 1.0
		if not _up_carry: _up_carry = true; tree.set("parameters/upper/transition_request", "carry")
	var cur: float = tree.get("parameters/layer/blend_amount")
	tree.set("parameters/layer/blend_amount", move_toward(cur, up_target, dt * (14.0 if up_target > cur else 4.0)))


# ---------------------------------------------------------------- face
func set_emotion(e: String, dur := 1.2) -> void:
	emotion = e; emotion_t = dur


func crack() -> void:
	## the nutcracker's jaw snaps open and shut (on a throw)
	crack_t = 0.0


func _bone_offset(i: int, t_model: Transform3D) -> void:
	## pose bone i so that, relative to its rest, it moves by t_model (given in skeleton space at rest)
	var rg := skel.get_bone_global_rest(i)
	var loc := skel.get_bone_rest(i) * (rg.affine_inverse() * t_model * rg)
	skel.set_bone_pose_position(i, loc.origin)
	skel.set_bone_pose_rotation(i, loc.basis.get_rotation_quaternion())


func _face(dt: float) -> void:
	if face_b.is_empty(): return
	# automatic moods from what the fighter is doing (an explicit set_emotion wins while it lasts)
	var e := emotion if emotion_t > 0.0 else ""
	emotion_t = maxf(0.0, emotion_t - dt)
	if e == "":
		if is_frozen() or (hit_t >= 0.0 and hit_t < 0.6): e = "surprised"
		elif won or (gesture in ["victory", "dance"] and gesture_t > 0.0): e = "happy"
		elif charging: e = "angry"
		elif team == 1: e = "sly"
	var jaw_w := 0.0
	var brow := Vector2.ZERO
	var sq := 0.0
	var ear := 0.0
	match e:
		"happy": jaw_w = 0.25; brow = Vector2(0.6, -0.3); sq = 0.4; ear = 0.5
		"angry": jaw_w = 0.08; brow = Vector2(-0.2, 1.0); sq = 0.3; ear = -0.6
		"surprised": jaw_w = 0.75; brow = Vector2(1.0, -0.4); sq = 0.0; ear = 1.0
		"sly": jaw_w = 0.05; brow = Vector2(0.1, 0.55); sq = 0.38; ear = 0.2
		"sad": jaw_w = 0.05; brow = Vector2(0.3, -0.9); sq = 0.3; ear = -1.0
	talk_t = maxf(0.0, talk_t - dt)
	if talking or talk_t > 0.0:
		talk_ph += dt * 11.0
		jaw_w = maxf(jaw_w, 0.25 + 0.4 * absf(sin(talk_ph)) * (0.6 + 0.4 * sin(talk_ph * 0.37)))
	if crack_t >= 0.0:
		crack_t += dt
		jaw_w = maxf(jaw_w, 1.0 - absf(crack_t / 0.16 - 1.0))
		if crack_t > 0.32: crack_t = -1.0
	jaw_amt = lerpf(jaw_amt, jaw_w, 1.0 if crack_t >= 0.0 else minf(1.0, dt * 16.0))
	brow_amt = brow_amt.lerp(brow, minf(1.0, dt * 9.0))
	squint = lerpf(squint, sq, minf(1.0, dt * 8.0))
	ear_amt = lerpf(ear_amt, ear, minf(1.0, dt * 7.0))
	if face_b.has("jaw"):
		var i: int = face_b["jaw"]
		var h := skel.get_bone_global_rest(i).origin
		var b := Basis(Vector3.RIGHT, jaw_amt * float(get_meta("jaw_max", 0.42)))
		_bone_offset(i, Transform3D(b, h - b * h))
	for side in ["L", "R"]:
		var sg := 1.0 if side == "L" else -1.0
		var bn: String = "brow." + side
		if face_b.has(bn):
			var i: int = face_b[bn]
			var h := skel.get_bone_global_rest(i).origin
			var b := Basis(Vector3.BACK, sg * brow_amt.y * 0.42)
			_bone_offset(i, Transform3D(b, h - b * h + Vector3(0, brow_amt.x * float(get_meta("brow_up", 0.009)) - brow_amt.y * 0.012, 0)))
		var en: String = "ear." + side
		if face_b.has(en):
			var i: int = face_b[en]
			var h := skel.get_bone_global_rest(i).origin
			var b := Basis(Vector3.BACK, -sg * ear_amt * 0.35) * Basis(Vector3.RIGHT, -ear_amt * 0.15 + 0.05 * sin(talk_ph))
			_bone_offset(i, Transform3D(b, h - b * h))


func _frost(dt: float) -> void:
	var want := 1.0 if is_frozen() else 0.0
	if want == frost_amt and not frost_on: return
	frost_amt = move_toward(frost_amt, want, dt * (3.2 if want > frost_amt else 1.6))
	frost_mat.set_shader_parameter("amount", frost_amt)
	var on := frost_amt > 0.001
	if on != frost_on:
		frost_on = on
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = frost_mat if on else null


func show_tag(text: String, col := Color(1.0, 0.86, 0.5)) -> void:
	## a small floating name above the head (story allies)
	var l := Label3D.new(); l.text = text; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = false
	l.font_size = 40; l.pixel_size = 0.0042; l.outline_size = 10; l.modulate = col; l.outline_modulate = Color(0.05, 0.06, 0.12, 0.85)
	l.position.y = height + 0.32; l.visibility_range_end = 16.0; l.visibility_range_end_margin = 3.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(l)
