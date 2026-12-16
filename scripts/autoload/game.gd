extends Node
## Global game state: current character, derived stats, inventory ops, saves.

signal stats_changed
signal inventory_changed
signal level_up(level)
signal message(text: String)

const SAVE_DIR := "user://saves/"
const SETTINGS_PATH := "user://settings.json"
const INV_COLS := 40
const INV_ROWS := 20
const STASH_COLS := 40
const STASH_ROWS := 20

var character: Dictionary = {}
var has_character := false
var current_slot := 0
var world = null
var main = null
var settings: Dictionary = {"music": 0.65, "sfx": 0.8, "damage_numbers": true, "screen_shake": true, "always_labels": false, "autosave": true}
var runtime_mods: Dictionary = {}     # source -> {stat: value}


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
		"stat_points": 0, "skill_points": 1,
		"skills": {}, "binds": cd["binds"].duplicate(),
		"life": 0.0, "mana": 0.0, "stamina": 0.0, "gold": 0,
		"inv": [], "stash": [], "belt": [null, null, null, null],
		"equip": {"helm": null, "amulet": null, "armor": null, "weapon": null, "shield": null,
			"gloves": null, "belt": null, "boots": null, "ring1": null, "ring2": null},
		"equip_alt": {"weapon": null, "shield": null},
		"bonuses": {"life": 0, "mana": 0, "res": 0},
		"area": "rogue_encampment", "difficulty": 0, "seed": randi() % 1000000 + 1,
		"quests": {}, "waypoints": ["rogue_encampment"],
		"unlocks": {"next_act": 1, "merc": false, "cain": false, "nightmare": false, "hell": false, "imbue_tier": -1, "socket_tier": -1, "personalize_tier": -1},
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
		add_item(ItemGen.make_consumable(base_id), "belt")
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


func save_game(slot: int = 0, kind: String = "auto") -> bool:
	if not has_character:
		return false
	_ensure_dirs()
	var c := character.duplicate(true)
	# runtime-only fields
	c.erase("derived")
	var data := {"char": c, "version": 1, "saved_at": int(Time.get_unix_time_from_system()), "save_kind": "manual" if kind == "manual" else "auto"}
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
		for it in character[arr_key]:
			if not _fits(arr_key, it, int(it["ix"]), int(it["iy"]), it) or _overlaps_existing(arr_key, it):
				it["ix"] = -1
				_find_free_and_set(arr_key, it)
	for slot in character["equip"]:
		var e = character["equip"][slot]
		if e is Dictionary:
			_normalize_item(e)
	if not character.has("equip_alt"):
		character["equip_alt"] = {"weapon": null, "shield": null}
	for aslot in character["equip_alt"]:
		if character["equip_alt"][aslot] is Dictionary:
			_normalize_item(character["equip_alt"][aslot])
	if not character.has("bonuses"):
		character["bonuses"] = {"life": 0, "mana": 0, "res": 0}
	var unl: Dictionary = character.get("unlocks", {})
	for k2 in ["imbue_tier", "socket_tier", "personalize_tier"]:
		if not unl.has(k2):
			unl[k2] = -1
	character["unlocks"] = unl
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
	for aslot2 in character["equip_alt"]:
		if character["equip_alt"][aslot2] != null:
			all_items.append(character["equip_alt"][aslot2])
	for b in character["belt"]:
		if b != null:
			all_items.append(b)
	var merc_save = character.get("mercenary")
	if merc_save is Dictionary:
		if not merc_save.has("type"):
			merc_save["type"] = "rogue_fire"
		if not merc_save.has("hired"):
			merc_save["hired"] = true
		if not merc_save.has("alive"):
			merc_save["alive"] = true
		if not merc_save.has("level"):
			merc_save["level"] = int(character.get("level", 1))
		if not (merc_save.get("equip") is Dictionary):
			merc_save["equip"] = {"helm": null, "armor": null, "weapon": null}
		for mslot in ["helm", "armor", "weapon"]:
			var me = merc_save["equip"].get(mslot, null)
			if me is Dictionary:
				_normalize_item(me)
				me["ix"] = -1
				me["iy"] = -1
				all_items.append(me)
		character["mercenary"] = merc_save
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
	it["sockets"] = int(it.get("sockets", 0))
	var socked: Array = it.get("socketed", [])
	if socked is Array:
		for se in socked:
			if se is Dictionary:
				var sm: Dictionary = se.get("mods", {})
				for k in sm:
					sm[k] = int(round(float(sm[k])))
				se["mods"] = sm
	it["socketed"] = socked if socked is Array else []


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
		"difficulty": int(c.get("difficulty", 0)), "saved_at": int(d.get("saved_at", 0)),
		"save_kind": ("auto" if str(d.get("save_kind", "manual")) == "auto" else "manual")}


