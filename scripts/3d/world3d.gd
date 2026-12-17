class_name World3DGame
extends Node3D
## 3D ARPG world: area building, camera, input, combat hub, loot, quests.

signal area_changed(title: String, subtitle: String)
signal message(text: String)
signal npc_interact(actor)
signal waypoint_requested
signal stash_requested
signal hero_died
signal quest_changed
signal boss_spawned(actor)

const CELL := 2.0
const CLASS_COLORS := {}

var hero: Actor = null
var _merc_potion_t := 0.0
var _mem_lowhp_t := 0.0
var actors: Array = []
var actors_root: Node3D
var props_root: Node3D
var fx_root: Node3D
var terrain_node: Node3D
var projectiles: Array = []
var ground_fx: Array = []
var world_items: Array = []
var corpses: Array = []
var exits: Array = []
var chests: Array = []
var waypoint_obj: Dictionary = {}
var stash_obj: Dictionary = {}
var env: WorldEnvironment
var sun: DirectionalLight3D
var cam_pivot: Node3D
var camera: Camera3D
var post_mat: ShaderMaterial
var post_layer: CanvasLayer
var post_rect: ColorRect
var hero_light: OmniLight3D
var area_id := ""
var area: Dictionary = {}
var map: Dictionary = {}
var astar: AStarGrid2D
var diff := 0
var in_town := false
var env_preset := "day_grass"
var alt_down := false
var attack_move := false
var mouse_left := false
var mouse_right := false
var mouse_pos := Vector2.ZERO
var hold_repath_t := 0.0
var shake_t := 0.0
var shake_amp := 0.0
var damage_flash := 0.0
var game_time := 0.0
var delay_queue: Array = []
var kills_total := 0
var area_monster_total := 0
var area_monsters_dead := 0
var boss_ref: Actor = null
var training_dummy: Actor = null
var weather_fx: Node3D = null
var cam_dist := 19.5
var town_portal: Dictionary = {}
var pending_enter_data: Dictionary = {}
var pending_return_portal: Dictionary = {}
var rng := RandomNumberGenerator.new()
var debug_disabled := false
var last_cast_fail_t := 0.0


func _ready() -> void:
	_build_scene()
	if Game.has_character:
		enter_area(Game.character.get("area", "rogue_encampment"))


func _build_scene() -> void:
	env = WorldEnvironment.new()
	env.environment = EnvKit.make_environment()
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_split_1 = 0.1
	sun.directional_shadow_split_2 = 0.25
	sun.directional_shadow_split_3 = 0.5
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.5
	sun.light_angular_distance = 1.0
	add_child(sun)
	hero_light = OmniLight3D.new()
	hero_light.shadow_enabled = false
	hero_light.omni_range = 10.0
	hero_light.omni_attenuation = 1.2
	hero_light.light_energy = 1.0
	hero_light.light_color = Color(1.0, 0.8, 0.58)
	add_child(hero_light)
	cam_pivot = Node3D.new()
	cam_pivot.rotation_degrees = Vector3(-52, 45, 0)
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.fov = 32.0
	camera.near = 0.3
	camera.far = 260.0
	camera.position = Vector3(0, 0, 19.5)
	cam_pivot.add_child(camera)
	camera.current = true
	actors_root = Node3D.new()
	actors_root.name = "Actors"
	add_child(actors_root)
	fx_root = Node3D.new()
	fx_root.name = "FX"
	add_child(fx_root)
	props_root = Node3D.new()
	props_root.name = "Props"
	add_child(props_root)
	# post-processing layer
	post_mat = EnvKit.make_post_material()
	post_layer = CanvasLayer.new()
	post_layer.layer = 1
	add_child(post_layer)
	post_rect = ColorRect.new()
	post_rect.material = post_mat
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post_layer.add_child(post_rect)


# ===========================================================================
# area building
# ===========================================================================

func _ambience_for(a: Dictionary) -> String:
	var kind: String = str(a.get("kind", "wild"))
	var act: int = int(a.get("act", 1))
	if kind == "town":
		match act:
			2: return "amb_desert"
			3: return "amb_jungle"
			4: return "amb_hell"
			5: return "amb_snow"
			_:
				return "amb_town"
	if kind == "dungeon":
		return "amb_dungeon"
	match act:
		2: return "amb_desert"
		3: return "amb_jungle"
		4: return "amb_hell"
		5: return "amb_snow"
	return "amb_forest"

func _preset_for(a: Dictionary) -> String:
	var kind: String = a["kind"]
	var act: int = int(a["act"])
	if kind == "town":
		match act:
			1: return "dusk"
			2: return "desert_day"
			3: return "jungle"
			4: return "hell"
			5: return "snow"
	if kind == "dungeon":
		var wall := str(a.biome.get("wall", "crypt"))
		if wall == "cave":
			return "cave"
		if act == 4:
			return "hell"
		if act == 5 and (str(a.biome.ground) == "ice" or wall == "ice"):
			return "ice_dungeon"
		return "dungeon"
	if a["id"] == "tristram":
		return "dusk"
	match act:
		1: return "day_grass"
		2: return "desert_day"
		3: return "jungle"
		4: return "hell"
		5: return "snow"
	return "day_grass"


func _clear_area() -> void:
	for c in actors_root.get_children():
		c.queue_free()
	for c in props_root.get_children():
		c.queue_free()
	for c in fx_root.get_children():
		c.queue_free()
	if terrain_node:
		terrain_node.queue_free()
	actors.clear()
	projectiles.clear()
	ground_fx.clear()
	world_items.clear()
	corpses.clear()
	exits.clear()
	chests.clear()
	waypoint_obj = {}
	stash_obj = {}
	delay_queue.clear()
	hero = null
	boss_ref = null
	training_dummy = null
	weather_fx = null
	town_portal = {}
	area_monster_total = 0
	area_monsters_dead = 0
	damage_flash = 0.0
	shake_t = 0.0


func enter_area(id: String, from_area: String = "", dest_pos = null) -> void:
	_clear_area()
	area_id = id
	area = WorldDB.area(id)
	if area.is_empty():
		area = WorldDB.area("rogue_encampment")
		area_id = "rogue_encampment"
	diff = int(Game.character.get("difficulty", 0))
	Game.character["area"] = area_id
	MercOrders.on_area_change()
	MercMemory.on_enter_area(area_id, area)
	Game.runtime_mods.clear()
	in_town = str(area["kind"]) == "town"
	cam_dist = 23.0 if in_town else 19.5
	env_preset = _preset_for(area)
	EnvKit.apply_preset(env.environment, sun, post_mat, env_preset)
	var hl: Dictionary = EnvKit.preset_hero_light(env_preset)
	hero_light.light_color = hl["color"]
	hero_light.light_energy = float(hl["energy"])
	hero_light.omni_range = float(hl["range"])
	hero_light.shadow_enabled = in_town == false
	rng.seed = hash(str(Game.character["seed"]) + area_id + str(diff) + str(int(Time.get_ticks_msec() / 100000.0)))
	# ---- generate map & render
	map = MapGen.generate(area, int(Game.character["seed"]), diff)
	TerrainBuilder.compute_heights(map, area)
	terrain_node = TerrainBuilder.build(map, area, self)
	_build_astar()
	_place_area_props()
	# ---- hero
	var spawn_tile: Vector2i = map.spawn
	if dest_pos is Vector3:
		_spawn_hero(_snap_to_ground(dest_pos))
	elif from_area != "":
		var found := false
		for e in exits:
			if e["to"] == from_area:
				var ep: Vector3 = e["pos"]
				var dirv: Vector3 = (tile_center(int(map.spawn.x), int(map.spawn.y)) - ep)
				dirv.y = 0.0
				_spawn_hero(_snap_to_ground(ep + dirv.normalized() * 2.6))
				found = true
				break
		if not found:
			_spawn_hero(tile_center(spawn_tile.x, spawn_tile.y))
	else:
		_spawn_hero(tile_center(spawn_tile.x, spawn_tile.y))
	# quests: auto-start for this act, then spawn their items / captive NPCs
	_on_enter_quests()
	_prepare_quest_area()
	# ---- NPCs & monsters
	_spawn_area_npcs()
	if in_town:
		_spawn_training_dummy()
	_spawn_area_monsters()
	_spawn_mercenary()
	_setup_weather()
	if in_town and not pending_return_portal.is_empty():
		_create_return_portal()
	# ---- camera / music / banner
	cam_pivot.position = hero.position + Vector3(0, 1.0, 0)
	Audio.play_music(str(area.get("music", "music_wild")))
	Audio.play_ambience(_ambience_for(area))
	var act_title: String = WorldDB.ACT_NAMES.get(int(area["act"]), "")
	area_changed.emit(str(area["name"]), act_title)
	# ---- bookkeeping
	Game.world = self
	Game.current_slot = int(Game.current_slot)
	Game.save_game(Game.current_slot)
	if diff > 0:
		pass
	_on_enter_quests()


# ===========================================================================
# helpers
# ===========================================================================
func tile_center(tx: int, ty: int) -> Vector3:
	return Vector3((tx + 0.5) * CELL, TerrainBuilder.cell_height(map, tx, ty), (ty + 0.5) * CELL)


func world_to_tile(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))


func _snap_to_ground(p: Vector3) -> Vector3:
	var t := world_to_tile(p)
	if not _tile_free(t.x, t.y):
		var alt := _nearest_free_tile(t)
		return tile_center(alt.x, alt.y)
	return Vector3(p.x, TerrainBuilder.cell_height(map, t.x, t.y), p.z)


