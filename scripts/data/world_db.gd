class_name WorldDB
## The campaign: 5 acts, town hubs, wilderness and dungeon chains.
## Every area of the original Diablo II (with Lord of Destruction) is present:
## multi-level dungeons are separate areas joined by exits, every major area has
## its waypoint, and optional side dungeons hang off the wilderness maps.

const ACT_NAMES := {
	1: "第一幕 · 黑暗流亡", 2: "第二幕 · 沙漠的秘密", 3: "第三幕 · 丛林之狱",
	4: "第四幕 · 群魔堡垒", 5: "第五幕 · 毁灭之王",
}
const ACT_TOWNS := {1: "rogue_encampment", 2: "lut_gholein", 3: "kurast_docks", 4: "pandemonium_fortress", 5: "harrogath"}
const ACT_HUB_NPC := {1: "warriv", 2: "meshif", 3: "ormus", 4: "tyrael", 5: "malah"}
const ACT_BOSS_QUEST := {1: "q5_andariel", 2: "q6_duriel", 3: "q7_mephisto", 4: "q8_diablo", 5: "q9_baal"}
const DIFFICULTY_NAMES := ["普通", "噩梦", "地狱"]
const DIFFICULTY_COLORS := [Color(0.85, 0.82, 0.72), Color(0.95, 0.75, 0.35), Color(0.9, 0.35, 0.3)]
const CN_NUM := ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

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
		"exits": [{"to": "blood_moor", "dir": "south"},
			{"to": "cow_level", "dir": "east", "label": "秘密母牛关", "exit_prop": "portal_red", "req_quest": "q9_baal", "req_state": 3,
				"req_all": [{"quest": "q26_wirt_leg", "state": 3}], "locked_msg": "红色的传送门沉寂着……需要击败巴尔，并找回怀特的腿。"}],
		"town_style": "camp", "count": 0})
	_a("lut_gholein", "鲁·高因", 2, "town", 1, [50, 50],
		_b("sand", {"plaza": "sand_cobble", "path": "sand", "second": "sand_cobble", "trees": ["tree_palm", "bush3", "bush4"],
			"props": ["crate1", "barrel1", "cart1", "signpost", "banner"], "modulate": Color(0.96, 0.88, 0.78)}),
		{"npcs": ["fara", "drognan", "lysander", "greiz", "atma", "meshif"], "waypoint": true, "music": "music_desert",
		"exits": [{"to": "rocky_waste", "dir": "north"}, {"to": "sewers_1", "dir": "west", "label": "下水道"}, {"to": "harem_1", "dir": "east", "label": "宫殿"}],
		"town_style": "desert", "count": 0})
	_a("kurast_docks", "库拉斯特海港", 3, "town", 1, [50, 50],
		_b("wood", {"plaza": "wood", "path": "jungle", "second": "jungle_cobble", "trees": ["tree_palm", "tree_swamp", "bush1"],
			"props": ["crate1", "barrel1", "barrel2", "cart1", "banner"], "modulate": Color(0.82, 0.9, 0.86)}),
		{"npcs": ["ormus", "hratli", "alkor", "natalya", "meshif", "asheara"], "waypoint": true, "music": "music_wild",
		"exits": [{"to": "spider_forest", "dir": "east"}], "town_style": "docks", "count": 0})
	_a("pandemonium_fortress", "群魔堡垒", 4, "town", 1, [46, 46],
		_b("hell_stone", {"second": "hell_stone", "plaza": "hell_stone", "path": "stone", "props": ["banner", "pillar1", "pillar2", "torch", "torch"], "modulate": Color(0.86, 0.78, 0.78)}),
		{"npcs": ["tyrael", "halbu", "jamella"], "waypoint": true, "music": "music_hell",
		"exits": [{"to": "outer_steppes", "dir": "south"}], "town_style": "fortress", "count": 0})
	_a("harrogath", "哈洛加斯", 5, "town", 1, [50, 50],
		_b("snow_stone", {"plaza": "snow_stone", "path": "snow", "second": "snow", "trees": ["tree_snowpine1", "tree_snowpine2", "tree_snowdead", "rock_snow"],
			"props": ["crate1", "barrel1", "banner", "torch"], "particles": "snow", "modulate": Color(0.86, 0.92, 1.0)}),
		{"npcs": ["larzuk", "malah", "qual_kehq", "anya", "nihlathak"], "waypoint": true, "music": "music_wild",
		"exits": [{"to": "bloody_foothills", "dir": "north"},
			{"to": "nihlathaks_temple", "dir": "east", "label": "尼拉塞克的神殿", "exit_prop": "portal_red"}],
		"town_style": "north", "count": 0})

	# ============================================================== ACT 1
	var b1 := _b("grass", {"second": "dirt", "trees": ["tree_oak", "tree_oak2", "tree_pine", "tree_dead", "bush1", "bush2", "bush_flower", "tuft1", "rock1", "rock2"],
		"props": ["tuft1", "tuft2", "mushroom1", "bones1", "bush3"], "modulate": Color(1.0, 1.0, 1.0)})
	var b1_grave := _b("grass", {"second": "cobble", "trees": ["tree_dead1", "tree_dead2", "tree_oak", "bush1", "bush3"], "props": ["tombstone1", "tombstone2", "tombstone3", "tombstone4", "sarcophagus", "skull1", "bones1", "bones2"],
		"modulate": Color(0.9, 0.9, 0.98), "graveyard": true})
	var b1_stone := _b("grass", {"second": "dirt", "trees": ["tree_dead1", "tree_dead2", "tree_oak", "rock1", "boulder1", "boulder2", "bush1", "bush3"],
		"props": ["rubble1", "pillar2", "tuft1", "skull1"], "modulate": Color(0.95, 0.93, 0.96)})
	var b1_tristram := _b("grass", {"second": "cobble", "trees": ["tree_dead1", "tree_dead2", "tree_oak4", "bush3", "bush4"], "props": ["rubble1", "rubble2", "pillar2", "tombstone1", "tombstone2", "crate2", "barrel2", "cart1", "bones1", "signpost", "sarcophagus"],
		"modulate": Color(0.82, 0.82, 0.9), "ruins": true, "trees_density": 0.03})
	var b1_dark := _b("grass", {"second": "dirt", "trees": ["tree_oak", "tree_oak2", "tree_pine", "tree_dead1", "tree_swamp", "bush1", "bush2", "bush3", "mushroom1"], "trees_density": 0.11,
		"props": ["tuft1", "mushroom2", "bones1"], "modulate": Color(0.84, 0.9, 0.86)})
	var b1_marsh := _b("grass", {"second": "dirt", "trees": ["tree_swamp", "tree_dead1", "tree_dead2", "tree_oak3", "bush3", "bush4"], "water": "swamp", "water_amount": 0.16,
		"modulate": Color(0.82, 0.86, 0.84)})
	var b1_tamoe := _b("grass", {"second": "cobble", "trees": ["tree_oak", "tree_dead1", "bush1", "bush3", "rock1"], "props": ["rubble1", "rubble2", "pillar2", "tuft1", "bones1"],
		"modulate": Color(0.9, 0.88, 0.92), "ruins": true})
	var d1_cave := _b("cave", {"wall": "cave", "props": ["stalagmite1", "stalagmite2", "rock1", "rock3", "barrel1", "chest1", "bones1", "bush4"],
		"modulate": Color(0.68, 0.64, 0.66), "trees": [], "trees_density": 0.0})
	var _d1_crypt := _b("stone", {"wall": "crypt", "props": ["sarcophagus", "tombstone1", "tombstone3", "bones1", "skull1", "web", "torch", "pillar1"], "modulate": Color(0.56, 0.55, 0.66)})
	var d1_crypt2 := _b("stone", {"wall": "crypt", "props": ["sarcophagus", "tombstone2", "bones2", "skull1", "web", "torch", "pillar2", "chest1"], "modulate": Color(0.54, 0.54, 0.65)})
	var d1_catacomb := _b("stone", {"wall": "catacomb", "props": ["sarcophagus", "tombstone4", "bones1", "web", "torch", "chest1"], "modulate": Color(0.52, 0.52, 0.64)})
	var d1_tower := _b("wood", {"wall": "tower", "props": ["barrel1", "barrel2", "crate1", "chest1", "web", "rubble1", "torch"], "modulate": Color(0.6, 0.58, 0.68)})
	var d1_cloister := _b("stone", {"wall": "crypt", "props": ["pillar1", "pillar2", "rubble1", "bones1", "tombstone1", "torch", "chest1"], "modulate": Color(0.6, 0.6, 0.72)})
	var d1_cathedral := _b("stone", {"wall": "catacomb", "props": ["pillar1", "pillar2", "banner", "torch", "sarcophagus", "web", "bones1", "tombstone3"], "modulate": Color(0.58, 0.56, 0.68)})
	var b1_cow := _b("grass", {"second": "dirt", "trees": ["tree_dead1", "tree_dead2", "bush3", "rock1"], "props": ["bones1", "skull1", "rubble1", "torch"],
		"modulate": Color(0.82, 0.78, 0.72), "trees_density": 0.015})

	_a("blood_moor", "鲜血荒地", 1, "wild", 2, [66, 66], b1,
		{"monsters": ["fallen", "fallen_shaman", "zombie", "quill_rat", "blood_hawk"], "count": 26, "uniques": 1,
		"exits": [{"to": "rogue_encampment"}, {"to": "den_of_evil", "label": "邪恶洞窟"}, {"to": "cold_plains"}], "music": "music_wild"})
	_a("den_of_evil", "邪恶洞窟", 1, "dungeon", 3, [46, 46], d1_cave,
		{"monsters": ["fallen", "fallen_shaman", "zombie", "carver", "quill_rat"], "count": 40, "boss": {"type": "corpsefire", "name": "尸火", "unique": true},
		"exits": [{"to": "blood_moor"}], "uniques": 0, "special": "den", "music": "music_dungeon"})
	_a("cold_plains", "冰冷之原", 1, "wild", 4, [66, 66], b1,
		{"monsters": ["fallen", "carver", "fallen_shaman", "rogue_hunter", "moon_clan", "quill_rat"], "count": 30, "uniques": 2,
		"exits": [{"to": "blood_moor"}, {"to": "burial_grounds"}, {"to": "cave_1", "label": "洞穴"}, {"to": "stony_field"}], "waypoint": true})
	_a("burial_grounds", "埋骨之地", 1, "wild", 6, [52, 52], b1_grave,
		{"monsters": ["zombie", "hungry_dead", "rogue_hunter", "skeleton", "blood_hawk"], "count": 22, "uniques": 1,
		"boss": {"type": "blood_raven", "name": "血鸦", "unique": true},
		"exits": [{"to": "cold_plains"}, {"to": "crypt", "label": "墓穴"}, {"to": "mausoleum", "label": "陵墓"}], "music": "music_dungeon"})
	_a("crypt", "墓穴", 1, "dungeon", 7, [40, 40], d1_catacomb,
		{"monsters": ["skeleton", "bone_warrior", "zombie", "rogue_stalker", "bone_archer"], "count": 24, "uniques": 1,
		"exits": [{"to": "burial_grounds"}]})
	_a("mausoleum", "陵墓", 1, "dungeon", 8, [40, 40], d1_catacomb,
		{"monsters": ["bone_warrior", "skeleton_archer", "rogue_stalker", "ghost", "bone_archer"], "count": 26, "uniques": 1,
		"exits": [{"to": "burial_grounds"}]})
	_a("cave_1", "洞穴一层", 1, "dungeon", 5, [40, 40], d1_cave,
		{"monsters": ["zombie", "hungry_dead", "skeleton", "rogue_hunter", "carver", "giant_spider"], "count": 26, "uniques": 1,
		"exits": [{"to": "cold_plains"}, {"to": "cave_2"}]})
	_a("cave_2", "洞穴二层", 1, "dungeon", 6, [40, 40], d1_cave,
		{"monsters": ["carver", "carver_shaman", "skeleton", "giant_spider", "carrion_bird", "skeleton_archer"], "count": 28, "uniques": 1,
		"exits": [{"to": "cave_1"}]})
	_a("stony_field", "石块旷野", 1, "wild", 6, [66, 66], b1_stone,
		{"monsters": ["moon_clan", "fallen_shaman", "quill_rat", "brute", "rogue_hunter"], "count": 28, "uniques": 2,
		"exits": [{"to": "cold_plains"}, {"to": "underground_passage_1", "label": "地下通道"},
			{"to": "tristram", "req_quest": "q3_cain", "req_state": 1, "exit_prop": "cairn", "label": "石冢", "locked_msg": "石冢毫无反应……"}],
		"waypoint": true, "special": "cairn"})
	_a("underground_passage_1", "地下通道一层", 1, "dungeon", 6, [42, 42], d1_cave,
		{"monsters": ["carver", "devilkin", "devilkin_shaman", "skeleton", "rogue_hunter", "giant_spider"], "count": 24, "uniques": 1,
		"exits": [{"to": "stony_field"}, {"to": "underground_passage_2"}]})
	_a("underground_passage_2", "地下通道二层", 1, "dungeon", 7, [42, 42], d1_cave,
		{"monsters": ["devilkin", "carver_shaman", "brute", "skeleton", "giant_spider", "carrion_bird"], "count": 26, "uniques": 1,
		"exits": [{"to": "underground_passage_1"}, {"to": "dark_wood"}]})
	_a("tristram", "崔斯特瑞姆", 1, "wild", 7, [42, 42], b1_tristram,
		{"monsters": ["carver", "devilkin_shaman", "skeleton", "zombie", "rogue_hunter"], "count": 20, "uniques": 1,
		"exits": [{"to": "stony_field", "exit_prop": "portal_red", "label": "离开崔斯特瑞姆"}], "waypoint": true,
		"npcs_extra": ["cain_tristram"], "special": "tristram", "music": "music_dungeon"})
	_a("dark_wood", "黑暗森林", 1, "wild", 8, [62, 62], b1_dark,
		{"monsters": ["night_clan", "brute", "devilkin_shaman", "giant_spider", "spike_fiend"], "count": 30, "uniques": 2,
		"boss": {"type": "moon_clan", "name": "树头木拳", "unique": true, "optional": true},
		"exits": [{"to": "underground_passage_2", "label": "地下通道"}, {"to": "black_marsh"}], "waypoint": true})
	_a("black_marsh", "黑色荒地", 1, "wild", 10, [66, 66], b1_marsh,
		{"monsters": ["fetish", "flayer_shaman", "giant_spider", "thorned_hulk", "carrion_bird", "death_clan"], "count": 32, "uniques": 2,
		"exits": [{"to": "dark_wood"}, {"to": "forgotten_tower", "label": "被遗忘的高塔"}, {"to": "tamoe_highland"}], "waypoint": true})
	_a("forgotten_tower", "被遗忘的高塔", 1, "dungeon", 11, [34, 34], d1_tower,
		{"monsters": ["rogue_hunter", "rogue_stalker", "devilkin", "bone_warrior"], "count": 20, "uniques": 1,
		"exits": [{"to": "black_marsh"}, {"to": "tower_cellar_1"}], "music": "music_dungeon"})
	var tower_mon: Array = ["rogue_hunter", "rogue_stalker", "devilkin", "bone_warrior"]
	var tower_extra: Array = ["devilkin_shaman", "carver_shaman", "bone_archer", "brute"]
	for lv in 5:
		var tex: Array = []
		if lv == 0:
			tex.append({"to": "forgotten_tower"})
		else:
			tex.append({"to": "tower_cellar_" + str(lv)})
		if lv < 4:
			tex.append({"to": "tower_cellar_" + str(lv + 2)})
		var tmon: Array = tower_mon + tower_extra.slice(0, lv)
		var textra: Dictionary = {"monsters": tmon, "count": 22 + lv * 2, "uniques": 1, "exits": tex}
		if lv == 4:
			textra["boss"] = {"type": "the_countess", "name": "女伯爵", "unique": true}
			textra["uniques"] = 0
			textra["count"] = 18
			textra["music"] = "music_boss"
		_a("tower_cellar_" + str(lv + 1), "被遗忘的塔地牢" + str(CN_NUM[lv]) + "层", 1, "dungeon", 12 + lv, [40, 40], d1_tower, textra)
	_a("tamoe_highland", "泰摩高地", 1, "wild", 12, [62, 62], b1_tamoe,
		{"monsters": ["death_clan", "skeleton", "rogue_hunter", "brute", "spike_fiend"], "count": 30, "uniques": 2,
		"exits": [{"to": "black_marsh"}, {"to": "pit_1", "label": "地洞"}, {"to": "outer_cloister", "label": "外侧回廊"}], "waypoint": true})
	_a("pit_1", "地洞一层", 1, "dungeon", 8, [42, 42], d1_crypt2,
		{"monsters": ["devilkin", "devilkin_shaman", "brute", "rogue_stalker", "spike_fiend", "skeleton_archer"], "count": 30, "uniques": 2,
		"exits": [{"to": "tamoe_highland"}, {"to": "pit_2"}]})
	_a("pit_2", "地洞二层", 1, "dungeon", 9, [42, 42], d1_catacomb,
		{"monsters": ["devilkin", "devilkin_shaman", "brute", "rogue_stalker", "spike_fiend", "bone_archer"], "count": 32, "uniques": 2,
		"exits": [{"to": "pit_1"}]})
	_a("outer_cloister", "外侧回廊", 1, "dungeon", 13, [48, 48], d1_cloister,
		{"monsters": ["bone_warrior", "rogue_stalker", "death_clan", "skeleton_archer"], "count": 30,
		"exits": [{"to": "tamoe_highland"}, {"to": "barracks"}], "waypoint": true})
	_a("barracks", "兵营", 1, "dungeon", 14, [48, 48], d1_cloister,
		{"monsters": ["bone_warrior", "rogue_stalker", "bone_archer", "brute"], "count": 34,
		"exits": [{"to": "outer_cloister"}, {"to": "jail"}]})
	var jail_mon: Array = ["bone_warrior", "rogue_stalker", "skeleton_archer", "brute"]
	_a("jail", "监牢一层", 1, "dungeon", 14, [48, 48], d1_crypt2,
		{"monsters": jail_mon, "count": 32, "exits": [{"to": "barracks"}, {"to": "jail_2"}], "waypoint": true})
	_a("jail_2", "监牢二层", 1, "dungeon", 15, [48, 48], d1_crypt2,
		{"monsters": jail_mon + ["skeleton"], "count": 34, "exits": [{"to": "jail"}, {"to": "jail_3"}]})
	_a("jail_3", "监牢三层", 1, "dungeon", 16, [48, 48], d1_crypt2,
		{"monsters": jail_mon + ["bone_archer"], "count": 36, "exits": [{"to": "jail_2"}, {"to": "inner_cloister"}]})
	_a("inner_cloister", "内侧回廊", 1, "dungeon", 16, [40, 40], d1_cloister,
		{"monsters": ["rogue_hunter", "rogue_stalker", "bone_warrior", "death_clan", "skeleton_archer"], "count": 22, "uniques": 1,
		"exits": [{"to": "jail_3"}, {"to": "cathedral"}], "waypoint": true})
	_a("cathedral", "大教堂", 1, "dungeon", 17, [48, 48], d1_cathedral,
		{"monsters": ["bone_warrior", "rogue_stalker", "skeleton_archer", "brute", "death_clan", "bone_archer"], "count": 34, "uniques": 1,
		"exits": [{"to": "inner_cloister"}, {"to": "catacombs_1"}]})
	var cat_mon: Array = ["rogue_stalker", "zombie", "bone_warrior", "death_clan", "devilkin_shaman"]
	_a("catacombs_1", "地下墓穴一层", 1, "dungeon", 15, [48, 48], d1_catacomb,
		{"monsters": cat_mon, "count": 32, "exits": [{"to": "cathedral"}, {"to": "catacombs_2"}]})
	_a("catacombs_2", "地下墓穴二层", 1, "dungeon", 16, [48, 48], d1_crypt2,
		{"monsters": cat_mon + ["brute"], "count": 34, "exits": [{"to": "catacombs_1"}, {"to": "catacombs_3"}], "waypoint": true})
	_a("catacombs_3", "地下墓穴三层", 1, "dungeon", 17, [48, 48], d1_catacomb,
		{"monsters": cat_mon + ["brute"], "count": 34, "exits": [{"to": "catacombs_2"}, {"to": "andariels_lair"}]})
	_a("andariels_lair", "地下墓穴四层", 1, "dungeon", 18, [44, 44], d1_catacomb,
		{"monsters": ["rogue_stalker", "bone_warrior", "devilkin_shaman"], "count": 14, "boss": {"type": "andariel", "name": "安达利尔", "unique": true},
		"exits": [{"to": "catacombs_3"}], "uniques": 0, "music": "music_boss"})
	_a("cow_level", "秘密母牛关", 1, "wild", 30, [60, 60], b1_cow,
		{"monsters": ["hell_bovine"], "count": 44, "uniques": 2, "boss": {"type": "cow_king", "name": "奶牛之王", "unique": true},
		"exits": [{"to": "rogue_encampment"}], "music": "music_wild"})

	# ============================================================== ACT 2
	var d2 := _b("sand", {"second": "sand_cobble", "trees": ["tree_palm", "tree_dead1", "rock2", "rock4", "boulder1", "bush4"], "props": ["tuft_dry", "bones1", "skull1", "rubble1", "rubble2"],
		"particles": "dust", "modulate": Color(0.98, 0.93, 0.86), "trees_density": 0.025})
	var b2_oasis := _b("sand", {"second": "dirt", "water": "water", "water_amount": 0.13, "trees": ["tree_palm", "tree_palm", "bush1", "bush2", "rock2"], "props": ["tuft1", "bones1"],
		"modulate": Color(0.95, 0.95, 0.88), "trees_density": 0.03})
	var b2_lost := _b("sand", {"second": "sand_cobble", "trees": ["tree_palm", "tree_dead1", "bush4"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "signpost", "tombstone2", "bones2"],
		"ruins": true, "particles": "dust", "modulate": Color(0.94, 0.9, 0.82), "trees_density": 0.02})
	var b2_valley := _b("sand", {"second": "dirt", "trees": ["tree_dead1", "tree_dead2", "rock3", "stalagmite3", "boulder1"], "props": ["rubble1", "bones1", "skull1", "stalagmite1"],
		"modulate": Color(0.9, 0.85, 0.8), "trees_density": 0.02})
	var b2_canyon := _b("sand", {"second": "sand_cobble", "trees": ["tree_palm", "tree_dead1", "tree_dead2", "rock3", "boulder1"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "tombstone2", "signpost", "bones1"],
		"ruins": true, "particles": "dust", "modulate": Color(0.92, 0.86, 0.78), "trees_density": 0.015})
	var d2_tomb := _b("sand", {"wall": "desert", "props": ["sarcophagus", "tombstone1", "tombstone2", "bones1", "skull1", "torch", "pillar2", "chest1"],
		"modulate": Color(0.84, 0.78, 0.68), "trees": [], "trees_density": 0.0})
	var d2_halls := _b("stone", {"wall": "crypt", "props": ["sarcophagus", "tombstone1", "tombstone3", "bones1", "skull1", "web", "torch", "pillar1"],
		"modulate": Color(0.66, 0.6, 0.54)})
	var d2_maggot := _b("cave", {"wall": "cave", "props": ["stalagmite1", "stalagmite2", "rock1", "rubble1", "bones1", "web"],
		"modulate": Color(0.76, 0.66, 0.54), "trees": [], "trees_density": 0.0})
	var d2_tunnel := _b("stone", {"wall": "crypt", "props": ["pillar1", "pillar2", "rubble1", "bones1", "skull1", "torch", "sarcophagus", "web"],
		"modulate": Color(0.6, 0.56, 0.58)})
	var d2_palace := _b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "crate1", "barrel1", "torch", "sarcophagus", "rubble1"],
		"modulate": Color(0.7, 0.62, 0.56)})
	var d2_cellar := _b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "crate1", "barrel1", "sarcophagus"],
		"modulate": Color(0.6, 0.58, 0.7)})
	var d2_arcane := _b("stone", {"wall": "crypt", "props": ["pillar1", "pillar2", "torch", "banner", "rubble1"], "modulate": Color(0.56, 0.56, 0.76)})
	var d2_chamber := _b("stone", {"wall": "catacomb", "props": ["pillar1", "pillar2", "sarcophagus", "bones1", "torch", "rubble1"], "modulate": Color(0.52, 0.5, 0.68)})

	_a("rocky_waste", "碎石荒地", 2, "wild", 15, [62, 62], d2,
		{"monsters": ["sand_maggot", "scarab", "bandit", "vulture", "mummy"], "count": 30, "uniques": 2,
		"exits": [{"to": "lut_gholein"}, {"to": "dry_hills"}, {"to": "stony_tomb_1", "label": "石墓"}], "waypoint": true, "music": "music_desert"})
	_a("stony_tomb_1", "石墓一层", 2, "dungeon", 16, [40, 40], d2_tomb,
		{"monsters": ["mummy", "scarab", "bandit", "desert_archer", "ghost"], "count": 26, "uniques": 1,
		"exits": [{"to": "rocky_waste"}, {"to": "stony_tomb_2"}]})
	_a("stony_tomb_2", "石墓二层", 2, "dungeon", 17, [40, 40], d2_tomb,
		{"monsters": ["mummy", "scarab", "bandit", "desert_archer", "ghost"], "count": 28, "uniques": 1,
		"exits": [{"to": "stony_tomb_1"}]})
	_a("dry_hills", "干燥高地", 2, "wild", 16, [64, 64], d2,
		{"monsters": ["sand_maggot", "rock_worm", "bandit", "vulture", "scarab", "desert_archer"], "count": 30, "uniques": 2,
		"exits": [{"to": "rocky_waste"}, {"to": "far_oasis"}, {"to": "halls_of_the_dead_1", "label": "亡者大厅"}], "waypoint": true, "music": "music_desert"})
	_a("halls_of_the_dead_1", "亡者大厅一层", 2, "dungeon", 17, [44, 44], d2_halls,
		{"monsters": ["mummy", "skeleton", "bone_warrior", "desert_archer", "ghost", "bandit"], "count": 26, "uniques": 1,
		"exits": [{"to": "dry_hills"}, {"to": "halls_of_the_dead_2"}]})
	_a("halls_of_the_dead_2", "亡者大厅二层", 2, "dungeon", 18, [44, 44], d2_halls,
		{"monsters": ["mummy", "skeleton", "bone_warrior", "desert_archer", "ghost", "bandit"], "count": 28, "uniques": 1,
		"exits": [{"to": "halls_of_the_dead_1"}, {"to": "halls_of_the_dead_3"}]})
	_a("halls_of_the_dead_3", "亡者大厅三层", 2, "dungeon", 19, [44, 44], d2_halls,
		{"monsters": ["mummy", "skeleton", "bone_warrior", "desert_archer", "ghost", "bandit"], "count": 30, "uniques": 1,
		"exits": [{"to": "halls_of_the_dead_2"}]})
	_a("far_oasis", "遥远的绿洲", 2, "wild", 17, [56, 56], b2_oasis,
		{"monsters": ["sand_maggot", "mummy", "bandit", "desert_archer", "vulture", "carrion_bird"], "count": 26, "uniques": 2,
		"boss": {"type": "scarab", "name": "毒牙", "unique": true, "optional": true, "tint": [0.7, 0.95, 0.7]},
		"exits": [{"to": "dry_hills"}, {"to": "lost_city"}, {"to": "maggot_lair_1", "label": "蛆虫巢穴"}], "waypoint": true, "music": "music_desert"})
	_a("maggot_lair_1", "蛆虫巢穴一层", 2, "dungeon", 18, [38, 38], d2_maggot,
		{"monsters": ["sand_maggot", "rock_worm", "devourer", "scarab"], "count": 26, "uniques": 1,
		"exits": [{"to": "far_oasis"}, {"to": "maggot_lair_2"}]})
	_a("maggot_lair_2", "蛆虫巢穴二层", 2, "dungeon", 19, [38, 38], d2_maggot,
		{"monsters": ["sand_maggot", "rock_worm", "devourer", "scarab"], "count": 28, "uniques": 1,
		"exits": [{"to": "maggot_lair_1"}, {"to": "maggot_lair_3"}]})
	_a("maggot_lair_3", "蛆虫巢穴三层", 2, "dungeon", 20, [38, 38], d2_maggot,
		{"monsters": ["sand_maggot", "rock_worm", "devourer", "scarab"], "count": 30, "uniques": 1,
		"exits": [{"to": "maggot_lair_2"}]})
	_a("lost_city", "遗失的城市", 2, "wild", 18, [62, 62], b2_lost,
		{"monsters": ["mummy", "scarab", "death_beetle", "bandit", "vulture", "desert_archer"], "count": 30, "uniques": 2,
		"exits": [{"to": "far_oasis"}, {"to": "valley_of_snakes", "label": "群蛇峡谷"}, {"to": "ancient_tunnels_1", "label": "古代通道"}], "waypoint": true, "music": "music_desert"})
	_a("ancient_tunnels_1", "古代通道一层", 2, "dungeon", 20, [42, 42], d2_tunnel,
		{"monsters": ["mummy", "scarab", "death_beetle", "ghost", "bandit", "desert_archer"], "count": 30, "uniques": 2,
		"exits": [{"to": "lost_city"}, {"to": "ancient_tunnels_2"}]})
	_a("ancient_tunnels_2", "古代通道二层", 2, "dungeon", 21, [42, 42], d2_tunnel,
		{"monsters": ["mummy", "scarab", "death_beetle", "ghost", "bandit", "desert_archer"], "count": 32, "uniques": 2,
		"exits": [{"to": "ancient_tunnels_1"}]})
	_a("valley_of_snakes", "群蛇峡谷", 2, "wild", 19, [56, 56], b2_valley,
		{"monsters": ["mummy", "bandit", "vulture", "scarab", "desert_archer", "rock_worm"], "count": 28, "uniques": 2,
		"exits": [{"to": "lost_city"}, {"to": "claw_viper_temple_1", "label": "利爪蝮蛇神殿"}], "music": "music_desert"})
	_a("claw_viper_temple_1", "利爪蝮蛇神殿一层", 2, "dungeon", 19, [42, 42], d2_tomb,
		{"monsters": ["mummy", "scarab", "death_beetle", "bandit", "desert_archer", "rock_worm"], "count": 26, "uniques": 1,
		"exits": [{"to": "valley_of_snakes"}, {"to": "claw_viper_temple_2"}]})
	_a("claw_viper_temple_2", "利爪蝮蛇神殿二层", 2, "dungeon", 20, [42, 42], d2_tomb,
		{"monsters": ["mummy", "scarab", "death_beetle", "bandit", "desert_archer", "rock_worm"], "count": 28, "uniques": 1,
		"exits": [{"to": "claw_viper_temple_1"}]})
	_a("harem_1", "后宫一层", 2, "dungeon", 19, [40, 40], d2_palace,
		{"monsters": ["bandit", "desert_archer", "ghost", "mummy", "scarab"], "count": 22, "uniques": 1,
		"exits": [{"to": "lut_gholein"}, {"to": "harem_2"}]})
	_a("harem_2", "后宫二层", 2, "dungeon", 20, [40, 40], d2_palace,
		{"monsters": ["bandit", "desert_archer", "ghost", "mummy", "scarab"], "count": 26, "uniques": 1,
		"exits": [{"to": "harem_1"}, {"to": "palace_cellar_1"}]})
	_a("palace_cellar_1", "宫殿地下室一层", 2, "dungeon", 20, [42, 42], d2_cellar,
		{"monsters": ["bandit", "desert_archer", "ghost", "mummy", "scarab", "death_beetle"], "count": 26, "uniques": 1,
		"exits": [{"to": "harem_2"}, {"to": "palace_cellar_2"}]})
	_a("palace_cellar_2", "宫殿地下室二层", 2, "dungeon", 21, [42, 42], d2_cellar,
		{"monsters": ["bandit", "desert_archer", "ghost", "mummy", "scarab", "death_beetle"], "count": 28, "uniques": 1,
		"exits": [{"to": "palace_cellar_1"}, {"to": "palace_cellar_3"}], "waypoint": true})
	_a("palace_cellar_3", "宫殿地下室三层", 2, "dungeon", 22, [42, 42], d2_cellar,
		{"monsters": ["bandit", "desert_archer", "ghost", "mummy", "scarab", "death_beetle"], "count": 28, "uniques": 1,
		"exits": [{"to": "palace_cellar_2"}, {"to": "arcane_sanctuary"}]})
	_a("arcane_sanctuary", "神秘避难所", 2, "dungeon", 19, [44, 44], d2_arcane,
		{"monsters": ["ghost", "bone_warrior", "bone_archer"], "count": 22, "boss": {"type": "summoner", "name": "召唤者", "unique": true},
		"exits": [{"to": "palace_cellar_3"},
			{"to": "canyon_of_the_magi", "label": "术士的峡谷", "req_quest": "q27_summoner", "req_state": 3, "locked_msg": "传送门被召唤者的魔法封印着……先击败神秘避难所的召唤者。"}],
		"uniques": 0, "waypoint": true, "music": "music_dungeon"})
	var canyon_exits: Array = [{"to": "arcane_sanctuary", "label": "神秘避难所"}]
	for ti in 7:
		canyon_exits.append({"to": "tal_rashas_tomb_" + str(ti + 1), "label": "塔尔·拉夏古墓" + str(CN_NUM[ti])})
	_a("canyon_of_the_magi", "术士的峡谷", 2, "wild", 20, [60, 60], b2_canyon,
		{"monsters": ["mummy", "scarab", "death_beetle", "bandit", "vulture", "desert_archer"], "count": 22, "uniques": 2,
		"exits": canyon_exits, "waypoint": true, "music": "music_desert"})
	for ti in 7:
		var tomb_exits: Array = [{"to": "canyon_of_the_magi"}]
		if ti == 6:
			tomb_exits.append({"to": "tal_rashas_chamber", "label": "塔·拉夏的墓室", "req_quest": "q13_staff", "req_state": 3, "locked_msg": "墓室的凹槽空着……需要赫拉迪克的法杖。"})
		_a("tal_rashas_tomb_" + str(ti + 1), "塔尔·拉夏古墓" + str(CN_NUM[ti]), 2, "dungeon", 21, [40, 40], d2_chamber,
			{"monsters": ["ghost", "mummy", "bone_warrior", "scarab", "death_beetle"], "count": 18, "uniques": 1, "exits": tomb_exits})
	_a("tal_rashas_chamber", "塔·拉夏的墓室", 2, "dungeon", 20, [36, 36], d2_chamber,
		{"monsters": ["ghost", "mummy"], "count": 8, "boss": {"type": "duriel", "name": "都瑞尔", "unique": true},
		"exits": [{"to": "tal_rashas_tomb_7"}], "uniques": 0, "music": "music_boss"})
	_a("sewers_1", "下水道一层", 2, "dungeon", 18, [42, 42], d2_cellar,
		{"monsters": ["drowned_carcass", "zombie", "mummy", "bandit", "desert_archer"], "count": 24, "uniques": 1,
		"exits": [{"to": "lut_gholein"}, {"to": "sewers_2"}]})
	_a("sewers_2", "下水道二层", 2, "dungeon", 19, [42, 42], d2_cellar,
		{"monsters": ["drowned_carcass", "zombie", "mummy", "bandit", "desert_archer"], "count": 26, "uniques": 1,
		"exits": [{"to": "sewers_1"}, {"to": "sewers_3"}], "waypoint": true})
	_a("sewers_3", "下水道三层", 2, "dungeon", 20, [40, 40], d2_cellar,
		{"monsters": ["drowned_carcass", "zombie", "mummy", "bandit", "desert_archer"], "count": 18, "uniques": 0,
		"boss": {"type": "radament", "name": "罗达门特", "unique": true}, "exits": [{"to": "sewers_2"}], "music": "music_dungeon"})

	# ============================================================== ACT 3
	var j3 := _b("jungle", {"second": "dirt", "trees": ["tree_swamp", "tree_palm", "tree_oak2", "bush1", "bush2", "bush_flower", "mushroom1", "mushroom2"],
		"props": ["tuft1", "mushroom1", "bones1", "bush4", "bush_flower2"], "particles": "leaves", "modulate": Color(0.84, 0.95, 0.85), "trees_density": 0.1})
	var b3_marsh := _b("jungle", {"second": "dirt", "water": "swamp", "water_amount": 0.2, "trees": ["tree_swamp", "tree_swamp", "tree_dead1", "bush3"], "props": ["mushroom2", "bones1", "tuft1"],
		"particles": "leaves", "modulate": Color(0.78, 0.88, 0.8), "trees_density": 0.06})
	var b3_lower := _b("jungle_cobble", {"second": "jungle", "trees": ["tree_palm", "tree_swamp", "bush1"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "banner", "crate1", "barrel1"],
		"ruins": true, "modulate": Color(0.86, 0.92, 0.88), "trees_density": 0.02})
	var b3_bazaar := _b("jungle_cobble", {"second": "jungle", "trees": ["tree_palm", "tree_swamp", "bush1"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "banner", "crate1", "barrel1"],
		"ruins": true, "modulate": Color(0.86, 0.92, 0.88), "trees_density": 0.02})
	var b3_upper := _b("jungle_cobble", {"second": "stone", "trees": ["tree_palm", "tree_swamp"], "props": ["rubble1", "rubble2", "pillar1", "pillar2", "banner", "tombstone1", "signpost"],
		"ruins": true, "modulate": Color(0.84, 0.9, 0.86), "trees_density": 0.015})
	var b3_trav := _b("stone", {"second": "jungle_cobble", "trees": ["tree_palm", "tree_swamp"], "props": ["pillar1", "pillar1", "pillar2", "banner", "rubble1", "crate1", "chest1", "sarcophagus"],
		"ruins": true, "modulate": Color(0.82, 0.86, 0.84), "trees_density": 0.015})
	var d3_spider := _b("cave", {"wall": "cave", "props": ["stalagmite1", "stalagmite2", "rock1", "rubble1", "bones1", "web", "mushroom1"],
		"modulate": Color(0.6, 0.66, 0.54), "trees": [], "trees_density": 0.0})
	var d3_swamp := _b("cave", {"wall": "cave", "props": ["stalagmite1", "rock1", "rubble1", "bones1", "mushroom2", "web", "torch"],
		"modulate": Color(0.56, 0.62, 0.48), "trees": [], "trees_density": 0.0})
	var d3_crypt := _b("stone", {"wall": "crypt", "props": ["sarcophagus", "tombstone1", "bones1", "skull1", "web", "torch", "pillar1", "rubble1"],
		"modulate": Color(0.58, 0.66, 0.56)})
	var d3_temple := _b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "sarcophagus", "rubble1", "bones1"],
		"modulate": Color(0.6, 0.62, 0.6)})
	var d3_sewers := _b("stone", {"wall": "crypt", "props": ["rubble1", "rubble2", "bones1", "torch", "barrel1", "crate1", "web"],
		"modulate": Color(0.5, 0.58, 0.5)})
	var _d3_durance := _b("stone", {"wall": "tower", "props": ["barrel1", "crate1", "chest1", "torch", "rubble1", "pillar2"], "modulate": Color(0.58, 0.56, 0.66)})

	_a("spider_forest", "蜘蛛森林", 3, "wild", 21, [64, 64], j3,
		{"monsters": ["giant_spider", "flame_spider", "fetish", "flayer_shaman", "thorned_hulk"], "count": 32, "uniques": 2,
		"exits": [{"to": "kurast_docks"}, {"to": "great_marsh"}, {"to": "spider_cavern", "label": "蜘蛛巢穴"}, {"to": "arachnid_lair", "label": "蛛网洞穴"}], "waypoint": true})
	_a("spider_cavern", "蜘蛛巢穴", 3, "dungeon", 21, [38, 38], d3_spider,
		{"monsters": ["giant_spider", "flame_spider", "poison_spinner", "fetish", "flayer_shaman"], "count": 24, "uniques": 1,
		"exits": [{"to": "spider_forest"}]})
	_a("arachnid_lair", "蛛网洞穴", 3, "dungeon", 22, [38, 38], d3_spider,
		{"monsters": ["giant_spider", "poison_spinner", "flame_spider"], "count": 26, "uniques": 1,
		"exits": [{"to": "spider_forest"}]})
	_a("great_marsh", "庞大湿地", 3, "wild", 22, [64, 64], b3_marsh,
		{"monsters": ["fetish", "flayer", "giant_spider", "poison_spinner", "thorned_hulk", "carrion_bird"], "count": 30, "uniques": 2,
		"exits": [{"to": "spider_forest"}, {"to": "flayer_jungle"}, {"to": "swampy_pit_1", "label": "沼泽地洞"}], "waypoint": true})
	_a("swampy_pit_1", "沼泽地洞一层", 3, "dungeon", 22, [40, 40], d3_swamp,
		{"monsters": ["flayer", "fetish", "flayer_shaman", "thorned_hulk", "giant_spider", "poison_spinner"], "count": 26, "uniques": 1,
		"exits": [{"to": "great_marsh"}, {"to": "swampy_pit_2"}]})
	_a("swampy_pit_2", "沼泽地洞二层", 3, "dungeon", 23, [40, 40], d3_swamp,
		{"monsters": ["flayer", "fetish", "flayer_shaman", "thorned_hulk", "giant_spider", "poison_spinner"], "count": 28, "uniques": 1,
		"exits": [{"to": "swampy_pit_1"}, {"to": "swampy_pit_3"}]})
	_a("swampy_pit_3", "沼泽地洞三层", 3, "dungeon", 24, [40, 40], d3_swamp,
		{"monsters": ["flayer", "fetish", "flayer_shaman", "thorned_hulk", "giant_spider", "poison_spinner"], "count": 30, "uniques": 1,
		"exits": [{"to": "swampy_pit_2"}]})
	_a("flayer_jungle", "剥皮丛林", 3, "wild", 23, [64, 64], j3,
		{"monsters": ["fetish", "flayer_shaman", "flayer", "thorned_hulk", "giant_spider", "flame_spider"], "count": 32, "uniques": 2,
		"exits": [{"to": "great_marsh"}, {"to": "lower_kurast", "label": "下层库拉斯特"}, {"to": "flayer_dungeon_1", "label": "剥皮地牢"}], "waypoint": true})
	_a("flayer_dungeon_1", "剥皮地牢一层", 3, "dungeon", 23, [40, 40], d3_crypt,
		{"monsters": ["flayer", "flayer_shaman", "fetish", "thorned_hulk", "giant_spider"], "count": 26, "uniques": 1,
		"exits": [{"to": "flayer_jungle"}, {"to": "flayer_dungeon_2"}]})
	_a("flayer_dungeon_2", "剥皮地牢二层", 3, "dungeon", 24, [40, 40], d3_crypt,
		{"monsters": ["flayer", "flayer_shaman", "fetish", "thorned_hulk", "giant_spider"], "count": 28, "uniques": 1,
		"exits": [{"to": "flayer_dungeon_1"}, {"to": "flayer_dungeon_3"}]})
	_a("flayer_dungeon_3", "剥皮地牢三层", 3, "dungeon", 25, [40, 40], d3_crypt,
		{"monsters": ["flayer", "flayer_shaman", "fetish", "thorned_hulk", "giant_spider"], "count": 26, "uniques": 1,
		"exits": [{"to": "flayer_dungeon_2"}]})
	_a("lower_kurast", "下层库拉斯特", 3, "wild", 23, [56, 56], b3_lower,
		{"monsters": ["zealot", "priest", "council_member", "fetish", "flayer", "ghost"], "count": 28, "uniques": 2,
		"exits": [{"to": "flayer_jungle"}, {"to": "kurast_bazaar"}], "waypoint": true, "music": "music_wild"})
	_a("kurast_bazaar", "库拉斯特商场", 3, "wild", 24, [54, 54], b3_bazaar,
		{"monsters": ["zealot", "priest", "council_member", "ghost"], "count": 28, "uniques": 2,
		"exits": [{"to": "lower_kurast"}, {"to": "upper_kurast"}, {"to": "kurast_sewers_1", "label": "下水道"}, {"to": "ruined_temple", "label": "废弃神殿"}, {"to": "disused_fane", "label": "废弃圣堂"}],
		"waypoint": true, "music": "music_wild"})
	_a("kurast_sewers_1", "库拉斯特下水道一层", 3, "dungeon", 24, [40, 40], d3_sewers,
		{"monsters": ["drowned_carcass", "zombie", "fetish", "priest", "ghost", "giant_spider"], "count": 26, "uniques": 1,
		"exits": [{"to": "kurast_bazaar"}, {"to": "kurast_sewers_2"}]})
	_a("kurast_sewers_2", "库拉斯特下水道二层", 3, "dungeon", 25, [40, 40], d3_sewers,
		{"monsters": ["drowned_carcass", "zombie", "fetish", "priest", "ghost", "giant_spider"], "count": 28, "uniques": 1,
		"exits": [{"to": "kurast_sewers_1"}]})
	_a("ruined_temple", "废弃神殿", 3, "dungeon", 24, [38, 38], d3_temple,
		{"monsters": ["zealot", "priest", "council_member", "ghost", "bone_warrior"], "count": 26, "uniques": 1,
		"exits": [{"to": "kurast_bazaar"}]})
	_a("disused_fane", "废弃圣堂", 3, "dungeon", 24, [38, 38], d3_temple,
		{"monsters": ["zealot", "priest", "council_member", "ghost", "bone_warrior"], "count": 26, "uniques": 1,
		"exits": [{"to": "kurast_bazaar"}]})
	_a("upper_kurast", "库拉斯特上层", 3, "wild", 24, [54, 54], b3_upper,
		{"monsters": ["zealot", "priest", "council_member", "ghost", "bone_warrior"], "count": 28, "uniques": 2,
		"exits": [{"to": "kurast_bazaar"}, {"to": "travincal"}, {"to": "forgotten_reliquary", "label": "遗忘圣物"}, {"to": "forgotten_temple", "label": "遗忘神殿"}],
		"waypoint": true, "music": "music_wild"})
	_a("forgotten_reliquary", "遗忘圣物", 3, "dungeon", 25, [38, 38], d3_temple,
		{"monsters": ["zealot", "priest", "council_member", "ghost", "bone_warrior", "fetish"], "count": 26, "uniques": 1,
		"exits": [{"to": "upper_kurast"}]})
	_a("forgotten_temple", "遗忘神殿", 3, "dungeon", 26, [38, 38], d3_temple,
		{"monsters": ["zealot", "priest", "council_member", "ghost", "bone_warrior", "fetish"], "count": 28, "uniques": 1,
		"exits": [{"to": "upper_kurast"}]})
	_a("travincal", "崔凡克", 3, "wild", 25, [50, 50], b3_trav,
		{"monsters": ["zealot", "priest", "council_member"], "count": 24, "uniques": 2,
		"boss": {"type": "high_council", "name": "最高议会", "unique": true},
		"exits": [{"to": "upper_kurast"},
			{"to": "durance_1", "label": "憎恨的囚牢", "req_quest": "q14_khalim", "req_state": 3,
				"req_all": [{"quest": "q15_blackened", "state": 3}], "locked_msg": "强制之球挡住了去路……需要卡利姆之意志，并先击败最高议会。"}],
		"waypoint": true, "music": "music_wild"})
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
	var h4 := _b("hell", {"second": "hell_stone", "trees": ["tree_dead1", "tree_dead2", "stalagmite3", "rock1", "rock3", "boulder1"],
		"props": ["rubble1", "skull1", "bones1", "stalagmite2"], "particles": "embers", "modulate": Color(1.0, 0.8, 0.74), "trees_density": 0.035})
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
		"boss": {"type": "hephasto", "name": "海法斯托", "unique": true, "optional": true},
		"exits": [{"to": "city_of_the_damned"}, {"to": "chaos_sanctuary", "label": "混沌避难所"}], "waypoint": true, "music": "music_hell"})
	_a("chaos_sanctuary", "混沌避难所", 4, "dungeon", 32, [50, 50],
		_b("hell_stone", {"wall": "hell", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "sarcophagus"], "particles": "embers", "modulate": Color(0.82, 0.66, 0.68)}),
		{"monsters": ["doom_knight", "oblivion_knight", "venom_lord", "balrog"], "count": 22, "boss": {"type": "diablo", "name": "迪亚波罗", "unique": true},
		"exits": [{"to": "river_of_flame"}], "uniques": 0, "music": "music_boss"})

	# ============================================================== ACT 5
	var s5 := _b("snow", {"second": "snow_stone", "trees": ["tree_snowpine1", "tree_snowpine2", "tree_snowdead", "rock_snow", "rock_ice", "bush4"], "props": ["bones1", "skull1", "rubble1", "torch", "banner"],
		"particles": "snow", "modulate": Color(0.9, 0.94, 1.0), "trees_density": 0.05})
	var b5_summit := _b("snow_stone", {"second": "snow", "trees": ["tree_snowpine1", "tree_snowpine2", "tree_snowdead", "rock_snow", "rock_ice"], "props": ["bones1", "skull1", "rubble1", "banner", "torch"],
		"particles": "snow", "modulate": Color(0.88, 0.92, 1.0), "trees_density": 0.02})
	var d5_ice := _b("ice", {"wall": "ice", "props": ["stalagmite2", "rock_ice", "rubble1", "bones1", "torch"], "particles": "snow", "modulate": Color(0.62, 0.68, 0.82)})
	var d5_ice2 := _b("ice", {"wall": "ice", "props": ["stalagmite2", "rock_ice", "rubble1", "chest1", "torch"], "particles": "snow", "modulate": Color(0.6, 0.66, 0.8)})
	var d5_keep := _b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "bones1"], "modulate": Color(0.62, 0.64, 0.76)})
	var d5_keep2 := _b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1", "sarcophagus"], "modulate": Color(0.6, 0.62, 0.75)})
	var d5_dark := _b("stone", {"wall": "tower", "props": ["pillar1", "pillar2", "torch", "rubble1", "bones1", "crate1", "barrel1"], "modulate": Color(0.52, 0.5, 0.6)})
	var d5_hell := _b("hell_stone", {"wall": "hell", "props": ["pillar1", "rubble1", "skull1", "bones1", "torch", "banner"], "particles": "embers", "modulate": Color(0.76, 0.56, 0.5)})
	var d5_hell2 := _b("hell", {"wall": "hell", "props": ["rubble1", "skull1", "bones1", "stalagmite2", "torch"], "particles": "embers", "modulate": Color(0.76, 0.52, 0.46)})
	var d5_summit := _b("snow_stone", {"wall": "tower", "props": ["pillar1", "pillar2", "banner", "torch", "rubble1"], "modulate": Color(0.7, 0.72, 0.82)})

	_a("bloody_foothills", "血腥丘陵", 5, "wild", 33, [64, 64], s5,
		{"monsters": ["enslaved", "hell_carver", "vulture", "yeti", "frozen_horror"], "count": 30, "uniques": 2,
		"boss": {"type": "shenk", "name": "申克", "unique": true, "optional": true},
		"exits": [{"to": "harrogath"}, {"to": "frigid_highlands"}], "waypoint": true, "music": "music_wild"})
	_a("frigid_highlands", "冰冻高地", 5, "wild", 34, [64, 64], s5,
		{"monsters": ["enslaved", "succubus", "yeti", "vulture", "frozen_horror"], "count": 30, "uniques": 2,
		"exits": [{"to": "bloody_foothills"}, {"to": "arreat_plateau"}, {"to": "abaddon", "label": "阿巴顿"}], "waypoint": true, "music": "music_wild"})
	_a("abaddon", "阿巴顿", 5, "dungeon", 34, [40, 40],
		_b("stone", {"wall": "crypt", "props": ["sarcophagus", "pillar1", "torch", "rubble1", "bones1", "skull1", "chest1"], "modulate": Color(0.62, 0.54, 0.52)}),
		{"monsters": ["doom_knight", "oblivion_knight", "succubus", "ghost", "hell_carver", "enslaved"], "count": 28, "uniques": 2,
		"exits": [{"to": "frigid_highlands"}]})
	_a("arreat_plateau", "亚瑞特高原", 5, "wild", 35, [64, 64], s5,
		{"monsters": ["enslaved", "yeti", "succubus", "hell_carver", "frozen_horror"], "count": 30, "uniques": 2,
		"exits": [{"to": "frigid_highlands"}, {"to": "crystalline_passage", "label": "水晶通道"}, {"to": "pit_of_acheron", "label": "阿克伦之坑"}], "waypoint": true, "music": "music_wild"})
	_a("pit_of_acheron", "阿克伦之坑", 5, "dungeon", 35, [40, 40], d5_hell,
		{"monsters": ["doom_knight", "venom_lord", "balrog", "succubus", "ghost"], "count": 30, "uniques": 2,
		"exits": [{"to": "arreat_plateau"}]})
	_a("crystalline_passage", "水晶通道", 5, "dungeon", 35, [46, 46], d5_ice,
		{"monsters": ["frozen_horror", "yeti", "succubus", "doom_knight"], "count": 28, "waypoint": true,
		"exits": [{"to": "arreat_plateau"}, {"to": "glacial_trail"}, {"to": "frozen_river", "label": "冰冻之河"}]})
	_a("frozen_river", "冰冻之河", 5, "dungeon", 35, [42, 42], d5_ice2,
		{"monsters": ["frozen_horror", "yeti", "succubus", "ghost", "enslaved"], "count": 26, "uniques": 1, "waypoint": true,
		"exits": [{"to": "crystalline_passage"}]})
	_a("glacial_trail", "冰河小径", 5, "dungeon", 36, [46, 46], d5_ice2,
		{"monsters": ["frozen_horror", "yeti", "succubus", "ghost"], "count": 28, "waypoint": true,
		"exits": [{"to": "crystalline_passage"}, {"to": "frozen_tundra"}, {"to": "drifter_cavern", "label": "漂泊者洞穴"}]})
	_a("drifter_cavern", "漂泊者洞穴", 5, "dungeon", 36, [40, 40], d5_ice,
		{"monsters": ["frozen_horror", "yeti", "succubus", "ghost"], "count": 28, "uniques": 2,
		"exits": [{"to": "glacial_trail"}]})
	_a("frozen_tundra", "冰冻苔原", 5, "wild", 36, [64, 64], s5,
		{"monsters": ["enslaved", "yeti", "succubus", "frozen_horror", "vulture"], "count": 30, "uniques": 2,
		"exits": [{"to": "glacial_trail"}, {"to": "arreat_summit", "label": "亚瑞特山顶"}, {"to": "infernal_pit", "label": "炼狱之坑"}], "waypoint": true, "music": "music_wild"})
	_a("infernal_pit", "炼狱之坑", 5, "dungeon", 36, [40, 40], d5_hell2,
		{"monsters": ["doom_knight", "oblivion_knight", "venom_lord", "balrog", "succubus"], "count": 30, "uniques": 2,
		"exits": [{"to": "frozen_tundra"}]})
	_a("arreat_summit", "亚瑞特山顶", 5, "wild", 37, [50, 50], b5_summit,
		{"monsters": [], "count": 0, "uniques": 0, "boss": {"type": "ancient", "name": "远古之人", "unique": true},
		"exits": [{"to": "frozen_tundra"},
			{"to": "worldstone_keep_1", "label": "世界之石要塞", "req_quest": "q25_ancients", "req_state": 3, "locked_msg": "远古之人挡在通往世界之石要塞的路上……先接受山顶的试炼。"}],
		"waypoint": true, "music": "music_wild"})
	_a("worldstone_keep_1", "世界之石要塞一层", 5, "dungeon", 37, [48, 48], d5_keep,
		{"monsters": ["worldstone_guard", "succubus", "yeti", "ghost"], "count": 28, "exits": [{"to": "arreat_summit"}, {"to": "worldstone_keep_2"}]})
	_a("worldstone_keep_2", "世界之石要塞二层", 5, "dungeon", 37, [48, 48], d5_keep2,
		{"monsters": ["worldstone_guard", "succubus", "yeti", "ghost"], "count": 30, "waypoint": true,
		"exits": [{"to": "worldstone_keep_1"}, {"to": "worldstone_keep_3"}]})
	_a("worldstone_keep_3", "世界之石要塞三层", 5, "dungeon", 38, [48, 48], d5_keep2,
		{"monsters": ["worldstone_guard", "doom_knight", "succubus", "yeti", "ghost"], "count": 30, "uniques": 2,
		"exits": [{"to": "worldstone_keep_2"}, {"to": "throne_of_destruction"}]})
	_a("throne_of_destruction", "毁灭王座", 5, "dungeon", 38, [46, 46], d5_keep2,
		{"monsters": ["worldstone_guard", "doom_knight", "succubus", "ghost"], "count": 14, "uniques": 0,
		"exits": [{"to": "worldstone_keep_3"}, {"to": "worldstone_chamber", "label": "世界之石大殿"}], "music": "music_boss"})
	_a("worldstone_chamber", "世界之石大殿", 5, "dungeon", 39, [36, 36], d5_summit,
		{"monsters": ["worldstone_guard", "doom_knight"], "count": 6, "uniques": 0, "boss": {"type": "baal", "name": "巴尔", "unique": true},
		"exits": [{"to": "throne_of_destruction"}], "music": "music_boss"})
	_a("nihlathaks_temple", "尼拉塞克的神殿", 5, "dungeon", 36, [40, 40], d5_dark,
		{"monsters": ["zombie", "skeleton", "bone_warrior", "enslaved", "succubus", "ghost"], "count": 26, "uniques": 1,
		"exits": [{"to": "harrogath"}, {"to": "halls_of_anguish"}]})
	_a("halls_of_anguish", "痛苦之厅", 5, "dungeon", 37, [40, 40], d5_dark,
		{"monsters": ["zombie", "skeleton", "bone_warrior", "enslaved", "succubus", "ghost", "frozen_horror"], "count": 28, "uniques": 1,
		"exits": [{"to": "nihlathaks_temple"}, {"to": "halls_of_pain"}]})
	_a("halls_of_pain", "苦痛之厅", 5, "dungeon", 37, [40, 40], d5_dark,
		{"monsters": ["zombie", "skeleton", "bone_warrior", "enslaved", "succubus", "ghost", "frozen_horror"], "count": 28, "uniques": 1,
		"exits": [{"to": "halls_of_anguish"}, {"to": "halls_of_vaught"}], "waypoint": true})
	_a("halls_of_vaught", "沃特之厅", 5, "dungeon", 38, [40, 40], d5_dark,
		{"monsters": ["zombie", "skeleton", "bone_warrior", "enslaved", "succubus", "ghost"], "count": 20, "uniques": 0,
		"boss": {"type": "nihlathak", "name": "尼拉塞克", "unique": true},
		"exits": [{"to": "halls_of_pain"}], "music": "music_boss"})
	_apply_bestiary_v3()


