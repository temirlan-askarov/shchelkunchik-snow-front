class_name SnowWall
extends Node3D
## A wall of packed snowballs. Static walls of the map have no mesh of their own (the map draws them);
## walls built by players grow ball by ball while the builder kneels and packs snow.

const STEPS := 6          # handfuls of snow packed onto the wall (also its hit points)
const LEN := 1.42         # half length
const HEIGHT := 2.1         # v41: a little above the head again (was 1.3)

var a := Vector2.ZERO
var b := Vector2.ZERO
var h := 1.34            # current collision height
var built := false       # true for player-made walls
var owner_unit = null
var mass: MeshInstance3D
var placed := 0          # handfuls already packed
var progress := 0.0      # 0..1 building progress
var hp := 0
var shown := 0.0
var wobble := 0.0
static var snow_mat: Material


static func total() -> int:
	return STEPS


func setup_static(ax: float, az: float, bx: float, bz: float, height := 1.34) -> void:
	a = Vector2(ax, az); b = Vector2(bx, bz); h = height; hp = 999


func setup_built(center: Vector3, yaw: float, who) -> void:
	built = true; owner_unit = who
	var right := Vector2(-cos(yaw), sin(yaw))
	var c := Vector2(center.x, center.z)
	a = c - right * 1.3; b = c + right * 1.3
	position = center; rotation.y = yaw
	h = 0.0; hp = 0
	mass = MeshInstance3D.new(); mass.mesh = _make_mass(); add_child(mass)
	mass.scale = Vector3(0.9, 0.001, 0.9)


func _make_mass() -> ArrayMesh:
	## one hand-packed lump of snow: a rounded box (superellipsoid) bent a little along its length,
	## uneven along the top, thicker at the base, with lumpy noise pushed along the normals
	var nz := FastNoiseLite.new(); nz.seed = randi(); nz.frequency = 1.6; nz.fractal_octaves = 3
	var big := FastNoiseLite.new(); big.seed = randi(); big.frequency = 0.35
	var bend := randf_range(-0.12, 0.12); var ph := randf() * TAU
	var NU := 40; var NV := 22
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for i in NU + 1:
		var th := -PI / 2 + PI * i / NU                        # latitude
		for j in NV + 1:
			var ph2 := TAU * j / NV                               # longitude
			var cx := cos(th) * cos(ph2); var cy := sin(th); var cz := cos(th) * sin(ph2)
			var e := 0.55
			var x := signf(cx) * pow(absf(cx), e)
			var y := signf(cy) * pow(absf(cy), e)
			var z := signf(cz) * pow(absf(cz), e)
			var u := x                                            # -1..1 along the wall
			var top := 0.88 + 0.16 * big.get_noise_1d(u * 3.0 + 5.0) - 0.12 * u * u
			var thick := 0.44 * (1.0 - 0.25 * u * u) * (1.0 + 0.35 * clampf(-y, 0.0, 1.0))
			var p := Vector3(x * LEN, (y * 0.5 + 0.5) * HEIGHT * top, z * thick)
			p.z += bend * (1.0 - u * u) + 0.05 * sin(u * 2.2 + ph)
			var n := Vector3(cx, cy, cz).normalized()
			p += n * nz.get_noise_3dv(p * 1.0) * 0.1
			p.y = maxf(p.y, 0.0)
			pts.append(p)
	for i in NU:
		for j in NV:
			var a0: int = i * (NV + 1) + j; var a1: int = a0 + 1; var b0: int = a0 + NV + 1; var b1: int = b0 + 1
			for k in [a0, a1, b0, a1, b1, b0]: st.add_vertex(pts[k])
	st.index(); st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, snow_mat)
	return m


## advance construction; returns true when a new handful was packed (for sound / dust)
func grow(amount: float) -> bool:
	progress = minf(1.0, progress + amount)
	var want := int(floorf(progress * STEPS + 0.001))
	var popped := false
	while placed < want:
		placed += 1; popped = true; wobble = 1.0
	_refresh()
	return popped


func is_done() -> bool:
	return progress >= 1.0


func damage() -> bool:
	## a snowball hit knocks a chunk off the top. Returns true when the wall is gone.
	if placed <= 0: return true
	placed -= 1
	progress = float(placed) / STEPS
	wobble = 0.6
	_refresh()
	return placed <= 0


## world position on top of the wall (for dust when packing / chunks when hit)
func top_point() -> Vector3:
	return to_global(Vector3(randf_range(-1.0, 1.0), HEIGHT * shown, 0.0))


func _refresh() -> void:
	h = 0.0 if placed <= 0 else HEIGHT * float(placed) / STEPS + 0.04
	hp = placed


func _process(dt: float) -> void:
	if not built or mass == null: return
	shown = lerpf(shown, progress, minf(1.0, dt * 10.0))
	wobble = maxf(0.0, wobble - dt * 4.0)
	var sq := sin(wobble * 9.0) * wobble * 0.05
	mass.scale = Vector3(0.82 + 0.18 * shown + sq, maxf(0.001, shown) * (1.0 - sq), 0.85 + 0.15 * shown + sq)


func seg_dist(px: float, pz: float) -> Array:
	var d := b - a
	var l2 := d.length_squared()
	var tt := clampf(((px - a.x) * d.x + (pz - a.y) * d.y) / l2, 0.0, 1.0)
	var c := a + d * tt
	return [Vector2(px, pz).distance_to(c), c]