func _tile_free(tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx >= map.w or ty >= map.h:
		return false
	return map.blocked[ty * map.w + tx] == 0


func _nearest_free_tile(t: Vector2i, max_r: int = 24) -> Vector2i:
	if _tile_free(t.x, t.y):
		return t
	for r in range(1, max_r + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var x := t.x + dx; var y := t.y + dy
				if _tile_free(x, y):
					return Vector2i(x, y)
	return t


func _tile_reachable(from_pos: Vector3, tt: Vector2i) -> bool:
	if astar == null or not _tile_free(tt.x, tt.y):
		return false
	var a := world_to_tile(from_pos)
	if not _tile_free(a.x, a.y):
		a = _nearest_free_tile(a, 4)
	if a == tt:
		return true
	var pts: Array = astar.get_id_path(a, tt)
	return not pts.is_empty()


func _reachable_free_tile_near(pos: Vector3, max_r: int = 8) -> Vector2i:
	var t0 := world_to_tile(pos)
	if not _tile_free(t0.x, t0.y):
		t0 = _nearest_free_tile(t0, 12)
	if hero == null:
		return t0 if _tile_free(t0.x, t0.y) else Vector2i(0, 0)
	if _tile_reachable(hero.position, t0):
		return t0
	for r in range(1, max_r + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var tt := Vector2i(t0.x + dx, t0.y + dy)
				if not _tile_free(tt.x, tt.y):
					continue
				if _tile_reachable(hero.position, tt):
					return tt
	# last resort: a free tile right next to the hero
	var ht: Vector2i = world_to_tile(hero.position)
	if not _tile_free(ht.x, ht.y):
		ht = _nearest_free_tile(ht, 6)
	return ht


func _ensure_entry_reachable(entry: Dictionary) -> void:
	if hero == null or entry.is_empty():
		return
	var et: Vector2i = world_to_tile(entry["pos"])
	if _tile_reachable(hero.position, et):
		return
	var np: Vector3 = _find_nearby_free(hero.position, 2.0)
	var nt: Vector2i = world_to_tile(np)
	if not _tile_reachable(hero.position, nt):
		nt = world_to_tile(hero.position)
		if not _tile_free(nt.x, nt.y):
			nt = _nearest_free_tile(nt, 6)
		np = tile_center(nt.x, nt.y)
	entry["pos"] = np
	if entry.get("node") != null and is_instance_valid(entry["node"]):
		entry["node"].position = np


func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, map.w, map.h)
	astar.cell_size = Vector2(1, 1)
	astar.offset = Vector2(0.5, 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for ty in map.h:
		for tx in map.w:
			if map.blocked[ty * map.w + tx] == 1:
				astar.set_point_solid(Vector2i(tx, ty), true)


func find_path(from: Vector3, to: Vector3) -> Array:
	var out: Array = []
	if astar == null:
		return out
	var a := world_to_tile(from)
	var b := world_to_tile(to)
	if not _tile_free(a.x, a.y):
		a = _nearest_free_tile(a, 4)
	if not _tile_free(b.x, b.y):
		b = _nearest_free_tile(b, 30)
	if a == b:
		out.append(tile_center(b.x, b.y))
		return out
	var pts: Array = astar.get_id_path(a, b)
	for k in pts.size():
		if k == 0:
			continue
		var pt: Vector2i = pts[k]
		out.append(tile_center(pt.x, pt.y))
	if out.is_empty():
		out.append(tile_center(b.x, b.y))
	return out


func _place_area_props() -> void:
	var _w: int = map.w
	for i in map.props.size():
		var p: Dictionary = map.props[i]
		if bool(p.get("remove", false)):
			continue
		var tx: int = p.tx; var ty: int = p.ty
		var prop_name: String = str(p.prop)
		var node: Node3D
		match str(p.get("kind", "scatter")):
			"exit":
				node = PropFactory.make(str(p.get("prop_visual", prop_name)), tx * 31 + ty * 7)
			_:
				node = PropFactory.make(prop_name, tx * 31 + ty * 7 + i)
		node.position = tile_center(tx, ty) + Vector3(float(p.get("offx", 0.0)), 0.0, float(p.get("offz", 0.0)))
		if p.has("yaw"):
			node.rotation.y = float(p["yaw"])
		elif p.get("kind", "") != "exit":
			node.rotation.y = float(hash(str(tx) + "," + str(ty)) % 360) * PI / 180.0
		if p.has("scale"):
			node.scale = node.scale * float(p["scale"])
		if name.begins_with("portal") or name == "waypoint" or name == "campfire":
			pass
		props_root.add_child(node)
		if prop_name == "chest1":
			_register_chest(node, node.position)
	# walls
	var wall_variants := {}
	for i in map.walls.size():
		var wd: Dictionary = map.walls[i]
		var style: String = str(wd.get("style", "crypt"))
		var key := style + "_" + str(wd.get("variant", 0))
		if not wall_variants.has(key):
			wall_variants[key] = _make_wall_mesh(style, int(wd.get("variant", 0)))
		var wnode: Node3D = wall_variants[key].duplicate()
		props_root.add_child(wnode)
		var wx: int = wd.tx; var wy: int = wd.ty
		wnode.position = Vector3((wx + 0.5) * CELL, TerrainBuilder.cell_height(map, wx, wy), (wy + 0.5) * CELL)
	# exits
	for i in map.exits.size():
		var e: Dictionary = map.exits[i]
		var epos: Vector3 = tile_center(e.tx, e.ty)
		var enode: Node3D = PropFactory.make(str(e.get("prop", "portal_purple")), i * 13)
		enode.position = epos
		props_root.add_child(enode)
		var dest: Dictionary = WorldDB.area(str(e.to))
		var lbl_text: String = str(e.get("label", ""))
		if lbl_text == "":
			lbl_text = ("返回 " if str(dest.get("kind", "")) == "town" else "前往 ") + str(dest.get("name", e.to))
		if e.has("req_quest"):
			lbl_text = str(e.get("label", "神秘之地"))
		var label := _make_world_label(lbl_text, Color(0.95, 0.86, 0.62), 2.6)
		label.position = epos + Vector3(0, 2.6, 0)
		enode.add_child(label)
		exits.append({"to": str(e.to), "pos": epos, "node": enode, "label": lbl_text, "req_quest": str(e.get("req_quest", "")), "req_state": int(e.get("req_state", 0)), "req_all": e.get("req_all", []), "locked_msg": str(e.get("locked_msg", "")), "kind": "exit"})
	# waypoint & stash
	if map.waypoint != Vector2i(-1, -1):
		if not (area_id in Game.character["waypoints"]):
			Game.character["waypoints"].append(area_id)
			message.emit("发现传送小站：" + str(area["name"]))
			MercMemory.on_waypoint_found(area_id, str(area["name"]))
		var wp: Vector3 = tile_center(map.waypoint.x, map.waypoint.y)
		var wn: Node3D = PropFactory.make("waypoint", 5)
		wn.position = wp
		props_root.add_child(wn)
		var wl := _make_world_label("传送小站", Color(0.62, 0.8, 1.0), 2.4)
		wl.position = Vector3(0, 2.4, 0)
		wn.add_child(wl)
		waypoint_obj = {"pos": wp, "node": wn, "kind": "waypoint"}
	if map.stash != Vector2i(-1, -1):
		var sp: Vector3 = tile_center(map.stash.x, map.stash.y)
		var sn: Node3D = PropFactory.make("stash", 7)
		sn.position = sp
		sn.rotation.y = 0.6
		props_root.add_child(sn)
		var sl := _make_world_label("储物箱", Color(0.9, 0.8, 0.55), 2.2)
		sl.position = Vector3(0, 2.2, 0)
		sn.add_child(sl)
		stash_obj = {"pos": sp, "node": sn, "kind": "stash"}
	_decorate_dungeon_walls()



func _setup_weather() -> void:
	var kind: String = str(area.biome.get("particles", ""))
	if kind == "" and str(map.get("water_type", "")) == "swamp":
		kind = "spores"
	if kind == "":
		# fallbacks per act so every outdoor area has some ambient motion
		match int(area.get("act", 1)):
			2:
				kind = "dust"
			3:
				kind = "leaves"
			4:
				kind = "embers"
			5:
				if str(area.biome.get("ground", "")) == "snow" or str(area.biome.get("second", "")) == "snow":
					kind = "snow"
			1:
				if area.get("kind", "") == "wild" and not (area.biome.get("trees", []) as Array).is_empty():
					kind = "dust"
	if kind == "":
		return
	var tex: String = "p_snow.png"
	var amount: int = 220
	var life: float = 9.0
	var sz_min: float = 0.06
	var sz_max: float = 0.14
	var colors: Array = []
	var offsets: Array = []
	var additive: bool = false
	var drift := Vector3(0.35, -1.0, 0.18)
	var fall_min: float = 0.05
	var fall_max: float = 0.5
	var spread: float = 18.0
	var spin: float = 0.0
	match kind:
		"snow":
			tex = "p_snow.png"
			amount = 420
			life = 10.0
			sz_min = 0.05
			sz_max = 0.13
			colors = [Color(0.9, 0.95, 1.0, 0.0), Color(0.92, 0.96, 1.0, 0.85), Color(0.9, 0.95, 1.0, 0.7), Color(0.9, 0.95, 1.0, 0.0)]
			offsets = [0.0, 0.12, 0.85, 1.0]
			additive = false
			drift = Vector3(0.55, -1.0, 0.25)
			fall_min = 0.1
			fall_max = 0.7
			spread = 22.0
			spin = 40.0
		"leaves":
			tex = "p_leaf.png"
			amount = 75
			life = 9.0
			sz_min = 0.15
			sz_max = 0.3
			colors = [Color(0.62, 0.78, 0.4, 0.0), Color(0.72, 0.82, 0.42, 0.95), Color(0.9, 0.72, 0.32, 0.9), Color(0.7, 0.62, 0.3, 0.0)]
			offsets = [0.0, 0.1, 0.8, 1.0]
			additive = false
			drift = Vector3(0.9, -0.85, 0.4)
			fall_min = 0.2
			fall_max = 0.8
			spread = 30.0
			spin = 90.0
		"dust":
			tex = "p_glow.png"
			amount = 95
			life = 9.0
			sz_min = 0.05
			sz_max = 0.12
			colors = [Color(1.0, 0.86, 0.62, 0.0), Color(1.0, 0.86, 0.62, 0.45), Color(1.0, 0.86, 0.62, 0.36), Color(1.0, 0.86, 0.62, 0.0)]
			offsets = [0.0, 0.2, 0.8, 1.0]
			additive = true
			drift = Vector3(0.5, -0.06, 0.3)
			fall_min = 0.05
			fall_max = 0.3
			spread = 40.0
		"embers":
			tex = "p_ember.png"
			amount = 100
			life = 6.0
			sz_min = 0.05
			sz_max = 0.13
			colors = [Color(1.0, 0.62, 0.25, 0.0), Color(1.0, 0.6, 0.2, 0.95), Color(1.0, 0.36, 0.12, 0.8), Color(0.7, 0.2, 0.05, 0.0)]
			offsets = [0.0, 0.15, 0.7, 1.0]
			additive = true
			drift = Vector3(0.35, 0.5, 0.15)
			fall_min = 0.15
			fall_max = 0.5
			spread = 30.0
		"spores":
			tex = "p_glow_green.png"
			amount = 50
			life = 7.0
			sz_min = 0.04
			sz_max = 0.09
			colors = [Color(0.55, 0.95, 0.45, 0.0), Color(0.6, 1.0, 0.5, 0.5), Color(0.5, 0.9, 0.45, 0.42), Color(0.5, 0.9, 0.45, 0.0)]
			offsets = [0.0, 0.2, 0.8, 1.0]
			additive = true
			drift = Vector3(0.25, 0.08, 0.15)
			fall_min = 0.05
			fall_max = 0.3
			spread = 45.0
		_:
			return
	var p: GPUParticles3D = FX3D.make_particles(tex, amount, life, fall_min, fall_max, sz_min, sz_max, FX3D.gradient_ramp(colors, offsets), spread, drift, additive, 1.0, false, 0.0, false)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(17.0, 4.5, 17.0)
	pm.direction = Vector3(0.25, -1.0, 0.12).normalized()
	pm.spread = 14.0
	pm.damping_min = 0.0
	pm.damping_max = 0.0
	pm.angular_velocity_min = -spin
	pm.angular_velocity_max = spin
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	p.visibility_aabb = AABB(Vector3(-20, -16, -20), Vector3(40, 30, 40))
	var base_pos: Vector3 = hero.position + Vector3(0, 7.0, 0) if hero != null else Vector3(0, 7.0, 0)
	p.position = base_pos
	p.name = "Weather_" + kind
	fx_root.add_child(p)
	weather_fx = p
	area["_weather"] = kind


func _decorate_dungeon_walls() -> void:
	# mount lit torches on dungeon/cave walls (deterministic, spaced) so interiors read well
	if in_town or map.walls.is_empty():
		return
	var w: int = map.w
	var placed: Array = []
	var count := 0
	for i in map.walls.size():
		if count >= 16:
			break
		var wd: Dictionary = map.walls[i]
		var wx2: int = int(wd.tx)
		var wy2: int = int(wd.ty)
		if (wx2 * 7 + wy2 * 13 + i) % 4 != 0:
			continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var fx2: int = wx2 + int(d.x)
			var fy2: int = wy2 + int(d.y)
			if fx2 < 0 or fy2 < 0 or fx2 >= w or fy2 >= map.h:
				continue
			if map.blocked[fy2 * w + fx2] == 1:
				continue
			if bool(map.used.get(str(fx2) + "," + str(fy2), false)):
				continue
			var c := Vector2i(fx2, fy2)
			var too_close := false
			for pc in placed:
				if Vector2(c - (pc as Vector2i)).length() < 3.4:
					too_close = true
					break
			if too_close:
				continue
			var pos: Vector3 = tile_center(fx2, fy2)
			var toward_wall := Vector3(float(-d.x), 0.0, float(-d.y)) * (CELL * 0.42)
			var node: Node3D = PropFactory.make("walltorch", wx2 * 31 + wy2 * 7 + i)
			node.position = pos + toward_wall
			node.rotation.y = atan2(float(d.x), float(d.y))
			props_root.add_child(node)
			placed.append(c)
			count += 1
			break
	# ---- tattered drapes & skull trophies on other wall tiles
	var extra_n := 0
	for i in map.walls.size():
		if extra_n >= 10:
			break
		if i % 5 != 1:
			continue
		var wd2: Dictionary = map.walls[i]
		var wx3: int = int(wd2.tx)
		var wy3: int = int(wd2.ty)
		for d2 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var fx3: int = wx3 + int(d2.x)
			var fy3: int = wy3 + int(d2.y)
			if fx3 < 0 or fy3 < 0 or fx3 >= w or fy3 >= map.h:
				continue
			if map.blocked[fy3 * w + fx3] == 1:
				continue
			if bool(map.used.get(str(fx3) + "," + str(fy3), false)):
				continue
			var c3 := Vector2i(fx3, fy3)
			var too_close3 := false
			for pc in placed:
				if Vector2(c3 - (pc as Vector2i)).length() < 2.4:
					too_close3 = true
					break
			if too_close3:
				continue
			var prop3: String = "wall_drape" if extra_n % 2 == 0 else "wall_skull"
			var node3: Node3D = PropFactory.make(prop3, wx3 * 17 + wy3 * 11 + i)
			node3.position = tile_center(fx3, fy3) + Vector3(float(-d2.x), 0.0, float(-d2.y)) * (CELL * 0.42)
			node3.rotation.y = atan2(float(d2.x), float(d2.y)) + PI
			props_root.add_child(node3)
			placed.append(c3)
			extra_n += 1
			break
	# guarantee at least two torches for the spawn zone if the walls were too sparse
	if count < 2:
		var st: Vector2i = map.spawn
		var n := 0
		for off in [Vector2i(2, 1), Vector2i(-2, -1), Vector2i(1, -2), Vector2i(-1, 2)]:
			var tx2: int = st.x + int(off.x)
			var ty2: int = st.y + int(off.y)
			if not _tile_free(tx2, ty2):
				continue
			var node2: Node3D = PropFactory.make("torch", tx2 * 13 + ty2 * 5)
			node2.position = tile_center(tx2, ty2)
			props_root.add_child(node2)
			n += 1
			if n >= 2:
				break

func _make_world_label(text: String, color: Color, height: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = UITheme.font(40, "ui_bold")
	l.font_size = 40
	l.pixel_size = 0.0030
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.modulate = color
	l.no_depth_test = true
	l.position = Vector3(0, height, 0)
	return l


func _make_wall_mesh(style: String, _variant: int) -> Node3D:
	var root := Node3D.new()
	var file := "brick_" + style
	if style == "catacomb":
		file = "brick_crypt"
	elif style == "desert":
		file = "brick_desert"
	var mat := MatLib.pbr(file, 0.55, Color(0.85, 0.85, 0.9) if style == "crypt" else Color(1, 1, 1), 0.92, 0.0, 1.6)
	var h := 4.6
	if style == "hell":
		mat = MatLib.pbr("brick_hell", 0.55, Color(1, 1, 1), 0.9, 0.0, 1.6, 1.2)
	# Keep the three stacked boxes from sharing a coplanar face. The old body
	# and top cap both ended at y = h - 0.1 and the cap was wider than one cell,
	# so neighbouring caps overlapped too: every wall top z-fought (striped,
	# camera-dependent flicker). Adjacent bodies now meet exactly at their
	# cell edge (no overlap, no gap), the top cap sits above the body top, and
	# the cap/base trim are inset so none of their side faces are coplanar with
	# the body or with a neighbour.
	root.add_child(MeshKit.box(Vector3(CELL, h, CELL), mat, Vector3(0, h * 0.5 - 0.1, 0)))
	root.add_child(MeshKit.box(Vector3(CELL - 0.06, 0.3, CELL - 0.06), MatLib.pbr("rock", 0.5, Color(0.7, 0.7, 0.74), 0.9), Vector3(0, h - 0.12, 0)))
	root.add_child(MeshKit.box(Vector3(CELL - 0.06, 0.22, CELL - 0.06), MatLib.pbr("rock", 0.5, Color(0.6, 0.6, 0.64), 0.9), Vector3(0, 0.1, 0)))
	if style == "ice":
		root.add_child(MeshKit.box(Vector3(CELL - 0.02, 0.35, CELL - 0.02), MatLib.pbr("snow", 0.6, Color(0.9, 0.95, 1.0), 0.8), Vector3(0, h + 0.02, 0)))
	return root


func _spawn_hero(pos: Vector3) -> void:
	var c: Dictionary = Game.character
	var cd: Dictionary = ClassesDB.CLASSES[c["cls"]]
	hero = Actor.new()
	hero.team = 0
	hero.id = str(c["cls"])
	hero.display_name = str(c["name"])
	hero.model = CharBuilder.build(str(cd["sprite"]))
	hero.add_child(hero.model)
	hero.sprite_name = str(cd["sprite"])
	hero.height = hero.model.scale.y * 1.85
	hero.radius = 0.42
	hero.speed = 5.0
	hero.position = pos
	hero.rotation.y = 0.0
	hero.yaw_target = 0.0
	hero.buffs = {}
	hero.active_aura = ""
	Game.recalc_stats()
	var d: Dictionary = c["derived"]
	hero.max_hp = float(d["life"]); hero.max_mana = float(d["mana"])
	hero.hp = clampf(float(c.get("life", hero.max_hp)), 1.0, hero.max_hp)
	hero.mana = clampf(float(c.get("mana", hero.max_mana)), 0.0, hero.max_mana)
	c["life"] = hero.hp; c["mana"] = hero.mana
	hero.attack_cd_base = float(d["attack_cd"])
	hero.level = int(c["level"])
	actors_root.add_child(hero)
	hero.setup_bars()
	hero.hp_bar_bg.queue_free(); hero.hp_bar_fill.queue_free(); hero.name_label.queue_free()
	hero.hp_bar_bg = null; hero.hp_bar_fill = null; hero.name_label = null
	actors.append(hero)


func _spawn_area_npcs() -> void:
	for npc in map.npcs:
		var nid: String = str(npc.id)
		var def: Dictionary = QuestDB.NPCS.get(nid, {})
		if def.is_empty():
			continue
		if def.has("requires_unlock") and not bool(Game.character["unlocks"].get(str(def["requires_unlock"]), false)):
			continue
		if nid == "cain_tristram":
			# already rescued?
			if _quest_state("q3_cain") >= 3 or bool(Game.character["unlocks"].get("cain", false)):
				continue
		var a := Actor.new()
		a.team = 3
		a.id = nid
		a.npc_id = nid
		if npc.has("qid"):
			a.set_meta("quest_qid", str(npc["qid"]))
			a.set_meta("quest_index", int(npc.get("qindex", -1)))
		a.display_name = str(def["name"])
		a.unique_title = str(def.get("title", ""))
		a.sprite_name = str(def.get("sprite", "npc_merchant"))
		var tint := Color.WHITE
		if def.has("tint"):
			var t = def["tint"]
			if t is Array and t.size() >= 3:
				tint = Color(float(t[0]), float(t[1]), float(t[2]))
		a.tint = tint
		a.model = CharBuilder.build(a.sprite_name, tint)
		a.add_child(a.model)
		a.height = a.model.scale.y * 1.85
		a.position = tile_center(int(npc.tx), int(npc.ty))
		a.rotation.y = PI + randf_range(-0.4, 0.4)
		a.yaw_target = a.rotation.y
		actors_root.add_child(a)
		a.setup_bars()
		a.name_label.text = a.display_name
		a.name_label.modulate = Color(0.75, 0.85, 1.0)
		a.name_label.font_size = 48
		a.name_label.pixel_size = 0.0052
		a.name_label.outline_size = 16
		a.name_label.position.y = a.height + 0.68
		a.name_label.visible = true
		a.max_hp = 1.0
		a.hp = 1.0
		a.bar_t = 0.0
		actors.append(a)


func _spawn_training_dummy() -> void:
	# wooden practice dummy near the town spawn (click it like a monster to spar)
	var spawn_t: Vector2i = map.spawn
	var cands: Array = [Vector2i(-3, 2), Vector2i(3, 2), Vector2i(-3, -2), Vector2i(3, -2), Vector2i(2, 3), Vector2i(-2, 3), Vector2i(4, 1), Vector2i(-4, 1), Vector2i(1, 4), Vector2i(-1, 4)]
	var reserved: Array = []
	for npc in map.npcs:
		reserved.append(Vector2i(int(npc.tx), int(npc.ty)))
	if map.waypoint != Vector2i(-1, -1):
		reserved.append(map.waypoint)
	if map.stash != Vector2i(-1, -1):
		reserved.append(map.stash)
	reserved.append(Vector2i(spawn_t.x, spawn_t.y + 3))
	var chosen := Vector2i(-999, -999)
	for off in cands:
		var t: Vector2i = spawn_t + off
		if not _tile_free(t.x, t.y):
			continue
		var ok := true
		for r0 in reserved:
			if Vector2(t - r0).length() < 2.6:
				ok = false
				break
		if ok:
			chosen = t
			break
	if chosen.x < 0:
		chosen = _nearest_free_tile(spawn_t + Vector2i(3, 2), 8)
	var pos: Vector3 = tile_center(chosen.x, chosen.y)
	map.blocked[chosen.y * map.w + chosen.x] = 1
	if astar != null:
		astar.set_point_solid(chosen, true)
	var dirv: Vector3 = tile_center(spawn_t.x, spawn_t.y) - pos
	dirv.y = 0.0
	var a := Actor.new()
	a.team = 2
	a.id = "training_dummy"
	a.display_name = "训练木人"
	a.set_meta("dummy", true)
	a.sprite_name = "training_dummy"
	a.model = CharCreatures2.build_dummy(0.92)
	a.add_child(a.model)
	a.height = 2.2
	a.radius = 0.46
	a.level = 1
	a.max_hp = 1500.0
	a.hp = a.max_hp
	a.defense = 0.0
	a.ar = 0.0
	a.xp_value = 0
	a.base_speed = 0.0
	a.speed = 0.0
	a.aggro_range = 0.0
	a.attack_range = 0.0
	a.proj_dmg_pct = 0.0
	a.dmg = [0.0, 0.0]
	a.position = pos
	a.rotation.y = atan2(dirv.x, dirv.z)
	a.yaw_target = a.rotation.y
	actors_root.add_child(a)
	a.setup_bars()
	a.name_label.text = a.display_name
	a.name_label.modulate = Color(0.9, 0.82, 0.58)
	a.name_label.font_size = 44
	a.name_label.pixel_size = 0.0046
	a.name_label.outline_size = 14
	a.name_label.position.y = a.height + 0.75
	a.bar_t = 0.0
	actors.append(a)
	training_dummy = a


func _spawn_area_monsters() -> void:
	var pool: Array = area.get("monsters", [])
	if in_town or (pool.is_empty() and not area.has("boss")):
		area_monster_total = 0
		# optional boss in special areas (tristram etc. none)
		return
	var count: int = int(area.get("count", 26))
	var area_lvl: int = int(area.level)
	var min_spawn_dist: float = 12.0 if area_lvl <= 8 else 9.0
	var tiles: Array = map.spawn_tiles
	var idx := 0
	var spawned := 0
	var hero_tile := world_to_tile(hero.position)
	while spawned < count and idx < tiles.size() and not pool.is_empty():
		var t: Vector2i = tiles[idx]
		idx += 1
		if Vector2(t - hero_tile).length() < min_spawn_dist:
			continue
		if not _tile_reachable(hero.position, t):
			continue
		var type_id: String = str(pool[rng.randi_range(0, pool.size() - 1)])
		# packs of 1-3 (smaller packs in the early game)
		var pack: int = rng.randi_range(1, 3)
		if area_lvl <= 5:
			pack = rng.randi_range(1, 2)
		if area_lvl <= 3:
			pack = 1
		var leader: Actor = null
		for k in pack:
			if spawned >= count:
				break
			var spot := t
			if k > 0:
				var tries := 0
				while tries < 6:
					var nx := t.x + rng.randi_range(-2, 2); var ny := t.y + rng.randi_range(-2, 2)
					if _tile_free(nx, ny) and _tile_reachable(hero.position, Vector2i(nx, ny)) and Vector2(Vector2i(nx, ny) - hero_tile).length() >= min_spawn_dist - 2.0:
						spot = Vector2i(nx, ny)
						break
					tries += 1
			var a := _spawn_monster(type_id, spot)
			if a:
				spawned += 1
				if leader == null:
					leader = a
				# occasional champion
				var champ_chance: float = 0.10
				if area_lvl <= 3:
					champ_chance = 0.0
				elif area_lvl <= 5:
					champ_chance = 0.03
				if k == 0 and rng.randf() < champ_chance and not in_town:
					_make_champion(a)
			# stop if tile used
			tiles[idx - 1] = Vector2i(-1, -1)
	area_monster_total = spawned
	# extra "unique" monsters (under-levelled heroes get a gentler early game)
	var uniq_n: int = int(area.get("uniques", 0))
	if area_lvl <= 6:
		var clvl: int = int(Game.character.get("level", 1))
		if clvl < 4:
			uniq_n = 0
		else:
			uniq_n = mini(uniq_n, 1)
	for _u in uniq_n:
		if idx >= tiles.size():
			break
		var t2: Vector2i = tiles[idx]; idx += 1
		if t2.x < 0 or Vector2(t2 - hero_tile).length() < 11.0:
			continue
		if not _tile_reachable(hero.position, t2):
			continue
		var type_id2: String = str(pool[rng.randi_range(0, pool.size() - 1)])
		var ua := _spawn_monster(type_id2, t2)
		if ua:
			_make_unique(ua, type_id2)
			area_monster_total += 1
	# named super uniques (fixed per area; held back in early areas for low-level heroes)
	for su in area.get("super_uniques", []):
		if area_lvl <= 5 and int(Game.character.get("level", 1)) < 5:
			break
		if idx >= tiles.size():
			break
		var t3: Vector2i = tiles[idx]
		idx += 1
		if t3.x < 0 or Vector2(t3 - hero_tile).length() < 12.0:
			continue
		if not _tile_reachable(hero.position, t3):
			continue
		var su_type: String = str(su.get("type", ""))
		var su_actor := _spawn_monster(su_type, t3)
		if su_actor == null:
			continue
		_make_super_unique(su_actor, su)
		area_monster_total += 1
	# boss
	if area.has("boss"):
		var bdef: Dictionary = area["boss"]
		var btype: String = str(bdef["type"])
		var btile: Vector2i = map.boss_tile
		if btile == Vector2i(-1, -1):
			btile = _nearest_free_tile(world_to_tile(hero.position) + Vector2i(8, 8))
		var ba := _spawn_monster(btype, btile)
		if ba:
			ba.unique = true
			ba.boss = true
			ba.level = int(area.level) + diff * 35 + (0 if bool(bdef.get("unique", false)) else 0)
			ba.display_name = str(bdef.get("name", ba.display_name))
			ba.unique_title = str(ba.type_def.get("boss_title", ""))
			if bdef.has("tint"):
				var tt = bdef["tint"]
				if tt is Array and tt.size() >= 3 and ba.model:
					# rebuild with tint
					var sc: float = float(ba.type_def.get("scale", 1.0))
					ba.model.queue_free()
					ba.model = CharBuilder.build(str(ba.type_def.get("sprite", "zombie")), Color(float(tt[0]), float(tt[1]), float(tt[2])), sc)
					ba.add_child(ba.model)
			ba.max_hp *= 1.0
			ba.hp = ba.max_hp
			if ba.name_label:
				ba.name_label.text = ba.display_name
				ba.name_label.modulate = Color(1.0, 0.72, 0.3)
				ba.name_label.position.y = ba.height + 0.6
			ba.aggro_range = maxf(ba.aggro_range, 11.0)
			boss_ref = ba
			area_monster_total += 1
			boss_spawned.emit(ba)
			if ba.boss:
				_add_boss_aura_light(ba)
	# portal / extras
	pass


func _add_boss_aura_light(a: Actor) -> void:
	var col := Color(1.0, 0.35, 0.2)
	var light := FX3D.add_light(a, col, 2.2, 9.0, Vector3(0, 1.8, 0), 0.2)
	if a.id in ["andariel", "ha"]:
		light.light_color = Color(0.5, 1.0, 0.4)
	elif a.id in ["duriel", "mephisto"]:
		light.light_color = Color(0.5, 0.75, 1.0)
	elif a.id in ["baal"]:
		light.light_color = Color(0.7, 0.55, 1.0)
	light.light_energy = 2.4


func _spawn_monster(type_id: String, tile: Vector2i) -> Actor:
	var td: Dictionary = MonstersDB.TYPES.get(type_id, {})
	if td.is_empty():
		return null
	var a := Actor.new()
	a.team = 2
	a.id = type_id
	a.type_def = td
	a.display_name = str(td.get("name", type_id))
	var tint := Color.WHITE
	if td.has("tint"):
		var tt = td["tint"]
		if tt is Array and tt.size() >= 3:
			tint = Color(float(tt[0]), float(tt[1]), float(tt[2]))
	a.tint = tint
	a.sprite_name = str(td.get("sprite", "zombie"))
	var sc: float = float(td.get("scale", 1.0))
	a.model = CharBuilder.build(a.sprite_name, tint, sc)
	a.add_child(a.model)
	a.body_scale = sc
	a.height = maxf(1.3, a.model.scale.y * 1.85)
	a.level = int(area.level) + diff * 35
	a.boss = bool(td.get("boss", false))
	a.unique = a.boss
	a.abilities = td.get("abilities", [])
	# stats
	var lvl: int = a.level
	var lvl_mult: float = 1.0 + 0.22 * float(lvl - 1)
	var dhp: Array = [1.0, 1.5, 2.3]
	var ddmg: Array = [1.0, 1.38, 1.85]
	var dxp: Array = [1.0, 1.6, 2.2]
	var early_hp: float = 1.0
	var early_dmg: float = 1.0
	if diff == 0 and not a.boss:
		if lvl <= 3:
			early_hp = 0.85
			early_dmg = 0.7
		elif lvl <= 6:
			early_hp = 0.92
			early_dmg = 0.82
		elif lvl <= 10:
			early_dmg = 0.92
	if a.boss:
		a.max_hp = float(td.hp) * (1.0 if diff == 0 else (2.4 if diff == 1 else 5.0))
		a.dmg = [float(td.dmg[0]) * ddmg[diff], float(td.dmg[1]) * ddmg[diff]]
		if diff == 0 and int(area.level) <= 8:
			a.max_hp *= 0.8
			a.dmg = [a.dmg[0] * 0.85, a.dmg[1] * 0.85]
		a.xp_value = int(float(td.xp) * dxp[diff])
	else:
		a.max_hp = float(td.hp) * lvl_mult * dhp[diff] * early_hp
		a.dmg = [float(td.dmg[0]) * (1.0 + 0.115 * (lvl - 1)) * ddmg[diff] * early_dmg, float(td.dmg[1]) * (1.0 + 0.115 * (lvl - 1)) * ddmg[diff] * early_dmg]
		a.xp_value = int(float(td.xp) * (1.0 + 0.24 * (lvl - 1)) * 4.0 * dxp[diff])
	a.hp = a.max_hp
	a.defense = float(td.def) * (1.0 + 0.085 * (lvl - 1)) if not a.boss else float(td.def)
	a.ar = float(td.ar) * (1.0 + 0.11 * (lvl - 1)) if not a.boss else float(td.ar)
	a.base_speed = float(td.get("speed", 100)) / 40.0 * (1.0 + 0.002 * (lvl - 1))
	a.speed = a.base_speed
	a.attack_cd_base = float(td.get("cd", 1.1))
	a.is_ranged = str(td.get("kind", "melee")) in ["ranged", "caster"]
	a.proj_fx = str(td.get("proj", "arrow"))
	a.proj_speed = float(td.get("proj_speed", 520)) / 17.0
	a.aggro_range = float(td.get("aggro", 320)) / 34.0
	if diff == 0 and lvl <= 6:
		a.aggro_range *= 0.8
	a.attack_range = 1.9 if not a.is_ranged else clampf(float(td.get("range", 360)) / 40.0, 7.0, 11.0)
	a.radius = 0.42 * sc + (0.15 if a.boss else 0.0)
	a.follow_dist = 0.0
	a.position = tile_center(tile.x, tile.y)
	a.home = a.position
	a.rotation.y = rng.randf_range(0.0, TAU)
	a.yaw_target = a.rotation.y
	# smarter obstacle clearance: if prop blocked tile, nudge
	if map.blocked[tile.y * map.w + tile.x] == 1:
		var alt := _nearest_free_tile(tile, 3)
		a.position = tile_center(alt.x, alt.y)
		a.home = a.position
	a.special_t = rng.randf_range(1.5, 4.0)
	actors_root.add_child(a)
	a.setup_bars()
	if a.boss or a.model.kind == "spider" or a.model.kind == "worm":
		a.name_label.position.y = a.height * 0.85 + 0.4
	actors.append(a)
	return a


func _make_champion(a: Actor) -> void:
	a.champion = true
	a.unique = true
	var keys := MonstersDB.AFFIXES.keys()
	var aff: String = str(keys[rng.randi_range(0, keys.size() - 1)])
	a.affixes = [aff]
	_apply_affix(a, aff)
	a.display_name = str(MonstersDB.CHAMPION_PREFIX[rng.randi_range(0, MonstersDB.CHAMPION_PREFIX.size() - 1)]) + " " + a.display_name
	a.max_hp *= 2.6
	a.hp = a.max_hp
	a.xp_value = int(a.xp_value * 2.2)
	a.model.scale *= 1.08
	if a.name_label:
		a.name_label.text = a.display_name
		a.name_label.modulate = Color(1.0, 0.82, 0.35)
		a.name_label.position.y = a.height + 0.55


func _make_unique(a: Actor, _type_id: String) -> void:
	a.unique = true
	a.display_name = str(MonstersDB.UNIQUE_NAMES[rng.randi_range(0, MonstersDB.UNIQUE_NAMES.size() - 1)])
	a.unique_title = str(MonstersDB.UNIQUE_TITLES[rng.randi_range(0, MonstersDB.UNIQUE_TITLES.size() - 1)])
	var n_aff := rng.randi_range(1, 2)
	var keys := MonstersDB.AFFIXES.keys()
	for _k in n_aff:
		var aff: String = str(keys[rng.randi_range(0, keys.size() - 1)])
		if aff in a.affixes:
			continue
		a.affixes.append(aff)
		_apply_affix(a, aff)
	a.max_hp *= 4.2
	a.hp = a.max_hp
	a.xp_value = int(a.xp_value * 3.5)
	a.attack_cd_base *= 0.9
	a.model.scale *= 1.15
	a.radius *= 1.12
	a.height *= 1.12
	if a.name_label:
		a.name_label.text = a.display_name
		a.name_label.modulate = Color(1.0, 0.72, 0.3)
		a.name_label.position.y = a.height + 0.58
	a.aggro_range = maxf(a.aggro_range, 8.5)
	var light := FX3D.add_light(a, Color(1.0, 0.5, 0.25), 1.2, 6.0, Vector3(0, 1.6, 0), 0.2)
	light.set_meta("affix_light", true)


func _apply_affix(a: Actor, aff: String) -> void:
	var d: Dictionary = MonstersDB.AFFIXES.get(aff, {})
	if d.has("hp"):
		_affix_mul_hp(a, float(d["hp"]))
	if d.has("dmg"):
		a.dmg = [a.dmg[0] * float(d["dmg"]), a.dmg[1] * float(d["dmg"])]
	if d.has("speed"):
		a.base_speed *= float(d["speed"])
		a.speed = a.base_speed
	if d.has("cd"):
		a.attack_cd_base *= float(d["cd"])
	if d.has("def"):
		a.defense *= float(d["def"])


func _affix_mul_hp(a: Actor, m: float) -> void:
	a.max_hp *= m
	a.hp = a.max_hp


func _make_ally(kind: String, pos: Vector3, lvl: int) -> Actor:
	var a := Actor.new()
	a.team = 1
	a.ally_kind = kind
	a.id = kind
	var spec_name := "skeleton"
	var tint := Color.WHITE
	var sc := 1.0
	match kind:
		"merc":
			spec_name = "rogue_archer"; tint = Color(1.05, 1.0, 0.95); a.display_name = "罗格弓箭手"
		"skeleton":
			spec_name = "skeleton"; tint = Color(0.9, 0.95, 1.05); a.display_name = "骷髅战士"
		"revive":
			spec_name = "skeleton"; tint = Color(0.6, 1.0, 0.8); a.display_name = "亡灵战士"
		"golem":
			spec_name = "brute"; tint = Color(0.82, 0.78, 0.7); sc = 0.8; a.display_name = "黏土石魔"
		"valkyrie":
			spec_name = "hero_amazon"; tint = Color(0.8, 0.88, 1.15); a.display_name = "女武神"
	a.sprite_name = spec_name
	a.model = CharBuilder.build(spec_name, tint, sc)
	a.add_child(a.model)
	a.height = maxf(1.3, a.model.scale.y * 1.85)
	a.radius = 0.42
	a.level = max(1, lvl)
	a.follow_dist = 2.8
	a.attack_range = 1.9
	a.is_ranged = false
	if kind == "merc":
		a.is_ranged = true; a.attack_range = 9.0; a.follow_dist = 3.2
	a.max_hp = 40.0; a.hp = 40.0; a.dmg = [3.0, 7.0]; a.ar = 40.0; a.defense = 10.0
	a.attack_cd_base = 1.2; a.base_speed = 4.2; a.speed = a.base_speed
	a.aggro_range = 0.0
	a.position = pos
	a.rotation.y = hero.rotation.y if hero else 0.0
	a.yaw_target = a.rotation.y
	a.ally_expire = 60.0
	actors_root.add_child(a)
	a.setup_bars()
	a.name_label.text = a.display_name
	a.name_label.modulate = Color(0.55, 0.75, 1.0)
	a.name_label.position.y = a.height + 0.5
	a.bar_t = 0.0
	actors.append(a)
	return a


func _spawn_mercenary() -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("alive", true)) or not bool(merc.get("hired", true)):
		return
	if int(Game.character.get("unlocks", {}).get("merc", 0)) == 0 and not bool(merc.get("hired", false)):
		return
	var mtype: String = str(merc.get("type", "rogue_fire"))
	if not MercsDB.TYPES.has(mtype):
		mtype = "rogue_fire"
		merc["type"] = mtype
	var lvl: int = int(merc.get("level", Game.character["level"]))
	var actor := _make_ally("merc", Vector3.ZERO, lvl)
	if actor == null:
		return
	actor.set_meta("merc_type", mtype)
	actor.display_name = str(merc.get("name", "佣兵"))
	actor.position = hero.position + Vector3(1.4, 0, 1.2)
	_apply_merc_stats(actor, merc)
	var saved_hp: float = float(merc.get("hp", 0.0))
	actor.hp = clampf(saved_hp, 0.0, actor.max_hp)
	if actor.hp <= 0.0:
		actor.hp = actor.max_hp
	if actor.name_label:
		actor.name_label.text = actor.display_name
		actor.name_label.font_size = 44
		actor.name_label.pixel_size = 0.0042
		actor.name_label.outline_size = 14
		actor.name_label.position.y = actor.height + 0.5
	actor.ally_expire = 0.0
	actor.xp_value = 0
	actor.bar_t = 0.0


func _apply_merc_stats(actor: Actor, merc: Dictionary) -> void:
	var mtype: String = str(merc.get("type", "rogue_fire"))
	var md: Dictionary = MercsDB.TYPES.get(mtype, {})
	if md.is_empty():
		return
	var lvl: int = maxi(1, int(merc.get("level", 1)))
	var style: String = str(md.get("style", "melee"))
	var mods: Dictionary = {}
	var weapon: Dictionary = {}
	var equip = merc.get("equip", {})
	if equip is Dictionary:
		for sl in ["helm", "armor", "weapon"]:
			var ei = equip.get(sl, null)
			if ei is Dictionary:
				var em := ItemGen.item_mods(ei)
				for k in em:
					mods[k] = float(mods.get(k, 0.0)) + float(em[k])
				if sl == "weapon":
					weapon = ei
	var hp_arr: Array = md.get("hp", [110.0, 20.0])
	actor.max_hp = float(hp_arr[0]) + float(hp_arr[1]) * lvl + float(mods.get("life", 0.0))
	var dmg_arr: Array = md.get("dmg", [7.0, 15.0, 1.6, 2.2])
	var dmin: float = float(dmg_arr[0]) + float(dmg_arr[2]) * lvl
	var dmax: float = float(dmg_arr[1]) + float(dmg_arr[3]) * lvl
	if not weapon.is_empty():
		var wm := ItemGen.item_mods(weapon)
		var wd := ItemGen.weapon_damage(weapon, 0.0, 0.0, wm)
		dmin += float(wd[0]) * 1.4
		dmax += float(wd[1]) * 1.4
	dmin += float(mods.get("dmg_min", 0.0))
	dmax += float(mods.get("dmg_max", 0.0))
	var ed_mult: float = 1.0 + float(mods.get("ed", 0.0)) / 100.0
	actor.dmg = [dmin * ed_mult, dmax * ed_mult]
	var ar_arr: Array = md.get("ar", [50.0, 18.0])
	actor.ar = (float(ar_arr[0]) + float(ar_arr[1]) * lvl + float(mods.get("ar", 0.0))) * (1.0 + float(mods.get("ar_pct", 0.0)) / 100.0)
	var def_arr: Array = md.get("def", [20.0, 6.0])
	actor.defense = (float(def_arr[0]) + float(def_arr[1]) * lvl + float(mods.get("def", 0.0))) * (1.0 + float(mods.get("def_pct", 0.0)) / 100.0)
	actor.is_ranged = style in ["bow", "caster"]
	actor.proj_fx = str(md.get("proj", "arrow"))
	actor.proj_speed = 560.0 / 17.0 if style == "bow" else 460.0 / 17.0
	actor.attack_range = float(md.get("range", 1.9))
	actor.follow_dist = float(md.get("follow", 2.8))
	actor.base_speed = float(md.get("speed", 4.2))
	actor.speed = actor.base_speed
	actor.attack_cd_base = float(md.get("cd", 1.2))
	var ias: float = float(mods.get("ias", 0.0))
	if ias > 0.0:
		actor.attack_cd_base *= 1.0 - clampf(ias / 250.0, 0.0, 0.35)
	actor.attack_cd_base = maxf(0.45, actor.attack_cd_base)
	actor.aggro_range = 0.0
	actor.ally_expire = 0.0
	# visual by mercenary type
	var spec_name: String = str(md.get("sprite", "rogue_archer"))
	var tint := Color.WHITE
	if md.has("tint"):
		var tt = md["tint"]
		if tt is Array and tt.size() >= 3:
			tint = Color(float(tt[0]), float(tt[1]), float(tt[2]))
	if actor.model != null and is_instance_valid(actor.model):
		actor.model.queue_free()
	actor.sprite_name = spec_name
	actor.model = CharBuilder.build(spec_name, tint, 1.0)
	actor.add_child(actor.model)
	actor.height = maxf(1.3, actor.model.scale.y * 1.85)
	actor.set_meta("merc_style", style)
	actor.set_meta("merc_aura", str(md.get("aura", "")))
	var aura: String = str(md.get("aura", ""))
	if aura != "":
		var acol := Color(1.0, 0.8, 0.4)
		if aura == "blessed_aim":
			acol = Color(1.0, 0.95, 0.55)
		elif aura == "defiance":
			acol = Color(0.75, 0.85, 1.0)
		elif aura == "holy_freeze":
			acol = Color(0.5, 0.8, 1.0)
		FX3D.add_light(actor, acol, 0.9, 4.5, Vector3(0, 1.4, 0), 0.25)


func _remove_merc_actors() -> void:
	for a in actors.duplicate():
		if a != null and is_instance_valid(a) and a.ally_kind == "merc":
			actors.erase(a)
			a.queue_free()


func _respawn_mercenary(keep_hp: bool = true) -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary):
		_remove_merc_actors()
		return
	if keep_hp:
		for a in actors:
			if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
				merc["hp"] = a.hp
				break
	_remove_merc_actors()
	_spawn_mercenary()


func _is_merc_heal_potion(it: Dictionary) -> bool:
	var b: Dictionary = ItemGen.base_of(it)
	if str(b.get("kind", "")) != "potion":
		return false
	return str(b.get("effect", "")) in ["heal", "rejuv", "full_rejuv"]


func _find_merc_heal_potion() -> Dictionary:
	for i in 4:
		var b = Game.character["belt"][i]
		if b is Dictionary and _is_merc_heal_potion(b):
			return b
	for it in Game.character["inv"]:
		if it is Dictionary and _is_merc_heal_potion(it):
			return it
	return {}


func _update_merc_potions(delta: float) -> void:
	if _merc_potion_t > 0.0:
		_merc_potion_t -= delta
		return
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)) or not bool(merc.get("alive", true)):
		return
	var mactor: Actor = null
	for a in actors:
		if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
			mactor = a
			break
	if mactor == null or mactor.hp >= mactor.max_hp * 0.35:
		return
	var pot: Dictionary = _find_merc_heal_potion()
	if pot.is_empty():
		return
	var b2: Dictionary = ItemGen.base_of(pot)
	var eff: String = str(b2.get("effect", ""))
	var amount: float = float(b2.get("amount", 0.0))
	var healed := 0.0
	match eff:
		"heal":
			healed = minf(amount, mactor.max_hp - mactor.hp)
			mactor.hp += healed
		"rejuv":
			healed = minf(mactor.max_hp * amount / 100.0, mactor.max_hp - mactor.hp)
			mactor.hp += healed
		"full_rejuv":
			healed = mactor.max_hp - mactor.hp
			mactor.hp = mactor.max_hp
	var belt_slot := -1
	for i in 4:
		if Game.character["belt"][i] == pot:
			Game.character["belt"][i] = null
			belt_slot = i
			break
	if belt_slot < 0:
		Game.character["inv"].erase(pot)
	else:
		for it in Game.character["inv"]:
			if it is Dictionary and it.get("base", "") == pot.get("base", ""):
				Game.character["inv"].erase(it)
				Game.character["belt"][belt_slot] = it
				break
	_merc_potion_t = 2.0
	mactor.flash_bars()
	Audio.sfx("swallow" if eff == "heal" else "potion", 0.05, -8.0)
	FX3D.burst(fx_root, mactor.position + Vector3(0, mactor.height * 0.6, 0), Color(0.9, 0.35, 0.35), 8, 2.0, 0.5, 0.2, "p_glow_green.png", Vector3(0, 1.0, 0), true)
	message.emit("佣兵喝下了%s，恢复 %d 生命" % [ItemGen.display_name(pot), int(round(healed))])
	MercMemory.on_merc_potion(ItemGen.display_name(pot), int(round(healed)), int(round(mactor.hp / maxf(1.0, mactor.max_hp) * 100.0)))
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


