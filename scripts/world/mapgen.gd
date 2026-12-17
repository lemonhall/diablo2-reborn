class_name MapGen
## Grid-based area layout generation (engine-agnostic data).

const BLOCK_NON := ["bush", "tuft", "mushroom", "bones", "skull", "web", "rubble", "signpost", "flowers", "fern", "walltorch"]
const BLOCK_PREFIX := ["tree_", "rock", "boulder", "stalagmite", "crate", "barrel", "chest", "pillar", "tombstone", "sarcophagus",
	"well", "torch", "shrine", "campfire", "stash", "tent", "wagon", "cart", "banner", "cairn", "cave_entrance", "stairs", "portal_", "waypoint", "bonepile"]


static func blocks_tile(prop: String) -> bool:
	for p in BLOCK_NON:
		if prop.begins_with(p):
			return false
	for p in BLOCK_PREFIX:
		if prop.begins_with(p):
			return true
	return false


static func generate(area: Dictionary, seed_int: int, difficulty: int = 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(seed_int) + "|" + str(area["id"]) + "|" + str(difficulty))
	match str(area["kind"]):
		"town":
			return _gen_town(area, rng)
		"dungeon":
			return _gen_dungeon(area, rng)
		_:
			return _gen_wild(area, rng)


static func _new_map(area: Dictionary, w: int, h: int, ground: String) -> Dictionary:
	var n := w * h
	var t := PackedInt32Array(); t.resize(n); t.fill(0)
	var bl := PackedByteArray(); bl.resize(n); bl.fill(0)
	var flags2 := PackedByteArray(); flags2.resize(n); flags2.fill(0)
	var flags_path := PackedByteArray(); flags_path.resize(n); flags_path.fill(0)
	var water := PackedByteArray(); water.resize(n); water.fill(0)
	return {
		"w": w, "h": h, "id": area["id"], "kind": area["kind"], "act": int(area["act"]), "level": int(area["level"]),
		"terrain_names": [ground], "terrain": t, "blocked": bl, "second": flags2, "path": flags_path, "water": water,
		"props": [], "exits": [], "walls": [], "waypoint": Vector2i(-1, -1), "stash": Vector2i(-1, -1), "npcs": [],
		"boss_tile": Vector2i(-1, -1), "spawn": Vector2i(int(w / 2.0), int(h / 2.0)), "spawn_tiles": [], "is_town": false,
		"used": {}, "water_type": "",
	}


static func _terr_i(map: Dictionary, name: String) -> int:
	var idx: int = map.terrain_names.find(name)
	if idx < 0:
		map.terrain_names.append(name)
		idx = map.terrain_names.size() - 1
	return idx


static func _set_t(map: Dictionary, tx: int, ty: int, name: String) -> void:
	if tx < 0 or ty < 0 or tx >= map.w or ty >= map.h:
		return
	map.terrain[ty * map.w + tx] = _terr_i(map, name)


static func _in(map: Dictionary, tx: int, ty: int) -> bool:
	return tx >= 0 and ty >= 0 and tx < map.w and ty < map.h


static func _idx(map: Dictionary, tx: int, ty: int) -> int:
	return ty * map.w + tx


static func _prop(map: Dictionary, prop: String, tx: int, ty: int, block: bool, kind: String = "scatter", extra: Dictionary = {}) -> Dictionary:
	var d := {"prop": prop, "tx": tx, "ty": ty, "block": block, "kind": kind}
	for k in extra:
		d[k] = extra[k]
	map.props.append(d)
	map.used[str(tx) + "," + str(ty)] = true
	if block and _in(map, tx, ty):
		map.blocked[ty * map.w + tx] = 1
	return d


static func _noise_field(rng: RandomNumberGenerator, w: int, h: int, scale: float, oct: int = 3, _seed_off: int = 0) -> PackedFloat32Array:
	var out := PackedFloat32Array(); out.resize(w * h)
	var _norm := 0.0
	var amp := 1.0
	var sc := maxf(1.0, scale)
	for _o in oct:
		var gw: int = int(ceil(float(w) / sc)) + 2
		var gh: int = int(ceil(float(h) / sc)) + 2
		var grid := PackedFloat32Array(); grid.resize(gw * gh)
		for i in gw * gh:
			grid[i] = rng.randf()
		for ty in h:
			for tx in w:
				var fx := float(tx) / sc
				var fy := float(ty) / sc
				var x0 := int(fx); var y0 := int(fy)
				x0 = clampi(x0, 0, gw - 2); y0 = clampi(y0, 0, gh - 2)
				var fxx: float = fx - float(x0); var fyy: float = fy - float(y0)
				fxx = fxx * fxx * (3.0 - 2.0 * fxx)
				fyy = fyy * fyy * (3.0 - 2.0 * fyy)
				var a: float = grid[y0 * gw + x0]
				var b: float = grid[y0 * gw + x0 + 1]
				var c: float = grid[(y0 + 1) * gw + x0]
				var d2: float = grid[(y0 + 1) * gw + x0 + 1]
				var v: float = lerpf(lerpf(a, b, fxx), lerpf(c, d2, fxx), fyy)
				out[ty * w + tx] += v * amp
		amp *= 0.5
		sc = maxf(1.0, sc * 0.5)
	# normalise
	var mn := 1e9; var mx := -1e9
	for v in out:
		mn = minf(mn, v); mx = maxf(mx, v)
	var rng2 := maxf(1e-5, mx - mn)
	for i in out.size():
		out[i] = (out[i] - mn) / rng2
	return out


static func _brush(map: Dictionary, tx: int, ty: int, radius: int, terr: String, path_flag: int, clear: bool = true) -> void:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if absi(dx) + absi(dy) > radius:
				continue
			var x := tx + dx; var y := ty + dy
			if not _in(map, x, y):
				continue
			var i: int = int(y) * int(map.w) + int(x)
			if map.water[i] == 1:
				continue
			_set_t(map, x, y, terr)
			if path_flag:
				map.path[i] = 1
			if clear:
				map.blocked[i] = 0
				map.second[i] = 0 if path_flag else map.second[i]


static func _carve_path(map: Dictionary, a: Vector2i, b: Vector2i, terr: String, radius: int, rng: RandomNumberGenerator) -> void:
	var cur: Vector2i = a
	if rng.randf() < 0.5:
		cur = _carve_h(map, cur, b, terr, radius, rng)
		cur = _carve_v(map, cur, b, terr, radius, rng)
	else:
		cur = _carve_v(map, cur, b, terr, radius, rng)
		cur = _carve_h(map, cur, b, terr, radius, rng)


static func _carve_h(map: Dictionary, cur: Vector2i, b: Vector2i, terr: String, radius: int, rng: RandomNumberGenerator) -> Vector2i:
	var step: int = 1 if b.x > cur.x else -1
	var guard := 0
	while cur.x != b.x and guard < 4096:
		guard += 1
		cur.x += step
		var wob := 0
		if rng.randf() < 0.35:
			wob = rng.randi_range(-1, 1)
		_brush(map, cur.x, clampi(cur.y + wob, 2, int(map.h) - 3), radius, terr, 1)
	return cur


static func _carve_v(map: Dictionary, cur: Vector2i, b: Vector2i, terr: String, radius: int, rng: RandomNumberGenerator) -> Vector2i:
	var step: int = 1 if b.y > cur.y else -1
	var guard := 0
	while cur.y != b.y and guard < 4096:
		guard += 1
		cur.y += step
		var wob := 0
		if rng.randf() < 0.35:
			wob = rng.randi_range(-1, 1)
		_brush(map, clampi(cur.x + wob, 2, int(map.w) - 3), cur.y, radius, terr, 1)
	return cur