static func _apply_bestiary_v3() -> void:
	# new / missing monster families folded into the existing area pools
	var extras: Dictionary = {
		"blood_moor": ["cave_bat", "grave_hound"],
		"den_of_evil": ["cave_bat", "dried_corpse"],
		"cold_plains": ["rogue_brute", "cave_bat"],
		"burial_grounds": ["dried_corpse", "grave_hound", "skeleton_mage"],
		"crypt": ["dried_corpse", "skeleton_mage", "grave_hound"],
		"mausoleum": ["dried_corpse", "skeleton_mage", "grave_hound"],
		"cave_1": ["cave_bat", "dried_corpse", "grave_hound"],
		"cave_2": ["cave_bat", "grave_hound", "skeleton_mage"],
		"stony_field": ["blood_clan", "rogue_brute"],
		"underground_passage_1": ["cave_bat", "rogue_brute"],
		"underground_passage_2": ["cave_bat", "rogue_brute", "grave_hound"],
		"dark_wood": ["blood_clan"],
		"black_marsh": ["blood_clan", "cave_bat"],
		"forgotten_tower": ["rogue_brute", "skeleton_mage"],
		"tower_cellar_1": ["rogue_brute", "skeleton_mage", "dried_corpse"],
		"tower_cellar_2": ["rogue_brute", "skeleton_mage", "dried_corpse"],
		"tower_cellar_3": ["rogue_brute", "skeleton_mage", "dried_corpse"],
		"tower_cellar_4": ["rogue_brute", "skeleton_mage", "dried_corpse"],
		"tower_cellar_5": ["rogue_brute", "skeleton_mage"],
		"tamoe_highland": ["blood_clan", "rogue_brute"],
		"pit_1": ["rogue_brute", "skeleton_mage", "grave_hound"],
		"pit_2": ["rogue_brute", "skeleton_mage", "grave_hound"],
		"outer_cloister": ["rogue_brute", "skeleton_mage"],
		"barracks": ["rogue_brute", "blood_clan"],
		"jail": ["skeleton_mage", "rogue_brute", "dried_corpse"],
		"jail_2": ["skeleton_mage", "rogue_brute", "dried_corpse"],
		"jail_3": ["skeleton_mage", "rogue_brute", "dried_corpse"],
		"inner_cloister": ["rogue_brute", "blood_clan", "skeleton_mage"],
		"cathedral": ["skeleton_mage", "dried_corpse"],
		"catacombs_1": ["dried_corpse", "skeleton_mage", "grave_hound"],
		"catacombs_2": ["dried_corpse", "skeleton_mage", "grave_hound"],
		"catacombs_3": ["dried_corpse", "skeleton_mage", "grave_hound"],
		"andariels_lair": ["dried_corpse", "cave_bat"],
		"rocky_waste": ["dried_corpse", "claw_viper"],
		"stony_tomb_1": ["dried_corpse", "grave_hound"],
		"stony_tomb_2": ["dried_corpse", "grave_hound", "skeleton_mage"],
		"dry_hills": ["dried_corpse", "grave_hound"],
		"halls_of_the_dead_1": ["dried_corpse", "skeleton_mage", "greater_mummy"],
		"halls_of_the_dead_2": ["dried_corpse", "skeleton_mage", "greater_mummy"],
		"halls_of_the_dead_3": ["dried_corpse", "skeleton_mage", "greater_mummy"],
		"far_oasis": ["claw_viper", "salamander"],
		"maggot_lair_1": ["grave_hound"],
		"maggot_lair_2": ["grave_hound"],
		"maggot_lair_3": ["grave_hound"],
		"lost_city": ["skeleton_mage", "claw_viper"],
		"ancient_tunnels_1": ["greater_mummy", "skeleton_mage", "grave_hound"],
		"ancient_tunnels_2": ["greater_mummy", "skeleton_mage", "grave_hound"],
		"valley_of_snakes": ["claw_viper", "salamander"],
		"claw_viper_temple_1": ["salamander"],
		"claw_viper_temple_2": ["salamander"],
		"sewers_1": ["dried_corpse", "grave_hound"],
		"sewers_2": ["dried_corpse", "grave_hound"],
		"sewers_3": ["dried_corpse"],
		"harem_1": ["dried_corpse", "grave_hound"],
		"harem_2": ["dried_corpse", "grave_hound"],
		"palace_cellar_1": ["dried_corpse", "grave_hound"],
		"palace_cellar_2": ["dried_corpse", "grave_hound"],
		"palace_cellar_3": ["dried_corpse", "grave_hound", "skeleton_mage"],
		"arcane_sanctuary": ["skeleton_mage", "wraith"],
		"tal_rashas_chamber": ["greater_mummy"],
		"canyon_of_the_magi": ["dried_corpse", "salamander", "skeleton_mage"],
		"spider_forest": ["gloam", "soul_killer", "bramble_hulk"],
		"spider_cavern": ["gloam", "bog_lurker", "soul_killer"],
		"arachnid_lair": ["gloam", "soul_killer"],
		"great_marsh": ["bog_lurker", "gloam", "drowned_carcass", "bramble_hulk"],
		"swampy_pit_1": ["bog_lurker", "gloam", "drowned_carcass", "bramble_hulk"],
		"swampy_pit_2": ["bog_lurker", "gloam", "drowned_carcass", "bramble_hulk"],
		"swampy_pit_3": ["bog_lurker", "gloam", "drowned_carcass", "bramble_hulk"],
		"flayer_jungle": ["gloam", "bog_lurker", "soul_killer", "bramble_hulk"],
		"flayer_dungeon_1": ["drowned_carcass", "gloam", "soul_killer"],
		"flayer_dungeon_2": ["drowned_carcass", "gloam", "soul_killer"],
		"flayer_dungeon_3": ["drowned_carcass", "gloam", "soul_killer"],
		"lower_kurast": ["rogue_brute", "skeleton_mage", "soul_killer"],
		"kurast_bazaar": ["gargoyle_trap", "rogue_brute"],
		"kurast_sewers_1": ["bog_lurker", "drowned_carcass", "grave_hound"],
		"kurast_sewers_2": ["bog_lurker", "drowned_carcass", "grave_hound"],
		"ruined_temple": ["gargoyle_trap", "skeleton_mage", "wraith"],
		"disused_fane": ["gargoyle_trap", "skeleton_mage", "wraith"],
		"upper_kurast": ["gargoyle_trap", "rogue_brute"],
		"forgotten_reliquary": ["gargoyle_trap", "skeleton_mage", "wraith"],
		"forgotten_temple": ["gargoyle_trap", "skeleton_mage", "wraith"],
		"travincal": ["gargoyle_trap"],
		"durance_1": ["gargoyle_trap", "skeleton_mage"],
		"durance_2": ["gargoyle_trap", "skeleton_mage"],
		"durance_3": ["gargoyle_trap", "skeleton_mage"],
		"outer_steppes": ["hell_hound", "wraith"],
		"plains_of_despair": ["hell_hound", "wraith"],
		"city_of_the_damned": ["hell_hound", "death_lord", "wraith"],
		"river_of_flame": ["magma_golem", "hell_hound", "death_lord", "wraith"],
		"chaos_sanctuary": ["magma_golem", "death_lord", "wraith", "hell_hound", "hell_lord"],
		"bloody_foothills": ["frost_wolf", "reanimated_horde", "hell_witch"],
		"frigid_highlands": ["frost_wolf", "blunderbore", "hell_witch"],
		"arreat_plateau": ["frost_wolf", "blunderbore", "reanimated_horde", "hell_witch"],
		"abaddon": ["death_lord", "wraith", "hell_hound", "ice_wraith"],
		"pit_of_acheron": ["magma_golem", "hell_hound", "death_lord", "hell_lord"],
		"infernal_pit": ["magma_golem", "hell_lord", "death_lord", "hell_hound"],
		"crystalline_passage": ["frost_wolf", "ice_wraith", "frost_mage"],
		"frozen_river": ["frost_wolf", "ice_wraith", "frost_mage"],
		"glacial_trail": ["frost_wolf", "ice_wraith", "blunderbore"],
		"drifter_cavern": ["blunderbore", "ice_wraith", "storm_bat"],
		"frozen_tundra": ["frost_wolf", "reanimated_horde", "storm_bat", "hell_witch"],
		"worldstone_keep_1": ["death_lord", "wraith", "storm_bat", "bone_warlord"],
		"worldstone_keep_2": ["death_lord", "wraith", "storm_bat", "reanimated_horde"],
		"worldstone_keep_3": ["hell_lord", "death_lord", "wraith", "storm_bat", "bone_warlord"],
		"throne_of_destruction": ["arachnid", "greater_mummy", "venom_lord", "minions_of_destruction"],
		"worldstone_chamber": ["minions_of_destruction"],
		"nihlathaks_temple": ["reanimated_horde", "wraith", "ice_wraith"],
		"halls_of_anguish": ["reanimated_horde", "wraith", "ice_wraith"],
		"halls_of_pain": ["reanimated_horde", "wraith", "ice_wraith"],
		"halls_of_vaught": ["reanimated_horde", "ice_wraith"],
	}
	for ti in 7:
		extras["tal_rashas_tomb_" + str(ti + 1)] = ["greater_mummy", "skeleton_mage", "dried_corpse"]
	for aid in extras:
		if not AREAS.has(aid):
			continue
		var a: Dictionary = AREAS[aid]
		var cur: Array = a.get("monsters", [])
		for mid in extras[aid]:
			if not cur.has(mid):
				cur.append(mid)
		a["monsters"] = cur
	# named super uniques: fixed named elites with classic Diablo II bosses
	var su: Dictionary = {
		"cold_plains": [
			{"type": "rogue_stalker", "name": "冷鸦", "title": "冰冷之原的猎手", "tint": [0.8, 0.9, 1.1]},
			{"type": "carver_shaman", "name": "毕须博须", "title": "沉沦魔的萨满"}],
		"stony_field": [{"type": "carver", "name": "拉卡尼休", "title": "石阵的守卫", "scale": 1.25}],
		"dark_wood": [{"type": "rogue_brute", "name": "血女巫", "title": "黑暗森林的女猎手"}],
		"tristram": [{"type": "brute", "name": "格里斯瓦德", "title": "崔斯特瑞姆的铁匠"}],
		"barracks": [{"type": "brute", "name": "铁匠", "title": "兵营的铁匠"}],
		"jail": [{"type": "brute", "name": "皮兹・污牙", "title": "监牢的狱卒"}],
		"cathedral": [{"type": "bone_warrior", "name": "骨灰", "title": "大教堂的守墓人"}],
		"pit_1": [{"type": "devilkin_shaman", "name": "牙皮", "title": "地洞的萨满"}],
		"tower_cellar_3": [{"type": "rogue_hunter", "name": "暗影猎手", "title": "塔地牢的看守"}],
		"rocky_waste": [{"type": "dried_corpse", "name": "爬行怪", "title": "碎石荒地的行尸"}],
		"dry_hills": [{"type": "bandit", "name": "火眼", "title": "干燥高地的强盗头目"}],
		"far_oasis": [{"type": "death_beetle", "name": "甲虫爆裂", "title": "遥远的绿洲的甲虫王", "scale": 1.3}],
		"lost_city": [{"type": "greater_mummy", "name": "暗长老", "title": "遗失之城的守墓人"}],
		"maggot_lair_3": [{"type": "sand_maggot", "name": "冷虫", "title": "蛆虫巢穴的母虫", "scale": 1.5, "tint": [0.7, 0.9, 1.0]}],
		"claw_viper_temple_2": [{"type": "claw_viper", "name": "尖牙", "title": "利爪蝮蛇神殿的守卫", "scale": 1.25}],
		"halls_of_the_dead_3": [{"type": "ghost", "name": "血女巫", "title": "亡者大厅的怨灵", "scale": 1.2}],
		"tal_rashas_tomb_7": [{"type": "greater_mummy", "name": "远古卡", "title": "塔·拉夏的忠仆", "scale": 1.2}],
		"spider_cavern": [{"type": "flame_spider", "name": "燃烧的萨萨克", "title": "蜘蛛巢穴的母蛛", "scale": 1.4}],
		"flayer_jungle": [{"type": "thorned_hulk", "name": "风暴之树", "title": "剥皮丛林的古树", "scale": 1.35}],
		"flayer_dungeon_3": [{"type": "flayer_shaman", "name": "恩杜古", "title": "剥皮地牢的巫医"}],
		"ruined_temple": [{"type": "zealot", "name": "女仆萨莉娜", "title": "废弃神殿的守卫"}],
		"great_marsh": [{"type": "bog_lurker", "name": "泥沼之王", "title": "庞大湿地的主宰", "scale": 1.3}],
		"travincal": [
			{"type": "council_member", "name": "格勒布・炎拳", "title": "最高议会成员"},
			{"type": "council_member", "name": "伊斯梅尔・恶手", "title": "最高议会成员"},
			{"type": "council_member", "name": "图尔克・冰拳", "title": "最高议会成员"}],
		"durance_3": [
			{"type": "council_member", "name": "布雷姆・火花拳", "title": "憎恨的囚牢的守卫"},
			{"type": "priest", "name": "维安・虚空使者", "title": "憎恨的囚牢的祭司"},
			{"type": "council_member", "name": "马弗・龙爪", "title": "憎恨的囚牢的守卫"}],
		"outer_steppes": [{"type": "hell_hound", "name": "撕魂", "title": "外围荒原的恶犬"}],
		"plains_of_despair": [{"type": "wraith", "name": "绝望之影", "title": "绝望平原的怨灵"}],
		"city_of_the_damned": [{"type": "death_lord", "name": "屠城者", "title": "诅咒之城的领主"}],
		"chaos_sanctuary": [
			{"type": "oblivion_knight", "name": "大维齐尔", "title": "混沌的封印守卫"},
			{"type": "doom_knight", "name": "迪塞斯领主", "title": "混沌的封印守卫"},
			{"type": "venom_lord", "name": "灵魂污染者", "title": "混沌的封印守卫", "scale": 1.4}],
		"bloody_foothills": [{"type": "enslaved", "name": "血腥监工", "title": "申克的副官"}],
		"frigid_highlands": [{"type": "enslaved", "name": "艾德里奇", "title": "被诅咒者"}],
		"arreat_plateau": [{"type": "blunderbore", "name": "瑟斯・索克", "title": "高原的巨汉"}],
		"crystalline_passage": [{"type": "frozen_horror", "name": "斯纳普切", "title": "冰晶的碎裂者"}],
		"frozen_river": [{"type": "yeti", "name": "冰霜之牙", "title": "冰冻之河的雪怪", "scale": 1.4}],
		"glacial_trail": [{"type": "reanimated_horde", "name": "碎骨者", "title": "冰河小径的尸兵"}],
		"nihlathaks_temple": [{"type": "reanimated_horde", "name": "皮叔", "title": "尼拉塞克的卫士", "tint": [0.8, 0.9, 0.8], "scale": 1.15}],
		"throne_of_destruction": [{"type": "minions_of_destruction", "name": "毁灭者李斯特", "title": "巴尔的最后仆从", "scale": 1.25, "tint": [0.7, 0.55, 0.85]}],
		"worldstone_keep_3": [{"type": "hell_lord", "name": "世界之石的守门人", "title": "地狱领主"}],
	}
	for aid2 in su:
		if AREAS.has(aid2):
			AREAS[aid2]["super_uniques"] = su[aid2]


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
