class_name WorldDB
## The campaign: 5 acts, town hubs, wilderness and dungeon chains.

const ACT_NAMES := {
	1: "第一幕 · 黑暗流亡", 2: "第二幕 · 沙漠的秘密", 3: "第三幕 · 丛林之狱",
	4: "第四幕 · 群魔堡垒", 5: "第五幕 · 毁灭之王",
}
const ACT_TOWNS := {1: "rogue_encampment", 2: "lut_gholein", 3: "kurast_docks", 4: "pandemonium_fortress", 5: "harrogath"}
const ACT_HUB_NPC := {1: "warriv", 2: "meshif", 3: "ormus", 4: "tyrael", 5: "malah"}
const ACT_BOSS_QUEST := {1: "q5_andariel", 2: "q6_duriel", 3: "q7_mephisto", 4: "q8_diablo", 5: "q9_baal"}
const DIFFICULTY_NAMES := ["普通", "噩梦", "地狱"]
const DIFFICULTY_COLORS := [Color(0.85, 0.82, 0.72), Color(0.95, 0.75, 0.35), Color(0.9, 0.35, 0.3)]

static var AREAS: Dictionary = {}

static func _static_init() -> void:
	_build()

static func area(id: String) -> Dictionary:
	return AREAS.get(id, {})

static func town_of_act(act: int) -> String:
	return ACT_TOWNS.get(act, "rogue_encampment")

static func _a(id: String, name: String, act: int, kind: String, lvl: int, size: Array, biome: Dictionary, extra: Dictionary = {}) -> void:
	var d := {"id": id, "name": name, "act": act, "kind": kind, "level": lvl, "size": size, "biome": biome,
		"exits": [], "waypoint": false, "music": "music_wild" if kind == "wild" else ("music_town" if kind == "town" else "music_dungeon"),
		"count": 26, "monsters": [], "uniques": 1}
	for k in extra:
		d[k] = extra[k]
	AREAS[id] = d

static func _b(ground: String, extra: Dictionary = {}) -> Dictionary:
	var d := {"ground": ground, "second": "", "wall": "", "trees": [], "props": [],
		"decor": 0.25, "trees_density": 0.06, "water": "", "water_amount": 0.0, "particles": "",
		"modulate": Color(1, 1, 1), "plaza": ground, "path": "dirt"}
	for k in extra:
		d[k] = extra[k]
	return d