func save_time_text(ts: int) -> String:
	if ts <= 0:
		return ""
	var tz = Time.get_time_zone_from_system()
	var bias: int = int(tz.get("bias", 0)) if tz is Dictionary else 0
	return Time.get_datetime_string_from_unix_time(ts + bias * 60, true)


func save_kind_text(kind: String) -> String:
	return "自动存档" if kind == "auto" else "手动存档"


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
	for it3 in character.get("inv", []):
		if it3 is Dictionary:
			var bk: String = str(ItemGen.base_of(it3).get("kind", ""))
			if bk == "charm" and bool(it3.get("identified", true)):
				var cm := ItemGen.item_mods(it3)
				for k in cm:
					out[k] = float(out.get(k, 0.0)) + float(cm[k])
	var ma := merc_aura_mods()
	for k in ma:
		out[k] = float(out.get(k, 0.0)) + float(ma[k])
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
	var total_def: float = (piece_def + float(mods.get("def", 0.0)) + float(int(s_dex / 4.0))) * (1.0 + (float(mods.get("def_pct", 0.0)) + float(pas["def_pct"])) / 100.0)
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
		var merc_l = character.get("mercenary")
		if merc_l is Dictionary and bool(merc_l.get("hired", false)):
			if int(c["level"]) > int(merc_l.get("level", 1)):
				merc_l["level"] = int(c["level"])
				merc_l.erase("hp")
				if world != null and world.has_method("_respawn_mercenary"):
					world._respawn_mercenary(false)
				message.emit("佣兵升级了！")
		recalc_stats(true)
		message.emit("等级提升！")
		MercMemory.on_level_up(int(c["level"]))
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


func sort_inventory(extra_item: Dictionary = {}) -> bool:
	return sort_grid("inv", extra_item)


func sort_stash() -> bool:
	return sort_grid("stash")


func sort_grid(grid_key: String, extra_item: Dictionary = {}) -> bool:
	# repack one grid: big/multi-cell items first, row-major from the top-left
	var old_list: Array = character[grid_key].duplicate()
	var old_pos: Array = []
	for it0 in old_list:
		old_pos.append([it0, int(it0.get("ix", -1)), int(it0.get("iy", -1))])
	var items: Array = old_list.duplicate()
	if not extra_item.is_empty() and not items.has(extra_item):
		items.append(extra_item)
	items.sort_custom(func(a, b):
		var sa: Vector2i = _item_size(a)
		var sb: Vector2i = _item_size(b)
		var aa: int = sa.x * sa.y
		var bb: int = sb.x * sb.y
		if aa != bb:
			return aa > bb
		if sa.y != sb.y:
			return sa.y > sb.y
		return sa.x > sb.x)
	var cols: int = _cols(grid_key)
	var rows: int = _rows(grid_key)
	var total_area := 0
	for it_a in items:
		var sza: Vector2i = _item_size(it_a)
		total_area += sza.x * sza.y
	if total_area > cols * rows:
		if not extra_item.is_empty() and not old_list.has(extra_item):
			extra_item["ix"] = -1
			extra_item["iy"] = -1
		return false
	var occ := PackedByteArray()
	occ.resize(cols * rows)
	occ.fill(0)
	var placed: Array = []
	var all_ok := true
	for it1 in items:
		var sz: Vector2i = _item_size(it1)
		var found := Vector2i(-1, -1)
		for iy in range(0, rows - sz.y + 1):
			if found.x >= 0:
				break
			for ix in range(0, cols - sz.x + 1):
				var fits_here := true
				for yy in sz.y:
					var base_i: int = (iy + yy) * cols + ix
					for xx in sz.x:
						if occ[base_i + xx] == 1:
							fits_here = false
							break
					if not fits_here:
						break
				if fits_here:
					found = Vector2i(ix, iy)
					break
		if found.x < 0:
			all_ok = false
			break
		for yy2 in sz.y:
			var base_i2: int = (found.y + yy2) * cols + found.x
			for xx2 in sz.x:
				occ[base_i2 + xx2] = 1
		it1["ix"] = found.x
		it1["iy"] = found.y
		placed.append(it1)
	if not all_ok:
		for op in old_pos:
			op[0]["ix"] = op[1]
			op[0]["iy"] = op[2]
		if not extra_item.is_empty() and not old_list.has(extra_item):
			extra_item["ix"] = -1
			extra_item["iy"] = -1
		inventory_changed.emit()
		return false
	character[grid_key] = placed
	inventory_changed.emit()
	return true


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
		if dest == "inv" and _is_charm(item):
			recalc_stats(false)
		inventory_changed.emit()
		return true
	return false


