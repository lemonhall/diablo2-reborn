class_name MercMemory
extends RefCounted
## Diablo II mercenary memory: game hooks and wording around the generic
## OAMemoryBank from the OpenAgentic addon. The reusable engine (decay,
## milestones, notes, budgets, render, prune) lives in OAMemoryBank; this file
## only decides WHAT the mercenary witnesses and how important it is.

const OAMemoryBankScript := preload("res://addons/openagentic/memory/OAMemoryBank.gd")
const GAME_CONFIG := {
	"prune_below": 0.05,
	"render_below": 0.12,
	"max_events": 80,
	"max_milestones": 80,
	"max_render_events": 12,
	"max_render_milestones": 10,
	"max_render_chars": 1400,
	"note_min_importance": 2,
	"note_daily_cap": 8,
	"note_dedupe_window": 300.0,
	"labels": {
		"milestones_heading": "【一直记得的事】",
		"events_heading": "【最近记得的事】",
		"note_prefix": "记下的事：",
		"milestone_area_format": "（%s）",
		"just_now": "刚刚",
		"minutes_ago": "%d 分钟前",
		"hours_ago": "%d 小时前",
		"days_ago": "%d 天前",
	},
}
const HIGH_RUNE_INDEX := 20  # Pul and above


static func _now() -> float:
	return Time.get_unix_time_from_system()


static func _memory() -> Dictionary:
	if not Game.has_character:
		return {}
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)) or not bool(merc.get("alive", true)):
		return {}
	var mem = merc.get("memory")
	if not (mem is Dictionary):
		mem = {"events": [], "milestones": {}}
		merc["memory"] = mem
	if not (mem.get("events") is Array):
		mem["events"] = []
	if not (mem.get("milestones") is Dictionary):
		mem["milestones"] = {}
	return mem


## Returns an OAMemoryBank backed by the host's save dictionary (shared in place),
## or null when the mercenary is not hired/alive.
static func _bank():
	var mem := _memory()
	if mem.is_empty():
		return null
	return OAMemoryBankScript.new(mem, GAME_CONFIG)


static func clear() -> void:
	var bank = _bank()
	if bank != null:
		bank.clear()


## Strength in [0, 1]; 0.5 means half forgotten. Delegates to the generic engine.
static func decay_strength(ev: Dictionary, now: float) -> float:
	return OAMemoryBankScript.new({}, GAME_CONFIG).decay_strength(ev, now)


static func _area_name() -> String:
	if Game.world != null:
		var a = Game.world.get("area")
		if a is Dictionary:
			return str(a.get("name", ""))
	return ""


static func _field(actor, key: String, fallback):
	if actor is Dictionary:
		return actor.get(key, fallback)
	if actor != null and is_instance_valid(actor) and actor.has_method("get"):
		return actor.get(key)
	return fallback


static func _killer_role(killer) -> String:
	if killer == null:
		return ""
	if Game.world != null and killer == Game.world.get("hero"):
		return "你"
	var ak := str(_field(killer, "ally_kind", ""))
	if ak == "merc":
		return "我"
	if ak != "":
		return "召唤物"
	return ""


static func _kill_text(counts: Dictionary) -> String:
	var arr: Array = []
	for k in counts.keys():
		arr.append([str(k), int(counts[k])])
	arr.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[1]) == int(b[1]):
			return str(a[0]) < str(b[0])
		return int(a[1]) > int(b[1])
	)
	var parts := PackedStringArray()
	for x in arr:
		parts.append("%s ×%d" % [str(x[0]), int(x[1])])
	return ("击杀了 " + "、".join(parts)).substr(0, 140)


static func _milestone(bank, key: String, text: String, importance: int, area: String, ts: float) -> bool:
	return bank.record_milestone(key, text, importance, area, ts)


## Normal kills are grouped into one rolling memory (45 s / same area); elites,
## champions and bosses get their own important memory. First boss/elite kills
## also become permanent milestones. Recording never calls the LLM.
static func on_monster_killed(actor, killer = null) -> bool:
	var bank = _bank()
	if bank == null or actor == null:
		return false
	var nm := str(_field(actor, "display_name", ""))
	if nm == "":
		nm = str(_field(actor, "id", "怪物"))
	var area := _area_name()
	var now := _now()
	var is_boss: bool = bool(_field(actor, "boss", false))
	var is_unique: bool = bool(_field(actor, "unique", false))
	var is_champion: bool = bool(_field(actor, "champion", false))
	if is_boss or is_unique or is_champion:
		var tier := "首领" if is_boss else "精英"
		var title := str(_field(actor, "unique_title", ""))
		var txt := "击杀%s：%s" % [tier, nm]
		if title != "":
			txt += "（%s）" % title
		var role := _killer_role(killer)
		if role != "":
			txt += " · 最后一击：%s" % role
		bank.record_event("kill_elite", txt, 4 if is_boss else 3, {"area": area}, now)
		if is_boss:
			var aid := str(_field(actor, "id", nm))
			var mtext := "首次击败首领：%s" % nm
			if title != "":
				mtext += "（%s）" % title
			_milestone(bank, "boss_" + aid, mtext, 4, area, now)
		else:
			_milestone(bank, "first_elite", "第一次击败精英：%s" % nm, 3, area, now)
		return true
	var events: Array = bank.events()
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "kill":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > 45.0:
			break
		var counts: Dictionary = ev.get("counts", {}) if ev.get("counts") is Dictionary else {}
		counts[nm] = int(counts.get(nm, 0)) + 1
		ev["counts"] = counts
		ev["ts"] = now
		ev["text"] = _kill_text(counts)
		return true
	var c := {nm: 1}
	bank.record_event("kill", _kill_text(c), 1, {"area": area, "counts": c}, now)
	return true


