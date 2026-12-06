extends SceneTree
## v39 tool: makes lighter, more minimal mice for the game.
## Run: Godot --headless --path . -s res://scripts/mouse_lo.gd [-- --ratio=0.3]
## For every mouse_*.glb, each big surface is replaced by one of the LOD levels Godot already generated at import
## (same vertices, skin weights, UVs and materials), unused vertices are dropped, and the scene is saved
## as res://models/lo/mouse_<variant>.scn with everything bundled. Skeleton, bone names and all animations stay as they are.

const VARIANTS := ["private", "drummer", "grenadier", "scout", "officer", "general", "king"]
const MIN_TRIS := 240          # small surfaces (eyes, mouth, buttons) keep their full detail
const KEEP := ["Black"]        # whiskers and thin black trims turn into wedges when simplified: keep them as they are


func _initialize() -> void:
	var ratio := 0.3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ratio="): ratio = float(a.substr(8))
	DirAccess.make_dir_recursive_absolute("res://models/lo")
	for v in VARIANTS:
		var root: Node = load("res://models/mouse_%s.glb" % v).instantiate()
		var before := 0; var after := 0
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var r := _simplify((mi as MeshInstance3D).mesh, ratio)
			(mi as MeshInstance3D).mesh = r[0]; before += r[1]; after += r[2]
		var ps := PackedScene.new(); ps.pack(root)
		var err := ResourceSaver.save(ps, "res://models/lo/mouse_%s.scn" % v, ResourceSaver.FLAG_BUNDLE_RESOURCES | ResourceSaver.FLAG_COMPRESS)
		print("MOUSE ", v, " tris ", before, " -> ", after, " save=", err)
		root.free()
	quit()


func _simplify(src: Mesh, ratio: float) -> Array:
	var out := ArrayMesh.new(); var b := 0; var a := 0
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var vcount: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var tris := idx.size() / 3; b += tris
		var mat := src.surface_get_material(s)
		if tris > MIN_TRIS and not (mat and mat.resource_name in KEEP):
			var best := idx
			var info := RenderingServer.mesh_get_surface(src.get_rid(), s)
			for lod in info.get("lods", []):
				var raw: PackedByteArray = lod["index_data"]
				var li := PackedInt32Array()
				if vcount <= 65535:
					li.resize(raw.size() / 2)
					for k in li.size(): li[k] = raw.decode_u16(k * 2)
				else:
					li = raw.to_int32_array()
				# the closest level at or above the target keeps the silhouette; never go below 40% of the target
				if li.size() >= idx.size() * ratio * 0.4 and abs(li.size() - idx.size() * ratio) < abs(best.size() - idx.size() * ratio):
					best = li
			idx = best
		# drop vertices no triangle uses any more
		var remap := PackedInt32Array(); remap.resize(vcount); remap.fill(-1)
		var keep := PackedInt32Array()
		for k in idx.size():
			var o := idx[k]
			if remap[o] < 0: remap[o] = keep.size(); keep.append(o)
			idx[k] = remap[o]
		var na := []; na.resize(Mesh.ARRAY_MAX)
		for t in Mesh.ARRAY_MAX:
			var arr = arrays[t]
			if arr == null or t == Mesh.ARRAY_INDEX: continue
			var stride: int = arr.size() / vcount
			var dst = arr.duplicate(); dst.resize(keep.size() * stride)
			for k in keep.size():
				for c in stride: dst[k * stride + c] = arr[keep[k] * stride + c]
			na[t] = dst
		na[Mesh.ARRAY_INDEX] = idx
		var flags := 0
		if arrays[Mesh.ARRAY_BONES] != null and (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() / vcount == 8:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na, [], {}, flags)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
		out.surface_set_name(out.get_surface_count() - 1, src.surface_get_name(s))
		a += idx.size() / 3
	return [out, b, a]