static func _exit_spots(w: int, h: int, n: int) -> Array:
	var out: Array = []
	if n <= 0:
		return out
	var pts: Array = [Vector2i(int(w / 2.0), h - 6), Vector2i(w - 6, int(h / 2.0)), Vector2i(int(w / 2.0), 5), Vector2i(5, int(h / 2.0))]
	if n <= pts.size():
		for i in n:
			out.append(pts[i])
		return out
	# more than four exits (e.g. Canyon of the Magi): spread them evenly on an inner ring
	var cx: float = float(w) * 0.5
	var cy: float = float(h) * 0.5
	var rx: float = float(w) * 0.5 - 6.0
	var ry: float = float(h) * 0.5 - 6.0
	for i in n:
		var a: float = TAU * float(i) / float(n) - PI * 0.5
		var px: int = clampi(int(round(cx + cos(a) * rx)), 5, w - 6)
		var py: int = clampi(int(round(cy + sin(a) * ry)), 5, h - 6)
		out.append(Vector2i(px, py))
	return out


static func _near_path_tile(map: Dictionary, tx: int, ty: int, radius: int) -> bool:
	var w: int = map.w
	var h: int = map.h
	for oy in range(-radius, radius + 1):
		for ox in range(-radius, radius + 1):
			var nx: int = tx + ox
			var ny: int = ty + oy
			if nx >= 0 and ny >= 0 and nx < w and ny < h and map.path[ny * w + nx] == 1:
				return true
	return false


## Place a discoverable waypoint pad in a wilderness or dungeon map (towns use their own layout).
static func _place_waypoint_for(map: Dictionary, rng: RandomNumberGenerator, avoid: Array) -> void:
	if map.waypoint != Vector2i(-1, -1):
		return
	var w: int = map.w
	var h: int = map.h
	var cands: Array = []
	var preferred: Array = []
	for ty in range(4, h - 4):
		for tx in range(4, w - 4):
			var i: int = ty * w + tx
			if map.blocked[i] == 1 or map.water[i] == 1:
				continue
			if map.used.has(str(tx) + "," + str(ty)):
				continue
			var c := Vector2i(tx, ty)
			var ok: bool = true
			for av in avoid:
				if av is Vector2i and Vector2(c - (av as Vector2i)).length() < 5.0:
					ok = false
			for e in map.exits:
				if Vector2(c.x - int(e.tx), c.y - int(e.ty)).length() < 4.0:
					ok = false
			if not ok:
				continue
			cands.append(c)
			if _near_path_tile(map, tx, ty, 2):
				preferred.append(c)
	var pool: Array = preferred if not preferred.is_empty() else cands
	if pool.is_empty():
		return
	var pick: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
	map.waypoint = pick
	map.used[str(pick.x) + "," + str(pick.y)] = true
	# sweep small props overlapping the pad
	for k in map.props.size():
		var p: Dictionary = map.props[k]
		if Vector2(int(p.tx) - pick.x, int(p.ty) - pick.y).length() < 1.6:
			map.props[k]["remove"] = true
			if bool(p.get("block", false)) and map.blocked[int(p.ty) * w + int(p.tx)] == 1:
				map.blocked[int(p.ty) * w + int(p.tx)] = 0


static func _exit_prop(e: Dictionary, area: Dictionary) -> String:
	if e.has("exit_prop"):
		return str(e["exit_prop"])
	var dest: Dictionary = WorldDB.area(str(e.get("to", "")))
	if dest.is_empty():
		return "portal_purple"
	if str(area["kind"]) == "dungeon":
		if str(dest["kind"]) == "dungeon":
			return "stairs_down"
		return "stairs_up"
	if str(dest["kind"]) == "town":
		return "portal_town"
	if str(dest["kind"]) == "dungeon":
		return "cave_entrance" if str(dest.biome.get("wall", "")) == "cave" else "stairs_down"
	return "portal_purple"


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]; arr[i] = arr[j]; arr[j] = t


static func _collect_spawn_tiles(map: Dictionary, avoid: Array, min_dist: float) -> Array:
	var tiles: Array = []
	# Only tiles connected to the hero spawn are valid monster spawns. Without
	# this filter a random disconnected pocket can hold a pack that the merc
	# (and summons) can never reach -> permanent clear-order stall.
	var reachable: Dictionary = {}
	if avoid.size() > 0 and avoid[0] is Vector2i:
		reachable = _reachable_tiles_from(map, avoid[0])
	for ty in map.h:
		for tx in map.w:
			var i: int = int(ty) * int(map.w) + int(tx)
			if map.blocked[i] == 1 or map.water[i] == 1:
				continue
			if not avoid.is_empty() and not reachable.has(Vector2i(tx, ty)):
				continue
			var ok := true
			for a in avoid:
				if Vector2(tx - a.x, ty - a.y).length() < min_dist:
					ok = false; break
			if ok:
				tiles.append(Vector2i(tx, ty))
	return tiles


## 4-neighbour flood fill from `start` over non-blocked tiles. Matches the
## world's AStarGrid2D connectivity (its diagonal corner-cutting rules never
## allow a diagonal-only connection), so every returned tile is pathable.
static func _reachable_tiles_from(map: Dictionary, start: Vector2i) -> Dictionary:
	var seen: Dictionary = {}
	var w: int = int(map.w)
	var h: int = int(map.h)
	if start.x < 0 or start.y < 0 or start.x >= w or start.y >= h:
		return seen
	var s: Vector2i = start
	if int(map.blocked[int(s.y) * w + int(s.x)]) == 1:
		# Spawn tile can be normalised to a nearby free tile by the world.
		var found := false
		for r in range(1, 9):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if absi(dx) != r and absi(dy) != r:
						continue
					var t := Vector2i(start.x + dx, start.y + dy)
					if t.x < 0 or t.y < 0 or t.x >= w or t.y >= h:
						continue
					if int(map.blocked[int(t.y) * w + int(t.x)]) == 0:
						s = t; found = true; break
				if found: break
			if found: break
		if not found:
			return seen
	seen[s] = true
	var q: Array = [s]
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in dirs:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
				continue
			if seen.has(n):
				continue
			if int(map.blocked[int(n.y) * w + int(n.x)]) == 1:
				continue
			seen[n] = true
			q.append(n)
	return seen


