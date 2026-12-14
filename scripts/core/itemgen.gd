class_name ItemGen
## Item creation, rolling and tooltip lines.

static var _uid_counter: int = 1

static func new_uid() -> int:
	_uid_counter += 1
	return _uid_counter

static func ensure_uid_counter(items_list: Array) -> void:
	# called on load so new items never collide with saved ones
	for it in items_list:
		if it is Dictionary and it.has("uid"):
			_uid_counter = max(_uid_counter, int(it["uid"]))

static func base_item(base_id: String) -> Dictionary:
	var b: Dictionary = ItemsDB.BASES.get(base_id, {})
	if b.is_empty():
		return {}
	var it := {
		"uid": new_uid(), "base": base_id, "rarity": "normal", "name": "", "prefix": "", "suffix": "",
		"mods": {}, "ilvl": int(b.get("lvl", 1)), "lvl": int(b.get("lvl", 1)), "identified": true,
		"qty": 1,
	}
	if b.has("def"):
		var dr: Array = b["def"]
		it["base_def"] = randi_range(int(dr[0]), int(dr[1]))
	if b.has("dmg"):
		it["base_dmg"] = [b["dmg"][0], b["dmg"][1]]
	return it

static func make_consumable(base_id: String, qty: int = -1) -> Dictionary:
	var it := base_item(base_id)
	var b: Dictionary = ItemsDB.BASES.get(base_id, {})
	if qty >= 0:
		it["qty"] = qty
	elif b.has("qty"):
		it["qty"] = int(b["qty"])
	return it


static func make_quest_item(base_id: String) -> Dictionary:
	var b: Dictionary = ItemsDB.BASES.get(base_id, {})
	if b.is_empty():
		return {}
	var it := base_item(base_id)
	it["rarity"] = "quest"
	it["name"] = str(b.get("name", base_id))
	it["ilvl"] = 1
	it["lvl"] = 1
	it["identified"] = true
	return it

static func _affix_allowed(aff: Dictionary, base_kind: String, ilvl: int) -> bool:
	if int(aff["lvl"]) > ilvl:
		return false
	var kinds: Array = aff["kinds"]
	return kinds.has(base_kind)

static func _roll_affix(aff: Dictionary, ilvl: int, rng: RandomNumberGenerator, mods: Dictionary) -> void:
	var v := rng.randi_range(int(aff["min"]), int(aff["max"]))
	var bonus := 1.0 + 0.035 * maxf(0.0, float(ilvl - int(aff["lvl"])))
	v = int(round(v * bonus))
	mods[aff["stat"]] = int(mods.get(aff["stat"], 0)) + v
	if aff.has("extra"):
		var ex: Dictionary = aff["extra"]
		var ev: int = max(1, int(round(v * float(ex["ratio"]))))
		mods[ex["stat"]] = int(mods.get(ex["stat"], 0)) + ev

static func _eligible_affixes(base_kind: String, ilvl: int, type: String) -> Array:
	var out: Array = []
	for aff in ItemsDB.AFFIXES:
		if aff["type"] == type and _affix_allowed(aff, base_kind, ilvl):
			out.append(aff)
	return out

static func _apply_affixes(it: Dictionary, ilvl: int, rng: RandomNumberGenerator, n_prefix: int, n_suffix: int) -> void:
	var base: Dictionary = ItemsDB.BASES[it["base"]]
	var kind: String = base["kind"]
	var mods: Dictionary = it["mods"]
	var used_groups: Dictionary = {}
	var req_lvl: int = int(it["lvl"])
	var pre := _eligible_affixes(kind, ilvl, "prefix")
	var suf := _eligible_affixes(kind, ilvl, "suffix")
	for i in n_prefix:
		if pre.is_empty():
			break
		var aff: Dictionary = pre[rng.randi_range(0, pre.size() - 1)]
		if used_groups.has(aff["group"]):
			continue
		used_groups[aff["group"]] = true
		_roll_affix(aff, ilvl, rng, mods)
		req_lvl = max(req_lvl, int(aff["lvl"]))
		if it["prefix"] == "":
			it["prefix"] = aff["name"]
		else:
			it["prefix"] = aff["name"] + it["prefix"]
	for i in n_suffix:
		if suf.is_empty():
			break
		var aff2: Dictionary = suf[rng.randi_range(0, suf.size() - 1)]
		if used_groups.has(aff2["group"]):
			continue
		used_groups[aff2["group"]] = true
		_roll_affix(aff2, ilvl, rng, mods)
		req_lvl = max(req_lvl, int(aff2["lvl"]))
		it["suffix"] = aff2["name"] + it["suffix"]
	it["lvl"] = req_lvl