func _is_charm(item) -> bool:
	return item is Dictionary and str(ItemGen.base_of(item).get("kind", "")) == "charm"


func remove_item(key: String, item: Dictionary) -> void:
	character[key].erase(item)
	if key == "inv" and _is_charm(item):
		recalc_stats(false)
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
	var req_cls: String = str(reqs.get("class", ""))
	if req_cls != "" and req_cls != str(character.get("cls", "")):
		var cname: String = req_cls
		if ClassesDB.CLASSES.has(req_cls):
			cname = str(ClassesDB.CLASSES[req_cls].get("name", req_cls))
		return "仅限%s使用" % cname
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
	MercMemory.on_player_equipped(item)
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
		if from_key == "inv" and _is_charm(item):
			recalc_stats(false)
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
				if _is_charm(item) and (src == "inv" or dest == "inv"):
					recalc_stats(false)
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
		if _is_charm(item) and (src == "inv" or dest == "inv"):
			recalc_stats(false)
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
	# the live hero in the world owns the real hp/mana pools; push the restored values into it
	if world != null and world.hero != null and is_instance_valid(world.hero) and not world.hero.is_dead:
		world.hero.hp = clampf(float(character["life"]), 1.0, world.hero.max_hp)
		world.hero.mana = clampf(float(character["mana"]), 0.0, world.hero.max_mana)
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


func kill_time_stats(_monster_level: int) -> void:
	pass


# ===========================================================================
# sockets, weapon swap, cube, quest services, respec (equipment v4)
# ===========================================================================
func socket_item(target: Dictionary, gem_item: Dictionary) -> bool:
	if not (target is Dictionary) or not (gem_item is Dictionary):
		return false
	var tb: Dictionary = ItemGen.base_of(target)
	if not (str(tb.get("kind", "")) in ["weapon", "armor", "helm", "shield"]):
		message.emit("这件装备不能打孔")
		return false
	if int(target.get("sockets", 0)) <= 0:
		message.emit("这件装备没有孔")
		return false
	var socked: Array = target.get("socketed", [])
	if socked.size() >= int(target["sockets"]):
		message.emit("这件装备的孔已经镶满了")
		return false
	var gb: Dictionary = ItemGen.base_of(gem_item)
	if not (str(gb.get("kind", "")) in ["rune", "gem", "jewel"]):
		return false
	if not character["inv"].has(gem_item):
		return false
	if not bool(gem_item.get("identified", true)):
		message.emit("先鉴定这件物品")
		return false
	var gm := ItemGen.item_mods(gem_item)
	character["inv"].erase(gem_item)
	if not target.has("socketed") or not (target["socketed"] is Array):
		target["socketed"] = []
	target["socketed"].append({"base": str(gem_item.get("base", "")), "mods": gm.duplicate(), "rarity": str(gem_item.get("rarity", "normal")), "name": ItemGen.display_name(gem_item)})
	ItemGen.item_mods(target)
	var rw := ItemGen.runeword_of(target)
	if not rw.is_empty():
		message.emit("符文之语激活：%s" % str(rw["rw"].get("name", "")))
		MercMemory.on_runeword_formed(target, rw)
	else:
		message.emit("已镶嵌：%s" % ItemGen.display_name(gem_item))
	Audio.sfx("quest", 0.03, -8.0)
	recalc_stats()
	inventory_changed.emit()
	return true


func swap_weapons() -> bool:
	if not character.has("equip_alt"):
		character["equip_alt"] = {"weapon": null, "shield": null}
	var alt: Dictionary = character["equip_alt"]
	var cur_w = character["equip"].get("weapon")
	var cur_s = character["equip"].get("shield")
	character["equip"]["weapon"] = alt.get("weapon")
	character["equip"]["shield"] = alt.get("shield")
	alt["weapon"] = cur_w
	alt["shield"] = cur_s
	recalc_stats()
	inventory_changed.emit()
	Audio.sfx("equip")
	message.emit("已切换武器")
	return true