## Only truly noteworthy drops are remembered; normal/magic junk and gold are
## ignored. Called from world3d._drop_item_at (monster/chest drops, not the
## player dropping something from the inventory). First unique/set/high-rune
## sightings become permanent milestones.
static func on_item_dropped(item) -> bool:
	var bank = _bank()
	if bank == null or not (item is Dictionary) or item.has("gold"):
		return false
	var rar := str(item.get("rarity", "normal"))
	var kind := str(ItemGen.base_of(item).get("kind", ""))
	var label := ""
	var imp := 0
	if item.has("runeword"):
		label = "符文之语"
		imp = 4
	elif kind == "quest":
		label = "任务物品"
		imp = 4
	elif kind == "rune":
		label = "符文"
		imp = 2
	elif rar == "unique":
		label = "暗金"
		imp = 4
	elif rar == "set":
		label = "套装"
		imp = 3
	elif rar == "rare":
		label = "稀有"
		imp = 2
	else:
		return false
	var nm := ItemGen.display_name(item)
	var area := _area_name()
	var now := _now()
	bank.record_event("drop", "掉落：%s【%s】" % [label, nm], imp, {"area": area}, now)
	if kind == "rune":
		var rid := str(item.get("base", "")).replace("rune_", "")
		var ridx: int = ItemsDB.RUNE_ORDER.find("rune_" + rid)
		if ridx >= HIGH_RUNE_INDEX:
			_milestone(bank, "first_high_rune", "第一次见到高级符文：%s" % nm, 3, area, now)
	if rar == "unique":
		_milestone(bank, "first_unique", "第一次见到暗金掉落：%s" % nm, 4, area, now)
	elif rar == "set":
		_milestone(bank, "first_set", "第一次见到套装掉落：%s" % nm, 3, area, now)
	return true


static func on_level_up(level: int) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	bank.record_event("levelup", "升到了 %d 级" % level, 2, {"area": _area_name()}, _now())
	return true


static func on_hired() -> bool:
	var bank = _bank()
	if bank == null:
		return false
	var who := str(Game.character.get("name", "冒险者"))
	var area := _area_name()
	return _milestone(bank, "hired", "在%s被%s雇佣，成为同伴" % [area if area != "" else "旅途上", who], 4, area, _now())


static func on_met_npc(actor) -> bool:
	var bank = _bank()
	if bank == null or actor == null:
		return false
	var nid := str(_field(actor, "npc_id", ""))
	if nid == "":
		nid = str(_field(actor, "id", ""))
	if nid == "":
		return false
	var nm := str(_field(actor, "display_name", ""))
	if nm == "":
		nm = nid
	return _milestone(bank, "npc_" + nid, "第一次见到：%s" % nm, 3, _area_name(), _now())


static func on_enter_area(area_id: String, area) -> bool:
	var bank = _bank()
	if bank == null or not (area is Dictionary):
		return false
	var area_nm := str(area.get("name", area_id))
	var act := int(area.get("act", 1))
	var an := str(WorldDB.ACT_NAMES.get(act, "第%d幕" % act))
	var now := _now()
	var changed := _milestone(bank, "act_%d" % act, "第一次踏入%s（%s）" % [an, area_nm], 4, area_nm, now)
	if str(area.get("kind", "")) == "town":
		if _milestone(bank, "town_" + area_id, "第一次来到%s" % area_nm, 3, area_nm, now):
			changed = true
	return changed


static func on_waypoint_found(area_id: String, area_name: String) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	return _milestone(bank, "wp_" + area_id, "点亮了小站：%s" % area_name, 2, area_name, _now())


static func on_quest_started(qid: String, qname: String) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	bank.record_event("quest", "接下任务：%s" % qname, 2, {"area": _area_name(), "quest": qid}, _now())
	return true


static func on_quest_objective_ready(qid: String, qname: String) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	bank.record_event("quest", "任务目标完成：%s（可以回去复命了）" % qname, 3, {"area": _area_name(), "quest": qid}, _now())
	return true