static func make_magic(base_id: String, ilvl: int, rng: RandomNumberGenerator, force_two: bool = false) -> Dictionary:
	var it := base_item(base_id)
	it["rarity"] = "magic"
	it["ilvl"] = ilvl
	var n_pre := 1
	var n_suf := 1
	if not force_two:
		var r := rng.randf()
		if r < 0.3:
			n_suf = 0
		elif r < 0.6:
			n_pre = 0
	_apply_affixes(it, ilvl, rng, n_pre, n_suf)
	if it["prefix"] == "" and it["suffix"] == "":
		_apply_affixes(it, max(ilvl, 1), rng, 1, 0)
	return it

static func make_rare(base_id: String, ilvl: int, rng: RandomNumberGenerator) -> Dictionary:
	var it := base_item(base_id)
	it["rarity"] = "rare"
	it["ilvl"] = ilvl
	var n_aff := rng.randi_range(2, 4)
	var n_pre := int(ceil(n_aff / 2.0))
	var n_suf := n_aff - n_pre
	_apply_affixes(it, ilvl, rng, n_pre, n_suf)
	it["name"] = ItemsDB.RARE_PREFIX[rng.randi_range(0, ItemsDB.RARE_PREFIX.size() - 1)] + ItemsDB.RARE_SUFFIX[rng.randi_range(0, ItemsDB.RARE_SUFFIX.size() - 1)]
	if it["mods"].is_empty():
		_apply_affixes(it, max(ilvl, 2), rng, 1, 0)
	return it

static func make_unique(unique_id: String) -> Dictionary:
	var u: Dictionary = ItemsDB.UNIQUES.get(unique_id, {})
	if u.is_empty():
		return {}
	var it := base_item(u["base"])
	it["rarity"] = "unique"
	it["name"] = u["name"]
	it["unique"] = unique_id
	it["mods"] = u["mods"].duplicate()
	it["lvl"] = int(u.get("lvl", it["lvl"]))
	it["ilvl"] = int(u.get("lvl", 1))
	if u.has("icon"):
		it["icon_override"] = u["icon"]
	return it

static func make_set_piece(set_id: String, base_id: String) -> Dictionary:
	var s: Dictionary = ItemsDB.SETS.get(set_id, {})
	if s.is_empty() or not s["pieces"].has(base_id):
		return {}
	var p: Dictionary = s["pieces"][base_id]
	var it := base_item(base_id)
	it["rarity"] = "set"
	it["name"] = p["name"]
	it["set"] = set_id
	it["mods"] = p["mods"].duplicate()
	it["lvl"] = max(int(it["lvl"]), int(s.get("lvl", 1)))
	it["ilvl"] = int(s.get("lvl", 1))
	return it

static func _pick_base(ilvl: int, kinds: Array, rng: RandomNumberGenerator, prefer_min: int = 0) -> String:
	var cands: Array = []
	for id in ItemsDB.BASES:
		var b: Dictionary = ItemsDB.BASES[id]
		var k: String = b["kind"]
		if k in ["potion", "scroll", "tome", "ring", "amulet", "quest"]:
			continue
		if not kinds.is_empty() and not kinds.has(k):
			continue
		if int(b["lvl"]) > ilvl:
			continue
		cands.append(id)
	if cands.is_empty():
		return ""
	# weight bases close to ilvl higher
	var best: Array = []
	var best_score := -1.0
	for id in cands:
		var b: Dictionary = ItemsDB.BASES[id]
		var lv := int(b["lvl"])
		var score := float(lv) - absf(float(ilvl - lv)) * 0.35 + rng.randf() * 3.0
		if lv < prefer_min:
			score -= 5.0
		if score > best_score:
			best_score = score
			best = [id]
		elif abs(score - best_score) <= 1.5:
			best.append(id)
	return best[rng.randi_range(0, best.size() - 1)]

