extends Node
## Global game state: current character, derived stats, inventory ops, saves.

signal stats_changed
signal inventory_changed
signal level_up(level)
signal message(text: String)

const SAVE_DIR := "user://saves/"
const SETTINGS_PATH := "user://settings.json"
const INV_COLS := 10
const INV_ROWS := 4
const STASH_COLS := 6
const STASH_ROWS := 8

var character: Dictionary = {}
var has_character := false
var current_slot := 0
var world = null
var main = null
var settings: Dictionary = {"music": 0.65, "sfx": 0.8, "damage_numbers": true, "screen_shake": true}
var runtime_mods: Dictionary = {}     # source -> {stat: value}
var _equip_cache: Dictionary = {}


func _ready() -> void:
	_ensure_dirs()
	load_settings()


func _ensure_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))


# ===========================================================================
# settings
# ===========================================================================
func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				settings[k] = d[k]
	Audio.set_music_volume(float(settings.get("music", 0.65)))
	Audio.set_sfx_volume(float(settings.get("sfx", 0.8)))


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))
	Audio.set_music_volume(float(settings.get("music", 0.65)))
	Audio.set_sfx_volume(float(settings.get("sfx", 0.8)))


# ===========================================================================
# new / load / save
# ===========================================================================
func new_character(cls_id: String, char_name: String, hardcore: bool = false) -> Dictionary:
	var cd: Dictionary = ClassesDB.CLASSES[cls_id]
	var now := int(Time.get_unix_time_from_system())
	var c := {
		"name": char_name if char_name.strip_edges() != "" else "无名者",
		"cls": cls_id, "level": 1, "xp": 0,
		"str": int(cd["str"]), "dex": int(cd["dex"]), "vit": int(cd["vit"]), "energy": int(cd["energy"]),
		"stat_points": 0, "skill_points": 0,
		"skills": {}, "binds": cd["binds"].duplicate(),
		"life": 0.0, "mana": 0.0, "stamina": 0.0, "gold": 0,
		"inv": [], "stash": [], "belt": [null, null, null, null],
		"equip": {"helm": null, "amulet": null, "armor": null, "weapon": null, "shield": null,
			"gloves": null, "belt": null, "boots": null, "ring1": null, "ring2": null},
		"bonuses": {"life": 0, "mana": 0, "res": 0},
		"area": "rogue_encampment", "difficulty": 0, "seed": randi() % 1000000 + 1,
		"quests": {}, "waypoints": ["rogue_encampment"],
		"unlocks": {"next_act": 1, "merc": false, "cain": false, "nightmare": false, "hell": false},
		"mercenary": null, "hardcore": hardcore,
		"stats": {"kills": 0, "deaths": 0, "playtime": 0.0, "bosses": 0},
		"created": now,
	}
	character = c
	has_character = true
	ItemGen.ensure_uid_counter([])
	# starting gear
	var w := ItemGen.base_item(cd["start_weapon"])
	if not w.is_empty():
		w["equip_slot"] = "weapon"
		_equip_direct(w)
	if str(cd.get("start_shield", "")) != "":
		var s := ItemGen.base_item(cd["start_shield"])
		if not s.is_empty():
			_equip_direct(s)
	var ar := ItemGen.base_item(cd["start_armor"])
	if not ar.is_empty():
		_equip_direct(ar)
	# consumables
	for base_id in ["potion_minor_heal", "potion_minor_heal", "potion_minor_heal", "potion_minor_mana"]:
		add_item(ItemGen.make_consumable(base_id), "inv")
	for base_id in ["potion_minor_heal", "potion_minor_mana", "scroll_tp", "scroll_tp", "scroll_id", "scroll_id"]:
		add_item(ItemGen.make_consumable(base_id), "inv")
	# init quests
	init_quests()
	runtime_mods.clear()
	recalc_stats(true)
	character["life"] = float(character["derived"]["life"])
	character["mana"] = float(character["derived"]["mana"])
	character["stamina"] = float(character["derived"]["stamina"])
	return c


func init_quests() -> void:
	var qs: Dictionary = QuestDB.QUESTS
	for qid in qs:
		character["quests"][qid] = {"state": 0, "progress": 0}
	if character["quests"].has("q1_den"):
		character["quests"]["q1_den"]["state"] = 1


func _equip_direct(item: Dictionary) -> void:
	var b: Dictionary = ItemGen.base_of(item)
	var kind: String = b.get("kind", "")
	var slot := kind
	if kind == "ring":
		slot = "ring1" if character["equip"]["ring1"] == null else "ring2"
	elif kind == "weapon":
		slot = "weapon"
	character["equip"][slot] = item
	item["ix"] = -1
	item["iy"] = -1