static func on_quest_finished(qid: String, qname: String) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	var area := _area_name()
	var now := _now()
	bank.record_event("quest", "完成任务：%s" % qname, 4, {"area": area, "quest": qid}, now)
	_milestone(bank, "quest_" + qid, "完成任务：%s" % qname, 4, area, now)
	return true


static func on_player_low_hp(ratio: float) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	bank.record_event("low_hp", "你只剩 %d%% 生命，差点倒下" % int(round(ratio * 100.0)), 3, {"area": _area_name()}, _now())
	return true


static func on_player_died(killer = null) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	var area := _area_name()
	var now := _now()
	var kname := ""
	if killer != null:
		kname = str(_field(killer, "display_name", ""))
	var base_txt := ("你被%s打倒了" % kname) if kname != "" else "你倒下了"
	var events: Array = bank.events()
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "player_death":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > 180.0:
			break
		var cnt := int(ev.get("count", 1)) + 1
		ev["count"] = cnt
		ev["ts"] = now
		ev["text"] = "%s（这一战第 %d 次）" % [base_txt, cnt]
		return true
	bank.record_event("player_death", base_txt, 4, {"area": area, "count": 1}, now)
	return true


static func on_player_revived() -> bool:
	var bank = _bank()
	if bank == null:
		return false
	bank.record_event("player_revive", "你又站了起来，重新出发", 2, {"area": _area_name()}, _now())
	return true


static func on_merc_downed(killer = null) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	var area := _area_name()
	var now := _now()
	var kname := ""
	if killer != null:
		kname = str(_field(killer, "display_name", ""))
	var base_txt := ("我被打倒了（%s）" % kname) if kname != "" else "我被打倒了"
	var events: Array = bank.events()
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "merc_downed":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > 180.0:
			break
		var cnt := int(ev.get("count", 1)) + 1
		ev["count"] = cnt
		ev["ts"] = now
		ev["text"] = "%s（这一战第 %d 次）" % [base_txt, cnt]
		return true
	bank.record_event("merc_downed", base_txt, 4, {"area": area, "count": 1}, now)
	return true


static func on_merc_revived(cost: int) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	bank.record_event("merc_revive", "你花了 %d 金币把我复活了" % cost, 4, {"area": _area_name()}, _now())
	return true


static func on_merc_potion(potion_name: String, healed: int, hp_pct: int) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	var area := _area_name()
	var now := _now()
	var base_txt := "我喝下了你背包里的「%s」，恢复了 %d 点生命（当时 %d%% 生命）" % [potion_name, healed, hp_pct]
	var events: Array = bank.events()
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "self_potion":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > 90.0:
			break
		var cnt := int(ev.get("count", 1)) + 1
		ev["count"] = cnt
		ev["ts"] = now
		ev["text"] = base_txt + ("（这已经是第 %d 次了）" % cnt if cnt > 1 else "")
		return true
	bank.record_event("self_potion", base_txt, 2, {"area": area, "count": 1}, now)
	return true


static func on_runeword_formed(target, rw) -> bool:
	var bank = _bank()
	if bank == null or not (rw is Dictionary):
		return false
	var rwid := str(rw.get("id", ""))
	var rwdef = rw.get("rw", {})
	var rwname := str(rwdef.get("name", "符文之语")) if rwdef is Dictionary else "符文之语"
	var base_nm := ItemGen.display_name(target) if target is Dictionary else ""
	var area := _area_name()
	var now := _now()
	bank.record_event("runeword", "合成了符文之语：%s（%s）" % [rwname, base_nm], 4, {"area": area}, now)
	if rwid != "":
		_milestone(bank, "runeword_" + rwid, "第一次合成符文之语：%s" % rwname, 4, area, now)
	return true


static func on_player_equipped(item) -> bool:
	var bank = _bank()
	if bank == null or not (item is Dictionary):
		return false
	var b := ItemGen.base_of(item)
	if str(b.get("kind", "")) != "weapon" or str(item.get("rarity", "normal")) != "unique":
		return false
	var nm := ItemGen.display_name(item)
	return _milestone(bank, "first_unique_weapon", "你换上了第一件暗金武器：%s" % nm, 4, _area_name(), _now())


## Agent tool remember_this: store a personal fact/promise/joke as a decaying
## note (importance 2-4, daily cap, 5-min dedupe) via the generic memory bank.
static func remember_note(text: String, importance: int = 3) -> bool:
	var bank = _bank()
	if bank == null:
		return false
	return bank.remember_note(text, importance, _area_name())


static func render_context(max_chars: int = 1400) -> String:
	var bank = _bank()
	if bank == null:
		return ""
	return bank.render_context(max_chars)


## Test/debug helpers: JSON-safe copies.
static func snapshot() -> Array:
	var bank = _bank()
	if bank == null:
		return []
	return bank.snapshot()


static func snapshot_milestones() -> Dictionary:
	var bank = _bank()
	if bank == null:
		return {}
	return bank.snapshot_milestones()
