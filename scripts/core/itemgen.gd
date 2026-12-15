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
		"qty": 1, "sockets": 0, "socketed": [], "ethereal": false,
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
	for _i in n_prefix:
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
	for _i in n_suffix:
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
		if k in ["potion", "scroll", "tome", "ring", "amulet", "quest", "rune", "gem", "jewel", "charm", "essence", "token"]:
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
	# magic find with classic diminishing returns for rare / set / unique
	var eff_magic: float = mf
	var eff_rare: float = mf * 600.0 / (mf + 600.0)
	var eff_set: float = mf * 500.0 / (mf + 500.0)
	var eff_uniq: float = mf * 250.0 / (mf + 250.0)
	var boost_m := 1.0 + eff_magic / 100.0
	var boost_r := 1.0 + eff_rare / 100.0
	var boost_s := 1.0 + eff_set / 100.0
	var boost_u := 1.0 + eff_uniq / 100.0
	var u := rng.randf()
	var magic_cut := clampf(0.50 * boost_m, 0.0, 0.85)
	var rare_cut := clampf(magic_cut + 0.10 * boost_r, 0.0, 0.92)
	var set_cut := clampf(rare_cut + 0.03 * boost_s, 0.0, 0.95)
	var uniq_cut := clampf(set_cut + 0.025 * boost_u, 0.0, 0.97)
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
	# normal / superior with chance of sockets and ethereal
	var it := base_item(base_id)
	it["ilvl"] = ilvl
	if bkind in ["weapon", "armor", "helm", "shield"]:
		if rng.randf() < 0.10:
			it["superior"] = true
			it["name"] = "精良的"
			if bkind == "weapon":
				it["mods"]["ed"] = rng.randi_range(5, 15)
			else:
				it["mods"]["def_pct"] = rng.randi_range(5, 15)
		if rng.randf() < 0.05:
			it["ethereal"] = true
		if rng.randf() < 0.12:
			it["sockets"] = rng.randi_range(1, max_sockets(base))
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
	var out := ""
	if rarity == "magic" and str(item.get("custom_name", "")) != "":
		out = str(item["custom_name"])
	elif item.has("runeword") and ItemsDB.RUNEWORDS.has(str(item["runeword"])):
		var rw: Dictionary = ItemsDB.RUNEWORDS[str(item["runeword"])]
		out = "%s %s" % [str(rw.get("name", "")), bn]
	elif rarity == "normal":
		out = str(item.get("name", "")) + bn
	elif rarity == "magic":
		out = str(item.get("prefix", "")) + bn + str(item.get("suffix", ""))
	else:
		out = str(item.get("name", bn))
	if item.has("personalized"):
		out = str(item["personalized"]) + "的" + out
	return out

static func rarity_color(item: Dictionary) -> Color:
	if not item.get("identified", true):
		return Color(0.42, 0.55, 1.0)
	if item.has("runeword") and ItemsDB.RUNEWORDS.has(str(item["runeword"])):
		return ItemsDB.RARITY_COLORS.get("runeword", Color(1.0, 0.8, 0.45))
	var kind: String = str(base_of(item).get("kind", ""))
	if kind == "rune":
		return ItemsDB.RARITY_COLORS.get("rune", Color(1.0, 0.72, 0.35))
	if kind == "gem":
		return ItemsDB.RARITY_COLORS.get("gem", Color(0.55, 0.85, 1.0))
	if kind in ["essence", "token"]:
		return Color(0.95, 0.8, 0.4)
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
		"crafted": mult = 3.2
	if item.has("runeword"):
		mult = maxf(mult, 5.0)
	if bool(item.get("ethereal", false)):
		mult *= 1.2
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
		"class": str(base.get("class", "")),
	}