func save_game(slot: int = 0) -> bool:
	if not has_character:
		return false
	_ensure_dirs()
	var c := character.duplicate(true)
	# runtime-only fields
	c.erase("derived")
	var data := {"char": c, "version": 1, "saved_at": int(Time.get_unix_time_from_system())}
	var f := FileAccess.open(SAVE_DIR + "slot_%d.json" % slot, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	return true


func load_slot(slot: int) -> bool:
	var path := SAVE_DIR + "slot_%d.json" % slot
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or not d.has("char"):
		return false
	_load_char_dict(d["char"])
	return true


func _load_char_dict(c: Dictionary) -> void:
	# JSON turns ints into floats; normalize numbers
	character = c
	has_character = true
	for k in ["level", "xp", "str", "dex", "vit", "energy", "stat_points", "skill_points", "gold", "difficulty", "seed"]:
		character[k] = int(character.get(k, 0))
	character["level"] = max(1, int(character["level"]))
	character["life"] = float(character.get("life", 1))
	character["mana"] = float(character.get("mana", 0))
	character["stamina"] = float(character.get("stamina", 0))
	var skills: Dictionary = character.get("skills", {})
	character["skills"] = {}
	for k in skills:
		character["skills"][k] = int(skills[k])
	# normalize items
	for arr_key in ["inv", "stash"]:
		var arr: Array = character.get(arr_key, [])
		for it in arr:
			if it is Dictionary:
				_normalize_item(it)
				it["ix"] = int(it.get("ix", 0))
				it["iy"] = int(it.get("iy", 0))
	for i in 4:
		character["belt"][i] = character["belt"][i] if (character["belt"][i] is Dictionary) else null
		if character["belt"][i] != null:
			_normalize_item(character["belt"][i])
	# migration: if items have no grid pos, assign sequentially
	for arr_key in ["inv", "stash"]:
		var cols := INV_COLS if arr_key == "inv" else STASH_COLS
		var rows := INV_ROWS if arr_key == "inv" else STASH_ROWS
		for it in character[arr_key]:
			if not _fits(arr_key, it, int(it["ix"]), int(it["iy"]), it) or _overlaps_existing(arr_key, it):
				it["ix"] = -1
				_find_free_and_set(arr_key, it)
	for slot in character["equip"]:
		var e = character["equip"][slot]
		if e is Dictionary:
			_normalize_item(e)
	for i in 4:
		var bl = character["belt"][i]
		if bl is Dictionary:
			_normalize_item(bl)
	# collect all items for uid counter
	var all_items: Array = []
	all_items.append_array(character["inv"])
	all_items.append_array(character["stash"])
	for slot in character["equip"]:
		if character["equip"][slot] != null:
			all_items.append(character["equip"][slot])
	for b in character["belt"]:
		if b != null:
			all_items.append(b)
	ItemGen.ensure_uid_counter(all_items)
	for qid in QuestDB.QUESTS:
		if not character["quests"].has(qid):
			character["quests"][qid] = {"state": 0, "progress": 0}
	for k in ["unlocks", "stats", "waypoints", "binds", "equip"]:
		if not character.has(k):
			character[k] = {}


func _normalize_item(it: Dictionary) -> void:
	for k in ["uid", "ilvl", "lvl", "qty", "base_def"]:
		if it.has(k):
			it[k] = int(it[k])
	if not it.has("qty"):
		it["qty"] = 1
	if it.has("base_dmg") and it["base_dmg"] is Array:
		it["base_dmg"] = [int(it["base_dmg"][0]), int(it["base_dmg"][1])]
	var mods: Dictionary = it.get("mods", {})
	for k in mods:
		mods[k] = int(round(float(mods[k])))
	it["mods"] = mods


func delete_slot(slot: int) -> void:
	var path := SAVE_DIR + "slot_%d.json" % slot
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func slot_info(slot: int) -> Dictionary:
	var path := SAVE_DIR + "slot_%d.json" % slot
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or not d.has("char"):
		return {}
	var c: Dictionary = d["char"]
	return {"name": c.get("name", "?"), "cls": c.get("cls", "amazon"), "level": int(c.get("level", 1)),
		"area": c.get("area", "rogue_encampment"), "hardcore": c.get("hardcore", false),
		"difficulty": int(c.get("difficulty", 0)), "saved_at": int(d.get("saved_at", 0))}


# ===========================================================================
# derived stats
# ===========================================================================
func class_def() -> Dictionary:
	return ClassesDB.CLASSES.get(character.get("cls", "amazon"), ClassesDB.CLASSES["amazon"])


func equip_mods() -> Dictionary:
	# aggregate mods from all equipped items incl. set bonuses
	var out: Dictionary = {}
	var counts: Dictionary = {}
	for slot in character["equip"]:
		var it = character["equip"][slot]
		if it is Dictionary:
			var set_id: String = it.get("set", "")
			if set_id != "":
				counts[set_id] = int(counts.get(set_id, 0)) + 1
	# set bonuses
	var set_bonuses: Dictionary = {}
	for set_id in counts:
		var s: Dictionary = ItemsDB.SETS.get(set_id, {})
		for b in s.get("bonuses", []):
			if int(counts[set_id]) >= int(b["count"]):
				for k in b["mods"]:
					set_bonuses[k] = float(set_bonuses.get(k, 0.0)) + float(b["mods"][k])
	for slot in character["equip"]:
		var it2 = character["equip"][slot]
		if it2 is Dictionary:
			var m := ItemGen.item_mods(it2)
			for k in m:
				out[k] = float(out.get(k, 0.0)) + float(m[k])
	for k in set_bonuses:
		out[k] = float(out.get(k, 0.0)) + float(set_bonuses[k])
	# non-weapon armor set pieces defense flat is in mods.def; base_def handled separately
	return out


func character_set_bonus(set_id: String) -> Dictionary:
	var counts := 0
	for slot in character["equip"]:
		var it = character["equip"][slot]
		if it is Dictionary and it.get("set", "") == set_id:
			counts += 1
	var out: Dictionary = {}
	var s: Dictionary = ItemsDB.SETS.get(set_id, {})
	for b in s.get("bonuses", []):
		if counts >= int(b["count"]):
			for k in b["mods"]:
				out[k] = float(out.get(k, 0.0)) + float(b["mods"][k])
	return out


func equipped_set_count(set_id: String) -> int:
	var n := 0
	for slot in character["equip"]:
		var it = character["equip"][slot]
		if it is Dictionary and it.get("set", "") == set_id:
			n += 1
	return n


func character_has_set_piece(set_id: String, base_id: String) -> bool:
	for slot in character["equip"]:
		var it = character["equip"][slot]
		if it is Dictionary and it.get("set", "") == set_id and it.get("base", "") == base_id:
			return true
	return false


func runtime_mods_merged() -> Dictionary:
	var out: Dictionary = {}
	for src in runtime_mods:
		var m: Dictionary = runtime_mods[src]
		for k in m:
			out[k] = float(out.get(k, 0.0)) + float(m[k])
	return out


func set_runtime_mods(source: String, mods: Dictionary) -> void:
	runtime_mods[source] = mods.duplicate()
	recalc_stats()


func clear_runtime_mods(source: String = "") -> void:
	if source == "":
		runtime_mods.clear()
	else:
		runtime_mods.erase(source)
	recalc_stats()


func passive_bonuses() -> Dictionary:
	var out := {"crit": 0.0, "dodge": 0.0, "pierce": 0.0, "ar_pct": 0.0, "def_pct": 0.0, "mana_regen_pct": 0.0,
		"fire_mastery": 0.0, "lightning_mastery": 0.0, "speed_pct": 0.0, "stamina_pct": 0.0, "dmg_pct": 0.0,
		"skeleton_mastery": 0.0, "golem_mastery": 0.0, "summon_resist": 0.0, "find_potion": 0.0, "ar_flat": 0.0}
	var skills: Dictionary = character.get("skills", {})
	var skill_levels: Dictionary = {}
	for sid in skills:
		skill_levels[sid] = int(skills[sid])
	var weapon_cls := ""
	var wp = character["equip"].get("weapon")
	if wp is Dictionary:
		weapon_cls = str(ItemGen.base_of(wp).get("cls", ""))
	for sid in skill_levels:
		var lvl: int = int(skill_levels[sid])
		if lvl <= 0:
			continue
		var sk: Dictionary = SkillsDB.SKILLS.get(sid, {})
		if sk.is_empty() or sk["type"] != "passive":
			continue
		var vals := SkillsDB.raw_values(sid, lvl, skill_levels)
		match sid:
			"critical_strike": out["crit"] += vals.get("crit", 0.0)
			"dodge": out["dodge"] += vals.get("dodge", 0.0)
			"pierce": out["pierce"] += vals.get("pierce", 0.0)
			"penetrate": out["ar_pct"] += vals.get("ar_pct", 0.0)
			"warmth": out["mana_regen_pct"] += vals.get("mana_regen_pct", 0.0)
			"fire_mastery": out["fire_mastery"] += vals.get("fire_mastery", 0.0)
			"lightning_mastery": out["lightning_mastery"] += vals.get("lightning_mastery", 0.0)
			"iron_skin": out["def_pct"] += vals.get("def_pct", 0.0)
			"increased_stamina": out["stamina_pct"] += vals.get("stamina_pct", 0.0)
			"increased_speed": out["speed_pct"] += vals.get("speed_pct", 0.0)
			"sword_mastery", "axe_mastery", "mace_mastery":
				if weapon_cls == str(vals.get("mastery_cls", "")):
					out["ar_pct"] += vals.get("mastery_pct", 0.0)
					out["dmg_pct"] += vals.get("mastery_pct", 0.0)
			"skeleton_mastery": out["skeleton_mastery"] += vals.get("skeleton_mastery", 0.0)
			"golem_mastery": out["golem_mastery"] += vals.get("golem_mastery", 0.0)
			"summon_resist": out["summon_resist"] += vals.get("summon_resist", 0.0)
			"find_potion": out["find_potion"] += vals.get("find_potion", 0.0)
	out["crit"] = minf(out["crit"], 70.0)
	out["dodge"] = minf(out["dodge"], 45.0)
	out["pierce"] = minf(out["pierce"], 90.0)
	return out


func recalc_stats(fill: bool = false) -> void:
	if not has_character:
		return
	var c := character
	var cd := class_def()
	var em := equip_mods()
	var rm := runtime_mods_merged()
	var mods: Dictionary = {}
	for k in em: mods[k] = float(mods.get(k, 0.0)) + float(em[k])
	for k in rm: mods[k] = float(mods.get(k, 0.0)) + float(rm[k])
	var pas := passive_bonuses()
	var s_str: int = int(c["str"]) + int(mods.get("str", 0.0))
	var s_dex: int = int(c["dex"]) + int(mods.get("dex", 0.0))
	var s_vit: int = int(c["vit"]) + int(mods.get("vit", 0.0))
	var s_energy: int = int(c["energy"]) + int(mods.get("energy", 0.0))
	var lvl: int = int(c["level"])
	var bon: Dictionary = c.get("bonuses", {})
	var life_base: float = float(cd["life"]) + float(lvl - 1) * float(cd["life_per_level"]) + float(s_vit) * float(cd["life_per_vit"]) + float(bon.get("life", 0))
	var life: float = (life_base + float(mods.get("life", 0.0))) * (1.0 + float(mods.get("life_pct", 0.0)) / 100.0)
	var mana_base: float = float(cd["mana"]) + float(lvl - 1) * float(cd["mana_per_level"]) + float(s_energy) * float(cd["mana_per_energy"]) + float(bon.get("mana", 0))
	var mana: float = (mana_base + float(mods.get("mana", 0.0))) * (1.0 + float(mods.get("mana_pct", 0.0)) / 100.0)
	var stam_base: float = float(cd["stamina"]) + float(lvl - 1) * float(cd["stamina_per_level"])
	var stamina: float = stam_base * (1.0 + (float(mods.get("stamina_pct", 0.0)) + float(pas["stamina_pct"])) / 100.0)
	life = maxf(1.0, floor(life)); mana = maxf(1.0, floor(mana)); stamina = maxf(1.0, floor(stamina))
	# attack rating
	var ar: float = 5.0 + float(s_dex) * 5.0 + float(lvl) * 2.0 + float(mods.get("ar", 0.0))
	ar *= 1.0 + (float(mods.get("ar_pct", 0.0)) + float(pas["ar_pct"])) / 100.0
	# defense
	var piece_def := 0.0
	for slot in ["helm", "armor", "shield", "gloves", "boots", "belt"]:
		var it = c["equip"].get(slot)
		if it is Dictionary:
			piece_def += float(it.get("base_def", 0))
	var total_def: float = (piece_def + float(mods.get("def", 0.0)) + float(int(s_dex / 4))) * (1.0 + (float(mods.get("def_pct", 0.0)) + float(pas["def_pct"])) / 100.0)
	# weapon & block
	var wp = c["equip"].get("weapon")
	var weapon_cls := ""
	var ranged := false
	var weapon_speed := 1.0
	var wd := [2, 5]
	if wp is Dictionary:
		var wb: Dictionary = ItemGen.base_of(wp)
		weapon_cls = str(wb.get("cls", ""))
		ranged = bool(wb.get("ranged", false))
		weapon_speed = float(wb.get("speed", 1.0))
		var wim := ItemGen.item_mods(wp)
		# strip def_pct from set bonuses? keep; set def pct already in mods.def_pct global; for weapon only ed etc matter
		var bd: Array = wp.get("base_dmg", wb.get("dmg", [2, 5]))
		var mn: float = float(bd[0]) + float(wim.get("dmg_min", 0.0))
		var mx: float = float(bd[1]) + float(wim.get("dmg_max", 0.0))
		var attr_bonus := 0.0
		if ranged:
			attr_bonus = float(s_dex) * 0.85
		else:
			attr_bonus = float(s_str) * 0.85
		var ed: float = float(wim.get("ed", 0.0)) + attr_bonus + float(pas["dmg_pct"]) + float(mods.get("dmg_pct", 0.0))
		wd = [int(round(mn * (1.0 + ed / 100.0))), int(round(mx * (1.0 + ed / 100.0)))]
	# elemental from gear + runtime
	var elem := {}
	for el in ["fire", "cold", "light", "poison"]:
		var emn: float = float(mods.get(el + "_min", 0.0))
		var emx: float = float(mods.get(el + "_max", 0.0))
		if emx > 0.0 or emn > 0.0:
			elem[el] = [maxf(0.0, emn), maxf(0.0, emx)]
	# block
	var block := 0.0
	var sh = c["equip"].get("shield")
	if sh is Dictionary:
		var sb: Dictionary = ItemGen.base_of(sh)
		var sim := ItemGen.item_mods(sh)
		block = float(sb.get("block", 0)) + float(sim.get("block", 0.0)) + float(mods.get("block", 0.0)) + maxf(0.0, float(s_dex - 15) * 0.5)
		block = minf(block, 75.0)
	# resists
	var res := {}
	for el in ["fire", "cold", "light", "poison"]:
		var rv: float = float(mods.get("res_" + el, 0.0)) + float(mods.get("all_res", 0.0)) + float(bon.get("res", 0))
		res[el] = clampf(rv, -100.0, 80.0)
	# speeds
	var ias: float = float(mods.get("ias", 0.0))
	var fcr: float = float(mods.get("fcr", 0.0))
	var frw: float = float(mods.get("frw", 0.0)) + float(pas["speed_pct"])
	var atk_cd: float = 0.60 * weapon_speed / (1.0 + ias / 100.0)
	var cast_cd: float = 0.48 / (1.0 + fcr / 100.0)
	var walk_speed: float = 285.0 * (1.0 + frw / 100.0)
	var crit: float = 5.0 + float(pas["crit"])
	var dodge: float = float(pas["dodge"])
	var pierce: float = float(pas["pierce"])
	var all_skills: int = int(mods.get("all_skills", 0.0))
	var mana_regen_pct: float = float(mods.get("mana_regen_pct", 0.0)) + float(pas["mana_regen_pct"])
	var mana_regen: float = maxf(0.8, mana * 0.022 * (1.0 + mana_regen_pct / 100.0))
	var life_regen: float = maxf(0.25, life * 0.0035) + float(mods.get("life_regen", 0.0)) * 0.35
	c["derived"] = {
		"str": s_str, "dex": s_dex, "vit": s_vit, "energy": s_energy,
		"life": life, "mana": mana, "stamina": stamina, "ar": int(round(ar)), "def": int(round(total_def)),
		"block": block, "weapon_dmg": wd, "elem": elem, "attack_cd": atk_cd, "cast_cd": cast_cd,
		"walk_speed": walk_speed, "crit": crit, "dodge": dodge, "pierce": pierce,
		"res_fire": res["fire"], "res_cold": res["cold"], "res_light": res["light"], "res_poison": res["poison"],
		"life_leech": float(mods.get("life_leech", 0.0)), "mana_leech": float(mods.get("mana_leech", 0.0)),
		"mf": float(mods.get("mf", 0.0)), "gf": float(mods.get("gf", 0.0)),
		"light_radius": 1.0 + float(mods.get("light_radius", 0.0)),
		"all_skills": all_skills, "fire_mastery": float(pas["fire_mastery"]), "lightning_mastery": float(pas["lightning_mastery"]),
		"mana_regen": mana_regen, "life_regen": life_regen, "weapon_cls": weapon_cls, "ranged": ranged,
		"weapon_speed": weapon_speed, "has_shield": sh is Dictionary, "ias": ias, "fcr": fcr, "frw": frw,
		"skeleton_mastery": float(pas["skeleton_mastery"]), "golem_mastery": float(pas["golem_mastery"]),
		"summon_resist": float(pas["summon_resist"]), "find_potion": float(pas["find_potion"]),
		"life_pct": float(mods.get("life_pct", 0.0)), "mana_pct": float(mods.get("mana_pct", 0.0)),
	}
	if fill:
		c["life"] = life; c["mana"] = mana; c["stamina"] = stamina
	else:
		c["life"] = clampf(float(c.get("life", life)), 0.0, life)
		c["mana"] = clampf(float(c.get("mana", mana)), 0.0, mana)
		c["stamina"] = clampf(float(c.get("stamina", stamina)), 0.0, stamina)
	stats_changed.emit()
	inventory_changed.emit()


func skill_level(id: String) -> int:
	if id == "attack" or id == "":
		return 0
	var lvl: int = int(character.get("skills", {}).get(id, 0))
	if lvl <= 0:
		return 0
	var all_skills := 0
	if character.has("derived"):
		all_skills = int(character["derived"].get("all_skills", 0))
	return lvl + all_skills


func base_skill_levels() -> Dictionary:
	var out: Dictionary = {}
	for k in character.get("skills", {}):
		out[k] = int(character["skills"][k])
	return out


func can_learn_skill(id: String) -> String:
	if not has_character:
		return "无角色"
	var sk: Dictionary = SkillsDB.SKILLS.get(id, {})
	if sk.is_empty():
		return "未知技能"
	if int(character["skill_points"]) <= 0:
		return "没有技能点"
	if int(character["level"]) < int(sk["lvl"]):
		return "需要等级 %d" % int(sk["lvl"])
	for r in sk["req"]:
		if int(character["skills"].get(r, 0)) <= 0:
			return "需要先学习: " + SkillsDB.SKILLS[r]["name"]
	if int(character["skills"].get(id, 0)) >= 20:
		return "已达最高等级"
	return ""


func learn_skill(id: String) -> bool:
	if can_learn_skill(id) != "":
		return false
	character["skills"][id] = int(character["skills"].get(id, 0)) + 1
	character["skill_points"] = int(character["skill_points"]) - 1
	# auto-bind empty bind slots
	for k in ["left", "right", "q", "w", "e", "r"]:
		if str(character["binds"].get(k, "")) == "" and k != "left":
			character["binds"][k] = id
			break
	if id == "valkyrie" or id == "raise_skeleton" or id == "clay_golem" or id == "revive":
		pass
	recalc_stats()
	return true


func add_stat(stat_name: String, amount: int = 1) -> bool:
	if int(character["stat_points"]) < amount:
		return false
	if not (stat_name in ["str", "dex", "vit", "energy"]):
		return false
	character[stat_name] = int(character[stat_name]) + amount
	character["stat_points"] = int(character["stat_points"]) - amount
	recalc_stats()
	return true


func xp_to_next(level: int) -> int:
	return int(round((80.0 * pow(float(level), 2.15) + 70.0 * float(level)) / 10.0)) * 10


func gain_xp(amount: int) -> void:
	if not has_character or amount <= 0:
		return
	var c := character
	c["xp"] = int(c["xp"]) + amount
	var leveled := false
	while int(c["level"]) < 99:
		var need := xp_to_next(int(c["level"]))
		if int(c["xp"]) < need:
			break
		c["xp"] = int(c["xp"]) - need
		c["level"] = int(c["level"]) + 1
		c["stat_points"] = int(c["stat_points"]) + 5
		c["skill_points"] = int(c["skill_points"]) + 1
		leveled = true
		level_up.emit(int(c["level"]))
	if leveled:
		recalc_stats(true)
		message.emit("等级提升！")
	else:
		stats_changed.emit()


# ===========================================================================
# inventory
# ===========================================================================
func _item_size(item: Dictionary) -> Vector2i:
	var b: Dictionary = ItemGen.base_of(item)
	return Vector2i(int(b.get("w", 1)), int(b.get("h", 1)))


func _arr_key_for_inv() -> String:
	return "inv"


func _cols(key: String) -> int:
	return INV_COLS if key == "inv" else STASH_COLS


func _rows(key: String) -> int:
	return INV_ROWS if key == "inv" else STASH_ROWS


func _fits(key: String, item: Dictionary, ix: int, iy: int, ignore_item = null) -> bool:
	var sz := _item_size(item)
	if ix < 0 or iy < 0 or ix + sz.x > _cols(key) or iy + sz.y > _rows(key):
		return false
	for other in character[key]:
		if other == ignore_item or other == null:
			continue
		if _rects_overlap(ix, iy, sz.x, sz.y, int(other.get("ix", -1)), int(other.get("iy", -1)), _item_size(other)):
			return false
	return true


func _overlaps_existing(key: String, item: Dictionary) -> bool:
	for other in character[key]:
		if other == item or other == null:
			continue
		if _rects_overlap(int(item.get("ix", -1)), int(item.get("iy", -1)), _item_size(item).x, _item_size(item).y,
				int(other.get("ix", -1)), int(other.get("iy", -1)), _item_size(other)):
			return true
	return false


func _rects_overlap(ax: int, ay: int, aw: int, ah: int, bx: int, by: int, bsz: Vector2i) -> bool:
	if bx < 0 or by < 0:
		return false
	return ax < bx + bsz.x and ax + aw > bx and ay < by + bsz.y and ay + ah > by


func grid_index_at(key: String, ix: int, iy: int, ignore_item = null):
	for it in character[key]:
		if it == null or it == ignore_item:
			continue
		var sz := _item_size(it)
		if ix >= int(it.get("ix", -1)) and ix < int(it.get("ix", -1)) + sz.x and iy >= int(it.get("iy", -1)) and iy < int(it.get("iy", -1)) + sz.y:
			return it
	return null


func _find_free_and_set(key: String, item: Dictionary) -> bool:
	for iy in _rows(key):
		for ix in _cols(key):
			if _fits(key, item, ix, iy, item):
				item["ix"] = ix
				item["iy"] = iy
				return true
	return false


func add_item(item: Dictionary, dest: String = "inv") -> bool:
	if item.is_empty():
		return false
	# stack scrolls / tomes / gold-like consumables
	if dest == "inv":
		var st := int(ItemGen.base_of(item).get("stack", 0))
		if st > 0:
			for other in character["inv"]:
				if other != null and other.get("base", "") == item.get("base", "") and int(other.get("qty", 1)) < st:
					var room := st - int(other["qty"])
					var mv: int = mini(room, int(item["qty"]))
					other["qty"] = int(other["qty"]) + mv
					item["qty"] = int(item["qty"]) - mv
					if int(item["qty"]) <= 0:
						inventory_changed.emit()
						return true
	if dest == "belt":
		for i in 4:
			if character["belt"][i] == null:
				character["belt"][i] = item
				inventory_changed.emit()
				return true
		return false
	item["ix"] = -1; item["iy"] = -1
	if _find_free_and_set(dest, item):
		character[dest].append(item)
		inventory_changed.emit()
		return true
	return false


func remove_item(key: String, item: Dictionary) -> void:
	character[key].erase(item)
	inventory_changed.emit()


func has_consumable(base_prefix: String) -> Dictionary:
	# returns an item from belt or inventory matching base id prefix
	for i in 4:
		var b = character["belt"][i]
		if b is Dictionary and str(b.get("base", "")).begins_with(base_prefix):
			return b
	for it in character["inv"]:
		if it is Dictionary and str(it.get("base", "")).begins_with(base_prefix):
			return it
	return {}


func requirements_met(item: Dictionary) -> String:
	var reqs := ItemGen.requirements(item)
	if int(character["level"]) < int(reqs["lvl"]):
		return "需要等级 %d" % int(reqs["lvl"])
	var d: Dictionary = character.get("derived", {})
	if int(d.get("str", 0)) < int(reqs["str"]):
		return "需要力量 %d" % int(reqs["str"])
	if int(d.get("dex", 0)) < int(reqs["dex"]):
		return "需要敏捷 %d" % int(reqs["dex"])
	return ""


func equip_item(item: Dictionary) -> bool:
	if not character["inv"].has(item):
		return false
	var b: Dictionary = ItemGen.base_of(item)
	var kind: String = str(b.get("kind", ""))
	if not (kind in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]):
		return false
	var err := requirements_met(item)
	if err != "":
		message.emit(err)
		return false
	var slot := kind
	if kind == "ring":
		slot = "ring1"
		if character["equip"]["ring1"] != null:
			slot = "ring2"
	# two-handed & shield rules
	if kind == "shield" and character["equip"].get("weapon") is Dictionary:
		var wb: Dictionary = ItemGen.base_of(character["equip"]["weapon"])
		if bool(wb.get("two", false)):
			message.emit("双手武器占用盾牌位置")
			return false
	var prev = character["equip"].get(slot)
	if kind == "weapon" and bool(b.get("two", false)) and character["equip"].get("shield") != null:
		# move shield to inventory (needs space)
		var sh = character["equip"]["shield"]
		character["equip"]["shield"] = null
		sh["ix"] = -1; sh["iy"] = -1
		if not _find_free_and_set("inv", sh):
			character["equip"]["shield"] = sh
			message.emit("背包已满，无法卸下盾牌")
			return false
		character["inv"].append(sh)
	# remove from inv
	character["inv"].erase(item)
	if prev != null:
		prev["ix"] = -1; prev["iy"] = -1
		if not _find_free_and_set("inv", prev):
			# revert
			character["inv"].append(item)
			character["equip"][slot] = prev
			message.emit("背包已满")
			return false
		character["inv"].append(prev)
	character["equip"][slot] = item
	item["ix"] = -1; item["iy"] = -1
	recalc_stats()
	Audio.sfx("equip")
	return true