static func make_random(ilvl: int, kinds: Array, rng: RandomNumberGenerator, mf: float = 0.0) -> Dictionary:
	ilvl = max(1, ilvl)
	var base_id := _pick_base(ilvl, kinds, rng)
	if base_id == "":
		return {}
	var base: Dictionary = ItemsDB.BASES[base_id]
	var bkind: String = base["kind"]
	var boost := 1.0 + mf / 100.0
	var u := rng.randf()
	var magic_cut := clampf(0.50 * boost, 0.0, 0.85)
	var rare_cut := clampf(magic_cut + 0.10 * boost, 0.0, 0.92)
	var set_cut := clampf(rare_cut + 0.03 * boost, 0.0, 0.95)
	var uniq_cut := clampf(set_cut + 0.025 * boost, 0.0, 0.97)
	if u < uniq_cut:
		# find an eligible unique
		var cands: Array = []
		for uid in ItemsDB.UNIQUES:
			var ud: Dictionary = ItemsDB.UNIQUES[uid]
			var ub: Dictionary = ItemsDB.BASES[ud["base"]]
			if int(ud["lvl"]) <= ilvl + 1 and (kinds.is_empty() or kinds.has(ub["kind"])):
				cands.append(uid)
		if not cands.is_empty():
			return make_unique(cands[rng.randi_range(0, cands.size() - 1)])
	elif u < set_cut:
		var cands2: Array = []
		for sid in ItemsDB.SETS:
			var sd: Dictionary = ItemsDB.SETS[sid]
			if int(sd.get("lvl", 1)) > ilvl + 1:
				continue
			for bid in sd["pieces"]:
				var bb: Dictionary = ItemsDB.BASES[bid]
				if kinds.is_empty() or kinds.has(bb["kind"]):
					cands2.append([sid, bid])
		if not cands2.is_empty():
			var pick: Array = cands2[rng.randi_range(0, cands2.size() - 1)]
			return make_set_piece(pick[0], pick[1])
	elif u < rare_cut:
		return make_rare(base_id, ilvl, rng)
	elif u < magic_cut:
		return make_magic(base_id, ilvl, rng)
	# normal item with small chance of superior quality
	var it := base_item(base_id)
	it["ilvl"] = ilvl
	if rng.randf() < 0.12:
		it["mods"]["def_pct"] = rng.randi_range(5, 15) if bkind != "weapon" else 0
		if bkind == "weapon":
			it["mods"].erase("def_pct")
			it["mods"]["ed"] = rng.randi_range(5, 15)
		it["name"] = "精良的"
	return it

# ---------------------------------------------------------------------------
# names & values
# ---------------------------------------------------------------------------
static func base_of(item: Dictionary) -> Dictionary:
	return ItemsDB.BASES.get(item.get("base", ""), {})

static func display_name(item: Dictionary) -> String:
	var base: Dictionary = base_of(item)
	var bn: String = base.get("name", "?")
	if not item.get("identified", true):
		return "未鉴定的 " + ("护身符" if base.get("kind") == "amulet" else "戒指" if base.get("kind") == "ring" else bn)
	var rarity: String = item.get("rarity", "normal")
	if rarity == "normal":
		return str(item.get("name", "")) + bn
	if rarity == "magic":
		return str(item.get("prefix", "")) + bn + str(item.get("suffix", ""))
	return str(item.get("name", bn))

static func rarity_color(item: Dictionary) -> Color:
	if not item.get("identified", true):
		return Color(0.42, 0.55, 1.0)
	return ItemsDB.RARITY_COLORS.get(item.get("rarity", "normal"), Color(0.9, 0.9, 0.9))