## Item mods including base mods, rolled affixes, and set bonuses supplied by caller.
static func item_mods(item: Dictionary, set_bonuses: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	var base: Dictionary = base_of(item)
	if base.has("base_mods"):
		for k in base["base_mods"]:
			out[k] = float(out.get(k, 0.0)) + float(base["base_mods"][k])
	if base.get("kind", "") == "rune":
		var rm: Dictionary = base.get("rune_mods", {})
		for k in rm:
			out[k] = float(out.get(k, 0.0)) + float(rm[k])
	if base.get("kind", "") == "gem":
		var gm: Dictionary = base.get("gem_mods", {})
		for k in gm:
			out[k] = float(out.get(k, 0.0)) + float(gm[k])
	var mods: Dictionary = item.get("mods", {})
	for k in mods:
		out[k] = float(out.get(k, 0.0)) + float(mods[k])
	var socked: Array = item.get("socketed", [])
	for se in socked:
		if se is Dictionary:
			var sm: Dictionary = se.get("mods", {})
			for k in sm:
				out[k] = float(out.get(k, 0.0)) + float(sm[k])
	var rwi := runeword_of(item)
	if not rwi.is_empty():
		item["runeword"] = str(rwi["id"])
		var rwm: Dictionary = rwi["rw"].get("mods", {})
		for k in rwm:
			out[k] = float(out.get(k, 0.0)) + float(rwm[k])
	elif item.has("runeword"):
		item.erase("runeword")
	for k in set_bonuses:
		out[k] = float(out.get(k, 0.0)) + float(set_bonuses[k])
	return out


static func max_sockets(base: Dictionary) -> int:
	var k: String = base.get("kind", "")
	if k == "weapon":
		if bool(base.get("two", false)):
			return 6
		if base.get("cls", "") in ["wand", "orb", "dagger"]:
			return 2
		return 3
	if k == "shield":
		return 4
	if k == "armor":
		return 4
	if k == "helm":
		return 3
	return 0


static func runeword_of(item: Dictionary) -> Dictionary:
	var socked: Array = item.get("socketed", [])
	if socked.size() < 2:
		return {}
	var base: Dictionary = base_of(item)
	var ids: Array = []
	for e in socked:
		if not (e is Dictionary):
			return {}
		ids.append(str(e.get("base", "")))
	for rid in ItemsDB.RUNEWORDS:
		var rw: Dictionary = ItemsDB.RUNEWORDS[rid]
		var rl: Array = rw["runes"]
		if socked.size() < rl.size():
			continue
		var match_ok := true
		for i in rl.size():
			if str(ids[i]) != str(rl[i]):
				match_ok = false
				break
		if not match_ok:
			continue
		var type_ok := false
		for t in rw["types"]:
			var ts := str(t)
			if ts == "melee":
				if base.get("kind", "") == "weapon" and not bool(base.get("ranged", false)):
					type_ok = true
			elif ts == "weapon":
				if base.get("kind", "") == "weapon":
					type_ok = true
			elif base.get("kind", "") == ts or base.get("cls", "") == ts:
				type_ok = true
			if type_ok:
				break
		if type_ok:
			return {"id": rid, "rw": rw}
	return {}


static func weapon_damage(item: Dictionary, str_bonus: float = 0.0, dex_bonus: float = 0.0, mods: Dictionary = {}) -> Array:
	var base: Dictionary = base_of(item)
	if base.get("kind", "") != "weapon":
		return [1, 2]
	var bd: Array = item.get("base_dmg", base.get("dmg", [1, 2]))
	var mn := float(bd[0]); var mx := float(bd[1])
	if bool(item.get("ethereal", false)):
		mn *= 1.5
		mx *= 1.5
	mn += float(mods.get("dmg_min", 0.0)); mx += float(mods.get("dmg_max", 0.0))
	var ed := 1.0 + (float(mods.get("ed", 0.0)) + str_bonus + dex_bonus) / 100.0
	mn *= ed; mx *= ed
	return [int(round(mn)), int(round(mx))]

static func item_defense(item: Dictionary, mods: Dictionary = {}) -> int:
	var d := float(item.get("base_def", 0)) + float(mods.get("def", 0.0))
	if bool(item.get("ethereal", false)):
		d *= 1.5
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
		"rune": type_line = "符文"
		"gem": type_line = "宝石"
		"jewel": type_line = "珠宝"
		"charm": type_line = "护身符"
		"essence": type_line = "Boss 精华"
		"token": type_line = "洗点令牌"
	if item.has("runeword") and ItemsDB.RUNEWORDS.has(str(item["runeword"])):
		type_line = "符文之语 · " + type_line
	if type_line != "":
		lines.append({"text": type_line, "color": Color(0.68, 0.64, 0.58)})
	if kind == "charm":
		lines.append({"text": "放在背包里即可生效，无需装备", "color": Color(0.72, 0.74, 0.85)})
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
	if bool(item.get("ethereal", false)):
		lines.append({"text": "无形：伤害/防御 +50%（无法修复）", "color": Color(0.75, 0.78, 0.9)})
	if bool(item.get("superior", false)):
		lines.append({"text": "超强", "color": Color(0.9, 0.9, 0.85)})
	if kind in ["weapon", "armor", "helm", "shield"]:
		var sock_n: int = int(item.get("sockets", 0))
		var socked: Array = item.get("socketed", [])
		if sock_n > 0:
			lines.append({"text": "孔：%d / %d" % [socked.size(), sock_n], "color": Color(0.75, 0.72, 0.66)})
			for se in socked:
				if se is Dictionary:
					var sb: Dictionary = ItemsDB.BASES.get(str(se.get("base", "")), {})
					lines.append({"text": "  · " + str(sb.get("name", se.get("base", ""))), "color": Color(0.85, 0.8, 0.65)})
			if socked.size() < sock_n:
				lines.append({"text": "  （可拖入符文、宝石或珠宝镶嵌）", "color": Color(0.6, 0.62, 0.6)})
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
		elif rar == "crafted":
			col = Color(1.0, 0.7, 0.4)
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
	if kind not in ["potion", "scroll", "tome", "ring", "amulet", "quest", "rune", "gem", "jewel", "charm", "essence", "token"]:
		if reqs["lvl"] > 1:
			lines.append({"text": "需要等级: %d" % reqs["lvl"], "color": Color(0.8, 0.78, 0.72)})
		if reqs["str"] > 0:
			lines.append({"text": "需要力量: %d" % reqs["str"], "color": Color(0.8, 0.78, 0.72)})
		if reqs["dex"] > 0:
			lines.append({"text": "需要敏捷: %d" % reqs["dex"], "color": Color(0.8, 0.78, 0.72)})
	elif reqs["lvl"] > 1 and kind not in ["potion", "scroll", "tome", "rune", "gem", "jewel", "charm", "essence", "token"]:
		lines.append({"text": "需要等级: %d" % reqs["lvl"], "color": Color(0.8, 0.78, 0.72)})
	var cls_req: String = str(reqs.get("class", ""))
	if cls_req != "":
		var cname: String = cls_req
		if ClassesDB.CLASSES.has(cls_req):
			cname = str(ClassesDB.CLASSES[cls_req].get("name", cls_req))
		lines.append({"text": "仅限职业：%s" % cname, "color": Color(0.85, 0.7, 0.5)})
	if kind not in ["quest", "essence", "token"]:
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


# ---------------------------------------------------------------------------
# socketables, charms, jewels, crafted items
# ---------------------------------------------------------------------------
static func make_rune(key: String) -> Dictionary:
	var it := base_item("rune_" + key)
	if not it.is_empty():
		it["rarity"] = "normal"
		it["lvl"] = int(base_of(it).get("lvl", 1))
	return it


static func make_gem(gem_type: String, grade: int) -> Dictionary:
	return base_item("gem_%s_%d" % [gem_type, clampi(grade, 0, 3)])


static func _candy_pool() -> Array:
	return [
		{"pre": "生命的", "stat": "life", "min": 6, "max": 16},
		{"pre": "法力的", "stat": "mana", "min": 6, "max": 16},
		{"pre": "精准的", "stat": "ar", "min": 10, "max": 30},
		{"pre": "坚固的", "stat": "def", "min": 6, "max": 18},
		{"pre": "抗性的", "stat": "all_res", "min": 3, "max": 8},
		{"pre": "幸运的", "stat": "mf", "min": 3, "max": 7},
		{"pre": "贪婪的", "stat": "gf", "min": 10, "max": 25},
		{"pre": "力量的", "stat": "str", "min": 2, "max": 5},
		{"pre": "敏捷的", "stat": "dex", "min": 2, "max": 5},
		{"pre": "迅捷的", "stat": "frw", "min": 3, "max": 8},
		{"pre": "锐利的", "stat": "ed", "min": 8, "max": 20},
		{"pre": "沉重的", "stat": "dmg_max", "min": 4, "max": 12},
		{"pre": "火焰的", "stat": "fire_max", "min": 6, "max": 18},
		{"pre": "冰冷的", "stat": "cold_max", "min": 4, "max": 14},
		{"pre": "雷电的", "stat": "light_max", "min": 5, "max": 20},
		{"pre": "毒素的", "stat": "poison_max", "min": 5, "max": 16},
		{"pre": "稳定的", "stat": "fhr", "min": 5, "max": 12},
		{"pre": "施法的", "stat": "fcr", "min": 4, "max": 10},
	]


static func _roll_candy_mods(it: Dictionary, _ilvl: int, rng: RandomNumberGenerator, n: int, scale: float) -> Array:
	var pool: Array = _candy_pool()
	var used: Array = []
	var prefixes: Array = []
	for _i in n:
		var a: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		if used.has(a["stat"]):
			continue
		used.append(a["stat"])
		var v: int = max(1, int(round(float(rng.randi_range(int(a["min"]), int(a["max"]))) * scale)))
		it["mods"][a["stat"]] = int(it["mods"].get(a["stat"], 0)) + v
		if a["stat"] in ["fire_max", "cold_max", "light_max", "poison_max"] and not it["mods"].has(a["stat"].replace("_max", "_min")):
			it["mods"][a["stat"].replace("_max", "_min")] = max(1, int(round(v * 0.4)))
		prefixes.append(str(a["pre"]))
	return prefixes


static func make_charm(charm_base: String, ilvl: int, rng: RandomNumberGenerator) -> Dictionary:
	if not ItemsDB.BASES.has(charm_base):
		return {}
	var it := base_item(charm_base)
	it["rarity"] = "magic"
	it["ilvl"] = ilvl
	var size: float = 1.0
	if charm_base == "charm_large":
		size = 1.5
	elif charm_base == "charm_grand":
		size = 2.2
	var n: int = 1
	if charm_base == "charm_large":
		n = rng.randi_range(1, 2)
	elif charm_base == "charm_grand":
		n = rng.randi_range(2, 3)
	var scale: float = (1.0 + float(ilvl) * 0.02) * size
	var pre := _roll_candy_mods(it, ilvl, rng, n, scale)
	var bn: String = str(base_of(it).get("name", "护身符"))
	it["custom_name"] = (str(pre[0]) + bn) if not pre.is_empty() else bn
	it["lvl"] = max(1, int(base_of(it).get("lvl", 1)))
	return it


static func make_jewel(ilvl: int, rng: RandomNumberGenerator) -> Dictionary:
	var it := base_item("jewel")
	it["ilvl"] = ilvl
	var scale: float = 1.0 + float(ilvl) * 0.03
	if rng.randf() < 0.25:
		it["rarity"] = "rare"
		it["name"] = ItemsDB.RARE_PREFIX[rng.randi_range(0, ItemsDB.RARE_PREFIX.size() - 1)] + ItemsDB.RARE_SUFFIX[rng.randi_range(0, ItemsDB.RARE_SUFFIX.size() - 1)] + "珠宝"
		_roll_candy_mods(it, ilvl, rng, rng.randi_range(2, 3), scale)
	else:
		it["rarity"] = "magic"
		var pre := _roll_candy_mods(it, ilvl, rng, rng.randi_range(1, 2), scale)
		it["custom_name"] = ((str(pre[0]) + "珠宝") if not pre.is_empty() else "珠宝")
	it["lvl"] = max(1, int(ilvl / 2.0))
	return it


static func make_crafted(item: Dictionary, rng: RandomNumberGenerator) -> void:
	var base: Dictionary = base_of(item)
	var kind: String = base.get("kind", "")
	item["rarity"] = "crafted"
	item["crafted"] = true
	var extra: Dictionary = {}
	match kind:
		"weapon":
			extra = {"ed": rng.randi_range(30, 60), "life_leech": rng.randi_range(2, 5), "ar": rng.randi_range(30, 60)}
		"armor":
			extra = {"def_pct": rng.randi_range(25, 45), "life": rng.randi_range(15, 30), "fhr": 10}
		"helm":
			extra = {"def_pct": rng.randi_range(15, 30), "life": rng.randi_range(10, 25), "fcr": 10}
		"shield":
			extra = {"all_res": rng.randi_range(8, 15), "def_pct": rng.randi_range(15, 30), "block": 5}
		"ring":
			extra = {"life": rng.randi_range(10, 20), "str": rng.randi_range(3, 6), "all_res": rng.randi_range(3, 8)}
		"amulet":
			extra = {"all_skills": 1, "fcr": 10, "mana": rng.randi_range(15, 30)}
		"gloves", "boots", "belt":
			extra = {"str": rng.randi_range(3, 6), "dex": rng.randi_range(3, 6), "life": rng.randi_range(10, 20)}
		_:
			extra = {"life": 15, "def": 10}
	for k in extra:
		item["mods"][k] = int(item["mods"].get(k, 0)) + int(extra[k])
	var tags: Array = ["工匠的", "血之", "法力之", "灵巧的", "坚固的", "锐利的"]
	item["name"] = str(tags[rng.randi_range(0, tags.size() - 1)]) + str(base.get("name", ""))