func _update_mercenary_aura(delta: float) -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("alive", true)) or not bool(merc.get("hired", true)):
		return
	var md: Dictionary = MercsDB.TYPES.get(str(merc.get("type", "")), {})
	if str(md.get("aura", "")) != "holy_freeze":
		_merc_aura_t = 0.0
		return
	var merc_actor: Actor = null
	for a in actors:
		if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
			merc_actor = a
			break
	if merc_actor == null:
		return
	_merc_aura_t -= delta
	if _merc_aura_t > 0.0:
		return
	_merc_aura_t = 1.0
	var lvl: int = maxi(1, int(merc.get("level", 1)))
	var slow: float = minf(60.0, 25.0 + float(lvl))
	var radius_m: float = 4.5
	var dmg := {"cold": [4.0 + lvl * 1.2, 8.0 + lvl * 2.0]}
	for a in actors:
		if a.team == 2 and not a.is_dead and Vector2(a.position.x - merc_actor.position.x, a.position.z - merc_actor.position.z).length() <= radius_m + a.radius:
			_apply_damage(merc_actor, a, dmg, {"attack": false, "auto_hit": true, "chill": slow, "chill_dur": 1.6})
	_fx_aura_visual(merc_actor.position, radius_m, Color(0.5, 0.8, 1.0))


var _merc_aura_t: float = 0.0


# ===========================================================================
# main loop
# ===========================================================================
func _process(delta: float) -> void:
	game_time += delta
	delta = minf(delta, 0.05)
	if hero == null or area.is_empty():
		return
	# delayed calls
	if not delay_queue.is_empty():
		var keep: Array = []
		for d in delay_queue:
			d["t"] = float(d.t) - delta
			if float(d.t) <= 0.0:
				(d.cb as Callable).call()
			else:
				keep.append(d)
		delay_queue = keep
	# camera
	var target_pos: Vector3 = hero.position + Vector3(0, 1.0, 0)
	cam_pivot.position = cam_pivot.position.lerp(target_pos, 1.0 - exp(-7.0 * delta))
	if weather_fx != null and is_instance_valid(weather_fx):
		weather_fx.position = hero.position + Vector3(0, 7.0, 0)
	if shake_t > 0.0:
		shake_t -= delta
		camera.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake_amp * (shake_t / maxf(0.001, shake_t + delta)) + Vector3(0, 0, 19.5)
	else:
		camera.position = Vector3(0, 0, cam_dist)
	if damage_flash > 0.0:
		damage_flash = maxf(0.0, damage_flash - delta * 2.4)
		post_mat.set_shader_parameter("damage_flash", damage_flash)
	hero_light.position = hero.position + Vector3(0, 1.9, 0)
	_hero_update(delta)
	_update_actors(delta)
	_update_projectiles(delta)
	_update_ground_fx(delta)
	_update_world_items(delta)
	_update_bars(delta)
	# hold buttons
	hold_repath_t -= delta
	if mouse_left and hold_repath_t <= 0.0:
		hold_repath_t = 0.18
		if hero.target == null:
			_hero_move_towards(_mouse_world(mouse_pos), true)
	if mouse_right and hold_repath_t <= 0.0:
		hold_repath_t = 0.2
		use_skill_key("right", _mouse_world(mouse_pos))
	Game.character["stats"]["playtime"] = float(Game.character["stats"].get("playtime", 0.0)) + delta


func _hero_update(delta: float) -> void:
	var c: Dictionary = Game.character
	var d: Dictionary = c["derived"]
	hero.level = int(c["level"])
	hero.max_hp = float(d["life"]); hero.max_mana = float(d["mana"])
	hero.attack_cd_base = float(d["attack_cd"])
	# regen
	hero.hp = minf(hero.max_hp, hero.hp + float(d["life_regen"]) * delta)
	hero.mana = minf(hero.max_mana, hero.mana + float(d["mana_regen"]) * delta)
	c["stamina"] = float(d["stamina"])
	c["life"] = hero.hp; c["mana"] = hero.mana
	# cooldowns
	if hero.attack_cd > 0.0:
		hero.attack_cd -= delta
	for k in hero.skill_cds.keys():
		hero.skill_cds[k] = float(hero.skill_cds[k]) - delta
		if float(hero.skill_cds[k]) <= 0.0:
			hero.skill_cds.erase(k)
	# statuses (poison, chill, etc.)
	_update_statuses(hero, delta)
	# buffs timing
	var expired: Array = []
	for src in hero.buffs.keys():
		hero.buffs[src]["t"] = float(hero.buffs[src]["t"]) - delta
		if float(hero.buffs[src]["t"]) <= 0.0:
			expired.append(src)
	for src in expired:
		hero.buffs.erase(src)
		Game.clear_runtime_mods("buff:" + src)
	# aura pulse / persistence
	_update_hero_aura(delta)
	_update_mercenary_aura(delta)
	_update_merc_potions(delta)
	_update_bone_armor_fx(delta)
	# silent near-death memory (throttled; never triggers a reply)
	if _mem_lowhp_t > 0.0:
		_mem_lowhp_t -= delta
	if _mem_lowhp_t <= 0.0 and not hero.is_dead and hero.max_hp > 0.0 and hero.hp > 0.0 and hero.hp / hero.max_hp < 0.2:
		_mem_lowhp_t = 45.0
		MercMemory.on_player_low_hp(hero.hp / hero.max_hp)
	# movement along path
	if not hero.is_dead:
		_follow_path(hero, delta)
		# interact resolution
		if not hero.interact_pending.is_empty() and hero.path.is_empty():
			_try_resolve_interact()
		# auto attack target
		if hero.target != null:
			_hero_combat_tick(delta)
	# whirlwind state
	if hero.spin_t > 0.0:
		_hero_whirlwind_tick(delta)
	if hero.charge_t > 0.0:
		_hero_charge_tick(delta)
	# spin / leap timers for enemies handled in _update_actors


func _hero_combat_tick(delta: float) -> void:
	if hero.target != null and not is_instance_valid(hero.target):
		hero.target = null
	var t: Actor = hero.target
	if t == null or t.is_dead or not actors.has(t):
		hero.target = null
		return
	var dist: float = hero.dist_to(t.position)
	var reach: float = 1.95 if not bool(Game.character["derived"].get("ranged", false)) else 1.7
	if dist > reach + 0.6:
		# keep chasing while target still valid
		hero.repath_t -= delta
		if hero.repath_t <= 0.0 or hero.path.is_empty():
			hero.repath_t = 0.35
			_hero_move_towards(t.position, true)
		return
	# in range
	if hero.path.size() > 1:
		hero.path = []
	hero.face_point(t.position)
	if hero.attack_cd <= 0.0 and hero.can_act():
		var bind_left: String = str(Game.character["binds"].get("left", "attack"))
		if bind_left == "attack" or bind_left == "":
			hero_basic_attack(t)
		else:
			cast_hero_skill(bind_left, t.position, t)


func _follow_path(a: Actor, delta: float) -> void:
	if a.path.is_empty():
		if a.model:
			a.model.set_move(0.0)
		return
	if not a.can_act():
		if a.model:
			a.model.set_move(0.0)
		return
	var spd: float = a.speed * a.speed_multiplier()
	if a.spin_t > 0.0:
		spd *= 0.55
	if spd <= 0.01:
		if a.model:
			a.model.set_move(0.0)
		return
	var p: Vector3 = a.position
	var target: Vector3 = a.path[0]
	var dir := target - p
	dir.y = 0.0
	var dist := dir.length()
	var step := spd * delta
	if dist <= maxf(step, 0.12):
		p = Vector3(target.x, p.y, target.z)
		a.path.pop_front()
	else:
		dir /= dist
		p += dir * step
		a.yaw_target = atan2(dir.x, dir.z)
	# ground snapping
	p.y = TerrainBuilder.cell_height(map, clampi(int(p.x / CELL), 0, map.w - 1), clampi(int(p.z / CELL), 0, map.h - 1))
	a.position = p
	if a.model:
		a.model.set_move(1.0 if spd > 0.1 else 0.0)


func _move_actor_to(a: Actor, pos: Vector3, force_repath: bool = false) -> void:
	if not force_repath and a.has_move_target and a.move_goal.distance_to(pos) < 1.0:
		return
	a.move_goal = pos
	a.has_move_target = true
	a.path = find_path(a.position, pos)
	if a == hero:
		hero.interact_pending = {}


func _hero_move_to(pos: Vector3, fresh_click: bool = true) -> void:
	if hero.is_dead:
		return
	hero.target = null
	hero.interact_pending = {}
	_hero_move_towards(pos, fresh_click)


func _hero_move_towards(pos: Vector3, _fresh: bool) -> void:
	var free_pos := pos
	var t := world_to_tile(pos)
	if not _tile_free(t.x, t.y):
		t = _nearest_free_tile(t, 30)
		free_pos = tile_center(t.x, t.y)
	var path := find_path(hero.position, free_pos)
	if path.is_empty():
		return
	hero.path = path
	hero.has_move_target = true
	hero.move_goal = free_pos
	hero.interact_pending = {}
	# click marker
	var ring: Dictionary = Assets.fx_info("click_ring")
	if not ring.is_empty():
		pass
	_spawn_click_marker(free_pos)


func _spawn_click_marker(pos: Vector3) -> void:
	var ring_mesh := MeshKit.ring_mesh(0.35, 0.5, 24)
	var mat := MatLib.additive(Color(0.9, 0.85, 0.6, 0.8), 1.2)
	var mi := MeshInstance3D.new()
	mi.mesh = ring_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_root.add_child(mi)
	mi.position = pos + Vector3(0, 0.06, 0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(0.2, 1, 0.2), 0.35)
	tw.tween_property(mi, "transparency", 1.0, 0.35)
	tw.chain().tween_callback(mi.queue_free)


# ===========================================================================
# input
# ===========================================================================
func _unhandled_input(event: InputEvent) -> void:
	if hero == null:
		return
	if event is InputEventMouseMotion:
		mouse_pos = event.position
	elif event is InputEventMouseButton:
		mouse_pos = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_left = event.pressed
			if event.pressed:
				_on_left_click(event.position, event.shift_pressed)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			mouse_right = event.pressed
			if event.pressed:
				_on_right_click(event.position, event.shift_pressed)
	elif event is InputEventKey:
		if event.keycode == KEY_ALT:
			alt_down = event.pressed
			_update_item_labels()