func unequip_item(slot: String) -> bool:
	var it = character["equip"].get(slot)
	if not (it is Dictionary):
		return false
	it["ix"] = -1; it["iy"] = -1
	if not _find_free_and_set("inv", it):
		message.emit("背包已满")
		return false
	character["equip"][slot] = null
	character["inv"].append(it)
	recalc_stats()
	Audio.sfx("equip")
	return true


func drop_item_to_world(item: Dictionary, from_key: String = "inv") -> void:
	if not world:
		return
	if from_key == "belt":
		for i in 4:
			if character["belt"][i] == item:
				character["belt"][i] = null
	elif from_key == "equip":
		for sl in character["equip"].keys():
			if character["equip"][sl] == item:
				character["equip"][sl] = null
		recalc_stats()
	else:
		character[from_key].erase(item)
	inventory_changed.emit()
	var hero = world.hero
	if hero:
		world.spawn_ground_item(item, hero.position + Vector3(randf_range(-1.2, 1.2), 0, randf_range(0.5, 1.2)), true)


func _detach_from(item: Dictionary, src: String) -> void:
	if src == "belt":
		for i in 4:
			if character["belt"][i] == item:
				character["belt"][i] = null
				break
	elif src == "equip":
		for sl in character["equip"].keys():
			if character["equip"][sl] == item:
				character["equip"][sl] = null
				break
	elif src in ["inv", "stash"]:
		character[src].erase(item)
	inventory_changed.emit()