func _inv_count(base: String) -> int:
	var n := 0
	for it in character["inv"]:
		if it is Dictionary and str(it.get("base", "")) == base:
			n += 1
	return n


func _inv_take(base: String, n: int = 1) -> bool:
	var taken := 0
	for it in character["inv"].duplicate():
		if taken >= n:
			break
		if it is Dictionary and str(it.get("base", "")) == base:
			character["inv"].erase(it)
			taken += 1
	if taken > 0:
		inventory_changed.emit()
	return taken >= n


func cube_upgrade_runes() -> bool:
	for rid in ItemsDB.RUNE_ORDER:
		if _inv_count(str(rid)) >= 3:
			var idx: int = ItemsDB.RUNE_ORDER.find(rid)
			if idx >= ItemsDB.RUNE_ORDER.size() - 1:
				message.emit("佐德（Zod）已经是最高的符文")
				return false
			_inv_take(str(rid), 3)
			var next_id: String = str(ItemsDB.RUNE_ORDER[idx + 1])
			var nit := ItemGen.make_rune(next_id.replace("rune_", ""))
			add_item(nit, "inv")
			message.emit("符文升级：3 个 %s → %s" % [str(ItemsDB.BASES[rid]["name"]), str(ItemsDB.BASES[next_id]["name"])])
			Audio.sfx("quest", 0.03, -8.0)
			return true
	message.emit("需要 3 个相同的符文")
	return false


func cube_upgrade_gems() -> bool:
	for gt in ItemsDB.GEM_TYPES:
		for gi in 3:
			var bid: String = "gem_%s_%d" % [gt, gi]
			if _inv_count(bid) >= 3:
				_inv_take(bid, 3)
				var nid: String = "gem_%s_%d" % [gt, gi + 1]
				add_item(ItemGen.make_gem(str(gt), gi + 1), "inv")
				message.emit("宝石升级：3 个 %s → %s" % [str(ItemsDB.BASES[bid]["name"]), str(ItemsDB.BASES[nid]["name"])])
				Audio.sfx("quest", 0.03, -8.0)
				return true
	message.emit("需要 3 个相同的宝石")
	return false


func cube_socket_first() -> bool:
	var need_txt := ""
	for it in character["inv"]:
		if not (it is Dictionary):
			continue
		var b: Dictionary = ItemGen.base_of(it)
		var k: String = str(b.get("kind", ""))
		if not (k in ["weapon", "armor", "helm", "shield"]):
			continue
		if str(it.get("rarity", "normal")) != "normal":
			continue
		if int(it.get("sockets", 0)) >= ItemGen.max_sockets(b):
			continue
		var rune_a := "rune_tal"
		var rune_b := "rune_amn"
		var gem_id := "gem_ruby_3"
		if k != "weapon":
			rune_a = "rune_ral"
			rune_b = "rune_thul"
			gem_id = "gem_amethyst_3"
		if _inv_count(rune_a) < 1 or _inv_count(rune_b) < 1 or _inv_count(gem_id) < 1:
			need_txt = "打孔需要 %s + %s + %s" % [str(ItemsDB.BASES[rune_a]["name"]), str(ItemsDB.BASES[rune_b]["name"]), str(ItemsDB.BASES[gem_id]["name"])]
			if need_txt != "":
				message.emit(need_txt)
			return false
		_inv_take(rune_a, 1)
		_inv_take(rune_b, 1)
		_inv_take(gem_id, 1)
		it["sockets"] = int(it.get("sockets", 0)) + 1
		message.emit("为 %s 打孔（%d 孔）" % [ItemGen.display_name(it), int(it["sockets"])])
		Audio.sfx("quest", 0.03, -8.0)
		inventory_changed.emit()
		return true
	message.emit("没有可打孔的白色/超强装备")
	return false


func cube_craft(item: Dictionary) -> bool:
	if not character["inv"].has(item):
		return false
	var jewel_i: Dictionary = {}
	var rune_i: Dictionary = {}
	var gem_i: Dictionary = {}
	for it in character["inv"]:
		if not (it is Dictionary) or it == item:
			continue
		var bk: String = str(ItemGen.base_of(it).get("kind", ""))
		if bk == "jewel" and jewel_i.is_empty():
			jewel_i = it
		elif bk == "rune" and rune_i.is_empty():
			rune_i = it
		elif str(it.get("base", "")).begins_with("gem_") and int(ItemGen.base_of(it).get("grade", 0)) == 3 and gem_i.is_empty():
			gem_i = it
	if jewel_i.is_empty() or rune_i.is_empty() or gem_i.is_empty():
		message.emit("合成需要：魔法装备 + 珠宝 + 符文 + 完美宝石")
		return false
	character["inv"].erase(jewel_i)
	character["inv"].erase(rune_i)
	character["inv"].erase(gem_i)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	ItemGen.make_crafted(item, rng)
	message.emit("赫拉迪克方块：获得 " + ItemGen.display_name(item))
	Audio.sfx("quest", 0.03, -8.0)
	recalc_stats()
	inventory_changed.emit()
	return true