func _mouse_world(screen_pos: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var plane_y: float = hero.position.y + 0.2 if hero else 0.2
	if absf(dir.y) < 0.0001:
		return origin + dir * 10.0
	var tt := (plane_y - origin.y) / dir.y
	return origin + dir * tt


func _actor_at(p: Vector3, teams: Array, max_extra: float = 0.55) -> Actor:
	var best: Actor = null
	var best_d := 1e9
	for a in actors:
		if a == null or a.is_dead:
			continue
		if not (a.team in teams):
			continue
		var d: float = a.dist_to(p)
		if d < a.radius + max_extra and d < best_d:
			best = a
			best_d = d
	return best


func _register_chest(node: Node3D, pos: Vector3) -> Dictionary:
	var lid = node.get_node_or_null("Lid")
	var lbl := _make_world_label("宝箱", Color(0.95, 0.82, 0.5), 1.05)
	lbl.position = Vector3(0, 1.28, 0)
	node.add_child(lbl)
	var ch := {"pos": pos, "node": node, "lid": lid, "label": lbl, "opened": false}
	chests.append(ch)
	return ch


func _open_chest(ch: Dictionary) -> void:
	if ch == null or bool(ch.get("opened", false)):
		return
	ch["opened"] = true
	var lid = ch.get("lid")
	if lid != null and is_instance_valid(lid):
		var tw := create_tween()
		tw.tween_property(lid, "rotation:x", -1.18, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var lbl = ch.get("label")
	if lbl != null and is_instance_valid(lbl):
		lbl.text = "空宝箱"
		lbl.modulate = Color(0.55, 0.52, 0.45, 0.8)
	var pos: Vector3 = ch["pos"]
	var lvl: int = int(area.level) + diff * 35
	var mf: float = float(Game.character["derived"].get("mf", 0.0))
	var gf: float = 1.0 + float(Game.character["derived"].get("gf", 0.0)) / 100.0
	Audio.sfx("chest", 0.05, -2.0)
	_fx_nova_visual(pos + Vector3(0, 0.45, 0), 1.4, Color(1.0, 0.82, 0.4), "holy")
	FX3D.burst(fx_root, pos + Vector3(0, 0.65, 0), Color(1.0, 0.86, 0.45), 34, 5.6, 0.85, 0.3, "p_spark.png", Vector3(0, 1.6, 0), true)
	# gold: 2-3 piles bursting out around the chest
	var gold_piles: int = rng.randi_range(2, 3)
	for gi in gold_piles:
		var g_ang: float = float(gi) / float(gold_piles) * TAU + rng.randf_range(-0.4, 0.4)
		var g_amt: int = int((rng.randi_range(14, 36) + lvl * rng.randi_range(2, 5)) * gf * 1.4)
		_drop_item_at({"gold": g_amt, "uid": -1}, pos + Vector3(cos(g_ang) * rng.randf_range(0.8, 1.7), 0, sin(g_ang) * rng.randf_range(0.8, 1.7) + 0.7))
	# gear: 3-5 pieces with a strong magic-find boost, plus a bonus high-MF roll
	var n_items: int = rng.randi_range(3, 5)
	for ni in n_items:
		var a2: float = float(ni) / float(n_items) * TAU + rng.randf_range(-0.5, 0.5)
		var rr2: float = rng.randf_range(0.7, 1.9)
		var it2 := ItemGen.make_random(lvl + rng.randi_range(-2, 3), [], rng, mf + 130.0)
		if not it2.is_empty():
			_drop_item_at(it2, pos + Vector3(cos(a2) * rr2, 0, sin(a2) * rr2 + 0.8))
	if rng.randf() < 0.55:
		var bonus_it := ItemGen.make_random(lvl + rng.randi_range(0, 3), [], rng, mf + 260.0)
		if not bonus_it.is_empty():
			_drop_item_at(bonus_it, pos + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(1.1, 2.0)))
	# consumables: 1-2 potions
	var n_pots: int = 1 + (1 if rng.randf() < 0.45 else 0)
	for _pi in n_pots:
		_drop_item_at(ItemGen.make_consumable("potion_heal" if lvl >= 8 else "potion_minor_heal"), pos + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(0.8, 1.8)))
	# socketables / charms: 1-2 rolls
	var n_extra: int = 1 + (1 if rng.randf() < 0.45 else 0)
	for _ei in n_extra:
		var r3: float = rng.randf()
		var epos2: Vector3 = pos + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(0.9, 2.0))
		if r3 < 0.32:
			var gtype: String = str(ItemsDB.GEM_TYPES[rng.randi_range(0, ItemsDB.GEM_TYPES.size() - 1)])
			_drop_item_at(ItemGen.make_gem(gtype, rng.randi_range(0, 2)), epos2)
		elif r3 < 0.58:
			var ridx: int = clampi(int(float(lvl) / 4.0) + rng.randi_range(0, 3), 0, ItemsDB.RUNE_ORDER.size() - 1)
			_drop_item_at(ItemGen.make_rune(str(ItemsDB.RUNE_ORDER[ridx]).replace("rune_", "")), epos2)
		elif r3 < 0.78:
			_drop_item_at(ItemGen.make_jewel(lvl, rng), epos2)
		else:
			var cbase: String = "charm_small"
			var cr: float = rng.randf()
			if cr > 0.75:
				cbase = "charm_grand"
			elif cr > 0.4:
				cbase = "charm_large"
			var chm: Dictionary = ItemGen.make_charm(cbase, lvl, rng)
			if not chm.is_empty():
				_drop_item_at(chm, epos2)
	_message_throttled("打开了宝箱，宝藏散落一地！")


func _ground_item_at(p: Vector3) -> Dictionary:
	for it in world_items:
		if it["pos"].distance_to(p) < 1.7:
			return it
	return {}


func _ground_item_at_screen(screen_pos: Vector2, wp: Vector3) -> Dictionary:
	# prefer the item whose floating icon / label is under the cursor on screen,
	# so clicking a name/beam doesn't get mis-mapped to the ground behind it
	if camera != null:
		var best: Dictionary = {}
		var best_d := 1e9
		for it in world_items:
			if it == null:
				continue
			var ipos: Vector3 = it["pos"]
			for hh in [0.45, 1.1]:
				var wpos: Vector3 = ipos + Vector3(0, hh, 0)
				if camera.is_position_behind(wpos):
					continue
				var sp: Vector2 = camera.unproject_position(wpos)
				var d: float = sp.distance_to(screen_pos)
				if d < 86.0 and d < best_d:
					best_d = d
					best = it
		if not best.is_empty():
			return best
	return _ground_item_at(wp)


func _object_at(p: Vector3) -> Dictionary:
	# exits
	for e in exits:
		if Vector2(e["pos"].x - p.x, e["pos"].z - p.z).length() < 2.2:
			return {"kind": "exit", "ref": e, "pos": e["pos"]}
	for ch in chests:
		if ch != null and is_instance_valid(ch.get("node")) and Vector2(ch["pos"].x - p.x, ch["pos"].z - p.z).length() < 1.8:
			return {"kind": "chest", "ref": ch, "pos": ch["pos"]}
	if not waypoint_obj.is_empty() and Vector2(waypoint_obj["pos"].x - p.x, waypoint_obj["pos"].z - p.z).length() < 2.4:
		return {"kind": "waypoint", "pos": waypoint_obj["pos"]}
	if not stash_obj.is_empty() and Vector2(stash_obj["pos"].x - p.x, stash_obj["pos"].z - p.z).length() < 2.0:
		return {"kind": "stash", "pos": stash_obj["pos"]}
	return {}


func _on_left_click(pos: Vector2, shift: bool) -> void:
	if hero.is_dead:
		return
	var wp := _mouse_world(pos)
	var enemy := _actor_at(wp, [2])
	if enemy != null:
		hero.target = enemy
		hero.interact_pending = {}
		if shift:
			hero.path.clear()
		else:
			_hero_move_towards(enemy.position, true)
		return
	var npc := _actor_at(wp, [3], 0.7)
	if npc != null:
		_start_interact({"kind": "npc", "target": npc}, npc.position, 2.2)
		return
	var it := _ground_item_at_screen(pos, wp)
	if not it.is_empty():
		_ensure_entry_reachable(it)
		_start_interact({"kind": "item", "entry": it}, it["pos"], 1.1)
		return
	var obj := _object_at(wp)
	if not obj.is_empty():
		_start_interact(obj, obj["pos"], 1.8)
		return
	_hero_move_to(wp)


func _start_interact(action: Dictionary, target_pos: Vector3, stop_dist: float) -> void:
	hero.target = null
	hero.interact_pending = action
	hero.interact_pending["dist"] = stop_dist
	hero.interact_pending["goal"] = target_pos
	var dirv := hero.position - target_pos
	dirv.y = 0.0
	if dirv.length() < stop_dist + 0.2:
		hero.path.clear()
		_try_resolve_interact()
		return
	var stop_pos := target_pos + dirv.normalized() * (stop_dist - 0.2)
	var t := world_to_tile(stop_pos)
	if not _tile_free(t.x, t.y):
		t = _nearest_free_tile(t, 10)
		stop_pos = tile_center(t.x, t.y)
	hero.path = find_path(hero.position, stop_pos)
	hero.has_move_target = true
	hero.move_goal = stop_pos


func _try_resolve_interact() -> void:
	var ip: Dictionary = hero.interact_pending
	if ip.is_empty():
		return
	var goal: Vector3 = ip.get("goal", Vector3.ZERO)
	if hero.dist_to(goal) > float(ip.get("dist", 2.0)) + 1.6:
		return
	hero.interact_pending = {}
	hero.path.clear()
	hero.face_point(goal)
	match str(ip.get("kind", "")):
		"npc":
			npc_interact.emit(ip["target"])
		"item":
			_pickup_ground_item(ip["entry"])
		"chest":
			_open_chest(ip["ref"])
		"exit":
			_use_exit(ip["ref"])
		"waypoint":
			waypoint_requested.emit()
		"stash":
			stash_requested.emit()


func _on_right_click(pos: Vector2, shift: bool) -> void:
	if hero.is_dead:
		return
	var wp := _mouse_world(pos)
	var enemy := _actor_at(wp, [2])
	var skill_id: String = str(Game.character["binds"].get("right", "attack"))
	if skill_id == "" or skill_id == "attack":
		if enemy != null:
			hero.target = enemy
			if not shift:
				_hero_move_towards(enemy.position, true)
		else:
			_hero_move_to(wp)
		return
	if enemy != null and _skill_is_melee(skill_id):
		hero.target = enemy
		if not shift:
			_hero_move_towards(enemy.position, true)
		else:
			cast_hero_skill(skill_id, enemy.position, enemy)
		return
	var target: Actor = enemy if enemy != null else null
	cast_hero_skill(skill_id, wp, target)


func _skill_is_melee(skill_id: String) -> bool:
	var sk: Dictionary = SkillsDB.SKILLS.get(skill_id, {})
	return sk.get("type", "") in ["melee", "whirlwind", "charge"]


func _update_item_labels() -> void:
	for it in world_items:
		if it.has("label") and is_instance_valid(it["label"]):
			it["label"].visible = alt_down or alt_down == false and it.get("always_label", false)


func use_skill_key(bind_key: String, at_point: Vector3) -> void:
	if hero == null or hero.is_dead:
		return
	var sid: String = str(Game.character["binds"].get(bind_key, ""))
	if sid == "" or sid == "attack":
		return
	var wp := at_point
	var target := _actor_at(wp, [2], 0.9)
	if target == null:
		# nearest enemy near cursor within 4m for melee skills
		if _skill_is_melee(sid):
			var best: Actor = null; var bd := 4.0
			for a in actors:
				if a.team == 2 and not a.is_dead:
					var d: float = a.dist_to(wp)
					if d < bd:
						bd = d; best = a
			target = best
			if target != null:
				wp = target.position
	else:
		wp = target.position
	cast_hero_skill(sid, wp, target)


# ===========================================================================
# stats helpers
# ===========================================================================
func hero_weapon_dmg(mult: float = 1.0, ed_bonus: float = 0.0) -> Array:
	var d: Dictionary = Game.character["derived"]
	var wd: Array = d["weapon_dmg"]
	var m := mult * (1.0 + ed_bonus / 100.0)
	return [float(wd[0]) * m, float(wd[1]) * m]


func hero_mastery_bonus(element: String) -> float:
	var d: Dictionary = Game.character["derived"]
	if element == "fire":
		return float(d.get("fire_mastery", 0.0))
	if element == "lightning":
		return float(d.get("lightning_mastery", 0.0))
	return 0.0


func _sync_hero_fields() -> void:
	Game.character["life"] = hero.hp
	Game.character["mana"] = hero.mana


func _heal_hero(amount: float) -> void:
	if hero == null:
		return
	hero.hp = minf(hero.max_hp, hero.hp + amount)
	_sync_hero_fields()


func _hero_lose_mana(amount: float) -> void:
	if hero == null:
		return
	hero.mana = maxf(0.0, hero.mana - amount)
	_sync_hero_fields()


func _damage_flash(amount: float = 0.5) -> void:
	damage_flash = minf(1.0, damage_flash + amount)
	post_mat.set_shader_parameter("damage_flash", damage_flash)


func _shake(amp: float, time: float = 0.25) -> void:
	if not bool(Game.settings.get("screen_shake", true)):
		return
	shake_amp = maxf(shake_amp * (shake_t / maxf(0.01, shake_t + time)), amp)
	shake_t = time


func _schedule(delay: float, cb: Callable) -> void:
	delay_queue.append({"t": delay, "cb": cb})


func _chance_to_hit(ar: float, defense: float, alvl: int, dlvl: int) -> float:
	var r := 2.0 * float(alvl) / float(alvl + dlvl)
	r *= ar / maxf(1.0, ar + defense)
	return clampf(r, 0.05, 0.95)


func monster_resist(a: Actor, _element: String) -> float:
	var r := 0.0
	if a.affixes.has("magic_resistant"):
		r += 40.0
	if a.has_status("lowerres"):
		r -= float(a.statuses["lowerres"].get("pct", 0.0))
	return r


func _apply_status(dst: Actor, sname: String, t: float, pct: float = 0.0, extra: Dictionary = {}) -> void:
	if dst == null or dst.is_dead or t <= 0.0:
		return
	if dst.boss or dst.unique:
		if sname in ["freeze", "stun"]:
			t *= 0.25
		elif sname in ["chill", "slow", "decrepify"]:
			pct *= 0.5
	var cur: Dictionary = dst.statuses.get(sname, {})
	var keep_t: float = float(cur.get("t", 0.0))
	if t >= keep_t:
		var entry: Dictionary = {"t": t, "pct": maxf(pct, float(cur.get("pct", 0.0)) if t < keep_t else pct)}
		for k in extra:
			entry[k] = extra[k]
		dst.statuses[sname] = entry
		# show tint for chill/freeze
		if dst.model and sname in ["freeze", "chill"]:
			pass


func _update_statuses(a: Actor, delta: float) -> void:
	if a.statuses.is_empty():
		return
	var dead_keys: Array = []
	for sname in a.statuses.keys():
		var st: Dictionary = a.statuses[sname]
		st["t"] = float(st.get("t", 0.0)) - delta
		if sname == "poison":
			var dps: float = float(st.get("dps", 0.0))
			st["tick"] = float(st.get("tick", 0.0)) - delta
			if float(st["tick"]) <= 0.0:
				st["tick"] = 0.5
				_raw_damage(null, a, dps * 0.5, "poison", {})
		if float(st["t"]) <= 0.0:
			dead_keys.append(sname)
	for k in dead_keys:
		a.statuses.erase(k)


# ===========================================================================
# combat
# ===========================================================================
## dmg: {"phys": [min,max], "fire": [min,max], ...}
## opts: attack(bool), crit(chance), leech(bool), knockback, chill, chill_dur, freeze_dur, slow, slow_dur,
##       stun, poison_dur, silent, skill (bool), no_block, source, hit_text
func _apply_damage(src: Actor, dst: Actor, dmg: Dictionary, opts: Dictionary = {}) -> Dictionary:
	if dst == null or dst.is_dead or not is_instance_valid(dst):
		return {"total": 0.0, "hit": false}
	if src != null and src.is_dead:
		return {"total": 0.0, "hit": false}
	# --- hit check
	if bool(opts.get("attack", false)) and src != null and not bool(opts.get("auto_hit", false)):
		var eff_ar: float = src.ar * (1.0 + float(opts.get("ar_pct", 0.0)) / 100.0)
		var eff_def: float = dst.defense
		if dst.team == 2:
			if dst.has_status("sight"):
				eff_def *= 1.0 - clampf(float(dst.statuses["sight"].get("pct", 0.0)) / 100.0, 0.0, 0.9)
			if hero != null and hero.active_aura == "conviction":
				var cv := SkillsDB.raw_values("conviction", Game.skill_level("conviction"), Game.base_skill_levels())
				if dst.dist_to(hero.position) <= float(cv.get("radius", 400.0)) / 40.0 + 2.0:
					eff_def *= 1.0 - clampf(float(cv.get("enemy_def_pct", 0.0)) / 100.0, 0.0, 0.9)
		var chance := _chance_to_hit(eff_ar, eff_def, src.level, dst.level)
		if randf() > chance:
			_floating_text(dst, "未命中", Color(0.75, 0.75, 0.75), 0.8)
			Audio.sfx("swing2", 0.1, -10.0)
			return {"total": 0.0, "hit": false, "miss": true}
		# dodge (hero/ally passive)
		if dst.team == 0:
			var dd: Dictionary = Game.character["derived"]
			if randf() * 100.0 < float(dd.get("dodge", 0.0)):
				_floating_text(dst, "闪避", Color(0.8, 0.9, 1.0), 0.85)
				return {"total": 0.0, "hit": false, "miss": true}
		# block
		if dst.team == 0 and float(dst.get_meta("block_chance", 0.0)) <= 0.0:
			pass
		if dst.team == 0:
			if dst.model and Game.character["derived"].get("has_shield", false):
				var blk: float = float(Game.character["derived"].get("block", 0.0))
				if randf() * 100.0 < blk:
					_floating_text(dst, "格挡", Color(0.9, 0.9, 0.95), 0.8)
					Audio.sfx("hit_metal", 0.08, -8.0)
					return {"total": 0.0, "hit": false, "blocked": true}
	var is_hero_src: bool = src != null and src.team == 0
	# crit
	var crit := false
	var crit_chance: float = float(opts.get("crit", 0.0))
	if crit_chance > 0.0 and randf() * 100.0 < crit_chance:
		crit = true
	# curses / statuses on target
	var taken_mult := 1.0
	if dst.has_status("amp"):
		taken_mult += float(dst.statuses["amp"].get("pct", 0.0)) / 100.0
	if dst.has_status("decrepify"):
		taken_mult += float(dst.statuses["decrepify"].get("pct", 0.0)) / 100.0 * 0.5
	var src_mult := 1.0
	if src != null:
		if src.has_status("weaken"):
			src_mult *= 1.0 - clampf(float(src.statuses["weaken"].get("pct", 0.0)) / 100.0, 0.0, 0.9)
		if src.has_status("decrepify"):
			src_mult *= 1.0 - clampf(float(src.statuses["decrepify"].get("pct", 0.0)) / 100.0, 0.0, 0.9) * 0.5
	var total := 0.0
	var parts: Dictionary = {}
	var curse_res := 0.0
	if dst.team == 2:
		curse_res = monster_resist(dst, "")
	# aura conviction on hero
	if is_hero_src and hero.active_aura == "conviction":
		var _sk: Dictionary = SkillsDB.SKILLS.get("conviction", {})
		var lvl := Game.skill_level("conviction")
		var vals := SkillsDB.raw_values("conviction", lvl, Game.base_skill_levels())
		if dst.dist_to(hero.position) <= float(vals.get("radius", 0.0)) / 40.0 + 2.0:
			curse_res -= float(vals.get("res_reduce", 0.0))
	for el in dmg.keys():
		var rngv = dmg[el]
		if rngv == null:
			continue
		var v := 0.0
		if rngv is Array and rngv.size() >= 2:
			if float(rngv[1]) <= 0.0 and float(rngv[0]) <= 0.0:
				continue
			v = randf_range(float(rngv[0]), float(rngv[1]))
		else:
			v = float(rngv)
		if v <= 0.0:
			continue
		if crit:
			v *= 2.0
		# damage multipliers
		if el == "phys":
			if is_hero_src:
				var d: Dictionary = Game.character["derived"]
				v *= 1.0 + float(d.get("dmg_pct_ail", 0.0)) / 100.0
		elif is_hero_src:
			if el == "fire":
				v *= 1.0 + float(Game.character["derived"].get("fire_mastery", 0.0)) / 100.0
			elif el == "lightning":
				v *= 1.0 + float(Game.character["derived"].get("lightning_mastery", 0.0)) / 100.0
		# resist
		var res := 0.0
		if dst.team == 0:
			res = float(Game.character["derived"].get("res_" + el, 0.0)) if el in ["fire", "cold", "light", "poison"] else 0.0
			if el == "phys":
				res = 0.0
		elif dst.team == 2:
			res = (40.0 if dst.affixes.has("magic_resistant") and el != "phys" else 0.0) + curse_res if el != "phys" else curse_res * 0.5
			res = clampf(res, -100.0, 90.0)
		if el in ["fire", "cold", "light", "poison", "magic"]:
			v *= 1.0 - clampf(res, -100.0, 90.0) / 100.0
		v *= src_mult * taken_mult
		parts[el] = parts.get(el, 0.0) + v
		total += v
	# absorb (bone armor) for hero / ally
	if dst.team == 0:
		for srcb in dst.buffs.keys():
			var b: Dictionary = dst.buffs[srcb]
			if b.has("absorb") and float(b["absorb"]) > 0.0 and total > 0.0:
				var used: float = minf(float(b["absorb"]), total)
				b["absorb"] = float(b["absorb"]) - used
				total -= used
	# iron maiden / thorns reflect to melee attacker
	if bool(opts.get("attack", false)) and src != null and not src.is_dead and dst.has_status("iron"):
		var thorns: float = float(dst.statuses["iron"].get("pct", 0.0))
		if thorns > 0.0 and src.team == 0:
			var refl: float = total * thorns / 100.0
			if refl > 0.5:
				_raw_damage(dst, src, refl, "phys", {"no_attack": true})
	if dst.team == 0 and total > 0.0:
		# life tap for attacker when hero is target
		pass
	if total <= 0.0:
		# zero damage (e.g., all absorbed) still hit but no hp loss
		if bool(opts.get("attack", false)):
			_floating_text(dst, "0", Color(0.8, 0.8, 0.8), 0.8)
		return {"total": 0.0, "hit": true}
	# poison is applied as DoT
	var poison_dur: float = float(opts.get("poison_dur", 0.0))
	var poison_amt: float = float(parts.get("poison", 0.0))
	if poison_amt > 0.0 and poison_dur > 0.0:
		total -= poison_amt
		parts.erase("poison")
		_apply_status(dst, "poison", poison_dur, 0.0, {"dps": poison_amt / poison_dur, "tick": 0.5})
	# deal
	_raw_damage(src, dst, total, "phys", {"crit": crit, "opts": opts})
	# --- status applications
	if dst.is_dead:
		return {"total": total, "hit": true}
	if opts.has("chill") or parts.has("cold"):
		var cchill: float = float(opts.get("chill", 30.0 if parts.has("cold") else 0.0))
		var cdur: float = float(opts.get("chill_dur", 2.5))
		if cchill > 0.0 and cdur > 0.0:
			_apply_status(dst, "chill", cdur, cchill)
	if float(opts.get("freeze_dur", 0.0)) > 0.0:
		_apply_status(dst, "freeze", float(opts["freeze_dur"]), 100.0)
	if float(opts.get("slow_dur", 0.0)) > 0.0:
		_apply_status(dst, "slow", float(opts["slow_dur"]), float(opts.get("slow", 30.0)))
	if float(opts.get("stun_dur", 0.0)) > 0.0:
		_apply_status(dst, "stun", float(opts["stun_dur"]), 100.0)
	if float(opts.get("knockback", 0.0)) > 0.0 and src != null and not (dst.boss or dst.unique) and not dst.has_meta("dummy"):
		var kb := dst.position - src.position
		kb.y = 0.0
		if kb.length() > 0.01:
			var dest := dst.position + kb.normalized() * 1.4 * float(opts["knockback"])
			var dt := world_to_tile(dest)
			if _tile_free(dt.x, dt.y):
				dst.position = _snap_to_ground(dest)
	# --- leech & on-hit heals
	if src != null and not src.is_dead:
		var leech := 0.0
		if is_hero_src:
			var d2: Dictionary = Game.character["derived"]
			leech = float(d2.get("life_leech", 0.0)) + float(opts.get("life_leech", 0.0))
			if dst.has_status("lifetap"):
				leech += float(dst.statuses["lifetap"].get("pct", 0.0))
		elif dst.has_status("lifetap"):
			leech = float(dst.statuses["lifetap"].get("pct", 0.0))
		if leech > 0.0:
			var heal: float = total * leech / 100.0
			if src.team == 0:
				_heal_hero(heal)
			else:
				src.hp = minf(src.max_hp, src.hp + heal)
				src.flash_bars()
		if is_hero_src:
			var d3: Dictionary = Game.character["derived"]
			var ml: float = float(d3.get("mana_leech", 0.0))
			if ml > 0.0:
				hero.mana = minf(hero.max_mana, hero.mana + total * ml / 100.0)
				_sync_hero_fields()
	return {"total": total, "hit": true, "crit": crit, "parts": parts, "poisoned": poison_amt > 0.0 and poison_dur > 0.0}