# ===========================================================================
# WILDERNESS
# ===========================================================================
static func _gen_wild(area: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var w: int = int(area.size[0]); var h: int = int(area.size[1])
	var b: Dictionary = area.biome
	var map := _new_map(area, w, h, b.ground)
	var center := Vector2i(int(w / 2.0), int(h / 2.0))
	var exits_in: Array = area.get("exits", [])
	var spots := _exit_spots(w, h, exits_in.size())
	var exits: Array = []
	for i in exits_in.size():
		var e: Dictionary = exits_in[i].duplicate()
		e["tx"] = spots[i].x; e["ty"] = spots[i].y
		e["prop"] = _exit_prop(e, area)
		exits.append(e)
	map.exits = exits
	# --- boss/graveyard zone ------------------------------------------------
	var special: String = str(area.get("special", ""))
	var zone := Vector2i(-1, -1)
	if bool(b.get("graveyard", false)):
		var cands := [Vector2i(w - 10, h - 10), Vector2i(10, 10), Vector2i(w - 10, 10), Vector2i(10, h - 10), Vector2i(w - 12, int(h / 2.0))]
		var best := -1.0
		for c in cands:
			var dmin := 1e9
			for e in exits:
				dmin = minf(dmin, Vector2(c.x - e.tx, c.y - e.ty).length())
			dmin = minf(dmin, Vector2(c.x - center.x, c.y - center.y).length() * 0.6)
			if dmin > best:
				best = dmin; zone = c
	elif area.has("boss") and bool(area["boss"].get("unique", false)) and not bool(area["boss"].get("optional", false)) and special != "tristram":
		zone = Vector2i(w - 14, h - 14) if exits.size() <= 1 else Vector2i(12, 12)
	if special != "":
		zone = center
	# --- secondary terrain patches ------------------------------------------
	var nf := _noise_field(rng, w, h, 11.0, 3)
	var nf2 := _noise_field(rng, w, h, 5.0, 2)
	if str(b.second) != "":
		for ty in h:
			for tx in w:
				var i := ty * w + tx
				_set_t(map, tx, ty, b.second if nf[i] * 0.75 + nf2[i] * 0.25 > 0.60 else b.ground)
				map.second[i] = 1 if nf[i] * 0.75 + nf2[i] * 0.25 > 0.60 else 0
	# --- paths ---------------------------------------------------------------
	var path_terr := str(b.get("path", "dirt"))
	var brush_r := 1 if w >= 56 else 1
	for e in exits:
		_carve_path(map, center, Vector2i(e.tx, e.ty), path_terr, brush_r, rng)
	if zone != Vector2i(-1, -1) and zone != center:
		_carve_path(map, center, zone, path_terr, brush_r, rng)
	# --- water / swamp / lava ------------------------------------------------
	var water_type := str(b.get("water", ""))
	if water_type != "":
		map.water_type = water_type
		var lakes := 2 + int(float(b.water_amount) * w * h / 260.0)
		for _k in lakes:
			for _attempt in 20:
				var lx := rng.randi_range(6, w - 7); var ly := rng.randi_range(6, h - 7)
				var lc := Vector2i(lx, ly)
				if Vector2(lc - center).length() < 9.0:
					continue
				var bad := false
				for e in exits:
					if Vector2(lc.x - e.tx, lc.y - e.ty).length() < 9.0:
						bad = true
				if bad:
					continue
				var r := rng.randf_range(3.0, 5.5)
				for ty in range(maxi(0, ly - 9), mini(h, ly + 10)):
					for tx in range(maxi(0, lx - 9), mini(w, lx + 10)):
						var d := Vector2(tx - lx, ty - ly).length() + (nf2[ty * w + tx] - 0.5) * 3.0
						if d < r:
							var i := ty * w + tx
							_set_t(map, tx, ty, water_type)
							map.water[i] = 1
							map.blocked[i] = 1
							map.path[i] = 0
							map.second[i] = 0
				break
	# clear tree-free spots near exits & spawn zone
	var spawn := center
	for _i in 3:
		_brush(map, center.x, center.y, 2, b.ground if path_terr != b.ground else path_terr, 0)
	for e in exits:
		_brush(map, e.tx, e.ty, 2, path_terr, 1)
	# --- scatter props -------------------------------------------------------
	var trees: Array = b.trees
	var deco: Array = b.props
	var td := float(b.get("trees_density", 0.06))
	var dd := float(b.get("decor", 0.25))
	for ty in range(2, h - 2):
		for tx in range(2, w - 2):
			var i := ty * w + tx
			if map.blocked[i] == 1 or map.water[i] == 1 or map.path[i] == 1:
				continue
			if Vector2(tx - center.x, ty - center.y).length() < 6.0:
				continue
			var near_exit := false
			for e in exits:
				if Vector2(tx - e.tx, ty - e.ty).length() < 5.0:
					near_exit = true
			if near_exit:
				continue
			if zone != Vector2i(-1, -1) and Vector2(tx - zone.x, ty - zone.y).length() < 2.0:
				continue
			# graveyard scattering
			if bool(b.get("graveyard", false)) and Vector2(tx - zone.x, ty - zone.y).length() < 10.0:
				if rng.randf() < 0.22:
					var gp: Array = ["tombstone1", "tombstone2", "tombstone3", "tombstone4", "tombstone1", "skull1", "bones1", "bones2", "sarcophagus"]
					var pr: String = gp[rng.randi_range(0, gp.size() - 1)]
					_prop(map, pr, tx, ty, blocks_tile(pr))
				elif rng.randf() < 0.12:
					_prop(map, "bush3" if rng.randf() < 0.5 else "bush4", tx, ty, false)
				continue
			var n := nf[i] * 0.6 + nf2[i] * 0.4
			if not trees.is_empty() and rng.randf() < td * (0.45 + n * 1.4):
				var tree_id: String = trees[rng.randi_range(0, trees.size() - 1)]
				if bool(b.get("ruins", false)) and map.second[i] == 1 and rng.randf() < 0.45:
					var rp: Array = ["pillar1", "pillar2", "rubble1", "rubble2", "tombstone2", "signpost"]
					tree_id = rp[rng.randi_range(0, rp.size() - 1)]
				_prop(map, tree_id, tx, ty, blocks_tile(tree_id))
			elif not deco.is_empty() and rng.randf() < dd * 0.22:
				var dp: String = deco[rng.randi_range(0, deco.size() - 1)]
				_prop(map, dp, tx, ty, blocks_tile(dp), "decor")
			elif bool(b.get("ruins", false)) and map.second[i] == 1 and rng.randf() < 0.018:
				var rp2: Array = ["rubble1", "pillar2", "tombstone1", "bones1", "signpost"]
				_prop(map, rp2[rng.randi_range(0, rp2.size() - 1)], tx, ty, false, "decor")
	_place_vignettes(map, area, rng, b, center)
	if special == "cairn":
		# a small stone ring near center (the cairn exit prop itself is at the exit)
		for k in 5:
			var a := float(k) / 5.0 * TAU
			var px := int(center.x + 4 + cos(a) * 2.2); var py := int(center.y + 2 + sin(a) * 2.2)
			if _in(map, px, py) and map.blocked[_idx(map, px, py)] == 0 and str(map.used.get(str(px) + "," + str(py), "")) == "":
				_prop(map, "rock1", px, py, false, "decor")
	# --- boss / zone ---------------------------------------------------------
	if zone != Vector2i(-1, -1):
		_brush(map, zone.x, zone.y, 2, path_terr if bool(b.get("graveyard", false)) else b.ground, 0, true)
		map.boss_tile = zone
	elif area.has("boss"):
		map.boss_tile = center
	# clear spawn tiles around boss
	if map.boss_tile != Vector2i(-1, -1):
		_brush(map, map.boss_tile.x, map.boss_tile.y, 3, b.ground, 0, true)
		for ty in range(map.boss_tile.y - 3, map.boss_tile.y + 4):
			for tx in range(map.boss_tile.x - 3, map.boss_tile.x + 4):
				if _in(map, tx, ty):
					map.second[ty * w + tx] = 0
	# Tristram: place a waypoint & cain npc near center
	if special == "tristram":
		map.spawn = center + Vector2i(0, 3)
		map.waypoint = center + Vector2i(-4, 2)
		map.npcs.append({"id": "cain_tristram", "tx": center.x + 2, "ty": center.y})
		# town ruin props around center
		for _k in 9:
			var ox := rng.randi_range(-6, 6); var oy := rng.randi_range(-6, 6)
			if absi(ox) < 2 and absi(oy) < 2:
				continue
			var px2 := center.x + ox; var py2 := center.y + oy
			if _in(map, px2, py2) and map.blocked[_idx(map, px2, py2)] == 0 and not map.used.has(str(px2) + "," + str(py2)):
				var rp3: Array = ["rubble1", "pillar2", "tombstone1", "cart1", "crate2", "barrel2", "signpost", "sarcophagus"]
				var pr3: String = rp3[rng.randi_range(0, rp3.size() - 1)]
				_prop(map, pr3, px2, py2, blocks_tile(pr3))
	# spawn point near exits[0]
	if exits.size() > 0:
		map.spawn = Vector2i(lerp(center.x, exits[0].tx, 0.18), lerp(center.y, exits[0].ty, 0.18))
	else:
		map.spawn = center
	if bool(area.get("waypoint", false)) and map.waypoint == Vector2i(-1, -1):
		_place_waypoint_for(map, rng, [map.spawn])
	map.spawn_tiles = _collect_spawn_tiles(map, [map.spawn], 11.0)
	if map.waypoint != Vector2i(-1, -1):
		var kept: Array = []
		for t in map.spawn_tiles:
			if Vector2(t - map.waypoint).length() >= 2.5:
				kept.append(t)
		map.spawn_tiles = kept
	_shuffle(map.spawn_tiles, rng)
	map.is_town = false
	return map


# ===========================================================================
# DUNGEONS
# ===========================================================================
static func _gen_dungeon(area: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var w: int = int(area.size[0]); var h: int = int(area.size[1])
	var b: Dictionary = area.biome
	var map := _new_map(area, w, h, b.ground)
	map.is_town = false
	var wall_style := str(b.get("wall", "crypt"))
	var is_cave := wall_style == "cave" or str(area.get("special", "")) == "den"
	var floor_cells: Array = []
	if is_cave:
		floor_cells = _cave_layout(map, rng)
	else:
		floor_cells = _rooms_layout(map, rng, area)
	# --- walls adjacent to floor --------------------------------------------
	var walls: Array = []
	var floor_set := {}
	for c in floor_cells:
		floor_set[c.y * w + c.x] = true
	for ty in range(maxi(1, 1), h - 1):
		for tx in range(1, w - 1):
			var i := ty * w + tx
			if map.blocked[i] == 0:
				continue
			var adj := false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if dx == 0 and dy == 0:
						continue
					var j: int = (int(ty) + int(dy)) * int(w) + (int(tx) + int(dx))
					if map.blocked[j] == 0:
						adj = true
			if adj:
				map.second[i] = 1
				if rng.randf() < 0.5:
					walls.append({"tx": tx, "ty": ty, "style": wall_style, "variant": rng.randi_range(0, 3)})
	map.walls = walls
	# --- exits ---------------------------------------------------------------
	var exits_in: Array = area.get("exits", [])
	var spawn_tile: Vector2i = floor_cells[0]
	var exits: Array = []
	var used_exit: Array = []
	for i in exits_in.size():
		var e: Dictionary = exits_in[i].duplicate()
		var tile := spawn_tile
		if i > 0:
			# pick a floor cell far from spawn
			var best_d := -1.0
			for c in floor_cells:
				if map.used.get(str(c.x) + "," + str(c.y), false):
					continue
				var dd := Vector2(c - spawn_tile).length()
				var ok := true
				for u in used_exit:
					if Vector2(c - u).length() < 6.0:
						ok = false
				if ok and dd > best_d:
					best_d = dd; tile = c
		e["tx"] = tile.x; e["ty"] = tile.y
		e["prop"] = _exit_prop(e, area)
		exits.append(e)
		used_exit.append(tile)
	map.exits = exits
	map.spawn = spawn_tile
	# --- boss room / tile ----------------------------------------------------
	if area.has("boss"):
		var boss_tile := Vector2i(-1, -1)
		if is_cave:
			var best_d2 := -1.0
			for c in floor_cells:
				if Vector2(c - spawn_tile).length() < 10.0:
					continue
				var dd2 := Vector2(c - spawn_tile).length()
				if dd2 > best_d2:
					best_d2 = dd2; boss_tile = c
		else:
			boss_tile = map.get("boss_room_center", Vector2i(-1, -1))
			if boss_tile == Vector2i(-1, -1):
				var best_d3 := -1.0
				for c in floor_cells:
					if Vector2(c - spawn_tile).length() < 10.0:
						continue
					var dd3 := Vector2(c - spawn_tile).length()
					if dd3 > best_d3:
						best_d3 = dd3; boss_tile = c
		map.boss_tile = boss_tile
		# clear props around boss
		for k in map.props.size():
			var p = map.props[k]
			if Vector2(p.tx - boss_tile.x, p.ty - boss_tile.y).length() < 2.5:
				map.blocked[p.ty * w + p.tx] = 0
				map.props[k]["remove"] = true
	# --- props & torches ----------------------------------------------------
	var props_src: Array = b.props
	var _placed := 0
	var _torch_every := 7
	var candidate_tiles: Array = []
	for c in floor_cells:
		var near_wall := false
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if not _in(map, c.x + dx, c.y + dy) or map.blocked[(c.y + dy) * w + (c.x + dx)] == 1:
					if Vector2(c - spawn_tile).length() > 4.0 and not (c.x == map.boss_tile.x and c.y == map.boss_tile.y):
						near_wall = true
		if near_wall:
			candidate_tiles.append(c)
	_shuffle(candidate_tiles, rng)
	var torch_n := mini(candidate_tiles.size(), maxi(3, int(float(floor_cells.size()) / 140.0)))
	for k in torch_n:
		var c: Vector2i = candidate_tiles[k]
		if map.used.has(str(c.x) + "," + str(c.y)):
			continue
		map.props.append({"prop": "torch", "tx": c.x, "ty": c.y, "block": false, "kind": "torch", "wall": true})
		map.used[str(c.x) + "," + str(c.y)] = true
	for c in floor_cells:
		if Vector2(c - spawn_tile).length() < 4.0 or c == map.boss_tile:
			continue
		if map.used.has(str(c.x) + "," + str(c.y)):
			continue
		if rng.randf() < 0.055:
			var pr: String = props_src[rng.randi_range(0, props_src.size() - 1)]
			if pr == "torch":
				continue
			_prop(map, pr, c.x, c.y, blocks_tile(pr))
	# exit tiles cleared
	for e in exits:
		map.blocked[e.ty * w + e.tx] = 0
		map.used.erase(str(e.tx) + "," + str(e.ty))
	# re-collect spawn tiles
	map.spawn_tiles = []
	var reachable2: Dictionary = _reachable_tiles_from(map, spawn_tile)
	for c in floor_cells:
		var i2: int = int(c.y) * int(w) + int(c.x)
		if map.blocked[i2] == 1:
			continue
		if not reachable2.has(c):
			continue
		if Vector2(c - spawn_tile).length() < 5.0:
			continue
		if map.boss_tile != Vector2i(-1, -1) and Vector2(c - map.boss_tile).length() < 3.0:
			continue
		var skip := false
		for e in exits:
			if c == Vector2i(e.tx, e.ty) or Vector2(c - Vector2i(e.tx, e.ty)).length() < 2.0:
				skip = true
		if not skip:
			map.spawn_tiles.append(c)
	if bool(area.get("waypoint", false)) and map.waypoint == Vector2i(-1, -1):
		_place_waypoint_for(map, rng, [spawn_tile, map.boss_tile])
		if map.waypoint != Vector2i(-1, -1):
			var kept: Array = []
			for t2 in map.spawn_tiles:
				if Vector2(t2 - map.waypoint).length() >= 2.5:
					kept.append(t2)
			map.spawn_tiles = kept
	_shuffle(map.spawn_tiles, rng)
	return map


static func _cave_layout(map: Dictionary, rng: RandomNumberGenerator) -> Array:
	var w: int = map.w; var h: int = map.h
	var fl := PackedByteArray(); fl.resize(w * h)
	for _attempt in 12:
		for ty in h:
			for tx in w:
				var i := ty * w + tx
				if tx < 2 or ty < 2 or tx >= w - 2 or ty >= h - 2:
					fl[i] = 1
				else:
					fl[i] = 1 if rng.randf() < 0.46 else 0
		for _it in 4:
			var nf := PackedByteArray(); nf.resize(w * h)
			for ty in h:
				for tx in w:
					var i := ty * w + tx
					if tx < 1 or ty < 1 or tx >= w - 1 or ty >= h - 1:
						nf[i] = 1; continue
					var cnt := 0
					for dy in [-1, 0, 1]:
						for dx in [-1, 0, 1]:
							if dx == 0 and dy == 0:
								continue
							if fl[(ty + dy) * w + (tx + dx)] == 1:
								cnt += 1
					if fl[i] == 1:
						nf[i] = 1 if cnt >= 4 else 0
					else:
						nf[i] = 1 if cnt >= 5 else 0
			fl = nf
		# keep largest floor region
		var comp := PackedInt32Array(); comp.resize(w * h); comp.fill(-1)
		var best_id := -1; var best_size := 0
		var cid := 0
		for ty in h:
			for tx in w:
				var i := ty * w + tx
				if fl[i] == 1 or comp[i] != -1:
					continue
				var stack: Array[int] = [i]
				comp[i] = cid
				var size := 0
				while not stack.is_empty():
					var cur: int = stack.pop_back()
					size += 1
					var cx: int = cur % int(w); var cy: int = int(float(cur) / float(w))
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var nx: int = cx + int(d.x); var ny: int = cy + int(d.y)
						if nx < 0 or ny < 0 or nx >= int(w) or ny >= int(h):
							continue
						var ni: int = ny * int(w) + nx
						if fl[ni] == 0 and comp[ni] == -1:
							comp[ni] = cid
							stack.append(ni)
				if size > best_size:
					best_size = size; best_id = cid
				cid += 1
		if best_size < int(w * h * 0.26):
			continue
		for i in w * h:
			if fl[i] == 0 and comp[i] != best_id:
				fl[i] = 1
		# apply
		var cells: Array = []
		for ty in h:
			for tx in w:
				var i := ty * w + tx
				if fl[i] == 0:
					map.blocked[i] = 0
					cells.append(Vector2i(tx, ty))
				else:
					map.blocked[i] = 1
		# spawn: the floor cell closest to bottom-center
		cells.sort_custom(func(a, c): return Vector2(a.x - int(w / 2.0), a.y - (h - 8)).length() < Vector2(c.x - int(w / 2.0), c.y - (h - 8)).length())
		var ordered: Array = []
		ordered.append(cells[0])
		for k in range(1, cells.size()):
			ordered.append(cells[k])
		# make sure a corridor path is 2-wide naturally: erosion pass? leave as is
		return ordered
	# fallback: rectangular room
	var cells2: Array = []
	for ty in range(4, h - 4):
		for tx in range(4, w - 4):
			map.blocked[ty * w + tx] = 0
			cells2.append(Vector2i(tx, ty))
	return cells2


static func _rooms_layout(map: Dictionary, rng: RandomNumberGenerator, area: Dictionary) -> Array:
	var w: int = map.w; var h: int = map.h
	for i in w * h:
		map.blocked[i] = 1
	var rooms: Array = []
	var _door_cells := {}
	# entrance room
	var r0 := _mk_room(rng, w, h, 8, 11, 6, 9, 4, 4, w - 12, h - 12)
	rooms.append(r0)
	var has_boss := area.has("boss")
	if has_boss:
		# boss room far from entrance
		var best_r: Dictionary = {}
		var best_d := -1.0
		for _attempt in 80:
			var rw := rng.randi_range(11, 14); var rh := rng.randi_range(10, 13)
			var rx := rng.randi_range(4, w - rw - 4); var ry := rng.randi_range(4, h - rh - 4)
			var rr := {"x": rx, "y": ry, "w": rw, "h": rh}
			if _room_overlaps(rr, rooms, 4):
				continue
			var d := Vector2(rx + rw * 0.5 - (r0.x + r0.w * 0.5), ry + rh * 0.5 - (r0.y + r0.h * 0.5)).length()
			if d > best_d:
				best_d = d; best_r = rr
		if not best_r.is_empty():
			rooms.append(best_r)
	# normal rooms
	var target := 6 + int(float(w * h) / 600.0)
	for _attempt in 400:
		if rooms.size() >= target:
			break
		var rw2 := rng.randi_range(7, 12); var rh2 := rng.randi_range(6, 10)
		var rx2 := rng.randi_range(3, w - rw2 - 3); var ry2 := rng.randi_range(3, h - rh2 - 3)
		var rr2 := {"x": rx2, "y": ry2, "w": rw2, "h": rh2}
		if _room_overlaps(rr2, rooms, 3):
			continue
		rooms.append(rr2)
	# carve rooms
	for r in rooms:
		r["cx"] = r.x + int(r.w / 2.0)
		r["cy"] = r.y + int(r.h / 2.0)
		_carve_room(map, r)
	# connect: every room to nearest previously connected room + extra loops
	var connected := [0]
	var pending: Array = []
	for i in range(1, rooms.size()):
		pending.append(i)
	while not pending.is_empty():
		var best_i := -1; var best_c := 0; var best_d2 := 1e9
		for i in pending:
			for c in connected:
				var d := Vector2(rooms[i].cx - rooms[c].cx, rooms[i].cy - rooms[c].cy).length()
				if d < best_d2:
					best_d2 = d; best_i = i; best_c = c
		_corridor(map, Vector2i(rooms[best_i].cx, rooms[best_i].cy), Vector2i(rooms[best_c].cx, rooms[best_c].cy), 2, rng)
		connected.append(best_i)
		pending.erase(best_i)
	for _k in 3:
		if rooms.size() < 4:
			break
		var a := rng.randi_range(0, rooms.size() - 1)
		var b2 := rng.randi_range(0, rooms.size() - 1)
		if a != b2:
			_corridor(map, Vector2i(rooms[a].cx, rooms[a].cy), Vector2i(rooms[b2].cx, rooms[b2].cy), 1, rng)
	# boss room marker
	if has_boss and rooms.size() >= 2:
		map["boss_room_center"] = Vector2i(rooms[1].cx, rooms[1].cy)
		map["boss_room"] = rooms[1]
	# floor cells ordered: entrance first then others
	var cells: Array = []
	var seen := {}
	for r in rooms:
		for ty in range(r.y, r.y + r.h):
			for tx in range(r.x, r.x + r.w):
				var i := ty * w + tx
				if map.blocked[i] == 0 and not seen.has(i):
					seen[i] = true
					cells.append(Vector2i(tx, ty))
	for ty in h:
		for tx in w:
			var i := ty * w + tx
			if map.blocked[i] == 0 and not seen.has(i):
				seen[i] = true
				cells.append(Vector2i(tx, ty))
	# spawn = entrance room center
	var sp := Vector2i(rooms[0].cx, rooms[0].cy)
	var ordered: Array = [sp]
	for c in cells:
		if c != sp:
			ordered.append(c)
	return ordered


static func _mk_room(rng: RandomNumberGenerator, _w: int, _h: int, wmin: int, wmax: int, hmin: int, hmax: int, xmin: int, ymin: int, xmax: int, ymax: int) -> Dictionary:
	var rw := rng.randi_range(wmin, wmax); var rh := rng.randi_range(hmin, hmax)
	var rx := rng.randi_range(xmin, maxi(xmin, xmax - rw)); var ry := rng.randi_range(ymin, maxi(ymin, ymax - rh))
	return {"x": rx, "y": ry, "w": rw, "h": rh}


static func _room_overlaps(r: Dictionary, rooms: Array, margin: int) -> bool:
	for o in rooms:
		if r.x < o.x + o.w + margin and r.x + r.w + margin > o.x and r.y < o.y + o.h + margin and r.y + r.h + margin > o.y:
			return true
	return false


static func _carve_room(map: Dictionary, r: Dictionary) -> void:
	for ty in range(r.y, r.y + r.h):
		for tx in range(r.x, r.x + r.w):
			if _in(map, tx, ty):
				map.blocked[ty * map.w + tx] = 0


static func _corridor(map: Dictionary, a: Vector2i, b: Vector2i, width: int, rng: RandomNumberGenerator) -> void:
	var cur: Vector2i = a
	if rng.randf() < 0.5:
		cur = _corridor_x(map, cur, b.x, width)
		cur = _corridor_y(map, cur, b.y, width)
	else:
		cur = _corridor_y(map, cur, b.y, width)
		cur = _corridor_x(map, cur, b.x, width)


static func _corridor_x(map: Dictionary, cur: Vector2i, target_x: int, width: int) -> Vector2i:
	var step: int = 1 if target_x > cur.x else -1
	var guard := 0
	while cur.x != target_x and guard < 4096:
		guard += 1
		_clear_block(map, cur.x, cur.y, width)
		cur.x += step
	_clear_block(map, cur.x, cur.y, width)
	return cur


static func _corridor_y(map: Dictionary, cur: Vector2i, target_y: int, width: int) -> Vector2i:
	var step: int = 1 if target_y > cur.y else -1
	var guard := 0
	while cur.y != target_y and guard < 4096:
		guard += 1
		_clear_block(map, cur.x, cur.y, width)
		cur.y += step
	_clear_block(map, cur.x, cur.y, width)
	return cur


static func _clear_block(map: Dictionary, cx: int, cy: int, width: int) -> void:
	for dy in width:
		for dx in width:
			var tx: int = cx + dx
			var ty: int = cy + dy
			if _in(map, tx, ty):
				map.blocked[ty * int(map.w) + tx] = 0


# ===========================================================================
# TOWNS
# ===========================================================================


static func _place_vignettes(map: Dictionary, area: Dictionary, rng: RandomNumberGenerator, b: Dictionary, center: Vector2i) -> void:
	if str(area.get("id", "")) == "tristram":
		return
	var w: int = map.w
	var h: int = map.h
	var picks: Array = []
	if bool(b.get("graveyard", false)):
		picks = ["grave_cluster", "grave_cluster", "ruin_wall", "fallen_log"]
	else:
		match str(b.get("ground", "")):
			"grass", "jungle":
				picks = ["ruin_wall", "abandoned_camp", "fallen_log", "standing_stones", "fallen_log", "ruin_arch"]
			"sand":
				picks = ["ruin_arch", "standing_stones", "ruin_wall", "abandoned_camp", "obelisk"]
			"hell", "hell_stone":
				picks = ["ruin_arch", "ruin_wall", "standing_stones", "abandoned_camp"]
			"snow":
				picks = ["abandoned_camp", "fallen_log", "ruin_wall", "standing_stones"]
			"wood":
				picks = ["abandoned_camp", "ruin_wall", "fallen_log"]
			_:
				picks = ["ruin_wall", "abandoned_camp", "fallen_log"]
	var placed := 0
	var want: int = rng.randi_range(3, 5)
	for k in picks.size():
		if placed >= want:
			break
		var prop: String = str(picks[k])
		for _attempt in 40:
			var tx := rng.randi_range(7, w - 9)
			var ty := rng.randi_range(7, h - 9)
			if Vector2(tx - center.x, ty - center.y).length() < 9.0:
				continue
			var ok := true
			for oy in range(0, 2):
				for ox in range(0, 2):
					var px: int = tx + ox
					var py: int = ty + oy
					if not _in(map, px, py):
						ok = false
						continue
					var i: int = py * w + px
					if map.blocked[i] == 1 or map.water[i] == 1 or map.path[i] == 1 or map.used.has(str(px) + "," + str(py)):
						ok = false
					if map.boss_tile != Vector2i(-1, -1) and Vector2(px - map.boss_tile.x, py - map.boss_tile.y).length() < 5.0:
						ok = false
			if not ok:
				continue
			for e in map.exits:
				if Vector2(tx - int(e.tx), ty - int(e.ty)).length() < 7.0:
					ok = false
			if not ok:
				continue
			for oy2 in range(0, 2):
				for ox2 in range(0, 2):
					var px2: int = tx + ox2
					var py2: int = ty + oy2
					map.used[str(px2) + "," + str(py2)] = true
					map.blocked[py2 * w + px2] = 1
			map.props.append({"prop": prop, "tx": tx, "ty": ty, "block": true, "kind": "vignette", "yaw": rng.randf_range(0.0, TAU), "offx": 1.0, "offz": 1.0})
			placed += 1
			break

static func _town_footprint_ok(map: Dictionary, cx: int, cy: int, half: int, reserved: Dictionary) -> bool:
	var w: int = map.w; var h: int = map.h
	for oy in range(-half, half + 1):
		for ox in range(-half, half + 1):
			var tx: int = cx + ox; var ty: int = cy + oy
			if tx < 3 or ty < 3 or tx >= w - 3 or ty >= h - 3:
				return false
			var i: int = ty * w + tx
			if map.blocked[i] == 1 or map.path[i] == 1 or map.water[i] == 1:
				return false
			if reserved.has(str(tx) + "," + str(ty)):
				return false
	return true


static func _town_reserve(map: Dictionary, reserved: Dictionary, cx: int, cy: int, half: int, block: bool = true) -> void:
	var w: int = map.w
	for oy in range(-half, half + 1):
		for ox in range(-half, half + 1):
			var tx: int = cx + ox; var ty: int = cy + oy
			reserved[str(tx) + "," + str(ty)] = true
			map.used[str(tx) + "," + str(ty)] = true
			if block:
				map.blocked[ty * w + tx] = 1


static func _decorate_town(map: Dictionary, _area: Dictionary, rng: RandomNumberGenerator, _b: Dictionary, center: Vector2i, plaza_r: float, style: String) -> void:
	var w: int = map.w; var h: int = map.h
	# paved plaza uses the biome's second ground texture (cobble / sand_cobble / snow_stone ...)
	for ty in h:
		for tx in w:
			if Vector2(tx - center.x, ty - center.y).length() <= plaza_r:
				var i := ty * w + tx
				if map.path[i] == 0:
					map.second[i] = 1
	# reserved map (used tiles, npcs, waypoint/stash/campfire/spawn/exits)
	var reserved: Dictionary = {}
	for k in map.used.keys():
		reserved[str(k)] = true
	for npc in map.npcs:
		reserved[str(int(npc.tx)) + "," + str(int(npc.ty))] = true
	for pt in [map.waypoint, map.stash, Vector2i(center.x, center.y + 3), Vector2i(center.x, center.y + 1)]:
		reserved[str(int(pt.x)) + "," + str(int(pt.y))] = true
	for e in map.exits:
		reserved[str(int(e.tx)) + "," + str(int(e.ty))] = true
	# ---- buildings around the plaza
	var built := 0
	var max_buildings: int = 6 if style == "camp" else 7
	var a0: float = rng.randf_range(0.0, TAU)
	for k in 10:
		if built >= max_buildings:
			break
		var ang: float = a0 + float(k) * TAU / 10.0 + rng.randf_range(-0.12, 0.12)
		for rad in [9.0, 10.4, 11.8]:
			var cx: int = int(round(center.x + cos(ang) * rad))
			var cy: int = int(round(center.y + sin(ang) * rad * 0.94))
			if not _town_footprint_ok(map, cx, cy, 1, reserved):
				continue
			_town_reserve(map, reserved, cx, cy, 1, true)
			_prop(map, "house_" + style, cx, cy, true, "town", {"yaw": atan2(-cos(ang), -sin(ang))})
			built += 1
			break
	# ---- market stalls between buildings
	var stalls := 0
	for k in 12:
		if stalls >= 4:
			break
		var ang2: float = a0 + 0.5 + float(k) * TAU / 12.0 + rng.randf_range(-0.2, 0.2)
		var sx: int = int(round(center.x + cos(ang2) * 8.3))
		var sy: int = int(round(center.y + sin(ang2) * 8.3))
		if not _town_footprint_ok(map, sx, sy, 0, reserved):
			continue
		_town_reserve(map, reserved, sx, sy, 0, true)
		_prop(map, "stall_" + style, sx, sy, true, "town", {"yaw": atan2(-cos(ang2), -sin(ang2))})
		stalls += 1
	# ---- lamp posts around the plaza
	var lamps := 0
	for k in 8:
		if lamps >= 6:
			break
		var ang3: float = -PI * 0.8 + (float(k) + 0.5) * TAU / 8.0
		var lx: int = int(round(center.x + cos(ang3) * 8.5))
		var ly: int = int(round(center.y + sin(ang3) * 8.5))
		if not _town_footprint_ok(map, lx, ly, 0, reserved):
			continue
		_town_reserve(map, reserved, lx, ly, 0, true)
		_prop(map, "lamp_" + style, lx, ly, true, "town", {"yaw": rng.randf_range(0.0, TAU)})
		lamps += 1
	# ---- supply piles & weapon racks (non-blocking clutter)
	var supplies := 0
	for _k in 10:
		if supplies >= 5:
			break
		var ang4: float = rng.randf_range(0.0, TAU)
		var rad4: float = rng.randf_range(7.8, 9.0)
		var px: int = int(round(center.x + cos(ang4) * rad4))
		var py: int = int(round(center.y + sin(ang4) * rad4))
		if not _town_footprint_ok(map, px, py, 0, reserved):
			continue
		reserved[str(px) + "," + str(py)] = true
		map.used[str(px) + "," + str(py)] = true
		_prop(map, "supply", px, py, false, "town", {"yaw": rng.randf_range(0.0, TAU)})
		supplies += 1
	for _k in 2:
		var ang5: float = rng.randf_range(0.0, TAU)
		var rx: int = int(round(center.x + cos(ang5) * 8.3))
		var ry: int = int(round(center.y + sin(ang5) * 8.3))
		if not _town_footprint_ok(map, rx, ry, 0, reserved):
			continue
		_town_reserve(map, reserved, rx, ry, 0, false)
		_prop(map, "weapon_rack", rx, ry, false, "town", {"yaw": atan2(-cos(ang5), -sin(ang5))})
	# ---- palisade / low wall ring with gaps where the roads leave town
	var ring_r: float = 12.7 if style != "fortress" else 11.9
	var ring_n: int = int(2.0 * PI * ring_r / 2.0)
	var fence_prop: String = "fence_" + style
	for k in ring_n:
		var ang6: float = float(k) / float(ring_n) * TAU
		var fx: int = int(round(center.x + cos(ang6) * ring_r))
		var fy: int = int(round(center.y + sin(ang6) * ring_r))
		if not _town_footprint_ok(map, fx, fy, 0, reserved):
			continue
		var near_path := false
		for oy2 in range(-1, 2):
			for ox2 in range(-1, 2):
				var nx: int = fx + ox2; var ny: int = fy + oy2
				if _in(map, nx, ny) and map.path[ny * w + nx] == 1:
					near_path = true
		if near_path:
			continue
		_town_reserve(map, reserved, fx, fy, 0, true)
		_prop(map, fence_prop, fx, fy, true, "town", {"yaw": ang6 + PI * 0.5})
	# ---- banners flanking the roads where they leave the plaza
	for e in map.exits:
		var da: float = atan2(float(int(e.ty) - center.y), float(int(e.tx) - center.x))
		for side in [-1, 1]:
			var ba: float = da + float(side) * 0.17
			var bx: int = int(round(center.x + cos(ba) * 8.9))
			var by: int = int(round(center.y + sin(ba) * 8.9))
			if not _town_footprint_ok(map, bx, by, 0, reserved):
				continue
			reserved[str(bx) + "," + str(by)] = true
			map.used[str(bx) + "," + str(by)] = true
			_prop(map, "banner", bx, by, false, "town", {"yaw": ba + PI})

static func _gen_town(area: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var w: int = int(area.size[0]); var h: int = int(area.size[1])
	var b: Dictionary = area.biome
	var map := _new_map(area, w, h, b.ground)
	map.is_town = true
	var center := Vector2i(int(w / 2.0), int(h / 2.0))
	var style: String = str(area.get("town_style", "camp"))
	var plaza_r := 9.5
	# terrain: plaza, second patches
	var nf := _noise_field(rng, w, h, 9.0, 2)
	for ty in h:
		for tx in w:
			var d := Vector2(tx - center.x, ty - center.y).length()
			var i := ty * w + tx
			if d <= plaza_r:
				_set_t(map, tx, ty, b.plaza)
			else:
				var sec := str(b.second) != "" and nf[i] > 0.56
				_set_t(map, tx, ty, b.second if sec else b.ground)
				map.second[i] = 1 if sec else 0
	# exits
	var exits_in: Array = area.get("exits", [])
	var exits: Array = []
	var dirs := {"south": Vector2i(int(w / 2.0), h - 8), "north": Vector2i(int(w / 2.0), 8), "east": Vector2i(w - 8, int(h / 2.0)), "west": Vector2i(8, int(h / 2.0))}
	for e0 in exits_in:
		var e: Dictionary = e0.duplicate()
		var p: Vector2i = dirs.get(str(e.get("dir", "south")), Vector2i(int(w / 2.0), h - 8))
		e["tx"] = p.x; e["ty"] = p.y
		e["prop"] = _exit_prop(e, area)
		exits.append(e)
	map.exits = exits
	var path_terr := str(b.get("path", "dirt"))
	for e in exits:
		_carve_path(map, center, Vector2i(e.tx, e.ty), path_terr, 1, rng)
		_brush(map, e.tx, e.ty, 2, path_terr, 1)
	# walkable bounds: inset border
	var margin := 5
	var style_walls := style == "fortress"
	for ty in h:
		for tx in w:
			var i := ty * w + tx
			var out := tx < margin or ty < margin or tx >= w - margin or ty >= h - margin
			if out:
				map.blocked[i] = 1
				if style_walls:
					if tx == margin - 1 or ty == margin - 1 or tx == w - margin or ty == h - margin:
						map.walls.append({"tx": tx, "ty": ty, "style": "hell", "variant": rng.randi_range(0, 3)})
			elif tx < margin + 2 or ty < margin + 2 or tx >= w - margin - 2 or ty >= h - margin - 2:
				# tree/rock border decoration zone
				if not style_walls and not map.path[i]:
					var d2 := Vector2(tx - center.x, ty - center.y).length()
					if d2 > plaza_r + 1.0 and rng.randf() < 0.6:
						var trees: Array = b.trees
						var tp: String = trees[rng.randi_range(0, trees.size() - 1)] if not trees.is_empty() else "rock1"
						map.blocked[i] = 1
						map.props.append({"prop": tp, "tx": tx, "ty": ty, "block": false, "kind": "border"})
	# clear border exceptions along paths into exits (keep a gap)
	for e in exits:
		for dyy in range(-2, 3):
			for dxx in range(-2, 3):
				var x: int = int(e.tx) + int(dxx); var y: int = int(e.ty) + int(dyy)
				if _in(map, x, y):
					map.blocked[y * w + x] = 0
	# waypoint / stash / campfire positions
	var way := center + Vector2i(6, -4)
	var stash := center + Vector2i(-6, 4)
	if not _in(map, way.x, way.y):
		way = center
	if not _in(map, stash.x, stash.y):
		stash = center + Vector2i(1, 1)
	map.waypoint = way
	map.stash = stash
	map.props.append({"prop": "campfire", "tx": center.x, "ty": center.y + 3, "block": false, "kind": "campfire"})
	map.used[str(center.x) + "," + str(center.y + 3)] = true
	# torches around plaza
	for k in 4:
		var a := k * TAU / 4.0 + 0.6
		var px := int(round(center.x + cos(a) * (plaza_r - 1.5)))
		var py := int(round(center.y + sin(a) * (plaza_r - 1.5)))
		if map.blocked[py * w + px] == 0 and not map.used.has(str(px) + "," + str(py)):
			map.props.append({"prop": "torch", "tx": px, "ty": py, "block": false, "kind": "torch"})
			map.used[str(px) + "," + str(py)] = true
	# NPCs around plaza
	var npc_ids: Array = area.get("npcs", [])
	var n := npc_ids.size()
	for i in n:
		var a := -PI * 0.8 + float(i) / float(max(1, n)) * TAU * 0.82
		var px := int(round(center.x + cos(a) * 7.0))
		var py := int(round(center.y + sin(a) * 6.2))
		px = clampi(px, margin + 1, w - margin - 2); py = clampi(py, margin + 1, h - margin - 2)
		if map.used.has(str(px) + "," + str(py)):
			px += 1
		map.npcs.append({"id": npc_ids[i], "tx": px, "ty": py})
		map.used[str(px) + "," + str(py)] = true
		map.blocked[py * w + px] = 0
		# themed town props near some NPCs
		var npc_kind := str(npc_ids[i])
		if npc_kind in ["akara", "ormus", "tyrael", "malah", "fara", "jamella"]:
			_town_prop_near(map, "tent2" if style == "camp" else "tent3" if style != "fortress" else "banner", px + 2, py - 1, 2, rng)
		elif npc_kind in ["charsi", "hratli", "halbu", "larzuk"]:
			_town_prop_near(map, "crate1" if rng.randf() < 0.5 else "barrel1", px - 2, py + 1, 2, rng)
			_town_prop_near(map, "torch", px + 2, py, 2, rng)
		elif npc_kind in ["gheed", "lysander", "alkor", "meshif"]:
			_town_prop_near(map, "crate2", px + 2, py + 1, 2, rng)
			_town_prop_near(map, "barrel2", px - 2, py - 1, 2, rng)
		elif npc_kind in ["kashya", "greiz", "qual_kehq", "asheara"]:
			_town_prop_near(map, "banner" if style != "camp" else "wagon1", px - 2, py, 2, rng)
		else:
			_town_prop_near(map, "barrel1" if rng.randf() < 0.5 else "crate1", px + 2, py + 1, 2, rng)
	# decorative tents/wagons around the plaza
	if style == "camp":
		_town_prop_near(map, "tent1", center.x - 5, center.y - 5, 3, rng)
		_town_prop_near(map, "wagon1", center.x + 4, center.y + 5, 3, rng)
	elif style == "desert":
		_town_prop_near(map, "tent3", center.x - 4, center.y - 6, 3, rng)
		_town_prop_near(map, "cart1", center.x + 5, center.y + 4, 3, rng)
	elif style == "docks":
		_town_prop_near(map, "crate1", center.x - 3, center.y + 6, 3, rng)
		_town_prop_near(map, "barrel1", center.x - 4, center.y + 6, 3, rng)
		_town_prop_near(map, "banner", center.x + 3, center.y - 5, 3, rng)
	elif style == "fortress":
		_town_prop_near(map, "pillar1", center.x - 4, center.y - 4, 3, rng)
		_town_prop_near(map, "pillar1", center.x + 4, center.y + 4, 3, rng)
		_town_prop_near(map, "banner", center.x - 4, center.y + 4, 3, rng)
	elif style == "north":
		_town_prop_near(map, "tent1", center.x - 5, center.y - 4, 3, rng)
		_town_prop_near(map, "cart1", center.x + 5, center.y + 4, 3, rng)
	# mark waypoint / stash as reserved too
	map.used[str(way.x) + "," + str(way.y)] = true
	map.used[str(stash.x) + "," + str(stash.y)] = true
	_decorate_town(map, area, rng, b, center, plaza_r, style)
	# some trees/rocks/patch decor inside bounds away from plaza
	var trees2: Array = b.trees
	if not trees2.is_empty():
		for _k in 26:
			var tx := rng.randi_range(margin + 1, w - margin - 2); var ty := rng.randi_range(margin + 1, h - margin - 2)
			var i := ty * w + tx
			if map.blocked[i] == 1 or map.path[i] == 1 or map.used.has(str(tx) + "," + str(ty)):
				continue
			if Vector2(tx - center.x, ty - center.y).length() < plaza_r + 1.5:
				continue
			var tp2: String = trees2[rng.randi_range(0, trees2.size() - 1)]
			if tp2.begins_with("bush"):
				_prop(map, tp2, tx, ty, false, "decor")
			else:
				_prop(map, tp2, tx, ty, true)
	# small decor
	for k in 40:
		var tx2 := rng.randi_range(margin + 1, w - margin - 2); var ty2 := rng.randi_range(margin + 1, h - margin - 2)
		var i2 := ty2 * w + tx2
		if map.blocked[i2] == 1 or map.used.has(str(tx2) + "," + str(ty2)) or map.path[i2] == 1:
			continue
		if Vector2(tx2 - center.x, ty2 - center.y).length() < plaza_r + 0.5:
			continue
		_prop(map, "bush_flower" if k % 3 == 0 else "bush3", tx2, ty2, false, "decor")
	# exit tiles unblocked & cleared
	for e in exits:
		map.blocked[e.ty * w + e.tx] = 0
		map.used.erase(str(e.tx) + "," + str(e.ty))
	map.spawn = center + Vector2i(0, 1)
	map.spawn_tiles = []
	return map


static func _town_prop_near(map: Dictionary, prop: String, tx: int, ty: int, tries: int, rng: RandomNumberGenerator, block: int = -1) -> void:
	for _k in tries + 3:
		var x: int = tx + int(rng.randi_range(-tries, tries))
		var y: int = ty + int(rng.randi_range(-tries, tries))
		if not _in(map, x, y):
			continue
		var i: int = int(y) * int(map.w) + int(x)
		if map.path[i] == 1 or map.used.has(str(x) + "," + str(y)):
			continue
		if map.blocked[i] == 1 and prop not in ["banner", "torch"]:
			continue
		var blk: bool = blocks_tile(prop) if block < 0 else (block != 0)
		_prop(map, prop, x, y, blk, "town")
		map.used[str(x) + "," + str(y)] = true
		return