static func _build() -> void:
	# ============================================================== TOWNS
	_a("rogue_encampment", "罗格营地", 1, "town", 1, [50, 50],
		_b("grass", {"plaza": "cobble", "path": "dirt", "second": "cobble", "trees": ["tree_oak", "tree_pine", "tree_oak2", "bush1", "bush2", "bush_flower"],
			"props": ["crate1", "barrel1", "barrel2", "cart1", "signpost"], "particles": "", "modulate": Color(0.94, 0.88, 0.9)}),
		{"npcs": ["akara", "kashya", "charsi", "gheed", "warriv"], "waypoint": true, "music": "music_town",
		"exits": [{"to": "blood_moor", "dir": "south"}], "town_style": "camp", "count": 0})
	_a("lut_gholein", "鲁·高因", 2, "town", 1, [50, 50],
		_b("sand", {"plaza": "sand_cobble", "path": "sand", "second": "sand_cobble", "trees": ["tree_palm", "bush3", "bush4"],
			"props": ["crate1", "barrel1", "cart1", "signpost", "banner"], "modulate": Color(0.96, 0.88, 0.78)}),
		{"npcs": ["fara", "drognan", "lysander", "greiz", "atma", "meshif"], "waypoint": true, "music": "music_desert",
		"exits": [{"to": "rocky_waste", "dir": "north"}], "town_style": "desert", "count": 0})
	_a("kurast_docks", "库拉斯特海港", 3, "town", 1, [50, 50],
		_b("wood", {"plaza": "wood", "path": "jungle", "second": "jungle_cobble", "trees": ["tree_palm", "tree_swamp", "bush1"],
			"props": ["crate1", "barrel1", "barrel2", "cart1", "banner"], "modulate": Color(0.82, 0.9, 0.86)}),
		{"npcs": ["ormus", "hratli", "alkor", "natalya", "meshif"], "waypoint": true, "music": "music_wild",
		"exits": [{"to": "spider_forest", "dir": "east"}], "town_style": "docks", "count": 0})
	_a("pandemonium_fortress", "群魔堡垒", 4, "town", 1, [46, 46],
		_b("hell_stone", {"second": "hell_stone", "plaza": "hell_stone", "path": "stone", "props": ["banner", "pillar1", "pillar2", "torch", "torch"], "modulate": Color(0.86, 0.78, 0.78)}),
		{"npcs": ["tyrael", "halbu", "jamella"], "waypoint": true, "music": "music_hell",
		"exits": [{"to": "outer_steppes", "dir": "south"}], "town_style": "fortress", "count": 0})
	_a("harrogath", "哈洛加斯", 5, "town", 1, [50, 50],
		_b("snow_stone", {"plaza": "snow_stone", "path": "snow", "second": "snow", "trees": ["tree_snowpine1", "tree_snowpine2", "tree_snowdead", "rock_snow"],
			"props": ["crate1", "barrel1", "banner", "torch"], "particles": "snow", "modulate": Color(0.86, 0.92, 1.0)}),
		{"npcs": ["larzuk", "malah", "qual_kehq", "anya", "nihlathak"], "waypoint": true, "music": "music_wild",
		"exits": [{"to": "bloody_foothills", "dir": "north"}], "town_style": "north", "count": 0})

	# ============================================================== ACT 1
	var g1 := {"trees": ["tree_oak", "tree_oak2", "tree_pine", "tree_dead", "bush1", "bush2", "bush_flower", "tuft1", "rock1", "rock2"], "props": ["tuft1", "tuft2", "mushroom1", "bones1", "bush3"]}
	var b1 := _b("grass", {"second": "dirt", "trees": g1["trees"], "props": g1["props"], "modulate": Color(1.0, 1.0, 1.0)})
	_a("blood_moor", "鲜血荒地", 1, "wild", 2, [66, 66], b1,
		{"monsters": ["fallen", "fallen_shaman", "zombie", "quill_rat", "blood_hawk"], "count": 26, "uniques": 1,
		"exits": [{"to": "rogue_encampment", "req_act_progress": false}, {"to": "den_of_evil", "label": "邪恶洞窟"}, {"to": "cold_plains"}], "music": "music_wild"})
	_a("den_of_evil", "邪恶洞窟", 1, "dungeon", 3, [46, 46],
		_b("cave", {"wall": "cave", "props": ["stalagmite1", "stalagmite2", "rock1", "rock3", "barrel1", "chest1", "bones1", "bush4"], "modulate": Color(0.66, 0.62, 0.64), "trees": [], "trees_density": 0.0}),
		{"monsters": ["fallen", "fallen_shaman", "zombie", "carver", "quill_rat"], "count": 40, "boss": {"type": "corpsefire", "name": "尸火", "unique": true},
		"exits": [{"to": "blood_moor"}], "uniques": 0, "special": "den", "music": "music_dungeon"})
	_a("cold_plains", "冰冷之原", 1, "wild", 4, [66, 66], b1,
		{"monsters": ["fallen", "carver", "fallen_shaman", "rogue_hunter", "moon_clan", "quill_rat"], "count": 30, "uniques": 2,
		"exits": [{"to": "blood_moor"}, {"to": "burial_grounds"}, {"to": "stony_field"}], "waypoint": true})
	_a("burial_grounds", "埋骨之地", 1, "wild", 6, [52, 52],
		_b("grass", {"second": "cobble", "trees": ["tree_dead1", "tree_dead2", "tree_oak", "bush1", "bush3"], "props": ["tombstone1", "tombstone2", "tombstone3", "tombstone4", "sarcophagus", "skull1", "bones1", "bones2"],
			"modulate": Color(0.9, 0.9, 0.98), "graveyard": true}),
		{"monsters": ["zombie", "hungry_dead", "rogue_hunter", "skeleton", "blood_hawk"], "count": 22, "uniques": 1,
		"boss": {"type": "blood_raven", "name": "血鸦", "unique": true}, "exits": [{"to": "cold_plains"}], "music": "music_dungeon"})
	_a("stony_field", "石块旷野", 1, "wild", 6, [66, 66],
		_b("grass", {"second": "dirt", "trees": ["tree_dead1", "tree_dead2", "tree_oak", "rock1", "boulder1", "boulder2", "bush1", "bush3"],
			"props": ["rubble1", "pillar2", "tuft1", "skull1"], "modulate": Color(0.95, 0.93, 0.96)}),
		{"monsters": ["moon_clan", "fallen_shaman", "quill_rat", "brute", "rogue_hunter"], "count": 28, "uniques": 2,
		"exits": [{"to": "cold_plains"}, {"to": "dark_wood"}, {"to": "tristram", "req_quest": "q3_cain", "req_state": 1, "exit_prop": "cairn", "label": "石冢"}],
		"waypoint": true, "special": "cairn"})
	_a("tristram", "崔斯特瑞姆", 1, "wild", 7, [42, 42],
		_b("grass", {"second": "cobble", "trees": ["tree_dead1", "tree_dead2", "tree_oak4", "bush3", "bush4"], "props": ["rubble1", "rubble2", "pillar2", "tombstone1", "tombstone2", "crate2", "barrel2", "cart1", "bones1", "signpost", "sarcophagus"],
			"modulate": Color(0.82, 0.82, 0.9), "ruins": true, "trees_density": 0.03}),
		{"monsters": ["carver", "devilkin_shaman", "skeleton", "zombie", "rogue_hunter"], "count": 20, "uniques": 1,
		"exits": [{"to": "stony_field", "exit_prop": "portal_red", "label": "离开崔斯特瑞姆"}], "waypoint": true,
		"npcs_extra": ["cain_tristram"], "special": "tristram", "music": "music_dungeon"})
	_a("dark_wood", "黑暗森林", 1, "wild", 8, [62, 62],
		_b("grass", {"second": "dirt", "trees": ["tree_oak", "tree_oak2", "tree_pine", "tree_dead1", "tree_swamp", "bush1", "bush2", "bush3", "mushroom1"], "trees_density": 0.11,
			"props": ["tuft1", "mushroom2", "bones1"], "modulate": Color(0.84, 0.9, 0.86)}),
		{"monsters": ["night_clan", "brute", "devilkin_shaman", "giant_spider", "spike_fiend"], "count": 30, "uniques": 2,
		"boss": {"type": "moon_clan", "name": "树头木拳", "unique": true, "optional": true},
		"exits": [{"to": "stony_field"}, {"to": "black_marsh"}], "waypoint": true})
	_a("black_marsh", "黑色荒地", 1, "wild", 10, [66, 66],
		_b("grass", {"second": "dirt", "trees": ["tree_swamp", "tree_dead1", "tree_dead2", "tree_oak3", "bush3", "bush4"], "water": "swamp", "water_amount": 0.16,
			"modulate": Color(0.82, 0.86, 0.84)}),
		{"monsters": ["fetish", "flayer_shaman", "giant_spider", "thorned_hulk", "carrion_bird", "death_clan"], "count": 32, "uniques": 2,
		"exits": [{"to": "dark_wood"}, {"to": "forgotten_tower", "label": "被遗忘的高塔"}, {"to": "tamoe_highland"}], "waypoint": true})
	_a("forgotten_tower", "被遗忘的高塔", 1, "dungeon", 11, [34, 34],
		_b("wood", {"wall": "tower", "props": ["barrel1", "barrel2", "crate1", "chest1", "web", "rubble1", "torch"], "modulate": Color(0.6, 0.58, 0.68)}),
		{"monsters": ["rogue_hunter", "rogue_stalker", "bone_warrior", "flayer_shaman"], "count": 26, "boss": {"type": "the_countess", "name": "女伯爵", "unique": true},
		"exits": [{"to": "black_marsh"}], "uniques": 0, "music": "music_dungeon"})
	_a("tamoe_highland", "泰摩高地", 1, "wild", 12, [62, 62],
		_b("grass", {"second": "cobble", "trees": ["tree_oak", "tree_dead1", "bush1", "bush3", "rock1"], "props": ["rubble1", "rubble2", "pillar2", "tuft1", "bones1"],
			"modulate": Color(0.9, 0.88, 0.92), "ruins": true}),
		{"monsters": ["death_clan", "skeleton", "rogue_hunter", "brute", "spike_fiend"], "count": 30, "uniques": 2,
		"exits": [{"to": "black_marsh"}, {"to": "outer_cloister", "label": "外侧回廊"}], "waypoint": true})
	_a("outer_cloister", "外侧回廊", 1, "dungeon", 13, [48, 48],
		_b("stone", {"wall": "crypt", "props": ["pillar1", "pillar2", "rubble1", "bones1", "tombstone1", "torch", "chest1"], "modulate": Color(0.6, 0.6, 0.72)}),
		{"monsters": ["bone_warrior", "rogue_stalker", "death_clan", "skeleton_archer"], "count": 30,
		"exits": [{"to": "tamoe_highland"}, {"to": "barracks"}], "waypoint": true})
	_a("barracks", "兵营", 1, "dungeon", 14, [48, 48],
		_b("stone", {"wall": "crypt", "props": ["barrel1", "crate1", "chest1", "pillar1", "torch", "rubble1"], "modulate": Color(0.58, 0.58, 0.7)}),
		{"monsters": ["bone_warrior", "rogue_stalker", "bone_archer", "brute"], "count": 34,
		"exits": [{"to": "outer_cloister"}, {"to": "jail"}]})
	_a("jail", "监牢", 1, "dungeon", 14, [48, 48],
		_b("stone", {"wall": "crypt", "props": ["rubble1", "bones1", "pillar2", "torch", "barrel1"], "modulate": Color(0.56, 0.56, 0.68)}),
		{"monsters": ["bone_warrior", "rogue_stalker", "skeleton_archer", "brute"], "count": 36,
		"exits": [{"to": "barracks"}, {"to": "catacombs_1"}]})
	var cat_mon := ["rogue_stalker", "zombie", "bone_warrior", "death_clan", "devilkin_shaman"]
	_a("catacombs_1", "地下墓穴一层", 1, "dungeon", 15, [48, 48],
		_b("stone", {"wall": "crypt", "props": ["sarcophagus", "tombstone1", "tombstone3", "bones1", "skull1", "web", "torch", "pillar1"], "modulate": Color(0.56, 0.55, 0.66)}),
		{"monsters": cat_mon, "count": 32, "exits": [{"to": "jail"}, {"to": "catacombs_2"}]})
	_a("catacombs_2", "地下墓穴二层", 1, "dungeon", 16, [48, 48],
		_b("stone", {"wall": "crypt", "props": ["sarcophagus", "tombstone2", "bones2", "skull1", "web", "torch", "pillar2", "chest1"], "modulate": Color(0.54, 0.54, 0.65)}),
		{"monsters": cat_mon + ["brute"], "count": 34, "exits": [{"to": "catacombs_1"}, {"to": "catacombs_3"}]})
	_a("catacombs_3", "地下墓穴三层", 1, "dungeon", 17, [48, 48],
		_b("stone", {"wall": "catacomb", "props": ["sarcophagus", "tombstone4", "bones1", "web", "torch", "chest1"], "modulate": Color(0.52, 0.52, 0.64)}),
		{"monsters": cat_mon + ["brute"], "count": 34, "exits": [{"to": "catacombs_2"}, {"to": "andariels_lair"}]})
	_a("andariels_lair", "地下墓穴四层", 1, "dungeon", 18, [44, 44],
		_b("stone", {"wall": "catacomb", "props": ["sarcophagus", "bones1", "bones2", "skull1", "web", "torch", "pillar1"], "modulate": Color(0.54, 0.5, 0.66)}),
		{"monsters": ["rogue_stalker", "bone_warrior", "devilkin_shaman"], "count": 14, "boss": {"type": "andariel", "name": "安达利尔", "unique": true},
		"exits": [{"to": "catacombs_3"}], "uniques": 0, "music": "music_boss"})

	# ============================================================== ACT 2
	var d2 := _b("sand", {"second": "sand_cobble", "trees": ["tree_palm", "tree_dead1", "rock2", "rock4", "boulder1", "bush4"], "props": ["tuft_dry", "bones1", "skull1", "rubble1", "rubble2"],
		"particles": "dust", "modulate": Color(0.98, 0.93, 0.86), "trees_density": 0.025})
	_a("rocky_waste", "碎石荒地", 2, "wild", 15, [62, 62], d2,
		{"monsters": ["sand_maggot", "scarab", "bandit", "vulture", "mummy"], "count": 30, "uniques": 2,
		"exits": [{"to": "lut_gholein"}, {"to": "dry_hills"}], "music": "music_desert"})
	_a("dry_hills", "干燥高地", 2, "wild", 16, [64, 64],
		_b("sand", {"second": "dirt", "trees": ["tree_palm", "tree_dead1", "rock2", "rock3", "boulder1", "boulder2"], "props": ["rubble1", "bones1", "skull1", "tuft_dry"],
			"particles": "dust", "modulate": Color(0.96, 0.9, 0.82), "trees_density": 0.02}),
		{"monsters": ["sand_maggot", "rock_worm", "bandit", "vulture", "scarab", "desert_archer"], "count": 30, "uniques": 2,
		"exits": [{"to": "rocky_waste"}, {"to": "far_oasis"}, {"to": "lost_city"}], "waypoint": true, "music": "music_desert"})
	_a("far_oasis", "遥远的绿洲", 2, "wild", 17, [56, 56],
		_b("sand", {"second": "dirt", "water": "water", "water_amount": 0.13, "trees": ["tree_palm", "tree_palm", "bush1", "bush2", "rock2"], "props": ["tuft1", "bones1"],
			"modulate": Color(0.95, 0.95, 0.88), "trees_density": 0.03}),
		{"monsters": ["sand_maggot", "mummy", "bandit", "desert_archer", "vulture", "carrion_bird"], "count": 26, "uniques": 2,
		"boss": {"type": "scarab", "name": "毒牙", "unique": true, "optional": true, "tint": [0.7, 0.95, 0.7]},
		"exits": [{"to": "dry_hills"}, {"to": "lost_city"}], "waypoint": true, "music": "music_desert"})
	_a("lost_city", "遗失的城市", 2, "wild", 18, [62, 62],
		_b("sand", {"second": "sand_cobble", "trees": ["tree_palm", "tree_dead1", "bush4"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "signpost", "tombstone2", "bones2"],
			"ruins": true, "particles": "dust", "modulate": Color(0.94, 0.9, 0.82), "trees_density": 0.02}),
		{"monsters": ["mummy", "scarab", "death_beetle", "bandit", "vulture", "desert_archer"], "count": 30, "uniques": 2,
		"exits": [{"to": "far_oasis"}, {"to": "dry_hills"}, {"to": "valley_of_snakes", "label": "群蛇峡谷"}], "waypoint": true, "music": "music_desert"})
	_a("valley_of_snakes", "群蛇峡谷", 2, "wild", 19, [56, 56],
		_b("sand", {"second": "dirt", "trees": ["tree_dead1", "tree_dead2", "rock3", "stalagmite3", "boulder1"], "props": ["rubble1", "bones1", "skull1", "stalagmite1"],
			"modulate": Color(0.9, 0.85, 0.8), "trees_density": 0.02}),
		{"monsters": ["mummy", "bandit", "vulture", "scarab", "desert_archer", "rock_worm"], "count": 28, "uniques": 2,
		"exits": [{"to": "lost_city"}, {"to": "arcane_sanctuary", "label": "神秘避难所"}, {"to": "tal_rashas_chamber", "label": "塔·拉夏的墓室"}], "waypoint": true, "music": "music_desert"})
	_a("arcane_sanctuary", "神秘避难所", 2, "dungeon", 19, [44, 44],
		_b("stone", {"wall": "crypt", "props": ["pillar1", "pillar2", "torch", "banner", "rubble1"], "modulate": Color(0.56, 0.56, 0.76)}),
		{"monsters": ["ghost", "bone_warrior", "bone_archer"], "count": 22, "boss": {"type": "summoner", "name": "召唤者", "unique": true},
		"exits": [{"to": "valley_of_snakes"}, {"to": "tal_rashas_chamber"}], "uniques": 0, "music": "music_dungeon"})
	_a("tal_rashas_chamber", "塔·拉夏的墓室", 2, "dungeon", 20, [36, 36],
		_b("stone", {"wall": "catacomb", "props": ["pillar1", "pillar2", "sarcophagus", "bones1", "torch", "rubble1"], "modulate": Color(0.52, 0.5, 0.68)}),
		{"monsters": ["ghost", "mummy"], "count": 8, "boss": {"type": "duriel", "name": "都瑞尔", "unique": true},
		"exits": [{"to": "valley_of_snakes"}], "uniques": 0, "music": "music_boss"})

	# ============================================================== ACT 3
	var j3 := _b("jungle", {"second": "dirt", "trees": ["tree_swamp", "tree_palm", "tree_oak2", "bush1", "bush2", "bush_flower", "mushroom1", "mushroom2"],
		"props": ["tuft1", "mushroom1", "bones1", "bush4", "bush_flower2"], "particles": "leaves", "modulate": Color(0.84, 0.95, 0.85), "trees_density": 0.1})
	_a("spider_forest", "蜘蛛森林", 3, "wild", 21, [64, 64], j3,
		{"monsters": ["giant_spider", "flame_spider", "fetish", "flayer_shaman", "thorned_hulk"], "count": 32, "uniques": 2,
		"exits": [{"to": "kurast_docks"}, {"to": "great_marsh"}, {"to": "flayer_jungle"}], "waypoint": true, "music": "music_wild"})
	_a("great_marsh", "庞大湿地", 3, "wild", 22, [64, 64],
		_b("jungle", {"second": "dirt", "water": "swamp", "water_amount": 0.2, "trees": ["tree_swamp", "tree_swamp", "tree_dead1", "bush3"], "props": ["mushroom2", "bones1", "tuft1"],
			"particles": "leaves", "modulate": Color(0.78, 0.88, 0.8), "trees_density": 0.06}),
		{"monsters": ["fetish", "flayer", "giant_spider", "poison_spinner", "thorned_hulk", "carrion_bird"], "count": 30, "uniques": 2,
		"exits": [{"to": "spider_forest"}, {"to": "flayer_jungle"}], "waypoint": true, "music": "music_wild"})
	_a("flayer_jungle", "剥皮丛林", 3, "wild", 23, [64, 64], j3,
		{"monsters": ["fetish", "flayer_shaman", "flayer", "thorned_hulk", "giant_spider", "flame_spider"], "count": 32, "uniques": 2,
		"exits": [{"to": "spider_forest"}, {"to": "great_marsh"}, {"to": "kurast_bazaar", "label": "库拉斯特商场"}], "waypoint": true, "music": "music_wild"})
	_a("kurast_bazaar", "库拉斯特商场", 3, "wild", 24, [54, 54],
		_b("jungle_cobble", {"second": "jungle", "trees": ["tree_palm", "tree_swamp", "bush1"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "banner", "crate1", "barrel1"],
			"ruins": true, "modulate": Color(0.86, 0.92, 0.88), "trees_density": 0.02}),
		{"monsters": ["zealot", "priest", "council_member", "ghost"], "count": 28, "uniques": 2,
		"exits": [{"to": "flayer_jungle"}, {"to": "upper_kurast"}], "waypoint": true, "music": "music_wild"})
	_a("upper_kurast", "库拉斯特上层", 3, "wild", 24, [54, 54],
		_b("jungle_cobble", {"second": "stone", "trees": ["tree_palm", "tree_swamp"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "banner", "tombstone1", "signpost"],
			"ruins": true, "modulate": Color(0.84, 0.9, 0.86), "trees_density": 0.015}),
		{"monsters": ["zealot", "priest", "council_member", "ghost", "bone_warrior"], "count": 28, "uniques": 2,
		"exits": [{"to": "kurast_bazaar"}, {"to": "travincal"}], "waypoint": true, "music": "music_wild"})
	_a("travincal", "崔凡克", 3, "wild", 25, [50, 50],
		_b("stone", {"second": "jungle_cobble", "trees": ["tree_palm", "tree_swamp"], "props": ["pillar1", "pillar1", "pillar2", "banner", "rubble1", "crate1", "chest1", "sarcophagus"],
			"ruins": true, "modulate": Color(0.82, 0.86, 0.84), "trees_density": 0.015}),
		{"monsters": ["zealot", "priest", "council_member"], "count": 24, "uniques": 2,
		"exits": [{"to": "upper_kurast"}, {"to": "durance_1", "label": "憎恨的囚牢"}], "waypoint": true, "music": "music_wild"})
	_a("durance_1", "憎恨的囚牢一层", 3, "dungeon", 25, [46, 46],
		_b("stone", {"wall": "tower", "props": ["barrel1", "crate1", "chest1", "torch", "rubble1", "pillar2"], "modulate": Color(0.58, 0.56, 0.66)}),
		{"monsters": ["zealot", "priest", "grotesque", "ghost"], "count": 26, "exits": [{"to": "travincal"}, {"to": "durance_2"}]})
	_a("durance_2", "憎恨的囚牢二层", 3, "dungeon", 26, [46, 46],
		_b("stone", {"wall": "tower", "props": ["barrel1", "crate1", "chest1", "torch", "rubble1", "pillar1"], "modulate": Color(0.56, 0.54, 0.66)}),
		{"monsters": ["grotesque", "ghost", "zealot", "council_member"], "count": 28, "exits": [{"to": "durance_1"}, {"to": "durance_3"}], "waypoint": true})
	_a("durance_3", "憎恨的囚牢三层", 3, "dungeon", 27, [44, 44],
		_b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1"], "modulate": Color(0.58, 0.52, 0.68)}),
		{"monsters": ["grotesque", "ghost", "zealot"], "count": 12, "boss": {"type": "mephisto", "name": "墨菲斯托", "unique": true},
		"exits": [{"to": "durance_2"}], "uniques": 0, "music": "music_boss"})

	# ============================================================== ACT 4
	var h4 := _b("hell", {"second": "hell_stone", "trees": ["tree_dead1", "tree_dead2", "stalagmite3", "rock1", "rock3", "boulder1", "spire_cap"], "props": ["rubble1", "skull1", "bones1", "stalagmite2"],
		"particles": "embers", "modulate": Color(1.0, 0.8, 0.74), "trees_density": 0.035})
	h4["trees"] = ["tree_dead1", "tree_dead2", "stalagmite3", "rock1", "rock3", "boulder1"]
	_a("outer_steppes", "外围荒原", 4, "wild", 28, [62, 62], h4,
		{"monsters": ["doom_knight", "grotesque", "balrog", "venom_lord", "oblivion_knight"], "count": 30, "uniques": 2,
		"exits": [{"to": "pandemonium_fortress"}, {"to": "plains_of_despair"}], "music": "music_hell"})
	_a("plains_of_despair", "绝望平原", 4, "wild", 29, [62, 62], h4,
		{"monsters": ["doom_knight", "grotesque", "balrog", "balrog", "ghost", "oblivion_knight"], "count": 28, "uniques": 2,
		"boss": {"type": "izual", "name": "伊祖尔", "unique": true, "optional": true},
		"exits": [{"to": "outer_steppes"}, {"to": "city_of_the_damned"}], "waypoint": true, "music": "music_hell"})
	_a("city_of_the_damned", "诅咒之城", 4, "wild", 30, [58, 58],
		_b("hell_stone", {"second": "stone", "trees": ["tree_dead1", "tree_dead2", "rock3"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "banner", "sarcophagus", "torch", "skull1"],
			"ruins": true, "particles": "embers", "modulate": Color(0.95, 0.76, 0.72), "trees_density": 0.02}),
		{"monsters": ["doom_knight", "oblivion_knight", "balrog", "venom_lord", "grotesque"], "count": 30, "uniques": 2,
		"exits": [{"to": "plains_of_despair"}, {"to": "river_of_flame"}], "waypoint": true, "music": "music_hell"})
	_a("river_of_flame", "火焰之河", 4, "wild", 31, [64, 64],
		_b("hell", {"second": "hell_stone", "water": "lava", "water_amount": 0.18, "trees": ["tree_dead1", "stalagmite3", "rock3", "boulder2"], "props": ["rubble1", "skull1", "bones1", "stalagmite2"],
			"particles": "embers", "modulate": Color(1.0, 0.78, 0.7), "trees_density": 0.025}),
		{"monsters": ["balrog", "venom_lord", "doom_knight", "oblivion_knight", "grotesque"], "count": 30, "uniques": 2,
		"exits": [{"to": "city_of_the_damned"}, {"to": "chaos_sanctuary", "label": "混沌避难所"}], "waypoint": true, "music": "music_hell"})
	_a("chaos_sanctuary", "混沌避难所", 4, "dungeon", 32, [50, 50],
		_b("hell_stone", {"wall": "hell", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "sarcophagus"], "particles": "embers", "modulate": Color(0.82, 0.66, 0.68)}),
		{"monsters": ["doom_knight", "oblivion_knight", "venom_lord", "balrog"], "count": 22, "boss": {"type": "diablo", "name": "迪亚波罗", "unique": true},
		"exits": [{"to": "river_of_flame"}], "uniques": 0, "music": "music_boss"})

	# ============================================================== ACT 5
	var s5 := _b("snow", {"second": "snow_stone", "trees": ["tree_snowpine1", "tree_snowpine2", "tree_snowdead", "rock_snow", "rock_ice", "bush4"], "props": ["bones1", "skull1", "rubble1", "torch", "banner"],
		"particles": "snow", "modulate": Color(0.9, 0.94, 1.0), "trees_density": 0.05})
	_a("bloody_foothills", "血腥丘陵", 5, "wild", 33, [64, 64], s5,
		{"monsters": ["enslaved", "hell_carver", "vulture", "yeti", "frozen_horror"], "count": 30, "uniques": 2,
		"exits": [{"to": "harrogath"}, {"to": "frigid_highlands"}], "music": "music_wild"})
	_a("frigid_highlands", "冰冻高地", 5, "wild", 34, [64, 64], s5,
		{"monsters": ["enslaved", "succubus", "yeti", "vulture", "frozen_horror"], "count": 30, "uniques": 2,
		"boss": {"type": "shenk", "name": "申克", "unique": true, "optional": true},
		"exits": [{"to": "bloody_foothills"}, {"to": "arreat_plateau"}], "waypoint": true, "music": "music_wild"})
	_a("arreat_plateau", "亚瑞特高原", 5, "wild", 35, [64, 64], s5,
		{"monsters": ["enslaved", "yeti", "succubus", "hell_carver", "frozen_horror"], "count": 30, "uniques": 2,
		"exits": [{"to": "frigid_highlands"}, {"to": "crystalline_passage", "label": "水晶通道"}], "waypoint": true, "music": "music_wild"})
	_a("crystalline_passage", "水晶通道", 5, "dungeon", 35, [46, 46],
		_b("ice", {"wall": "ice", "props": ["stalagmite2", "rock_ice", "rubble1", "bones1", "torch"], "particles": "snow", "modulate": Color(0.62, 0.68, 0.82)}),
		{"monsters": ["frozen_horror", "yeti", "succubus", "doom_knight"], "count": 28, "exits": [{"to": "arreat_plateau"}, {"to": "glacial_trail"}]})
	_a("glacial_trail", "冰河小径", 5, "dungeon", 36, [46, 46],
		_b("ice", {"wall": "ice", "props": ["stalagmite2", "rock_ice", "rubble1", "chest1", "torch"], "particles": "snow", "modulate": Color(0.6, 0.66, 0.8)}),
		{"monsters": ["frozen_horror", "yeti", "succubus", "ghost"], "count": 28, "exits": [{"to": "crystalline_passage"}, {"to": "frozen_tundra"}], "waypoint": true})
	_a("frozen_tundra", "冰冻苔原", 5, "wild", 36, [64, 64], s5,
		{"monsters": ["enslaved", "yeti", "succubus", "frozen_horror", "vulture"], "count": 30, "uniques": 2,
		"exits": [{"to": "glacial_trail"}, {"to": "worldstone_keep_1", "label": "世界之石要塞"}], "waypoint": true, "music": "music_wild"})
	_a("worldstone_keep_1", "世界之石要塞一层", 5, "dungeon", 37, [48, 48],
		_b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "bones1"], "modulate": Color(0.62, 0.64, 0.76)}),
		{"monsters": ["worldstone_guard", "succubus", "yeti", "ghost"], "count": 28, "exits": [{"to": "frozen_tundra"}, {"to": "worldstone_keep_2"}]})
	_a("worldstone_keep_2", "世界之石要塞二层", 5, "dungeon", 37, [48, 48],
		_b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "sarcophagus"], "modulate": Color(0.6, 0.62, 0.75)}),
		{"monsters": ["worldstone_guard", "succubus", "yeti", "ghost"], "count": 30, "exits": [{"to": "worldstone_keep_1"}, {"to": "throne_of_destruction"}]})
	_a("throne_of_destruction", "毁灭王座", 5, "dungeon", 38, [46, 46],
		_b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "sarcophagus", "bones1"], "modulate": Color(0.66, 0.62, 0.74)}),
		{"monsters": ["worldstone_guard", "doom_knight", "succubus", "ghost"], "count": 14, "boss": {"type": "baal", "name": "巴尔", "unique": true},
		"exits": [{"to": "worldstone_keep_2"}], "uniques": 0, "music": "music_boss"})

static func waypoints_of_act(act: int) -> Array:
	var out: Array = []
	for id in AREAS:
		var a: Dictionary = AREAS[id]
		if int(a["act"]) == act:
			if bool(a.get("waypoint", false)) or a["kind"] == "town":
				out.append(id)
	return out

static func boss_of_area(area_id: String) -> Dictionary:
	return area(area_id).get("boss", {})