static func icon_name(item: Dictionary) -> String:
	if item.has("icon_override"):
		return item["icon_override"]
	var base: Dictionary = base_of(item)
	if base.get("kind") == "ring" and item.get("unique", "") == "stone_of_jordan":
		return "ring_gold"
	return str(base.get("icon", "gold"))

static func item_value(item: Dictionary) -> int:
	var base: Dictionary = base_of(item)
	var v := float(base.get("value", 10))
	if base.get("kind") in ["potion", "scroll", "tome"]:
		return int(v)
	var mult := 1.0
	match item.get("rarity", "normal"):
		"magic": mult = 1.6
		"rare": mult = 2.6
		"unique": mult = 4.0
		"set": mult = 3.0
	var mod_total := 0.0
	for k in item.get("mods", {}):
		mod_total += absf(float(item["mods"][k]))
	v = v * mult + mod_total * 12.0
	return max(1, int(round(v)))

static func sell_value(item: Dictionary) -> int:
	return max(1, int(item_value(item) / 4.0))

static func requirements(item: Dictionary) -> Dictionary:
	var base: Dictionary = base_of(item)
	return {
		"lvl": int(item.get("lvl", base.get("lvl", 1))),
		"str": int(base.get("str", 0)),
		"dex": int(base.get("dex", 0)),
	}