func cube_reroll_magic(item: Dictionary) -> bool:
	if not character["inv"].has(item):
		return false
	var b: Dictionary = ItemGen.base_of(item)
	if str(item.get("rarity", "normal")) != "magic" or not (str(b.get("kind", "")) in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]):
		message.emit("只能洗魔法装备")
		return false
	var pgs: Array = []
	for it in character["inv"]:
		if it is Dictionary and str(it.get("base", "")).begins_with("gem_") and int(ItemGen.base_of(it).get("grade", 0)) == 3:
			pgs.append(it)
			if pgs.size() >= 3:
				break
	if pgs.size() < 3:
		message.emit("洗词缀需要 3 个完美宝石")
		return false
	for i in 3:
		character["inv"].erase(pgs[i])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var new_it: Dictionary = ItemGen.make_magic(str(item["base"]), maxi(int(item.get("ilvl", 1)), int(b.get("lvl", 1))), rng, true)
	if new_it.is_empty():
		return false
	new_it["uid"] = int(item.get("uid", new_it.get("uid", 0)))
	new_it["ix"] = int(item.get("ix", 0))
	new_it["iy"] = int(item.get("iy", 0))
	character["inv"].erase(item)
	character["inv"].append(new_it)
	message.emit("赫拉迪克方块：重铸 " + ItemGen.display_name(new_it))
	Audio.sfx("quest", 0.03, -8.0)
	inventory_changed.emit()
	return true


func cube_make_token() -> bool:
	var need: Array = ["essence_andariel", "essence_duriel", "essence_mephisto", "essence_diablo", "essence_baal"]
	for e in need:
		if _inv_count(str(e)) < 1:
			message.emit("合成救赎令牌需要五章 Boss 的精华（缺 %s）" % str(ItemsDB.BASES[e]["name"]))
			return false
	for e in need:
		_inv_take(str(e), 1)
	add_item(ItemGen.base_item("token_of_absolution"), "inv")
	message.emit("赫拉迪克方块：获得 救赎令牌")
	Audio.sfx("quest", 0.03, -8.0)
	return true


func respec() -> bool:
	var cd: Dictionary = ClassesDB.CLASSES[character["cls"]]
	var base_stats := {"str": int(cd["str"]), "dex": int(cd["dex"]), "vit": int(cd["vit"]), "energy": int(cd["energy"])}
	var refund := 0
	for k in base_stats:
		refund += int(character.get(k, 0)) - int(base_stats[k])
		character[k] = int(base_stats[k])
	character["stat_points"] = int(character.get("stat_points", 0)) + max(0, refund)
	var sp := 0
	var skills: Dictionary = character.get("skills", {})
	for sid in skills:
		sp += int(skills[sid])
	character["skills"] = {}
	character["skill_points"] = int(character.get("skill_points", 0)) + sp
	recalc_stats(true)
	character["life"] = float(character["derived"]["life"])
	character["mana"] = float(character["derived"]["mana"])
	character["stamina"] = float(character["derived"]["stamina"])
	stats_changed.emit()
	message.emit("已重置属性点与技能点")
	Audio.sfx("quest", 0.02, -8.0)
	return true