## Move an item between containers (inv / stash / belt / equip). Returns true on success.
func move_item(item: Dictionary, dest: String, ix: int = -1, iy: int = -1, src: String = "inv", belt_idx: int = -1) -> bool:
	if not (item is Dictionary):
		return false
	if dest == "equip":
		if src != "inv":
			return false
		return equip_item(item)
	if dest == "belt":
		if belt_idx < 0 or belt_idx > 3 or src == "belt":
			return false
		var kind: String = str(ItemGen.base_of(item).get("kind", ""))
		if not (kind in ["potion"]):
			return false
		if character["belt"][belt_idx] != null:
			return false
		_detach_from(item, src)
		character["belt"][belt_idx] = item
		item["ix"] = -1
		item["iy"] = -1
		inventory_changed.emit()
		return true
	if dest in ["inv", "stash"]:
		if ix < 0 or iy < 0:
			# auto place
			if src == dest:
				return true
			_detach_from(item, src)
			item["ix"] = -1
			item["iy"] = -1
			if _find_free_and_set(dest, item):
				if not character[dest].has(item):
					character[dest].append(item)
				inventory_changed.emit()
				return true
			# put it back where it came from
			if src in ["inv", "stash"]:
				character[src].append(item)
				if src == "inv":
					item["ix"] = -1
					item["iy"] = -1
			elif src == "equip":
				pass
			inventory_changed.emit()
			message.emit("背包已满")
			return false
		if src == dest:
			if _fits(dest, item, ix, iy, item):
				item["ix"] = ix
				item["iy"] = iy
				inventory_changed.emit()
				return true
			return false
		if not _fits(dest, item, ix, iy, null):
			return false
		_detach_from(item, src)
		item["ix"] = ix
		item["iy"] = iy
		if not character[dest].has(item):
			character[dest].append(item)
		inventory_changed.emit()
		return true
	return false