func _raw_damage(src: Actor, dst: Actor, amount: float, element: String, opts: Dictionary = {}) -> void:
	if dst.is_dead or amount <= 0.0:
		return
	if dst.team == 0 and bool(Game.character.get("_god", false)):
		return
	dst.hp -= amount
	dst.flash_bars()
	dst.last_hit_by = src
	dst.last_hit_t = 0.0
	# visuals
	var pos: Vector3 = dst.position + Vector3(0, dst.height * 0.55, 0)
	if not bool(opts.get("silent", false)):
		var col := Color(1.0, 0.75, 0.55)
		var tex := "p_ember.png"
		if element == "poison":
			col = Color(0.5, 0.9, 0.3); tex = "p_glow_green.png"
		elif element == "cold":
			col = Color(0.6, 0.85, 1.0); tex = "p_snow.png"
		elif element == "lightning":
			col = Color(1.0, 0.95, 0.5); tex = "p_spark.png"
		elif element == "fire":
			col = Color(1.0, 0.55, 0.2)
		elif element == "magic":
			col = Color(0.8, 0.6, 1.0)
		FX3D.burst(fx_root, pos, col, 10 if amount > 1 else 5, 3.2, 0.45, 0.22, tex, Vector3(0, -7, 0), true)
		if bool(opts.get("crit", false)):
			_floating_text(dst, str(int(round(amount))) + "!", Color(1.0, 0.92, 0.4), 1.25, true)
		elif dst.team == 0:
			_floating_text(dst, str(int(round(amount))), Color(1.0, 0.35, 0.3), 0.9)
		elif dst.team != 3:
			_floating_text(dst, str(int(round(amount))), Color(1.0, 0.95, 0.85), 0.85 if amount < 30 else 1.0)
		if dst.team != 0:
			if dst.model:
				dst.model.hit_flash()
			else:
				model_flash_hero()
	if dst.team == 0:
		_sync_hero_fields()
		_damage_flash(minf(0.8, amount / maxf(1.0, dst.max_hp) * 1.5 + 0.15))
		Audio.sfx("hit2" if element == "phys" else "hit_fire", 0.1, -6.0)
		_shake(0.25, 0.2)
	elif dst.team == 2 or dst.team == 1:
		Audio.sfx("hit1" if element == "phys" else ("freeze" if element == "cold" else "hit_fire"), 0.12, -8.0)
	if dst.hp <= 0.0:
		if dst.has_meta("dummy"):
			dst.hp = dst.max_hp
			dst.flash_bars()
			_floating_text(dst, "木人重置", Color(0.92, 0.85, 0.6), 0.8)
			Audio.sfx("hit_metal", 0.1, -8.0)
		else:
			_kill_actor(dst, src)
	if dst.team == 2 and not dst.is_dead and src != null and is_instance_valid(src) and not src.is_dead and (src.team == 0 or src.team == 1):
		MonsterAI.on_attacked(self, dst, src)
	if src != null and src.team == 0:
		pass


func model_flash_hero() -> void:
	if hero and hero.model:
		hero.model.hit_flash()


func _floating_text(a: Actor, text: String, color: Color, size: float = 0.9, big: bool = false) -> void:
	if not bool(Game.settings.get("damage_numbers", true)):
		if text.is_valid_int() or text.begins_with("-"):
			return
	var pos: Vector3 = a.position + Vector3(0, a.height * 0.95, 0) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	FX3D.damage_text(fx_root, pos, text, color, size, big)


func _on_monster_damaged_visual(_a: Actor) -> void:
	pass


func _kill_actor(dst: Actor, killer: Actor) -> void:
	if dst.is_dead:
		return
	dst.is_dead = true
	dst.dead_t = 0.0
	dst.hp = 0.0
	dst.state = "dead"
	dst.path.clear()
	dst.target = null
	if dst.model:
		dst.model.die()
	if dst.team == 2:
		area_monsters_dead += 1
		kills_total += 1
		Game.character["stats"]["kills"] = int(Game.character["stats"].get("kills", 0)) + 1
		corpses.append(dst)
		# drop references to corpses that were already freed, then cap the list
		var keep_c: Array = []
		for cc in corpses:
			if cc != null and is_instance_valid(cc) and cc.is_dead:
				keep_c.append(cc)
		corpses = keep_c
		while corpses.size() > 24:
			var old_c = corpses.pop_front()
			if old_c != null and is_instance_valid(old_c) and old_c != hero:
				old_c.queue_free()
		if killer == null or killer.team == 0 or killer.team == 1:
			# xp (hero, summons and mercenaries all count)
			var xp_gain: int = int(dst.xp_value)
			if xp_gain > 0:
				Game.gain_xp(xp_gain)
				_floating_text(dst, "+%d 经验" % xp_gain, Color(0.75, 0.8, 1.0), 0.75)
			# leech from kills etc.
			# find potion passive
			var fp: float = float(Game.character["derived"].get("find_potion", 0.0))
			if fp > 0.0 and randf() * 100.0 < fp:
				_drop_item_at(ItemGen.make_consumable("potion_minor_heal" if randf() < 0.5 else "potion_minor_mana"), dst.position)
			if dst.unique or dst.boss or dst.champion:
				Game.character["stats"]["bosses"] = int(Game.character["stats"].get("bosses", 0)) + 1
			# silent text-eyes memory: kills/bosses enter the merc's memory, no LLM turn
			MercMemory.on_monster_killed(dst, killer)
		Audio.sfx("death1" if rng.randf() < 0.5 else "death2", 0.15, -8.0)
		if dst.model.kind == "humanoid" and dst.boss:
			Audio.sfx("boss_roar2", 0.05, -4.0)
		_roll_drops(dst)
		_on_monster_killed(dst)
		# death affix nova
		for aff in dst.affixes:
			var ad: Dictionary = MonstersDB.AFFIXES.get(aff, {})
			if ad.has("death_nova"):
				_death_nova(dst, str(ad["death_nova"]))
		if dst.boss or dst.unique:
			pass
	elif dst.team == 1:
		if dst.ally_kind == "merc":
			var merc = Game.character.get("mercenary")
			if merc is Dictionary:
				# record while she is still alive (MercMemory only records awake mercs)
				MercMemory.on_merc_downed(killer)
				merc["alive"] = false
				merc["hp"] = 0.0
			Game.recalc_stats()
			message.emit("佣兵倒下了！回到城镇找佣兵队长复活。")
		Audio.sfx("death2", 0.1, -8.0)
		actors.erase(dst)
		dst.queue_free()
	elif dst.team == 0:
		# hero death
		if hero.hp <= 0.0:
			_hero_death(killer)


func _hero_death(killer = null) -> void:
	hero.is_dead = true
	hero.model.die()
	MercMemory.on_player_died(killer)
	Game.character["stats"]["deaths"] = int(Game.character["stats"].get("deaths", 0)) + 1
	Audio.sfx("death2", 0.05, -2.0)
	_damage_flash(0.9)
	hero_died.emit()


func _death_nova(a: Actor, element: String) -> void:
	var fxs := {"fire": Color(1.0, 0.45, 0.15), "cold": Color(0.5, 0.8, 1.0), "lightning": Color(1.0, 0.95, 0.5)}
	var col: Color = fxs.get(element, Color(1, 0.6, 0.3))
	_fx_nova_visual(a.position, 3.2, col, element)
	_aoe_damage(a, a.position, 3.2, {element: [a.dmg[0] * 0.6, a.dmg[1] * 0.8]}, {"attack": false, "chill_dur": 2.0 if element == "cold" else 0.0})


func _aoe_damage(src: Actor, center: Vector3, radius_m: float, dmg: Dictionary, opts: Dictionary = {}, teams: Array = [2]) -> int:
	var hits := 0
	for a in actors:
		if a == null or a.is_dead or not is_instance_valid(a):
			continue
		if not (a.team in teams):
			continue
		if src != null and a == src:
			continue
		var d: float = Vector2(a.position.x - center.x, a.position.z - center.z).length()
		if d <= radius_m + a.radius * 0.6:
			_apply_damage(src, a, dmg, opts)
			hits += 1
	return hits


# ===========================================================================
# hero attacks & skills entry points
# ===========================================================================
func hero_basic_attack(target: Actor) -> bool:
	if hero.attack_cd > 0.0 or not hero.can_act() or hero.mana <= 0.0 and false:
		return false
	var d: Dictionary = Game.character["derived"]
	var style := "melee"
	var cd: float = float(d["attack_cd"])
	if bool(d.get("ranged", false)):
		style = "bow"
	hero.attack_cd = cd
	hero.face_point(target.position)
	hero.model.play_action("attack", minf(0.45, cd * 0.8), style)
	var _hit_pos: Vector3 = target.position + Vector3(0, target.height * 0.5, 0)
	if style == "bow":
		Audio.sfx("arrow", 0.08)
		_schedule(0.12, func():
			if not is_instance_valid(target) or target.is_dead:
				return
			var dmg := _hero_outgoing_damage(1.0, [])
			var fromv: Vector3 = hero.position + Vector3(0, hero.height * 0.62, 0) + hero.transform.basis.z * 0.4
			_spawn_projectile(hero, "arrow", fromv, target, dmg, {"attack": true, "crit": float(Game.character["derived"].get("crit", 5.0)), "target": target, "speed": 30.0})
		)
	else:
		Audio.sfx("swing%d" % rng.randi_range(1, 3), 0.1)
		_schedule(0.16, func():
			if not is_instance_valid(target) or target.is_dead:
				return
			if hero.dist_to(target.position) > 3.2:
				return
			var dmg := _hero_outgoing_damage(1.0, [])
			_apply_damage(hero, target, dmg, {"attack": true, "crit": float(Game.character["derived"].get("crit", 5.0))})
		)
	return true


func _hero_outgoing_damage(mult: float, extra_elem: Array, ed_bonus: float = 0.0, flat_min: float = 0.0, flat_max: float = 0.0) -> Dictionary:
	var d: Dictionary = Game.character["derived"]
	var wd := hero_weapon_dmg(mult, ed_bonus)
	var dmg := {"phys": [float(wd[0]) + flat_min, float(wd[1]) + flat_max]}
	var em: Dictionary = d.get("elem", {})
	for el in em:
		dmg[el] = [float(em[el][0]), float(em[el][1])]
	# aura elemental attack bonus
	if hero.active_aura != "":
		var sk: Dictionary = SkillsDB.SKILLS.get(hero.active_aura, {})
		if sk.get("type", "") == "aura" and sk["params"].has("attack_min"):
			var lvl := Game.skill_level(hero.active_aura)
			var vals := SkillsDB.raw_values(hero.active_aura, lvl, Game.base_skill_levels())
			var el2: String = str(vals.get("element", "fire"))
			var ex: Array = dmg.get(el2, [0.0, 0.0])
			dmg[el2] = [float(ex[0]) + float(vals["attack_min"]) * mult, float(ex[1]) + float(vals["attack_max"]) * mult]
	for add in extra_elem:
		var el3: String = str(add[0])
		var ex2: Array = dmg.get(el3, [0.0, 0.0])
		dmg[el3] = [float(ex2[0]) + float(add[1]), float(ex2[1]) + float(add[2])]
	return dmg


func cast_hero_skill(skill_id: String, at_point: Vector3, target_actor = null) -> bool:
	if hero == null or hero.is_dead:
		return false
	if skill_id == "attack" or skill_id == "":
		if target_actor != null and target_actor is Actor:
			hero_basic_attack(target_actor)
		return false
	var lvl := Game.skill_level(skill_id)
	if lvl <= 0:
		_message_throttled("你还没有学习这个技能")
		return false
	if not hero.can_act():
		return false
	if float(hero.skill_cds.get(skill_id, 0.0)) > 0.0:
		return false
	var sk: Dictionary = SkillsDB.SKILLS.get(skill_id, {})
	var vals := SkillsDB.raw_values(skill_id, lvl, Game.base_skill_levels())
	var mana_cost: float = float(vals.get("mana", 0.0))
	if sk["type"] == "passive":
		return false
	# auras: toggle, no mana cost
	if sk["type"] == "aura":
		_toggle_aura(skill_id)
		return true
	if hero.mana < mana_cost:
		_message_throttled("法力不足")
		Audio.sfx("ui_deny", 0.05, -10.0)
		return false
	# cooldown
	var d: Dictionary = Game.character["derived"]
	var cd := 0.55
	if sk["type"] in ["melee", "whirlwind", "charge", "leap"]:
		cd = float(d["attack_cd"])
	else:
		cd = float(d["cast_cd"]) * 1.15
	cd = maxf(cd, 0.25)
	hero.skill_cds[skill_id] = cd
	hero.mana -= mana_cost
	_sync_hero_fields()
	var style := "melee" if sk["type"] in ["melee", "whirlwind", "charge"] else ("bow" if sk["type"] == "projectile" and str(sk["params"].get("proj", "")).begins_with("arrow") and not String(skill_id).begins_with("magic") else "cast")
	if sk["type"] == "projectile" and str(sk["params"].get("proj", "")).begins_with("javelin") or skill_id in ["poison_javelin", "lightning_bolt"]:
		style = "melee"
	hero.face_point(at_point)
	var anim_dur := clampf(cd * 0.8, 0.3, 0.55)
	if sk["type"] in ["buff"]:
		hero.model.play_action("cast", anim_dur, "cast")
	elif sk["type"] == "nova":
		hero.model.play_action("attack", anim_dur, "cast")
	elif sk["type"] in ["curse", "fear", "summon", "teleport", "ground", "beam", "corpse_explode"]:
		hero.model.play_action("cast" if sk["type"] != "summon" else "attack", anim_dur, "cast")
	else:
		hero.model.play_action("attack", anim_dur, style)
	# execute after short windup
	var tgt_id: int = 0
	if target_actor != null and is_instance_valid(target_actor) and target_actor is Actor:
		tgt_id = target_actor.get_instance_id()
	_schedule_pending = {"t": 0.16, "cb": func(): _execute_hero_skill(skill_id, lvl, vals, at_point, _actor_by_id(tgt_id))}
	delay_queue.append(_schedule_pending)
	return true


var _schedule_pending: Dictionary = {}
var _last_msg_t := 0.0
var _last_msg := ""


func _message_throttled(text: String) -> void:
	if text == _last_msg and game_time - _last_msg_t < 1.5:
		return
	_last_msg = text
	_last_msg_t = game_time
	message.emit(text)


func _actor_by_id(iid: int) -> Actor:
	if iid == 0:
		return null
	var o = instance_from_id(iid)
	if o != null and is_instance_valid(o) and o is Actor:
		return o as Actor
	return null


func _execute_hero_skill(skill_id: String, lvl: int, vals: Dictionary, at_point: Vector3, target_actor) -> void:
	if hero == null or hero.is_dead:
		return
	var sk: Dictionary = SkillsDB.SKILLS.get(skill_id, {})
	if sk.is_empty():
		return
	SkillEngine.execute(self, hero, skill_id, lvl, vals, at_point, target_actor if target_actor is Actor else null)


func _toggle_aura(skill_id: String) -> void:
	if hero.active_aura == skill_id:
		hero.active_aura = ""
		Game.clear_runtime_mods("aura")
		message.emit("光环已关闭：" + str(SkillsDB.SKILLS[skill_id]["name"]))
		return
	hero.active_aura = skill_id
	hero.aura_tick = 0.0
	_refresh_aura_mods()
	message.emit("光环：" + str(SkillsDB.SKILLS[skill_id]["name"]))
	Audio.sfx("cast_holy", 0.05, -8.0)


func _refresh_aura_mods() -> void:
	if hero == null or hero.active_aura == "":
		Game.clear_runtime_mods("aura")
		return
	var sid := hero.active_aura
	var sk: Dictionary = SkillsDB.SKILLS.get(sid, {})
	if sk.is_empty() or sk["type"] != "aura":
		return
	var lvl := Game.skill_level(sid)
	var vals := SkillsDB.raw_values(sid, lvl, Game.base_skill_levels())
	var mods := {}
	for k in ["dmg_pct", "ar_pct", "def_pct", "res_fire", "res_cold", "res_light", "res_poison", "all_res", "ias", "block"]:
		if vals.has(k) and float(vals[k]) != 0.0:
			mods[k] = float(vals[k])
	if vals.has("dmg_pct") and sid == "might":
		pass
	Game.set_runtime_mods("aura", mods)


func _update_hero_aura(delta: float) -> void:
	if hero.active_aura == "":
		return
	var sid: String = hero.active_aura
	if Game.skill_level(sid) <= 0:
		hero.active_aura = ""
		Game.clear_runtime_mods("aura")
		return
	var _sk: Dictionary = SkillsDB.SKILLS.get(sid, {})
	var lvl := Game.skill_level(sid)
	var vals := SkillsDB.raw_values(sid, lvl, Game.base_skill_levels())
	hero.aura_targets_t -= delta
	if hero.aura_targets_t <= 0.0:
		hero.aura_targets_t = 0.5
		_refresh_aura_mods()
	hero.aura_tick -= delta
	if hero.aura_tick <= 0.0:
		hero.aura_tick = 1.0
		var radius_m: float = float(vals.get("radius", 400.0)) / 40.0
		if sid == "prayer":
			var heal: float = float(vals.get("heal", 0.0))
			_heal_hero(heal)
			for a in actors:
				if a.team == 1 and not a.is_dead and a.dist_to(hero.position) <= radius_m:
					a.hp = minf(a.max_hp, a.hp + heal)
					a.flash_bars()
		elif sid in ["holy_fire", "holy_shock", "holy_freeze"]:
			var el: String = str(vals.get("element", "fire"))
			var center: Vector3 = hero.position
			var dmg := {el: [float(vals.get("pulse_min", 0.0)), float(vals.get("pulse_max", 0.0))]}
			var opts := {"attack": false, "auto_hit": true}
			if el == "cold":
				opts["chill"] = float(vals.get("slow_pct", 30.0))
				opts["chill_dur"] = 1.6
			for a in actors:
				if a.team == 2 and not a.is_dead and Vector2(a.position.x - center.x, a.position.z - center.z).length() <= radius_m + a.radius:
					_apply_damage(hero, a, dmg, opts)
			if sid == "holy_freeze":
				_fx_aura_visual(center, radius_m, Color(0.5, 0.8, 1.0))
		elif sid == "conviction":
			pass


func _fx_aura_visual(center: Vector3, radius_m: float, col: Color) -> void:
	var ring := MeshKit.ring_mesh(radius_m * 0.92, radius_m, 48)
	var mat := MatLib.additive(Color(col.r, col.g, col.b, 0.35), 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = ring
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_root.add_child(mi)
	mi.position = center + Vector3(0, 0.08, 0)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.6, 1, 0.6), 0.9)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.9)
	tw.chain().tween_callback(mi.queue_free)


func _fx_nova_visual(center: Vector3, radius_m: float, col: Color, element: String = "fire") -> void:
	var ring := MeshKit.ring_mesh(radius_m * 0.55, radius_m, 48)
	var mat := MatLib.additive(Color(col.r, col.g, col.b, 0.75), 1.6)
	var mi := MeshInstance3D.new()
	mi.mesh = ring
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_root.add_child(mi)
	mi.position = center + Vector3(0, 0.1, 0)
	mi.scale = Vector3(0.25, 1, 0.25)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.15, 1, 1.15), 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.45)
	tw.chain().tween_callback(mi.queue_free)
	FX3D.flash_light(fx_root, center + Vector3(0, 1.2, 0), col, 3.0, radius_m * 2.2, 0.4)
	var tex := "p_glow_fire.png"
	if element == "cold":
		tex = "p_snow.png"
	elif element == "lightning":
		tex = "p_spark.png"
	elif element == "poison":
		tex = "p_glow_green.png"
	elif element == "magic" or element == "holy":
		tex = "p_glow_gold.png"
	FX3D.burst(fx_root, center + Vector3(0, 0.5, 0), col, 26, 7.0, 0.7, 0.35, tex, Vector3(0, 1.5, 0), true)


func _fx_explosion(center: Vector3, radius_m: float, col: Color, element: String = "fire") -> void:
	_fx_nova_visual(center, radius_m, col, element)
	FX3D.burst(fx_root, center + Vector3(0, 0.8, 0), col.lerp(Color(1, 0.95, 0.8), 0.4), 22, 6.5, 0.7, 0.5, "p_fire_0.png", Vector3(0, 2.0, 0), true)
	if radius_m > 2.0:
		_shake(0.3, 0.25)


func _spawn_projectile(src: Actor, fx: String, from: Vector3, target: Actor, dmg: Dictionary, opts: Dictionary, dir_override = null, max_dist: float = 0.0, pierce: int = 0, explode_radius: float = 0.0, homing: bool = false, speed_override: float = -1.0, extra: Dictionary = {}) -> Dictionary:
	var dirv: Vector3
	if target != null and is_instance_valid(target):
		dirv = target.position + Vector3(0, 0.5 * target.height, 0) - from
	elif dir_override is Vector3:
		dirv = dir_override
	else:
		dirv = hero.transform.basis.z
	dirv.y = 0.0
	if dirv.length() < 0.01:
		dirv = Vector3(0, 0, 1)
	dirv = dirv.normalized()
	var spd: float = speed_override
	if spd <= 0.0:
		spd = 26.0
		if fx.begins_with("arrow"):
			spd = 34.0
	var speed_m: float = float(opts.get("speed", 0.0))
	if speed_m > 0.0:
		spd = speed_m
	var node := _make_projectile_visual(fx, dirv, extra)
	fx_root.add_child(node)
	node.position = from
	var proj := {"node": node, "pos": from, "dir": dirv, "speed": spd, "team": src.team if src != null else 0, "src": src,
		"dmg": dmg, "opts": opts, "target": target, "life": (max_dist / maxf(spd, 0.1)) if max_dist > 0.0 else 2.2,
		"pierce": pierce, "explode": explode_radius, "homing": homing, "hit_ids": {}, "fx": fx, "radius": 0.35, "extra": extra}
	projectiles.append(proj)
	return proj