func imbue_first() -> bool:
	var tier: int = int(character.get("difficulty", 0))
	var unl: Dictionary = character.get("unlocks", {})
	character["unlocks"] = unl
	if int(unl.get("imbue_tier", -1)) >= tier:
		message.emit("这个难度已经使用过恰西的注入了")
		return false
	for it in character["inv"]:
		if not (it is Dictionary):
			continue
		var b: Dictionary = ItemGen.base_of(it)
		var k: String = str(b.get("kind", ""))
		if not (k in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt"]):
			continue
		if str(it.get("rarity", "normal")) != "normal":
			continue
		if int(it.get("sockets", 0)) > 0 or it.has("runeword") or not (it.get("socketed", []) as Array).is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var rare: Dictionary = ItemGen.make_rare(str(it["base"]), maxi(int(character.get("level", 1)) + tier * 20, int(b.get("lvl", 1))), rng)
		if rare.is_empty():
			continue
		rare["uid"] = int(it.get("uid", rare.get("uid", 0)))
		rare["ix"] = int(it.get("ix", 0))
		rare["iy"] = int(it.get("iy", 0))
		character["inv"].erase(it)
		character["inv"].append(rare)
		unl["imbue_tier"] = tier
		message.emit("恰西注入了 %s → %s" % [str(b.get("name", "")), ItemGen.display_name(rare)])
		Audio.sfx("quest", 0.03, -8.0)
		inventory_changed.emit()
		return true
	message.emit("需要一件白色/超强的装备")
	return false


func socket_service_first() -> bool:
	var tier: int = int(character.get("difficulty", 0))
	var unl: Dictionary = character.get("unlocks", {})
	character["unlocks"] = unl
	if int(unl.get("socket_tier", -1)) >= tier:
		message.emit("这个难度已经使用过拉扎鲁克的打孔服务了")
		return false
	for it in character["inv"]:
		if not (it is Dictionary):
			continue
		var b: Dictionary = ItemGen.base_of(it)
		var k: String = str(b.get("kind", ""))
		if not (k in ["weapon", "armor", "helm", "shield"]):
			continue
		if it.has("runeword"):
			continue
		var rar: String = str(it.get("rarity", "normal"))
		if rar in ["unique", "set", "magic", "rare", "crafted"]:
			if int(it.get("sockets", 0)) >= 1:
				continue
			it["sockets"] = 1
		else:
			var mx: int = ItemGen.max_sockets(b)
			if int(it.get("sockets", 0)) >= mx:
				continue
			it["sockets"] = mx
		unl["socket_tier"] = tier
		message.emit("拉扎鲁克为 %s 打孔（%d 孔）" % [ItemGen.display_name(it), int(it.get("sockets", 0))])
		Audio.sfx("quest", 0.03, -8.0)
		inventory_changed.emit()
		return true
	message.emit("没有可以打孔的装备")
	return false


func personalize_first() -> bool:
	var tier: int = int(character.get("difficulty", 0))
	var unl: Dictionary = character.get("unlocks", {})
	character["unlocks"] = unl
	if int(unl.get("personalize_tier", -1)) >= tier:
		message.emit("这个难度已经使用过安亚的命名了")
		return false
	for it in character["inv"]:
		if not (it is Dictionary) or it.has("personalized"):
			continue
		var k: String = str(ItemGen.base_of(it).get("kind", ""))
		if k in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet", "charm", "jewel"]:
			it["personalized"] = str(character.get("name", "无名者"))
			unl["personalize_tier"] = tier
			message.emit("安亚为这件物品命名：" + ItemGen.display_name(it))
			Audio.sfx("quest", 0.03, -8.0)
			inventory_changed.emit()
			return true
	message.emit("没有可以命名的装备")
	return false


func cube_eligible_magic_items() -> Array:
	var out: Array = []
	for it in character["inv"]:
		if not (it is Dictionary):
			continue
		var b: Dictionary = ItemGen.base_of(it)
		if str(it.get("rarity", "normal")) != "magic":
			continue
		if str(b.get("kind", "")) in ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]:
			out.append(it)
	return out


func cube_upgrade_candidates() -> Array:
	var out: Array = []
	for it in character["inv"]:
		if not (it is Dictionary):
			continue
		if not ItemsDB.BASE_UPGRADES.has(str(it.get("base", ""))):
			continue
		if str(it.get("rarity", "normal")) != "normal":
			continue
		if int(it.get("sockets", 0)) > 0 or it.has("runeword") or not (it.get("socketed", []) as Array).is_empty():
			continue
		out.append(it)
	return out