## Item mods including base mods, rolled affixes, and set bonuses supplied by caller.
static func item_mods(item: Dictionary, set_bonuses: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	var base: Dictionary = base_of(item)
	if base.has("base_mods"):
		for k in base["base_mods"]:
			out[k] = float(out.get(k, 0.0)) + float(base["base_mods"][k])
	var mods: Dictionary = item.get("mods", {})
	for k in mods:
		out[k] = float(out.get(k, 0.0)) + float(mods[k])
	for k in set_bonuses:
		out[k] = float(out.get(k, 0.0)) + float(set_bonuses[k])
	return out

static func weapon_damage(item: Dictionary, str_bonus: float = 0.0, dex_bonus: float = 0.0, mods: Dictionary = {}) -> Array:
	var base: Dictionary = base_of(item)
	if base.get("kind", "") != "weapon":
		return [1, 2]
	var bd: Array = item.get("base_dmg", base.get("dmg", [1, 2]))
	var mn := float(bd[0]); var mx := float(bd[1])
	mn += float(mods.get("dmg_min", 0.0)); mx += float(mods.get("dmg_max", 0.0))
	var ed := 1.0 + (float(mods.get("ed", 0.0)) + str_bonus + dex_bonus) / 100.0
	mn *= ed; mx *= ed
	return [int(round(mn)), int(round(mx))]

static func item_defense(item: Dictionary, mods: Dictionary = {}) -> int:
	var d := float(item.get("base_def", 0)) + float(mods.get("def", 0.0))
	d *= 1.0 + float(mods.get("def_pct", 0.0)) / 100.0
	return int(round(d))

static func _fmt(v) -> String:
	if v is float:
		if absf(v - round(v)) < 0.05:
			return str(int(round(v)))
		return "%.1f" % v
	return str(v)

static func describe(item: Dictionary) -> Array:
	var base: Dictionary = base_of(item)
	var lines: Array = []
	var rar: String = item.get("rarity", "normal")
	if not item.get("identified", true):
		lines.append({"text": display_name(item), "color": rarity_color(item)})
		lines.append({"text": "右键点击以鉴定", "color": Color(0.75, 0.72, 0.66)})
		return lines
	lines.append({"text": display_name(item), "color": rarity_color(item)})
	var kind: String = base.get("kind", "")
	var type_line := ""
	match kind:
		"weapon":
			type_line = ("弓/弩" if base.get("ranged", false) else "近战武器") + (" · 双手" if base.get("two", false) else " · 单手")
		"armor": type_line = "护甲"
		"helm": type_line = "头盔"
		"shield": type_line = "盾牌"
		"gloves": type_line = "手套"
		"boots": type_line = "靴子"
		"belt": type_line = "腰带"
		"ring": type_line = "戒指"
		"amulet": type_line = "护身符"
		"potion": type_line = "药剂"
		"scroll": type_line = "卷轴"
		"tome": type_line = "书册"
		"quest": type_line = "任务物品"
	if type_line != "":
		lines.append({"text": type_line, "color": Color(0.68, 0.64, 0.58)})
	var extra: Dictionary = {}
	if rar == "set" and item.has("set"):
		extra = set_bonus_mods(item)
	var mods := item_mods(item, extra)
	if kind == "weapon":
		var wd := weapon_damage(item, 0.0, 0.0, mods)
		lines.append({"text": "伤害: %d - %d" % [wd[0], wd[1]], "color": Color(0.92, 0.9, 0.86)})
		var sp := float(base.get("speed", 1.0))
		var spd_txt := "普通"
		if sp < 0.95: spd_txt = "快"
		elif sp < 1.06: spd_txt = "普通"
		elif sp < 1.16: spd_txt = "慢"
		else: spd_txt = "很慢"
		lines.append({"text": "攻击速度: " + spd_txt, "color": Color(0.8, 0.78, 0.72)})
	elif kind in ["armor", "helm", "shield", "gloves", "boots", "belt"]:
		lines.append({"text": "防御: %d" % item_defense(item, mods), "color": Color(0.92, 0.9, 0.86)})
		if kind == "shield":
			lines.append({"text": "格挡几率: %d%%" % (int(base.get("block", 0)) + int(mods.get("block", 0))), "color": Color(0.8, 0.78, 0.72)})
		elif base.has("base_def"):
			pass
	# consumable info
	if kind == "potion":
		var eff: String = base.get("effect", "")
		match eff:
			"heal": lines.append({"text": "恢复 %d 点生命" % int(base.get("amount", 0)), "color": Color(0.86, 0.42, 0.42)})
			"mana": lines.append({"text": "恢复 %d 点法力" % int(base.get("amount", 0)), "color": Color(0.45, 0.6, 0.95)})
			"rejuv": lines.append({"text": "恢复 35% 生命与法力", "color": Color(0.8, 0.6, 0.95)})
			"full_rejuv": lines.append({"text": "完全恢复生命与法力", "color": Color(0.95, 0.85, 0.5)})
			"antidote": lines.append({"text": "解除中毒", "color": Color(0.5, 0.8, 0.5)})
			"thawing": lines.append({"text": "解除冰冻与迟缓", "color": Color(0.6, 0.75, 0.95)})
			"stamina": lines.append({"text": "完全恢复耐力", "color": Color(0.9, 0.85, 0.5)})
	if kind == "scroll" or kind == "tome":
		if base.get("effect", "") == "town_portal":
			lines.append({"text": "打开一道通往城镇的传送门", "color": Color(0.6, 0.72, 0.95)})
		elif base.get("effect", "") == "resistance":
			lines.append({"text": "永久提升所有抗性 +%d%%" % int(base.get("amount", 10)), "color": Color(0.95, 0.85, 0.5)})
		else:
			lines.append({"text": "鉴定一件魔法物品", "color": Color(0.8, 0.75, 0.6)})
		if kind == "tome":
			lines.append({"text": "剩余 %d 次" % int(item.get("qty", 0)), "color": Color(0.75, 0.72, 0.66)})
	if kind == "quest":
		var qd: String = str(base.get("quest_desc", ""))
		if qd != "":
			lines.append({"text": qd, "color": Color(0.92, 0.85, 0.62)})
		lines.append({"text": "任务物品", "color": Color(0.8, 0.7, 0.45)})
	# order of affix lines
	var order := ["ed", "dmg_min", "dmg_max", "fire_min", "fire_max", "cold_min", "cold_max", "light_min", "light_max",
		"poison_min", "poison_max", "ar", "ar_pct", "def", "def_pct", "str", "dex", "vit", "energy", "life", "mana",
		"res_fire", "res_cold", "res_light", "res_poison", "all_res", "ias", "fcr", "frw", "fhr", "life_leech",
		"mana_leech", "life_regen", "mf", "gf", "light_radius", "block", "all_skills"]
	# base mods line for staff mana etc.
	if base.has("base_mods"):
		for k in base["base_mods"]:
			if ItemsDB.STAT_TEXT.has(k):
				lines.append({"text": ItemsDB.STAT_TEXT[k] % _fmt(base["base_mods"][k]), "color": Color(0.55, 0.62, 0.95)})
	var shown: Dictionary = {}
	for k in order:
		if not mods.has(k):
			continue
		var v: float = float(mods[k])
		if absf(v) < 0.001:
			continue
		# skip base mods already displayed
		if base.has("base_mods") and base["base_mods"].has(k) and absf(v - float(base["base_mods"][k])) < 0.001:
			continue
		if (k in ["fire_min", "cold_min", "light_min", "poison_min"]) and mods.has(k.replace("_min", "_max")):
			continue
		var txt: String = ItemsDB.STAT_TEXT.get(k, k + " +%s") % _fmt(v)
		var col := Color(0.42, 0.55, 1.0)
		if rar == "rare":
			col = Color(1.0, 0.9, 0.35)
		elif rar in ["unique", "set"]:
			col = ItemsDB.RARITY_COLORS[rar]
		elif k in ["ed", "dmg_min", "dmg_max", "def", "def_pct", "life", "mana", "str", "dex", "vit", "energy", "ar", "ar_pct",
				"fire_min", "fire_max", "cold_min", "cold_max", "light_min", "light_max", "poison_min", "poison_max", "ias", "fcr", "frw", "fhr", "block", "life_regen"]:
			col = Color(0.72, 0.82, 1.0)
		lines.append({"text": txt, "color": col})
		shown[k] = true
	# set info
	if rar == "set" and item.has("set"):
		var s: Dictionary = ItemsDB.SETS.get(item["set"], {})
		if not s.is_empty():
			lines.append({"text": "", "color": Color.WHITE})
			lines.append({"text": s["name"] + " (%d 件)" % s["pieces"].size(), "color": Color(0.3, 0.9, 0.35)})
			for k in s["pieces"]:
				var have := Game.character_has_set_piece(item["set"], k) if Game and Game.character else false
				var col2 := Color(0.3, 0.9, 0.35) if have else Color(0.45, 0.45, 0.45)
				lines.append({"text": "  " + s["pieces"][k]["name"], "color": col2})
			for b in s["bonuses"]:
				lines.append({"text": "  (%d 件) %s" % [b["count"], b["text"]], "color": Color(0.55, 0.85, 0.55)})
	# requirements
	var reqs := requirements(item)
	if kind not in ["potion", "scroll", "tome", "ring", "amulet", "quest"]:
		if reqs["lvl"] > 1:
			lines.append({"text": "需要等级: %d" % reqs["lvl"], "color": Color(0.8, 0.78, 0.72)})
		if reqs["str"] > 0:
			lines.append({"text": "需要力量: %d" % reqs["str"], "color": Color(0.8, 0.78, 0.72)})
		if reqs["dex"] > 0:
			lines.append({"text": "需要敏捷: %d" % reqs["dex"], "color": Color(0.8, 0.78, 0.72)})
	elif reqs["lvl"] > 1:
		lines.append({"text": "需要等级: %d" % reqs["lvl"], "color": Color(0.8, 0.78, 0.72)})
	if kind != "quest":
		lines.append({"text": "价值: %d 金币" % sell_value(item), "color": Color(0.62, 0.58, 0.5)})
	return lines

static func set_bonus_mods(item: Dictionary) -> Dictionary:
	# bonus mods granted by the currently worn set count (only for equipped items in tooltip)
	if not item.has("set") or not Game.character:
		return {}
	return Game.character_set_bonus(item["set"])

static func type_label(item: Dictionary) -> String:
	var b := base_of(item)
	return b.get("kind", "")