func _make_projectile_visual(fx: String, dirv: Vector3, extra: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	var tex := ""
	var col := Color(1.0, 0.6, 0.25)
	var light_col := col
	var scale_s := 1.0
	var kind := "glow"
	if fx.begins_with("arrow"):
		kind = "mesh"
		if fx.contains("fire"):
			col = Color(1.0, 0.45, 0.15)
		elif fx.contains("ice"):
			col = Color(0.5, 0.8, 1.0)
		elif fx.contains("poison"):
			col = Color(0.45, 0.9, 0.35)
		elif fx.contains("magic"):
			col = Color(0.7, 0.55, 1.0)
		elif fx.contains("light"):
			col = Color(1.0, 0.95, 0.5)
	elif fx == "javelin":
		kind = "mesh"; col = Color(0.9, 0.85, 0.75)
	elif fx == "quill":
		kind = "mesh"; col = Color(0.85, 0.75, 0.55)
	elif fx == "tooth":
		kind = "mesh"; col = Color(0.9, 0.88, 0.8)
	elif fx == "bone_spear":
		kind = "mesh"; col = Color(0.95, 0.95, 0.9); tex = "p_glow.png"; light_col = Color(0.7, 0.8, 1.0)
	elif fx == "holy_bolt":
		tex = "p_glow_gold.png"; col = Color(1.0, 0.88, 0.45); light_col = col; scale_s = 1.1
	elif fx == "lightning_bolt":
		tex = "p_glow_gold.png"; col = Color(1.0, 0.92, 0.4); light_col = col
	elif fx == "ice_orb":
		tex = "p_glow_blue.png"; col = Color(0.55, 0.85, 1.0); light_col = col
	elif fx == "magic_orb":
		tex = "p_glow_purple.png"; col = Color(0.7, 0.5, 1.0); light_col = col
	elif fx == "fireball":
		tex = "p_glow_fire.png"; col = Color(1.0, 0.55, 0.2); light_col = col
	else:
		tex = "p_glow_fire.png"; col = Color(1.0, 0.55, 0.2); light_col = col
	if extra.has("tint"):
		var tt = extra["tint"]
		col = Color(float(tt[0]), float(tt[1]), float(tt[2]))
	if kind == "mesh":
		var is_arrow := fx.begins_with("arrow")
		var shaft_mat := MatLib.solid(Color(0.35, 0.26, 0.16), 0.8)
		if is_arrow:
			root.add_child(MeshKit.box(Vector3(0.025, 0.025, 0.85), shaft_mat, Vector3(0, 0, 0.0)))
			var tip := MeshKit.box(Vector3(0.06, 0.06, 0.16), MatLib.glow(col, 2.2 if fx != "arrow" else 0.5), Vector3(0, 0, 0.46))
			root.add_child(tip)
			root.add_child(MeshKit.box(Vector3(0.1, 0.1, 0.02), MatLib.solid(Color(0.7, 0.2, 0.2), 0.8), Vector3(0, 0, -0.42)))
		elif fx == "javelin":
			root.add_child(MeshKit.cylinder(0.018, 0.018, 1.1, shaft_mat, Vector3(0, 0, 0), Vector3(90, 0, 0), 6))
			root.add_child(MeshKit.prism(Vector3(0.07, 0.2, 0.02), MatLib.solid(Color(0.8, 0.82, 0.88), 0.3, 0.8), Vector3(0, 0, 0.62)))
		else:
			root.add_child(MeshKit.box(Vector3(0.06, 0.06, 0.42), MatLib.glow(col, 1.6), Vector3(0, 0, 0.1)))
		if tex != "":
			var sp := _glow_sprite(tex, col, 0.8 * scale_s)
			root.add_child(sp)
		root.rotation.y = atan2(dirv.x, dirv.z)
	else:
		root.add_child(_glow_sprite(tex, col, 1.25 * scale_s))
		var trail := FX3D.make_particles(tex, 16, 0.35, 0.1, 0.4, 0.3, 0.6 * scale_s, FX3D.gradient_ramp([Color(col.r, col.g, col.b, 0.8), Color(col.r, col.g, col.b, 0.0)], [0.0, 1.0]), 180.0, Vector3.ZERO, true, 0.12)
		root.add_child(trail)
	var l := FX3D.add_light(root, light_col, 0.9, 4.5, Vector3.ZERO, 0.0)
	root.set_meta("light", l)
	if kind != "mesh":
		root.rotate_y(atan2(dirv.x, dirv.z))
	return root


func _glow_sprite(tex_name: String, col: Color, size: float) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = MatLib.tex(tex_name)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.pixel_size = 0.01 * size
	sp.modulate = Color(col.r * 2.0, col.g * 2.0, col.b * 2.0, 0.95)
	sp.no_depth_test = false
	return sp


func _update_projectiles(delta: float) -> void:
	var keep: Array = []
	for p in projectiles:
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_projectile_end(p)
			continue
		# homing
		if p["homing"] and p["target"] != null and is_instance_valid(p["target"]) and not p["target"].is_dead:
			var want: Vector3 = p["target"].position + Vector3(0, 0.5 * p["target"].height, 0) - p["pos"]
			want.y = 0.0
			want = want.normalized()
			var cur: Vector3 = p["dir"]
			p["dir"] = cur.lerp(want, clampf(delta * 5.0, 0.0, 1.0)).normalized()
		# move
		var step: Vector3 = p["dir"] * float(p["speed"]) * delta
		p["pos"] = p["pos"] + step
		var node: Node3D = p["node"]
		node.position = p["pos"]
		if not p["fx"].begins_with("arrow") and p["fx"] not in ["javelin", "quill", "tooth", "bone_spear"]:
			node.rotate_y(delta * 4.0)
		# hit check
		var stop := false
		for a in actors:
			if a == null or a.is_dead or not is_instance_valid(a):
				continue
			if a.team == 3 or a.team == p["team"]:
				continue
			if p["team"] == 0 and a.team != 2:
				continue
			if p["team"] == 2 and a.team != 0 and a.team != 1:
				continue
			if p["hit_ids"].has(a.get_instance_id()):
				continue
			var dx: float = a.position.x - p["pos"].x; var dz: float = a.position.z - p["pos"].z
			if dx * dx + dz * dz < (a.radius + 0.42) * (a.radius + 0.42):
				p["hit_ids"][a.get_instance_id()] = true
				var psrc: Actor = null
				if p["src"] != null and is_instance_valid(p["src"]) and p["src"] is Actor:
					psrc = p["src"]
				_apply_damage(psrc, a, p["dmg"], p["opts"])
				if float(p["explode"]) > 0.0 and not p.get("exploded", false):
					p["exploded"] = true
					var ex_opts: Dictionary = (p["opts"] as Dictionary).duplicate()
					ex_opts["attack"] = false
					ex_opts["crit"] = 0.0
					ex_opts.erase("knockback")
					_aoe_damage(psrc, a.position, float(p["explode"]), p["dmg"], ex_opts)
					var col := Color(1.0, 0.5, 0.15)
					var el := "fire"
					if p["fx"].contains("ice") or p["fx"] == "ice_orb":
						col = Color(0.55, 0.85, 1.0); el = "cold"
					elif p["fx"] == "lightning_bolt":
						col = Color(1.0, 0.95, 0.45); el = "lightning"
					elif p["fx"] == "holy_bolt":
						col = Color(1.0, 0.88, 0.45); el = "holy"
					_fx_explosion(a.position, float(p["explode"]), col, el)
					Audio.sfx("explosion_small" if float(p["explode"]) < 2.6 else "explosion", 0.1, -8.0)
				elif p["fx"].begins_with("arrow"):
					Audio.sfx("hit1", 0.1, -12.0)
				if int(p["pierce"]) > 0:
					p["pierce"] = int(p["pierce"]) - 1
				else:
					stop = true
				break
		if stop:
			_projectile_end(p)
			continue
		keep.append(p)
	projectiles = keep


func _projectile_end(p: Dictionary) -> void:
	var node = p["node"]
	if is_instance_valid(node):
		node.queue_free()


func _update_ground_fx(delta: float) -> void:
	var keep: Array = []
	for g in ground_fx:
		g["t"] = float(g["t"]) - delta
		g["tick_t"] = float(g["tick_t"]) - delta
		if float(g["t"]) <= 0.0:
			if g.has("node") and is_instance_valid(g["node"]):
				g["node"].queue_free()
			if g.has("on_end") and g["on_end"] is Callable:
				(g["on_end"] as Callable).call()
			continue
		if float(g["tick_t"]) <= 0.0 and float(g.get("tick", 0.3)) > 0.0:
			g["tick_t"] = float(g["tick"])
			_ground_fx_tick(g)
		keep.append(g)
	ground_fx = keep


func _ground_fx_tick(g: Dictionary) -> void:
	var pos: Vector3 = g["pos"]
	var radius: float = float(g["radius"])
	var src: Actor = null
	if g.get("src", null) != null and is_instance_valid(g["src"]) and g["src"] is Actor:
		src = g["src"]
	var opts: Dictionary = (g.get("opts", {}) as Dictionary).duplicate()
	opts["attack"] = false
	opts["auto_hit"] = true
	opts.erase("crit")
	var mode: String = str(g.get("mode", ""))
	var pct: float = float(g.get("pct_hp", 0.0))
	if pct > 0.0 and (mode == "static" or mode == "corpse"):
		for a in actors:
			if a == null or a.is_dead or not is_instance_valid(a):
				continue
			if a.team != (2 if int(g["team"]) == 0 else 0):
				continue
			if Vector2(a.position.x - pos.x, a.position.z - pos.z).length() > radius + a.radius:
				continue
			var dmg_v := 0.0
			if mode == "static":
				dmg_v = floorf(a.hp * pct / 100.0)
				dmg_v = maxf(dmg_v, 1.0) if a.hp > 1.0 else 0.0
			else:
				var base_v: float = a.max_hp * pct / 100.0
				var flat_v: float = randf_range(float(g["dmg"]["fire"][0]), float(g["dmg"]["fire"][1]))
				dmg_v = maxf(base_v, flat_v)
				dmg_v = minf(dmg_v, 2500.0 * (1.0 + radius * 0.2))
			if dmg_v > 0.0:
				_raw_damage(src, a, dmg_v, "fire" if mode == "corpse" else "lightning", {})
				if not a.is_dead and mode == "corpse":
					_apply_status(a, "stun", 0.25, 0.0)
		return
	_aoe_damage(src, pos, radius, g["dmg"], opts, [2] if int(g["team"]) == 0 else [0, 1])
	if bool(g.get("pulse_fx", true)):
		_fx_aura_visual(pos, radius, _element_color(str(g.get("element", "fire"))))


func _element_color(el: String) -> Color:
	match el:
		"fire": return Color(1.0, 0.45, 0.15)
		"cold": return Color(0.55, 0.82, 1.0)
		"lightning": return Color(1.0, 0.92, 0.45)
		"poison": return Color(0.45, 0.9, 0.35)
		"magic": return Color(0.75, 0.55, 1.0)
		"holy": return Color(1.0, 0.88, 0.45)
	return Color(1.0, 0.7, 0.4)


func _add_ground_fx(cfg: Dictionary) -> void:
	# cfg: pos, radius, duration, tick, tick_t, dmg, opts, src, team, element, node(optional), pct_hp, mode, on_end, pulse_fx
	cfg["t"] = float(cfg.get("duration", 3.0))
	cfg["tick_t"] = float(cfg.get("first_tick", 0.05))
	cfg["team"] = 0 if cfg.get("team", 0) == 0 else cfg.get("team", 0)
	ground_fx.append(cfg)


func _fx_ground_visual(kind: String, pos: Vector3, radius_m: float, col: Color, _duration: float) -> Node3D:
	var root := Node3D.new()
	fx_root.add_child(root)
	root.position = pos
	match kind:
		"fire_patch":
			var fire := _make_fire_patch_visual(radius_m, col)
			root.add_child(fire)
		"blizzard", "ice":
			var p := FX3D.make_particles("p_snow.png", 60, 1.6, 2.0, 3.0, 0.12, 0.32, FX3D.gradient_ramp([Color(0.8, 0.92, 1.0, 0.0), Color(0.85, 0.95, 1.0, 0.9), Color(0.8, 0.9, 1.0, 0.0)], [0.0, 0.2, 1.0]), 12.0, Vector3(0.4, -1.0, 0.2), true, radius_m * 0.8)
			p.position = Vector3(0, 4.0, 0)
			root.add_child(p)
			var ring := MeshInstance3D.new()
			ring.mesh = MeshKit.ring_mesh(radius_m * 0.9, radius_m, 40)
			ring.material_override = MatLib.additive(Color(col.r, col.g, col.b, 0.5), 1.2)
			ring.position = Vector3(0, 0.1, 0)
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(ring)
		"poison":
			var p2 := FX3D.make_particles("p_glow_green.png", 24, 1.8, 0.1, 0.5, 0.6, 1.2, FX3D.gradient_ramp([Color(0.4, 0.9, 0.3, 0.0), Color(0.4, 0.9, 0.3, 0.5), Color(0.3, 0.7, 0.2, 0.0)], [0.0, 0.3, 1.0]), 60.0, Vector3(0, 0.3, 0), true, radius_m * 0.6)
			p2.position = Vector3(0, 0.3, 0)
			root.add_child(p2)
		_:
			var ring2 := MeshInstance3D.new()
			ring2.mesh = MeshKit.ring_mesh(radius_m * 0.85, radius_m, 40)
			ring2.material_override = MatLib.additive(Color(col.r, col.g, col.b, 0.5), 1.2)
			ring2.position = Vector3(0, 0.1, 0)
			ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(ring2)
	return root


func _make_fire_patch_visual(radius_m: float, _col: Color) -> Node3D:
	var root := Node3D.new()
	var p := FX3D.make_particles("p_fire_0.png", 36, 0.8, 0.3, 1.1, 0.5, 1.0, FX3D.gradient_ramp([Color(1.0, 0.9, 0.55, 0.0), Color(1.0, 0.75, 0.35, 0.9), Color(1.0, 0.4, 0.12, 0.7), Color(0.3, 0.08, 0.03, 0.0)], [0.0, 0.15, 0.6, 1.0]), 25.0, Vector3(0, 1.4, 0), true, radius_m * 0.7)
	p.position = Vector3(0, 0.1, 0)
	root.add_child(p)
	FX3D.add_light(root, Color(1.0, 0.5, 0.2), 1.6, radius_m * 3.0, Vector3(0, 0.8, 0), 0.25)
	return root


# ===========================================================================
# world items / loot
# ===========================================================================
func _roll_drops(a: Actor) -> void:
	var lvl: int = int(area.level) + diff * 35
	var mf: float = float(Game.character["derived"].get("mf", 0.0))
	var n_items := 0
	var gold_chance := 0.25
	if a.boss:
		n_items = rng.randi_range(3, 5)
		gold_chance = 1.0
	elif a.unique or a.champion:
		n_items = rng.randi_range(1, 2)
		gold_chance = 0.8
	else:
		n_items = 1 if rng.randf() < 0.16 * (1.0 + mf / 200.0) else 0
	# potion
	if rng.randf() < (0.35 if (a.boss or a.unique) else 0.08):
		var pid := "potion_minor_heal" if lvl < 6 else ("potion_heal" if lvl < 14 else "potion_greater_heal")
		if rng.randf() < 0.4:
			pid = pid.replace("heal", "mana")
		_drop_item_at(ItemGen.make_consumable(pid), a.position + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)))
	for _i in n_items:
		var it := ItemGen.make_random(lvl + rng.randi_range(-1, 2), [], rng, mf)
		if it.is_empty():
			continue
		if not bool(it.get("identified", true)) and rng.randf() < 0.5:
			it["identified"] = false
		var off := Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
		_drop_item_at(it, a.position + off)
	# socketables / charms / jewels (magic find does not affect these)
	var rank_bonus: float = 1.0
	if a.boss:
		rank_bonus = 4.0
	elif a.unique or a.champion:
		rank_bonus = 2.2
	if rng.randf() < 0.055 * rank_bonus:
		var ridx: int = clampi(int(float(lvl) / 4.0) + rng.randi_range(0, 4), 0, ItemsDB.RUNE_ORDER.size() - 1)
		_drop_item_at(ItemGen.make_rune(str(ItemsDB.RUNE_ORDER[ridx]).replace("rune_", "")), a.position + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)))
	if rng.randf() < 0.10 * rank_bonus:
		var gt: String = str(ItemsDB.GEM_TYPES[rng.randi_range(0, ItemsDB.GEM_TYPES.size() - 1)])
		var gg: int = clampi(rng.randi_range(0, 1) + (1 if lvl > 20 else 0) + (1 if (a.boss or a.unique) and lvl > 30 else 0), 0, 3)
		_drop_item_at(ItemGen.make_gem(gt, gg), a.position + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)))
	if rng.randf() < 0.05 * rank_bonus:
		_drop_item_at(ItemGen.make_jewel(lvl, rng), a.position + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)))
	if rng.randf() < 0.07 * rank_bonus:
		var cbase: String = "charm_small"
		var cr: float = rng.randf()
		if cr > 0.75:
			cbase = "charm_grand"
		elif cr > 0.4:
			cbase = "charm_large"
		var ch: Dictionary = ItemGen.make_charm(cbase, lvl, rng)
		if not ch.is_empty():
			_drop_item_at(ch, a.position + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)))
	if rng.randf() < gold_chance:
		var gf: float = 1.0 + float(Game.character["derived"].get("gf", 0.0)) / 100.0
		var amount: int = int((rng.randi_range(8, 25) + lvl * rng.randi_range(2, 5)) * (6.0 if (a.boss or a.unique) else 1.0) * gf)
		_drop_item_at({"gold": amount, "uid": -1}, a.position + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.4, 1.4)))


func _drop_item_at(item: Dictionary, pos: Vector3) -> void:
	# monster/chest drops: rare+ items become a (silent) memory for the mercenary
	MercMemory.on_item_dropped(item)
	spawn_ground_item(item, pos, true)


func spawn_ground_item(item: Dictionary, pos: Vector3, scatter: bool = true) -> void:
	if scatter:
		var dirv := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.4, 1.4)
		pos += dirv
	var t0 := world_to_tile(pos)
	var t := _reachable_free_tile_near(pos)
	if t != t0:
		pos = tile_center(t.x, t.y)
	var node := Node3D.new()
	fx_root.add_child(node)
	node.position = pos
	var entry := {"item": item, "pos": pos, "node": node, "label": null, "kind": "item"}
	if item.has("gold"):
		var sp := _label_node("金币 × %d" % int(item["gold"]), Color(0.95, 0.8, 0.35), 0.9)
		sp.position = Vector3(0, 0.5, 0)
		node.add_child(sp)
		entry["label"] = sp
		entry["kind"] = "gold"
		var coin := _glow_sprite("p_glow_gold.png", Color(1.0, 0.82, 0.35), 0.7)
		coin.position = Vector3(0, 0.25, 0)
		node.add_child(coin)
	else:
		var icon_name := ItemGen.icon_name(item)
		var at := Assets.icon(icon_name)
		var sp2 := Sprite3D.new()
		sp2.texture = at.atlas
		sp2.region_enabled = true
		sp2.region_rect = at.region
		sp2.pixel_size = 0.0085
		sp2.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp2.shaded = false
		sp2.position = Vector3(0, 0.45, 0)
		sp2.modulate = Color(1.05, 1.05, 1.05, 1.0)
		node.add_child(sp2)
		var nm := ItemGen.display_name(item)
		var lbl := _label_node(nm, ItemGen.rarity_color(item), 1.15)
		lbl.position = Vector3(0, 1.1, 0)
		lbl.visible = alt_down or bool(Game.settings.get("always_labels", false))
		node.add_child(lbl)
		entry["label"] = lbl
		entry["icon"] = sp2
		if str(ItemGen.base_of(item).get("kind", "")) == "quest":
			lbl.visible = true
			entry["quest_label"] = true
			var qglow := _glow_sprite("p_glow_gold.png", Color(1.0, 0.82, 0.35), 1.0)
			qglow.position = Vector3(0, 0.3, 0)
			node.add_child(qglow)
			var qbeam := MeshKit.cylinder(0.05, 0.1, 1.7, MatLib.additive(Color(1.0, 0.82, 0.4, 0.32), 1.1), Vector3(0, 1.05, 0), Vector3.ZERO, 8)
			qbeam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(qbeam)
		var rar: String = str(item.get("rarity", "normal"))
		if rar in ["rare", "unique", "set"]:
			var gcol := ItemGen.rarity_color(item)
			var glow := _glow_sprite("p_glow.png", gcol, 0.9)
			glow.position = Vector3(0, 0.3, 0)
			node.add_child(glow)
			if rar in ["unique", "set"]:
				var beam := MeshKit.cylinder(0.06, 0.12, 2.0, MatLib.additive(Color(gcol.r, gcol.g, gcol.b, 0.35), 1.2), Vector3(0, 1.2, 0), Vector3.ZERO, 8)
				beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(beam)
	world_items.append(entry)