func cube_upgrade_base(item: Dictionary) -> bool:
	if not character["inv"].has(item):
		return false
	var spec: Array = ItemsDB.BASE_UPGRADES.get(str(item.get("base", "")), [])
	if spec.is_empty():
		message.emit("这件底材不能升级")
		return false
	if str(item.get("rarity", "normal")) != "normal":
		message.emit("只能升级白色/超强底材")
		return false
	if int(item.get("sockets", 0)) > 0 or it_has_runeword(item):
		message.emit("带孔或符文之语的装备不能升级")
		return false
	var old_b: Dictionary = ItemGen.base_of(item)
	var kind: String = str(old_b.get("kind", ""))
	var tier: int = int(spec[1])
	var rune_a := "rune_ral"
	var rune_b := "rune_sol"
	var gem_id := "gem_emerald_3"
	if tier >= 2:
		rune_a = "rune_lum"
		rune_b = "rune_pul"
	if kind != "weapon":
		rune_a = "rune_tal"
		rune_b = "rune_shael"
		gem_id = "gem_diamond_3"
		if tier >= 2:
			rune_a = "rune_ko"
			rune_b = "rune_um"
	if _inv_count(rune_a) < 1 or _inv_count(rune_b) < 1 or _inv_count(gem_id) < 1:
		message.emit("升级需要 %s + %s + %s" % [str(ItemsDB.BASES[rune_a]["name"]), str(ItemsDB.BASES[rune_b]["name"]), str(ItemsDB.BASES[gem_id]["name"])])
		return false
	_inv_take(rune_a, 1)
	_inv_take(rune_b, 1)
	_inv_take(gem_id, 1)
	var new_base: String = str(spec[0])
	var nb: Dictionary = ItemsDB.BASES.get(new_base, {})
	if nb.is_empty():
		return false
	item["base"] = new_base
	if nb.has("def"):
		var dr: Array = nb["def"]
		item["base_def"] = randi_range(int(dr[0]), int(dr[1]))
	else:
		item.erase("base_def")
	if nb.has("dmg"):
		item["base_dmg"] = [nb["dmg"][0], nb["dmg"][1]]
	else:
		item.erase("base_dmg")
	item["lvl"] = maxi(int(item.get("lvl", 1)), int(nb.get("lvl", 1)))
	message.emit("底材升级：%s → %s" % [str(old_b.get("name", "")), str(nb.get("name", ""))])
	Audio.sfx("quest", 0.03, -8.0)
	recalc_stats()
	inventory_changed.emit()
	return true


func it_has_runeword(item: Dictionary) -> bool:
	return item.has("runeword") or not ItemGen.runeword_of(item).is_empty()


# ===========================================================================
# mercenaries (act 1 rogues, act 2 desert auras, act 3 iron wolves, act 5 barbarians)
# ===========================================================================
func merc_aura_mods() -> Dictionary:
	var out: Dictionary = {}
	var merc = character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)) or not bool(merc.get("alive", true)):
		return out
	var md: Dictionary = MercsDB.TYPES.get(str(merc.get("type", "")), {})
	var aura: String = str(md.get("aura", ""))
	var lvl: int = maxi(1, int(merc.get("level", character.get("level", 1))))
	match aura:
		"might":
			out["dmg_pct"] = 20.0 + 8.0 * lvl
		"blessed_aim":
			out["ar_pct"] = 30.0 + 10.0 * lvl
		"defiance":
			out["def_pct"] = 50.0 + 10.0 * lvl
	return out


func hire_mercenary(mtype: String) -> bool:
	var md: Dictionary = MercsDB.TYPES.get(mtype, {})
	if md.is_empty():
		return false
	var lvl: int = maxi(1, int(character.get("level", 1)))
	var cost: int = MercsDB.hire_cost(mtype, lvl)
	if not gold_spend(cost):
		message.emit("金币不足（需要 %d）" % cost)
		return false
	var old = character.get("mercenary")
	if old is Dictionary:
		var old_eq: Dictionary = old.get("equip", {})
		var moved: Array = []
		for sl in MercsDB.EQUIP_SLOTS:
			var oi = old_eq.get(sl, null)
			if oi is Dictionary:
				oi["ix"] = -1
				oi["iy"] = -1
				if not _find_free_and_set("inv", oi):
					for mvit in moved:
						character["inv"].erase(mvit)
					gold_add(cost)
					message.emit("背包已满，无法换下旧佣兵的装备")
					return false
				character["inv"].append(oi)
				moved.append(oi)
				old_eq[sl] = null
	var names: Array = md.get("names", ["佣兵"])
	var nm: String = str(names[randi() % names.size()])
	character["mercenary"] = {"type": mtype, "name": nm, "level": lvl, "alive": true, "hired": true, "hp": 0.0,
		"equip": {"helm": null, "armor": null, "weapon": null}, "memory": {"events": [], "milestones": {}}}
	MercMemory.on_hired()
	recalc_stats()
	if world != null and world.has_method("_respawn_mercenary"):
		world._respawn_mercenary(false)
	message.emit("雇佣了 %s（%s）" % [nm, str(md.get("name", mtype))])
	Audio.sfx("quest", 0.03, -8.0)
	inventory_changed.emit()
	return true