func gold_add(amount: int) -> void:
	character["gold"] = int(character["gold"]) + amount
	inventory_changed.emit()


func gold_spend(amount: int) -> bool:
	if int(character["gold"]) < amount:
		return false
	character["gold"] = int(character["gold"]) - amount
	inventory_changed.emit()
	return true


func quick_use_potion_index(idx: int) -> bool:
	var item = character["belt"][idx]
	if item is Dictionary:
		return use_potion(item)
	return false


func use_potion(item: Dictionary) -> bool:
	var b: Dictionary = ItemGen.base_of(item)
	if b.get("kind") != "potion":
		return false
	var eff: String = str(b.get("effect", ""))
	var d: Dictionary = character["derived"]
	var amount: float = float(b.get("amount", 0))
	match eff:
		"heal":
			character["life"] = minf(float(d["life"]), float(character["life"]) + amount)
		"mana":
			character["mana"] = minf(float(d["mana"]), float(character["mana"]) + amount)
		"rejuv":
			character["life"] = minf(float(d["life"]), float(character["life"]) + float(d["life"]) * amount / 100.0)
			character["mana"] = minf(float(d["mana"]), float(character["mana"]) + float(d["mana"]) * amount / 100.0)
		"full_rejuv":
			character["life"] = float(d["life"]); character["mana"] = float(d["mana"])
		"antidote":
			if world and world.hero:
				world.hero.cure_poison()
		"thawing":
			if world and world.hero:
				world.hero.cure_freeze()
		"stamina":
			character["stamina"] = float(d["stamina"])
	# consume one
	var belt_slot := -1
	for i in 4:
		if character["belt"][i] == item:
			character["belt"][i] = null
			belt_slot = i
			break
	if belt_slot < 0:
		character["inv"].erase(item)
	# if it came from belt, refill from inventory
	if belt_slot >= 0:
		for it in character["inv"]:
			if it is Dictionary and it.get("base", "") == item.get("base", ""):
				character["inv"].erase(it)
				character["belt"][belt_slot] = it
				break
	Audio.sfx("swallow" if eff == "heal" or eff == "mana" else "potion")
	inventory_changed.emit()
	stats_changed.emit()
	return true