func _label_node(text: String, color: Color, size: float = 1.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = UITheme.font(40, "ui_bold")
	l.font_size = 40
	l.pixel_size = 0.0028 * size
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.modulate = color
	l.no_depth_test = true
	return l


func _update_world_items(_delta: float) -> void:
	# auto pickup gold & labels visibility
	# iterate a copy: _pickup_ground_item() erases from world_items, and mutating the
	# array while iterating made the loop skip (and silently drop) neighboring entries
	var sweeping := _sweep_order_active()
	var keep: Array = []
	for it in world_items.duplicate():
		if it["kind"] == "gold" and hero != null and not hero.is_dead:
			if Vector2(it["pos"].x - hero.position.x, it["pos"].z - hero.position.z).length() < 1.5:
				_pickup_ground_item(it)
				continue
		# Full-map clear: mercenaries and all their summons auto-pick loot they
		# walk over (gold / potions to belt / items to inventory; full inventory
		# marks the drop blocked instead of spamming failure messages).
		if sweeping and not bool(it.get("auto_loot_blocked", false)) and _sweep_ally_near(it["pos"]):
			if _pickup_ground_item(it, true):
				continue
		if it["label"] and is_instance_valid(it["label"]):
			if it["kind"] == "gold":
				it["label"].visible = true
			else:
				it["label"].visible = alt_down or bool(Game.settings.get("always_labels", false)) or bool(it.get("quest_label", false))
		if it["node"] and is_instance_valid(it["node"]):
			it["node"].position.y = TerrainBuilder.cell_height(map, clampi(int(it["pos"].x / CELL), 0, map.w - 1), clampi(int(it["pos"].z / CELL), 0, map.h - 1))
		keep.append(it)
	world_items = keep


func _pickup_ground_item(entry: Dictionary, auto_loot: bool = false) -> bool:
	if not world_items.has(entry):
		return false
	var item: Dictionary = entry["item"]
	if entry["kind"] == "gold":
		Game.gold_add(int(item["gold"]))
		Audio.sfx("gold", 0.05, -6.0)
		world_items.erase(entry)
		entry["node"].queue_free()
		return true
	var ok := false
	if str(ItemGen.base_of(item).get("kind", "")) == "potion":
		ok = Game.add_item(item, "belt")
		if not ok:
			ok = Game.add_item(item, "inv")
	else:
		ok = Game.add_item(item, "inv")
	var auto_packed := false
	if not ok:
		# no contiguous space in the current layout: try repacking everything + this item
		if Game.sort_inventory(item):
			ok = true
			auto_packed = true
	if ok:
		Audio.sfx("pickup", 0.05, -5.0)
		world_items.erase(entry)
		entry["node"].queue_free()
		_on_item_picked(item)
		if auto_packed and not auto_loot:
			_message_throttled("已自动整理背包并拾取：" + ItemGen.display_name(item))
		return true
	if auto_loot:
		# Inventory is full: leave the item on the ground; don't spam chat.
		# A manual pickup attempt or inventory change can still take it later.
		entry["auto_loot_blocked"] = true
		return false
	else:
		var isz: Vector2i = Game._item_size(item)
		message.emit("背包放不下 %s：需要 %d×%d 的连续空格（可卖掉/丢弃些东西）" % [ItemGen.display_name(item), isz.x, isz.y])
		Audio.sfx("ui_deny", 0.05, -8.0)
		return false


func _auto_pickup_entry(entry: Dictionary) -> bool:
	if not world_items.has(entry) or bool(entry.get("auto_loot_blocked", false)):
		return false
	return _pickup_ground_item(entry, true)


func _sweep_order_active() -> bool:
	return str(MercOrders.current().get("mode", "")) == "clear"


func _sweep_ally_near(pos: Vector3, radius: float = 1.9) -> bool:
	for a in actors:
		if a == null or not is_instance_valid(a) or a.is_dead or a.team != 1 or a.ally_kind == "":
			continue
		if Vector2(pos.x - a.position.x, pos.z - a.position.z).length() <= radius:
			return true
	return false


func _has_remaining_loot() -> bool:
	for it in world_items:
		if it is Dictionary:
			return true
	return false


# ===========================================================================
# exits / portals / town travel
# ===========================================================================
func _use_exit(e: Dictionary) -> void:
	var req: String = str(e.get("req_quest", ""))
	if req != "":
		if _quest_state(req) < int(e.get("req_state", 1)):
			message.emit(str(e.get("locked_msg", "这块石冢毫无反应……")))
			return
	for rq in e.get("req_all", []):
		if _quest_state(str(rq.get("quest", ""))) < int(rq.get("state", 1)):
			message.emit(str(e.get("locked_msg", "现在还不能通过。")))
			return
	if bool(e.get("portal", false)) and e.has("return_area"):
		pending_return_portal = {"area": str(e["return_area"]), "pos": e["return_pos"]}
		_save_before_travel()
		enter_area(str(e["to"]), "")
		return
	if e.has("portal_return_pos"):
		_save_before_travel()
		enter_area(str(e["to"]), "", e["portal_return_pos"])
		return
	_save_before_travel()
	enter_area(str(e["to"]), area_id)


func _create_return_portal() -> void:
	var pr: Dictionary = pending_return_portal
	pending_return_portal = {}
	var ppos: Vector3 = _find_nearby_free(hero.position + Vector3(2.6, 0, 2.0), 2.6)
	var node: Node3D = PropFactory.make("portal_town", 4)
	node.position = ppos
	props_root.add_child(node)
	var dest: Dictionary = WorldDB.area(str(pr["area"]))
	node.add_child(_make_world_label("返回 " + str(dest.get("name", "")), Color(0.55, 0.75, 1.0), 2.6))
	exits.append({"to": str(pr["area"]), "pos": ppos, "node": node, "label": "返回", "req_quest": "", "req_state": 0, "kind": "exit", "portal": true, "portal_return_pos": pr["pos"]})


func _save_before_travel() -> void:
	Game.character["area"] = area_id
	Game.save_game(Game.current_slot)


func travel_to(id: String) -> void:
	if id == area_id:
		return
	_save_before_travel()
	enter_area(id, "")


func open_town_portal() -> void:
	if in_town:
		message.emit("这里已经是城镇")
		return
	var a: Dictionary = WorldDB.area(area_id)
	var act: int = int(a["act"])
	var town_id: String = WorldDB.town_of_act(act)
	# remove previous portal
	if not town_portal.is_empty() and is_instance_valid(town_portal.get("node")):
		town_portal["node"].queue_free()
	for i in range(exits.size() - 1, -1, -1):
		if exits[i].get("portal", false):
			if is_instance_valid(exits[i]["node"]):
				exits[i]["node"].queue_free()
			exits.remove_at(i)
	var ppos: Vector3 = _find_nearby_free(hero.position, 2.6)
	var node: Node3D = PropFactory.make("portal_town", 3)
	node.position = ppos
	props_root.add_child(node)
	var lbl := _make_world_label("城镇传送门", Color(0.55, 0.75, 1.0), 2.6)
	node.add_child(lbl)
	var ex := {"to": town_id, "pos": ppos, "node": node, "label": "城镇传送门", "req_quest": "", "req_state": 0, "kind": "exit", "portal": true, "return_area": area_id, "return_pos": hero.position}
	exits.append(ex)
	town_portal = {"return_area": area_id, "return_pos": hero.position, "node": node, "from_act": act}
	message.emit("一道通往 " + str(WorldDB.area(town_id).get("name", "城镇")) + " 的传送门开启了")
	Audio.sfx("portal", 0.05)


func _find_nearby_free(pos: Vector3, dist: float) -> Vector3:
	for _k in 12:
		var a := rng.randf_range(0.0, TAU)
		var p := pos + Vector3(cos(a) * dist, 0, sin(a) * dist)
		var t := world_to_tile(p)
		if _tile_free(t.x, t.y):
			return tile_center(t.x, t.y)
	return pos


func _use_town_portal(ex: Dictionary) -> void:
	var ret_area: String = str(ex.get("return_area", ""))
	var ret_pos: Vector3 = ex.get("return_pos", Vector3.ZERO)
	# when going through the town-side portal back: we want the town portal to persist
	Game.character["area"] = area_id
	Game.save_game(Game.current_slot)
	if ret_area != "":
		enter_area(str(ex["to"]), "", ret_pos)
	else:
		enter_area(str(ex["to"]), "", null)


func resurrect_hero() -> void:
	MercMemory.on_player_revived()
	if in_town:
		_revive_hero_at(hero.position)
		return
	var town_id: String = WorldDB.town_of_act(int(area.get("act", 1)))
	enter_area(town_id, "")


func _revive_hero_at(pos: Vector3) -> void:
	hero.is_dead = false
	hero.hp = hero.max_hp * 0.6
	hero.mana = hero.max_mana * 0.6
	_sync_hero_fields()
	if hero.model:
		hero.model.revive()
	hero.position = pos


# ===========================================================================
# actors AI (delegated)
# ===========================================================================
func _update_actors(delta: float) -> void:
	# drop freed references defensively so freed actors can never crash the loop
	var valid: Array = []
	for x in actors:
		if is_instance_valid(x):
			valid.append(x)
	if valid.size() != actors.size():
		actors = valid
	for a0 in valid:
		var a: Actor = a0
		if a.team == 0:
			continue
		if a.is_dead:
			a.dead_t += delta
			if a.team == 2 and a.dead_t > 14.0:
				if a.boss or a.unique:
					continue
				actors.erase(a)
				corpses.erase(a)
				a.queue_free()
			elif a.team == 1 and a.dead_t > 2.0:
				actors.erase(a)
				a.queue_free()
			continue
		_update_statuses(a, delta)
		if a.has_meta("dummy"):
			a.attack_cd = 0.0
			continue
		if a.attack_cd > 0.0:
			a.attack_cd -= delta
		if a.flee_t > 0.0:
			a.flee_t -= delta
		if a.ally_kind != "":
			AllyAI.update(self, a, delta)
		elif a.team == 2:
			MonsterAI.update(self, a, delta)
		_follow_path(a, delta)
	# separation
	_separate_actors()
	# spin/charge states for hero handled in tick; actors may have charge/spin too
	var _remove_list: Array = []
	for a in actors:
		if a == null or not is_instance_valid(a):
			continue
		if a.spin_t > 0.0:
			a.spin_t -= delta
			a.spin_tick -= delta
			if a.spin_tick <= 0.0:
				a.spin_tick = 0.18
				var _d: Dictionary = a.type_def
				if a.team == 0:
					pass
				else:
					_aoe_damage(a, a.position, 2.3, {"phys": [a.dmg[0] * 0.8, a.dmg[1] * 0.8]}, {"attack": false, "auto_hit": true}, [0, 1])
		if a.charge_t > 0.0:
			a.charge_t -= delta
		# poison etc handled in statuses
	# hero whirlwind/charge
	if hero != null and not hero.is_dead:
		pass


func _separate_actors() -> void:
	var n: int = actors.size()
	for i in n:
		var a: Actor = actors[i]
		if a == null or not is_instance_valid(a) or a.is_dead:
			continue
		for j in range(i + 1, n):
			var b: Actor = actors[j]
			if b == null or not is_instance_valid(b) or b.is_dead:
				continue
			if a.team == 3 or b.team == 3:
				continue
			if a.has_meta("dummy") or b.has_meta("dummy"):
				continue
			var dx: float = b.position.x - a.position.x
			var dz: float = b.position.z - a.position.z
			var min_d: float = a.radius + b.radius
			var d2: float = dx * dx + dz * dz
			if d2 < min_d * min_d and d2 > 0.0001:
				var d: float = sqrt(d2)
				var push: float = (min_d - d) * 0.5
				var nx: float = dx / d; var nz: float = dz / d
				var pa: Vector3 = a.position - Vector3(nx * push, 0, nz * push)
				var pb: Vector3 = b.position + Vector3(nx * push, 0, nz * push)
				if a.team != 0 and _tile_free(int(pa.x / CELL), int(pa.z / CELL)):
					a.position.x = pa.x; a.position.z = pa.z
				if b.team != 0 and _tile_free(int(pb.x / CELL), int(pb.z / CELL)):
					b.position.x = pb.x; b.position.z = pb.z


func _update_bars(delta: float) -> void:
	var _hov: Actor = null
	if hero != null:
		var reveal: bool = alt_down or bool(Game.settings.get("always_labels", false))
		for a in actors:
			if a == null or not is_instance_valid(a):
				continue
			if a.team == 3:
				continue
			var dist_h: float = hero.dist_to(a.position)
			var always: bool = a == hero.target or a.boss or (a.unique and not a.is_dead and dist_h < 12.0) or (a.has_meta("dummy") and dist_h < 14.0)
			if reveal and a != hero and dist_h < 30.0:
				always = true
			a.refresh_bars(delta, always)
			if a.team == 2 and not a.is_dead and a.hp < a.max_hp and dist_h < 9.0:
				a.bar_t = maxf(a.bar_t, 0.2)


# ===========================================================================
# monster abilities fired from AI
# ===========================================================================
func monster_fire_projectile(a: Actor, fx: String, target: Actor, mult: float = 1.0, element: String = "phys", extra_dmg: Array = [0.0, 0.0]) -> void:
	var dmg := {}
	if element == "phys":
		dmg["phys"] = [a.dmg[0] * mult, a.dmg[1] * mult]
	else:
		dmg[element] = [float(extra_dmg[0]) if float(extra_dmg[1]) > 0.0 else a.dmg[0] * mult, float(extra_dmg[1]) if float(extra_dmg[1]) > 0.0 else a.dmg[1] * mult]
		if mult > 0.0 and float(extra_dmg[1]) > 0.0:
			dmg["phys"] = [a.dmg[0] * 0.3, a.dmg[1] * 0.3]
	if element == "cold" or element == "phys":
		pass
	# multishot
	# use fixed direction for enemy projectiles (target position)
	var fromv: Vector3 = a.position + Vector3(0, a.height * 0.6, 0)
	var opts := {"attack": true, "speed": 0.0}
	_spawn_projectile(a, fx, fromv, target, dmg, opts, null, 0.0, 0, 0.0, false, a.proj_speed)
	Audio.sfx("cast_fire" if fx == "fireball" else ("cast_ice" if fx == "ice_orb" else ("cast_light" if fx == "lightning_bolt" else ("cast_dark" if fx == "magic_orb" else "arrow"))), 0.1, -10.0)


func monster_nova(a: Actor, element: String, radius_m: float, mult: float = 1.0) -> void:
	var dmg := {element: [a.dmg[0] * mult, a.dmg[1] * mult]}
	var opts := {"attack": false, "auto_hit": true}
	if element == "cold":
		opts["chill"] = 35.0
		opts["chill_dur"] = 2.0
	elif element == "fire":
		pass
	elif element == "poison":
		opts["poison_dur"] = 3.0
	_fx_nova_visual(a.position, radius_m, _element_color(element), element)
	_aoe_damage(a, a.position, radius_m, dmg, opts, [0, 1])
	Audio.sfx("explosion" if element == "fire" else ("frost" if element == "cold" else ("lightning" if element == "lightning" else "cast_dark")), 0.1, -7.0)


func monster_summon(a: Actor, type_id: String, count: int) -> void:
	for _i in count:
		var t := world_to_tile(a.position)
		var tries := 0
		var spot := t
		while tries < 8:
			var nx := t.x + rng.randi_range(-3, 3); var ny := t.y + rng.randi_range(-3, 3)
			if _tile_free(nx, ny) and Vector2(nx - t.x, ny - t.y).length() >= 1.0:
				spot = Vector2i(nx, ny)
				break
			tries += 1
		var s := _spawn_monster(type_id, spot)
		if s:
			s.home = s.position
			s.aggro_range = 999.0
			s.target = hero
			s.state = "chase"
			_fx_explosion(s.position, 1.2, Color(0.6, 0.4, 0.9), "magic")


func monster_teleport_near(a: Actor) -> void:
	if hero == null:
		return
	var base := world_to_tile(hero.position)
	for _k in 20:
		var nx := base.x + rng.randi_range(-5, 5); var ny := base.y + rng.randi_range(-5, 5)
		if _tile_free(nx, ny) and Vector2(nx - base.x, ny - base.y).length() >= 2.5 and Vector2(nx - base.x, ny - base.y).length() <= 6.0:
			_fx_explosion(a.position, 1.2, Color(0.7, 0.4, 1.0), "magic")
			a.position = tile_center(nx, ny)
			a.path.clear()
			_fx_explosion(a.position, 1.2, Color(0.7, 0.4, 1.0), "magic")
			Audio.sfx("levitate", 0.1, -8.0)
			return


func monster_beam(a: Actor, target: Actor, element: String, mult: float = 1.0, _beam_width: float = 0.6) -> void:
	if target == null or target.is_dead:
		return
	var fromv: Vector3 = a.position + Vector3(0, a.height * 0.65, 0)
	var tov: Vector3 = target.position + Vector3(0, target.height * 0.5, 0)
	_draw_beam(fromv, tov, _element_color(element), 0.14)
	var dmg := {element: [a.dmg[0] * mult, a.dmg[1] * mult]}
	_apply_damage(a, target, dmg, {"attack": false, "auto_hit": true, "chill": 25.0 if element == "cold" else 0.0, "chill_dur": 1.5 if element == "cold" else 0.0})
	Audio.sfx("lightning" if element == "lightning" else ("cast_ice" if element == "cold" else "cast_fire"), 0.1, -8.0)


func _draw_beam(from: Vector3, to: Vector3, col: Color, width: float = 0.16) -> void:
	var mi := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mi.mesh = mesh
	mi.material_override = MatLib.additive(Color(col.r, col.g, col.b, 0.9), 2.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_root.add_child(mi)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var dirv := (to - from)
	var len_v := dirv.length()
	dirv = dirv.normalized()
	var side := dirv.cross(Vector3.UP).normalized() * width
	if side.length() < 0.001:
		side = Vector3(width, 0, 0)
	var up := Vector3.UP * width * 0.6
	var steps := 6
	for i in steps + 1:
		var t := float(i) / float(steps)
		var p := from + dirv * len_v * t
		mesh.surface_set_color(Color(1, 1, 1, 1))
		mesh.surface_add_vertex(p - side)
		mesh.surface_add_vertex(p + side)
		mesh.surface_set_color(Color(1, 1, 1, 0.0))
		mesh.surface_add_vertex(p - up * 0.0)
		mesh.surface_set_color(Color(1, 1, 1, 0.0))
		mesh.surface_add_vertex(p - side * 0.1)
		mesh.surface_set_color(Color(1, 1, 1, 1))
		mesh.surface_add_vertex(p + up * 0.0)
		mesh.surface_add_vertex(p + side * 0.1)
		break
	mesh.surface_end()
	FX3D.flash_light(fx_root, to, col, 3.0, 6.0, 0.2)
	FX3D.burst(fx_root, to, col, 14, 5.0, 0.45, 0.3, "p_spark.png", Vector3(0, -3, 0), true)
	var tw := mi.create_tween()
	tw.tween_property(mi, "transparency", 1.0, 0.18)
	tw.tween_callback(mi.queue_free)


# ===========================================================================
# quests
# ===========================================================================
func _quest_state(qid: String) -> int:
	var q = Game.character.get("quests", {}).get(qid, null)
	if q is Dictionary:
		return int(q.get("state", 0))
	return 0


func _set_quest_state(qid: String, state: int) -> void:
	if not Game.character["quests"].has(qid):
		Game.character["quests"][qid] = {"state": 0, "progress": 0}
	Game.character["quests"][qid]["state"] = state


func quest_def(qid: String) -> Dictionary:
	return QuestDB.QUESTS.get(qid, {})


func start_quest(qid: String) -> bool:
	var q: Dictionary = QuestDB.QUESTS.get(qid, {})
	if q.is_empty() or _quest_state(qid) != 0:
		return false
	_set_quest_state(qid, 1)
	Game.character["quests"][qid]["progress"] = 0
	message.emit("新任务：" + str(q["name"]))
	MercMemory.on_quest_started(qid, str(q.get("name", qid)))
	Audio.sfx("quest", 0.02, -10.0)
	quest_changed.emit()
	_quest_check_progress(qid)
	return true


func can_start_quest(qid: String) -> bool:
	var q: Dictionary = QuestDB.QUESTS.get(qid, {})
	if q.is_empty() or _quest_state(qid) != 0:
		return false
	for rq in q.get("req_quests", []):
		if _quest_state(rq) < 3:
			return false
	return true


func turn_in_quest(qid: String) -> bool:
	if _quest_state(qid) != 2:
		return false
	var q: Dictionary = QuestDB.QUESTS.get(qid, {})
	if q.is_empty() or str(q.get("turnin", "")) == "":
		return false
	_finish_quest(qid)
	return true


func _finish_quest(qid: String) -> void:
	var q: Dictionary = QuestDB.QUESTS.get(qid, {})
	if q.is_empty():
		return
	_set_quest_state(qid, 3)
	Game.character["quests"][qid]["progress"] = 1
	MercMemory.on_quest_finished(qid, str(q.get("name", qid)))
	var rw: Dictionary = q.get("reward", {})
	if rw.has("skill"):
		Game.character["skill_points"] = int(Game.character["skill_points"]) + int(rw["skill"])
	if rw.has("stat"):
		Game.character["stat_points"] = int(Game.character["stat_points"]) + int(rw["stat"])
	if rw.has("gold"):
		Game.gold_add(int(rw["gold"]))
	if rw.has("xp"):
		Game.gain_xp(int(rw["xp"]))
	if rw.has("item") and hero != null:
		var spec: String = str(rw["item"])
		var it: Dictionary = {}
		if spec == "ring" or spec == "amulet":
			it = ItemGen.make_rare(spec, maxi(3, int(area.level)) + 1, rng)
		elif spec == "rare" or spec == "magic" or spec == "":
			it = ItemGen.make_random(maxi(3, int(area.level)) + rng.randi_range(0, 3), [], rng, 0.0)
			if spec == "rare":
				var tries := 0
				while it.get("rarity", "") != "rare" and tries < 8:
					it = ItemGen.make_random(maxi(3, int(area.level)) + 2, [], rng, 0.0)
					tries += 1
		elif ItemsDB.BASES.has(spec):
			var gift: Dictionary = ItemGen.make_quest_item(spec)
			if not gift.is_empty():
				if Game.add_item(gift, "inv"):
					message.emit("获得物品：" + ItemGen.display_name(gift))
				else:
					_drop_item_at(gift, hero.position + Vector3(1.6, 0, 0.5))
		if not it.is_empty():
			_drop_item_at(it, hero.position + Vector3(1.6, 0, 0.5))
	if rw.has("life") or rw.has("mana") or rw.has("res"):
		var bon: Dictionary = Game.character.get("bonuses", {})
		Game.character["bonuses"] = bon
		if rw.has("life"):
			bon["life"] = int(bon.get("life", 0)) + int(rw["life"])
			message.emit("生命上限永久 +%d" % int(rw["life"]))
		if rw.has("mana"):
			bon["mana"] = int(bon.get("mana", 0)) + int(rw["mana"])
			message.emit("法力上限永久 +%d" % int(rw["mana"]))
		if rw.has("res"):
			bon["res"] = int(bon.get("res", 0)) + int(rw["res"])
			message.emit("所有抗性永久 +%d%%" % int(rw["res"]))
		Game.recalc_stats(false)
	if rw.has("unlock"):
		var unlock: String = str(rw["unlock"])
		if unlock == "merc":
			Game.character["unlocks"]["merc"] = true
		elif unlock == "cain":
			Game.character["unlocks"]["cain"] = true
			message.emit("迪卡德·凯恩回到了罗格营地")
		elif unlock == "imbue":
			Game.character["unlocks"]["imbue"] = true
			message.emit("恰西可以为你注入白色装备了（每难度一次）")
		elif unlock == "socket":
			Game.character["unlocks"]["socket"] = true
			message.emit("拉扎鲁克可以为你打孔了（每难度一次）")
		elif unlock == "personalize":
			Game.character["unlocks"]["personalize"] = true
			message.emit("安亚可以为你命名物品了（每难度一次）")
		elif unlock == "next_act":
			var na: int = int(rw.get("next_act", int(q.get("act", 1)) + 1))
			Game.character["unlocks"]["next_act"] = maxi(int(Game.character["unlocks"].get("next_act", 1)), na)
			var town_id: String = WorldDB.town_of_act(na)
			if not (town_id in Game.character["waypoints"]):
				Game.character["waypoints"].append(town_id)
			message.emit("已解锁 " + str(WorldDB.ACT_NAMES.get(na, "")))
		elif unlock == "next_diff":
			if int(Game.character.get("difficulty", 0)) == 0:
				Game.character["unlocks"]["nightmare"] = true
				message.emit("已解锁 噩梦 难度！")
			elif int(Game.character.get("difficulty", 0)) == 1:
				Game.character["unlocks"]["hell"] = true
				message.emit("已解锁 地狱 难度！")
	message.emit("任务完成：" + str(q["name"]))
	if str(q.get("done_text", "")) != "":
		message.emit(str(q["done_text"]))
	Audio.sfx("quest", 0.02, -6.0)
	quest_changed.emit()
	Game.save_game(Game.current_slot)


func _on_enter_quests() -> void:
	var act: int = int(area.get("act", 1))
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		if int(q.get("auto_start", 0)) == act and _quest_state(qid) == 0:
			start_quest(qid)
	# check kill_all progress if returning to an area
	if area.has("boss"):
		pass
	quest_changed.emit()


func _on_monster_killed(a: Actor) -> void:
	# kill_all quests for this area
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		var st: int = _quest_state(qid)
		if st != 1:
			continue
		var obj: Dictionary = q["objective"]
		match str(obj["type"]):
			"kill_boss":
				if str(obj.get("area", "")) == area_id and a.id == str(obj.get("boss", "")):
					_complete_objective(qid, q)
			"interact":
				pass
	# kill_all: check remaining monsters
	for qid2 in QuestDB.QUESTS:
		var q2: Dictionary = QuestDB.QUESTS[qid2]
		if _quest_state(qid2) == 1 and str(q2["objective"]["type"]) == "kill_all" and str(q2["objective"]["area"]) == area_id:
			var alive := 0
			for x in actors:
				if x != null and is_instance_valid(x) and x.team == 2 and not x.is_dead:
					alive += 1
			Game.character["quests"][qid2]["progress"] = maxi(0, area_monster_total - alive)
			if alive == 0:
				_complete_objective(qid2, q2)
	# Tristram: cain rescue is via dialogue
	if a.id == "blood_raven":
		pass
	_quest_monster_hooks(a)


func _complete_objective(qid: String, q: Dictionary) -> void:
	if str(q.get("turnin", "")) == "":
		_finish_quest(qid)
	else:
		_set_quest_state(qid, 2)
		message.emit("任务目标完成：" + str(q["name"]) + "（回去复命）")
		MercMemory.on_quest_objective_ready(qid, str(q.get("name", qid)))
		Audio.sfx("quest", 0.02, -10.0)
		quest_changed.emit()


func on_interact_cain(a: Actor) -> void:
	if _quest_state("q3_cain") == 1:
		_set_quest_state("q3_cain", 1)
		_finish_quest("q3_cain")
		if a != null and is_instance_valid(a):
			_fx_explosion(a.position, 1.4, Color(1.0, 0.9, 0.6), "holy")
			actors.erase(a)
			a.queue_free()
	else:
		message.emit("“快带我离开这里！”")


func accept_quest(qid: String) -> bool:
	return start_quest(qid)


func complete_quest_now(qid: String) -> void:
	_finish_quest(qid)


# ===========================================================================
# misc gameplay hooks used by skill engine
# ===========================================================================
func _hero_melee_range() -> float:
	return 2.45


var _bone_armor_fx: Node3D = null


func _clear_bone_armor_fx() -> void:
	if _bone_armor_fx != null and is_instance_valid(_bone_armor_fx):
		_bone_armor_fx.queue_free()
	_bone_armor_fx = null


func _make_bone_shard(mat: Material, length: float = 0.42, thick: float = 0.045) -> Node3D:
	var b := Node3D.new()
	var shaft := MeshKit.cylinder(thick, thick * 0.85, length, mat, Vector3.ZERO, Vector3.ZERO, 8)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(shaft)
	for sgn in [-1.0, 1.0]:
		var knob := MeshKit.sphere(thick * 1.45, mat, Vector3(0, sgn * (length * 0.5 + thick * 0.3), 0))
		knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(knob)
	return b


func _make_bone_armor_fx() -> void:
	_clear_bone_armor_fx()
	if hero == null or not is_instance_valid(hero):
		return
	var fx := Node3D.new()
	fx.name = "BoneArmorFx"
	var bone_mat := MatLib.solid(Color(0.86, 0.84, 0.74), 0.55, 0.0, 0.25)
	var bones: Array = []
	# two counter-rotating orbits of floating bones around the hero
	for layer in 2:
		var orbit := Node3D.new()
		orbit.name = "Orbit%d" % layer
		fx.add_child(orbit)
		var n: int = 4 if layer == 0 else 3
		var rad: float = 0.80 if layer == 0 else 0.58
		var y_base: float = 0.95 if layer == 0 else 1.55
		for i in n:
			var ang: float = float(i) / float(n) * TAU + (0.0 if layer == 0 else 0.55)
			var shard := _make_bone_shard(bone_mat, 0.32 if layer == 0 else 0.25, 0.036 if layer == 0 else 0.030)
			shard.position = Vector3(cos(ang) * rad, y_base, sin(ang) * rad)
			shard.rotation = Vector3(0.35 * cos(ang + 1.0), -ang, 0.30 * sin(ang * 2.0))
			shard.set_meta("base_y", y_base)
			shard.set_meta("phase", ang * 1.7)
			orbit.add_child(shard)
			bones.append(shard)
		fx.set_meta("orbit%d" % layer, orbit)
	fx.set_meta("bones", bones)
	FX3D.add_light(fx, Color(0.72, 0.82, 1.0), 0.45, 2.8, Vector3(0, 1.2, 0), 0.2)
	hero.add_child(fx)
	_bone_armor_fx = fx


func _update_bone_armor_fx(delta: float) -> void:
	if _bone_armor_fx != null and not is_instance_valid(_bone_armor_fx):
		_bone_armor_fx = null
	if hero == null or not is_instance_valid(hero):
		return
	var active: bool = hero.buffs.has("bone_armor") and not hero.is_dead
	if active:
		var bb: Dictionary = hero.buffs["bone_armor"]
		if bb.has("absorb") and float(bb.get("absorb", 0.0)) <= 0.0:
			hero.buffs.erase("bone_armor")
			Game.clear_runtime_mods("buff:bone_armor")
			_message_throttled("白骨装甲被击碎了")
			active = false
	if not active:
		if _bone_armor_fx != null:
			_clear_bone_armor_fx()
		return
	if _bone_armor_fx == null:
		_make_bone_armor_fx()
	if _bone_armor_fx == null:
		return
	var bb2: Dictionary = hero.buffs.get("bone_armor", {})
	var ratio: float = 1.0
	if bb2.has("absorb") and float(bb2.get("absorb_max", 0.0)) > 0.0:
		ratio = clampf(float(bb2["absorb"]) / float(bb2["absorb_max"]), 0.0, 1.0)
	var bones_arr: Array = _bone_armor_fx.get_meta("bones", [])
	var n_show: int = int(ceil(float(bones_arr.size()) * ratio))
	for bi in bones_arr.size():
		var bn = bones_arr[bi]
		if bn != null and is_instance_valid(bn):
			bn.visible = bi < n_show
	var o0 = _bone_armor_fx.get_meta("orbit0", null)
	if o0 != null and is_instance_valid(o0):
		o0.rotate_y(delta * 1.75)
	var o1 = _bone_armor_fx.get_meta("orbit1", null)
	if o1 != null and is_instance_valid(o1):
		o1.rotate_y(-delta * 1.15)
	var tm: float = float(Time.get_ticks_msec()) / 1000.0
	for bnode in _bone_armor_fx.get_meta("bones", []):
		if bnode != null and is_instance_valid(bnode):
			var base_y: float = float(bnode.get_meta("base_y", 1.0))
			var ph: float = float(bnode.get_meta("phase", 0.0))
			bnode.position.y = base_y + sin(tm * 2.2 + ph) * 0.07
			bnode.rotate_y(delta * 0.8)
			bnode.rotate_x(delta * 0.35)


func _skill_apply_buff(source: String, mods: Dictionary, duration: float, absorb: float = 0.0) -> void:
	var entry: Dictionary = {"t": duration, "mods": mods.duplicate()}
	if absorb > 0.0:
		entry["absorb"] = absorb
		entry["absorb_max"] = absorb
	hero.buffs[source] = entry
	Game.set_runtime_mods("buff:" + source, mods)


func cast_shout_mods(source: String, mods: Dictionary, duration: float, party: bool = true) -> void:
	_skill_apply_buff(source, mods, duration)
	if party:
		for a in actors:
			if a.team == 1 and not a.is_dead and not a.is_dead:
				pass


func heal_ally(a: Actor, amount: float) -> void:
	if a == null or a.is_dead:
		return
	if a.team == 0:
		_heal_hero(amount)
	else:
		a.hp = minf(a.max_hp, a.hp + amount)
		a.flash_bars()


func _hero_death_sound() -> void:
	Audio.sfx("death2", 0.05, -2.0)


func _heal_fx(a: Actor) -> void:
	_fx_nova_visual(a.position, 1.4, Color(0.6, 0.95, 0.6), "poison")
	FX3D.burst(fx_root, a.position + Vector3(0, 1.0, 0), Color(0.7, 1.0, 0.7), 14, 2.5, 0.8, 0.25, "p_glow_green.png", Vector3(0, 2.0, 0), true)


func _debug_spawn_mobs_near_hero(n: int) -> void:
	if hero == null or in_town or map.is_empty():
		return
	var pool: Array = area.get("monsters", [])
	if pool.is_empty():
		pool = ["fallen"]
	var ht: Vector2i = world_to_tile(hero.position)
	var spawned := 0
	for _k in n:
		for _tries in 30:
			var ox: int = rng.randi_range(2, 4) * (1 if rng.randf() < 0.5 else -1)
			var oy: int = rng.randi_range(2, 3) * (1 if rng.randf() < 0.5 else -1)
			var nx: int = ht.x + ox
			var ny: int = ht.y + oy
			if _tile_free(nx, ny):
				var a: Actor = _spawn_monster(str(pool[rng.randi_range(0, pool.size() - 1)]), Vector2i(nx, ny))
				if a != null:
					a.state = "idle"
					a.aggro_range = 1.5
					a.home = a.position
				spawned += 1
				break
		if spawned >= n:
			break


# ===========================================================================
# whirlwind / charge states for the hero
# ===========================================================================
func start_hero_whirlwind(vals: Dictionary, skill_id: String, lvl: int, dirv: Vector3) -> void:
	hero.spin_t = float(vals.get("duration", 1.4))
	hero.spin_tick = 0.0
	hero.spin_skill = skill_id
	hero.spin_level = lvl
	hero.spin_vals = vals.duplicate()
	hero.spin_dir = dirv
	hero.skill_cds[skill_id] = maxf(float(hero.skill_cds.get(skill_id, 0.0)), float(vals.get("duration", 1.4)) + 0.3)
	if dirv.length() > 0.1:
		var goal: Vector3 = hero.position + dirv.normalized() * 7.0
		var gt := world_to_tile(goal)
		if not _tile_free(gt.x, gt.y):
			gt = _nearest_free_tile(gt, 20)
		hero.path = find_path(hero.position, tile_center(gt.x, gt.y))
		hero.has_move_target = true


func _hero_whirlwind_tick(delta: float) -> void:
	hero.spin_tick -= delta
	if hero.model:
		hero.model.rotate_y(delta * 14.0)
	if hero.spin_tick <= 0.0:
		hero.spin_tick = float(hero.spin_vals.get("tick", 0.18))
		var mult: float = float(hero.spin_vals.get("mult", 0.8))
		var dmg := _hero_outgoing_damage(mult, [])
		var radius: float = float(hero.spin_vals.get("radius", 100.0)) / 40.0 + 0.7
		var opts := {"attack": true, "crit": float(Game.character["derived"].get("crit", 5.0))}
		for a in actors:
			if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead and hero.dist_to(a.position) <= radius + a.radius:
				_apply_damage(hero, a, dmg, opts)
		FX3D.burst(fx_root, hero.position + Vector3(0, 1.0, 0), Color(0.85, 0.85, 0.9), 5, 5.0, 0.3, 0.22, "p_spark.png", Vector3(0, 0, 0), true)
	if hero.spin_t <= 0.0:
		if hero.model:
			hero.model.rotation.y = 0.0
		hero.spin_t = 0.0
		hero.path.clear()
		hero.model.set_move(0.0)


func start_hero_charge(target: Actor, _vals: Dictionary, skill_id: String) -> void:
	if target == null or not is_instance_valid(target):
		return
	var dist: float = hero.dist_to(target.position)
	hero.face_point(target.position)
	hero.charge_t = clampf((dist - 1.4) / 16.0, 0.1, 0.45)
	hero.charge_target = target
	hero.charge_skill = skill_id
	hero.charge_from = hero.position
	hero.path.clear()
	hero.model.play_action("attack", 0.4, "melee")
	Audio.sfx("shout", 0.05, -12.0)


func _hero_charge_tick(delta: float) -> void:
	var t: Actor = hero.charge_target
	if t == null or not is_instance_valid(t) or t.is_dead:
		hero.charge_t = 0.0
		return
	var dirv: Vector3 = t.position - hero.position
	dirv.y = 0.0
	var d: float = dirv.length()
	if d <= 2.1 or hero.charge_t <= 0.0:
		hero.charge_t = 0.0
		hero.face_point(t.position)
		var lvl := Game.skill_level(hero.charge_skill)
		var vals := SkillsDB.raw_values(hero.charge_skill, lvl, Game.base_skill_levels())
		var pd := _hero_outgoing_damage(float(vals.get("mult", 1.2)), [], float(vals.get("ed_bonus", 0.0)))
		var opts := {"attack": true, "crit": float(Game.character["derived"].get("crit", 5.0)), "knockback": 1.0}
		_apply_damage(hero, t, pd, opts)
		Audio.sfx("hit3", 0.1)
		FX3D.burst(fx_root, t.position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.6), 16, 4.5, 0.45, 0.3, "p_ember.png", Vector3(0, -4, 0), true)
		return
	var step: Vector3 = dirv / d * minf(d, 17.0 * delta)
	var nt: Vector2i = world_to_tile(hero.position + step)
	if not _tile_free(nt.x, nt.y):
		hero.charge_t = 0.0
		return
	hero.position = hero.position + step
	hero.position.y = TerrainBuilder.cell_height(map, nt.x, nt.y)
	hero.yaw_target = atan2(dirv.x, dirv.z)
	hero.model.set_move(1.0)


# ===========================================================================
# SIDE QUESTS: quest items, assembling recipes, captive NPCs
# ===========================================================================
func _prepare_quest_area() -> void:
	_prepare_quest_items()
	_prepare_quest_npcs()


func _quest_spawn_allowed(qid: String, q: Dictionary) -> bool:
	var st: int = _quest_state(qid)
	if st == 1:
		return true
	if st == 0 and str(q.get("giver", "")) == "":
		for rq in q.get("req_quests", []):
			if _quest_state(str(rq)) < 3:
				return false
		return true
	return false


func _count_item(base: String) -> int:
	var n := 0
	for it in Game.character["inv"]:
		if it is Dictionary and str(it.get("base", "")) == base:
			n += 1
	for it in Game.character.get("stash", []):
		if it is Dictionary and str(it.get("base", "")) == base:
			n += 1
	return n


func _remove_one_item(base: String) -> bool:
	for it in Game.character["inv"]:
		if it is Dictionary and str(it.get("base", "")) == base:
			Game.character["inv"].erase(it)
			Game.inventory_changed.emit()
			return true
	for it in Game.character.get("stash", []):
		if it is Dictionary and str(it.get("base", "")) == base:
			Game.character["stash"].erase(it)
			Game.inventory_changed.emit()
			return true
	return false


func _consume_consumable(base: String) -> bool:
	for i in 4:
		var b = Game.character["belt"][i]
		if b is Dictionary and str(b.get("base", "")) == base:
			Game.character["belt"][i] = null
			Game.inventory_changed.emit()
			return true
	for it in Game.character["inv"]:
		if it is Dictionary and str(it.get("base", "")) == base:
			Game.character["inv"].erase(it)
			Game.inventory_changed.emit()
			return true
	return false


func _prepare_quest_items() -> void:
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		var obj: Dictionary = q.get("objective", {})
		var typ: String = str(obj.get("type", ""))
		if typ == "pickup_item":
			if str(obj.get("area", "")) == area_id:
				_try_spawn_quest_item(qid, q, str(obj.get("item", "")))
		elif typ == "assemble":
			var spawn: Dictionary = obj.get("spawn", {})
			for base in spawn:
				if str(spawn[base]) == area_id:
					_try_spawn_quest_item(qid, q, str(base))


func _try_spawn_quest_item(qid: String, q: Dictionary, base: String) -> void:
	if base == "" or not _quest_spawn_allowed(qid, q):
		return
	if _count_item(base) > 0:
		return
	for wi in world_items:
		var wit = wi.get("item", null)
		if wit is Dictionary and str(wit.get("base", "")) == base:
			return
	var cy: int = int(map.h / 2)
	var cx: int = int(map.w / 2)
	var t := _nearest_free_tile(Vector2i(cx, cy), 10)
	spawn_ground_item(ItemGen.make_quest_item(base), tile_center(t.x, t.y), false)


func _prepare_quest_npcs() -> void:
	for qid in QuestDB.QUESTS:
		if _quest_state(qid) != 1:
			continue
		var q: Dictionary = QuestDB.QUESTS[qid]
		var spawns: Array = q.get("npc_spawns", [])
		var flags: Array = Game.character["quests"].get(qid, {}).get("flags", [])
		for i in spawns.size():
			if flags.has(i):
				continue
			var sp: Dictionary = spawns[i]
			if str(sp.get("area", "")) != area_id:
				continue
			var sx: int = clampi(int(map.w / 2) + int(sp.get("dx", 0)), 3, int(map.w) - 4)
			var sy: int = clampi(int(map.h / 2) + int(sp.get("dy", 0)), 3, int(map.h) - 4)
			var t := _nearest_free_tile(Vector2i(sx, sy), 8)
			map.npcs.append({"id": str(sp.get("npc", "")), "tx": t.x, "ty": t.y, "qid": qid, "qindex": i})


func _quest_check_progress(qid: String) -> void:
	var q: Dictionary = QuestDB.QUESTS.get(qid, {})
	if q.is_empty() or _quest_state(qid) != 1:
		return
	var obj: Dictionary = q.get("objective", {})
	match str(obj.get("type", "")):
		"pickup_item":
			var cnt: int = _count_item(str(obj.get("item", "")))
			Game.character["quests"][qid]["progress"] = mini(cnt, int(obj.get("count", 1)))
			if cnt >= int(obj.get("count", 1)):
				_complete_objective(qid, q)
		"assemble":
			var parts: Array = obj.get("parts", [])
			var keep: Array = obj.get("keep", [])
			for p in parts:
				if _count_item(str(p)) < 1:
					return
			for p2 in parts:
				if not keep.has(p2):
					_remove_one_item(str(p2))
			var res_id: String = str(obj.get("result", ""))
			if res_id != "":
				var res_it: Dictionary = ItemGen.make_quest_item(res_id)
				if not res_it.is_empty():
					if not Game.add_item(res_it, "inv"):
						var hp: Vector3 = tile_center(int(map.w / 2), int(map.h / 2))
						if hero != null:
							hp = hero.position
						_drop_item_at(res_it, hp)
					message.emit("合成了：" + ItemGen.display_name(res_it))
					Audio.sfx("quest", 0.02, -8.0)
			_complete_objective(qid, q)


func _on_item_picked(item: Dictionary) -> void:
	var base: String = str(item.get("base", ""))
	if base == "":
		return
	for qid in QuestDB.QUESTS:
		if _quest_state(qid) != 0:
			continue
		var q: Dictionary = QuestDB.QUESTS[qid]
		if str(q.get("giver", "")) != "":
			continue
		var obj: Dictionary = q.get("objective", {})
		var match_item := false
		if str(obj.get("type", "")) == "pickup_item" and str(obj.get("item", "")) == base:
			match_item = true
		elif str(obj.get("type", "")) == "assemble":
			for p in obj.get("parts", []):
				if str(p) == base:
					match_item = true
		if match_item and can_start_quest(qid):
			start_quest(qid)
	for qid2 in QuestDB.QUESTS:
		if _quest_state(qid2) == 1:
			_quest_check_progress(qid2)


func _quest_mark_npc_rescued(qid: String, a: Actor) -> void:
	var qi: int = 0
	if a != null and is_instance_valid(a):
		qi = int(a.get_meta("quest_index", 0))
	var qs: Dictionary = Game.character["quests"].get(qid, {})
	if qs.is_empty():
		return
	if not qs.has("flags"):
		qs["flags"] = []
	var fl: Array = qs["flags"]
	if not fl.has(qi):
		fl.append(qi)
	qs["progress"] = fl.size()
	if a != null and is_instance_valid(a):
		actors.erase(a)
		a.queue_free()


func on_interact_frozen_anya(a: Actor) -> bool:
	if _quest_state("q23_prison") != 1:
		return false
	if not _consume_consumable("potion_thawing"):
		message.emit("她需要一瓶解冻药剂……（哈洛加斯的马拉有售）")
		return false
	Audio.sfx("pickup", 0.04, -8.0)
	_quest_mark_npc_rescued("q23_prison", a)
	var q: Dictionary = QuestDB.QUESTS["q23_prison"]
	_complete_objective("q23_prison", q)
	message.emit("安雅得救了！回到哈洛加斯向马拉复命。")
	return true


func on_interact_barbarian(a: Actor) -> bool:
	if _quest_state("q22_rescue") != 1:
		message.emit("……他警惕地看着你。")
		return false
	_quest_mark_npc_rescued("q22_rescue", a)
	var q: Dictionary = QuestDB.QUESTS["q22_rescue"]
	var need: int = int(q.get("objective", {}).get("count", 3))
	var prog: int = int(Game.character["quests"]["q22_rescue"].get("progress", 0))
	Audio.sfx("pickup", 0.04, -8.0)
	message.emit("已解救 %d/%d 名野蛮人。" % [prog, need])
	if prog >= need:
		_complete_objective("q22_rescue", q)
	return true


func _quest_monster_hooks(a: Actor) -> void:
	if a.id == "hephasto" and _quest_state("q20_hellforge") == 1 and _count_item("hellforge_hammer") == 0:
		var hi: Dictionary = ItemGen.make_quest_item("hellforge_hammer")
		if not hi.is_empty():
			_drop_item_at(hi, a.position)
			message.emit("海法斯托丢下了地狱熔炉之锤。")
	# Countess: rune drops every kill (tier scales with difficulty)
	if a.id == "the_countess":
		var lo: int = diff * 8
		var hi2: int = mini(lo + rng.randi_range(5, 9), ItemsDB.RUNE_ORDER.size() - 1)
		for _i in rng.randi_range(2, 3):
			var ridx: int = clampi(rng.randi_range(lo, hi2), 0, ItemsDB.RUNE_ORDER.size() - 1)
			_drop_item_at(ItemGen.make_rune(str(ItemsDB.RUNE_ORDER[ridx]).replace("rune_", "")), a.position + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)))
		message.emit("女伯爵掉落了符文。")
	# act bosses: essence (first kill per difficulty) + rare unique charms
	var ess_map: Dictionary = {"andariel": "essence_andariel", "duriel": "essence_duriel", "mephisto": "essence_mephisto", "diablo": "essence_diablo", "baal": "essence_baal"}
	if ess_map.has(a.id):
		var dk: String = "ess_%s_%d" % [a.id, diff]
		var unl: Dictionary = Game.character.get("unlocks", {})
		Game.character["unlocks"] = unl
		if not bool(unl.get(dk, false)):
			unl[dk] = true
			_drop_item_at(ItemGen.base_item(str(ess_map[a.id])), a.position + Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)))
			message.emit("Boss 掉落：%s" % str(ItemsDB.BASES[ess_map[a.id]]["name"]))
		if rng.randf() < 0.06:
			_drop_item_at(ItemGen.make_unique("gheeds_fortune"), a.position + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(1.0, 1.8)))
		if a.id == "diablo" and rng.randf() < 0.08:
			_drop_item_at(ItemGen.make_unique("annihilus"), a.position + Vector3(1.4, 0, 0))
		if a.id == "baal" and rng.randf() < 0.08:
			_drop_item_at(ItemGen.make_unique("hellfire_torch"), a.position + Vector3(-1.4, 0, 0))


func _make_super_unique(a: Actor, su: Dictionary) -> void:
	_make_unique(a, a.id)
	a.display_name = str(su.get("name", a.display_name))
	a.unique_title = str(su.get("title", a.unique_title))
	if su.has("tint") or su.has("scale"):
		var tt = su.get("tint", null)
		var tc: Color = a.tint
		if tt is Array and tt.size() >= 3:
			tc = Color(float(tt[0]), float(tt[1]), float(tt[2]))
		var tdef: Dictionary = a.type_def
		var sc0: float = float(tdef.get("scale", 1.0))
		var sc: float = float(su.get("scale", sc0))
		if a.model and is_instance_valid(a.model):
			a.model.queue_free()
			a.model = CharBuilder.build(a.sprite_name, tc, sc * 1.15)
			a.add_child(a.model)
			a.tint = tc
			a.height = maxf(1.3, a.model.scale.y * 1.85) * 1.12
	if a.name_label:
		a.name_label.text = a.display_name
		a.name_label.modulate = Color(1.0, 0.72, 0.3)
		a.name_label.position.y = a.height + 0.58
	a.aggro_range = maxf(a.aggro_range, 9.5)