func dismiss_mercenary() -> bool:
	var old = character.get("mercenary")
	if not (old is Dictionary):
		return false
	var old_eq: Dictionary = old.get("equip", {})
	var moved: Array = []
	for sl in MercsDB.EQUIP_SLOTS:
		var oi = old_eq.get(sl, null)
		if oi is Dictionary:
			oi["ix"] = -1
			oi["iy"] = -1
			if not _find_free_and_set("inv", oi):
				for mvit in moved:
					character["inv"].erase(mvit)
				message.emit("背包已满，无法解雇佣兵")
				return false
			character["inv"].append(oi)
			moved.append(oi)
			old_eq[sl] = null
	character["mercenary"] = null
	recalc_stats()
	if world != null and world.has_method("_remove_merc_actors"):
		world._remove_merc_actors()
	message.emit("已解雇佣兵")
	inventory_changed.emit()
	return true


func revive_mercenary(cost: int) -> bool:
	var merc = character.get("mercenary")
	if not (merc is Dictionary) or bool(merc.get("alive", true)):
		return false
	if not gold_spend(cost):
		message.emit("金币不足（需要 %d）" % cost)
		return false
	merc["alive"] = true
	merc.erase("hp")
	recalc_stats()
	if world != null and world.has_method("_respawn_mercenary"):
		world._respawn_mercenary(false)
	message.emit("佣兵复活了")
	MercMemory.on_merc_revived(cost)
	Audio.sfx("quest", 0.03, -8.0)
	return true


func merc_equip_candidates(slot: String, mtype: String) -> Array:
	var md: Dictionary = MercsDB.TYPES.get(mtype, {})
	var wk: Array = md.get("weapon_kinds", [])
	var out: Array = []
	for it in character["inv"]:
		if not (it is Dictionary):
			continue
		var b: Dictionary = ItemGen.base_of(it)
		if str(b.get("class", "")) != "":
			continue
		var k: String = str(b.get("kind", ""))
		if slot == "helm" and k == "helm":
			out.append(it)
		elif slot == "armor" and k == "armor":
			out.append(it)
		elif slot == "weapon" and k == "weapon" and wk.has(str(b.get("cls", ""))):
			out.append(it)
	return out


func merc_equip(slot: String, item: Dictionary) -> bool:
	var merc = character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("alive", true)):
		return false
	if not character["inv"].has(item):
		return false
	var mtype: String = str(merc.get("type", "rogue_fire"))
	var md: Dictionary = MercsDB.TYPES.get(mtype, {})
	var b: Dictionary = ItemGen.base_of(item)
	var k: String = str(b.get("kind", ""))
	if str(b.get("class", "")) != "":
		message.emit("佣兵无法使用职业专属装备")
		return false
	if slot == "helm" and k != "helm":
		return false
	if slot == "armor" and k != "armor":
		return false
	if slot == "weapon" and not (k == "weapon" and (md.get("weapon_kinds", []) as Array).has(str(b.get("cls", "")))):
		message.emit("佣兵无法使用这种武器")
		return false
	if not (merc.get("equip") is Dictionary):
		merc["equip"] = {"helm": null, "armor": null, "weapon": null}
	var eq: Dictionary = merc["equip"]
	var prev = eq.get(slot, null)
	character["inv"].erase(item)
	item["ix"] = -1
	item["iy"] = -1
	eq[slot] = item
	if prev is Dictionary:
		prev["ix"] = -1
		prev["iy"] = -1
		if not _find_free_and_set("inv", prev):
			eq[slot] = prev
			character["inv"].append(item)
			message.emit("背包已满，无法换下佣兵装备")
			return false
		character["inv"].append(prev)
	if world != null and world.has_method("_respawn_mercenary"):
		world._respawn_mercenary(true)
	message.emit("已为佣兵装备：%s" % ItemGen.display_name(item))
	inventory_changed.emit()
	return true


func merc_unequip(slot: String) -> bool:
	var merc = character.get("mercenary")
	if not (merc is Dictionary):
		return false
	var eq: Dictionary = merc.get("equip", {})
	var it = eq.get(slot, null)
	if not (it is Dictionary):
		return false
	it["ix"] = -1
	it["iy"] = -1
	if not _find_free_and_set("inv", it):
		message.emit("背包已满")
		return false
	character["inv"].append(it)
	eq[slot] = null
	if world != null and world.has_method("_respawn_mercenary"):
		world._respawn_mercenary(true)
	inventory_changed.emit()
	return true