func use_scroll(item: Dictionary, target_item = null) -> bool:
	# returns true if consumed
	var b: Dictionary = ItemGen.base_of(item)
	var eff: String = str(b.get("effect", ""))
	if eff == "identify":
		if not (target_item is Dictionary) or target_item.get("identified", true):
			message.emit("请选择一件未鉴定的物品")
			return false
		target_item["identified"] = true
		message.emit("鉴定了 " + ItemGen.display_name(target_item))
	elif eff == "town_portal":
		if world == null or world.hero == null:
			return false
		if world.in_town:
			message.emit("这里已经是城镇")
			return false
		world.open_town_portal()
	elif eff == "resistance":
		var bon: Dictionary = character.get("bonuses", {})
		character["bonuses"] = bon
		bon["res"] = int(bon.get("res", 0)) + int(b.get("amount", 10))
		recalc_stats(false)
		message.emit("所有抗性永久 +%d%%" % int(b.get("amount", 10)))
	# consume
	if b.get("kind") == "tome":
		item["qty"] = int(item.get("qty", 0)) - 1
		if int(item["qty"]) <= 0:
			character["inv"].erase(item)
	else:
		character["inv"].erase(item)
	Audio.sfx("portal" if eff == "town_portal" else "pickup")
	inventory_changed.emit()
	return true


func identify_all_free() -> void:
	for it in character["inv"]:
		if it is Dictionary:
			it["identified"] = true
	inventory_changed.emit()


# ===========================================================================
# equipment helpers
# ===========================================================================
func total_item_level() -> Vector2i:
	var mn := 0
	var mx := 0
	var d: Dictionary = character.get("derived", {})
	if d.has("weapon_dmg"):
		mn = int(d["weapon_dmg"][0]); mx = int(d["weapon_dmg"][1])
	return Vector2i(mn, mx)


func equipped_weapon_class() -> String:
	var d: Dictionary = character.get("derived", {})
	return str(d.get("weapon_cls", ""))


func kill_time_stats(monster_level: int) -> void:
	pass
