class_name MercMemory
extends RefCounted
## The mercenary's "text eyes": gameplay events are written into her memory
## silently, and injected into the system prompt on her next chat turn. Recording
## an event never calls the LLM and never triggers a reply.
##
## Two layers:
##   events     - witnessed moments that decay with an Ebbinghaus-style curve
##                (importance 1: 8 min, 2: 45 min, 3: 12 h, 4: 30 d half-life).
##   milestones - first-time / story beats ("first boss", "quest done", "hired")
##                kept permanently (up to MAX_MILESTONES) and shown first.
## Stored per character in Game.character["mercenary"]["memory"] so it saves with
## the game and starts clean for a newly hired mercenary.

const HALF_LIFE := {1: 480.0, 2: 2700.0, 3: 43200.0, 4: 2592000.0}
const PRUNE_BELOW := 0.05
const RENDER_BELOW := 0.12
const MAX_EVENTS := 80
const MAX_MILESTONES := 80
const MAX_RENDERED_EVENTS := 12
const MAX_RENDERED_MILESTONES := 10
const MAX_RENDER_CHARS := 1400
const KILL_MERGE_WINDOW := 45.0
const DEATH_MERGE_WINDOW := 180.0
const POTION_MERGE_WINDOW := 90.0
const HIGH_RUNE_INDEX := 20  # Pul and above
const NOTE_DAILY_CAP := 8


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


static func clear() -> void:
	var mem := _memory()
	if not mem.is_empty():
		mem["events"] = []
		mem["milestones"] = {}


## Strength in [0, 1]; 0.5 means half forgotten. Exposed for tests and tuning.
static func decay_strength(ev: Dictionary, now: float) -> float:
	var imp: int = clampi(int(ev.get("importance", 1)), 1, 4)
	var age: float = maxf(0.0, now - float(ev.get("ts", now)))
	var half: float = float(HALF_LIFE.get(imp, HALF_LIFE[1]))
	return pow(0.5, age / half)


static func _prune(events: Array, now: float) -> void:
	var keep: Array = []
	for ev in events:
		if ev is Dictionary and decay_strength(ev, now) >= PRUNE_BELOW:
			keep.append(ev)
	if keep.size() > MAX_EVENTS:
		keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var sa := decay_strength(a, now)
			var sb := decay_strength(b, now)
			if is_equal_approx(sa, sb):
				return float(a.get("ts", 0.0)) > float(b.get("ts", 0.0))
			return sa > sb
		)
		keep = keep.slice(0, MAX_EVENTS)
	events.clear()
	events.append_array(keep)


static func _prune_milestones(mem: Dictionary) -> void:
	var ms: Dictionary = mem["milestones"]
	if ms.size() <= MAX_MILESTONES:
		return
	var keys: Array = ms.keys()
	keys.sort_custom(func(a, b) -> bool:
		var ma = ms[a]
		var mb = ms[b]
		if not (ma is Dictionary) or not (mb is Dictionary):
			return false
		var ia := int(ma.get("importance", 3))
		var ib := int(mb.get("importance", 3))
		if ia != ib:
			return ia > ib
		return float(ma.get("ts", 0.0)) > float(mb.get("ts", 0.0))
	)
	for k in keys.slice(MAX_MILESTONES, keys.size()):
		ms.erase(k)


static func _milestone(mem: Dictionary, key: String, text: String, importance: int, area: String, ts: float) -> bool:
	var ms: Dictionary = mem["milestones"]
	if ms.has(key):
		return false
	ms[key] = {"text": text.substr(0, 180), "importance": clampi(importance, 1, 4), "area": area, "ts": ts}
	_prune_milestones(mem)
	return true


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


static func _add_event(mem: Dictionary, kind: String, importance: int, text: String, extra: Dictionary, ts: float) -> void:
	var ev: Dictionary = {"kind": kind, "importance": clampi(importance, 1, 4), "ts": ts, "text": text.substr(0, 180)}
	for k in extra.keys():
		ev[k] = extra[k]
	var events: Array = mem["events"]
	events.append(ev)
	_prune(events, ts)


## Normal kills are grouped into one rolling memory (45 s / same area); elites,
## champions and bosses get their own important memory. First boss/elite kills
## also become permanent milestones. Recording never calls the LLM.
static func on_monster_killed(actor, killer = null) -> bool:
	var mem := _memory()
	if mem.is_empty() or actor == null:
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
		_add_event(mem, "kill_elite", 4 if is_boss else 3, txt, {"area": area}, now)
		if is_boss:
			var aid := str(_field(actor, "id", nm))
			var mtext := "首次击败首领：%s" % nm
			if title != "":
				mtext += "（%s）" % title
			_milestone(mem, "boss_" + aid, mtext, 4, area, now)
		else:
			_milestone(mem, "first_elite", "第一次击败精英：%s" % nm, 3, area, now)
		return true
	var events: Array = mem["events"]
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "kill":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > KILL_MERGE_WINDOW:
			break
		var counts: Dictionary = ev.get("counts", {}) if ev.get("counts") is Dictionary else {}
		counts[nm] = int(counts.get(nm, 0)) + 1
		ev["counts"] = counts
		ev["ts"] = now
		ev["text"] = _kill_text(counts)
		return true
	var c := {nm: 1}
	events.append({"kind": "kill", "importance": 1, "ts": now, "area": area, "counts": c, "text": _kill_text(c)})
	_prune(events, now)
	return true


## Only truly noteworthy drops are remembered; normal/magic junk and gold are
## ignored. Called from world3d._drop_item_at (monster/chest drops, not the
## player dropping something from the inventory). First unique/set/high-rune
## sightings become permanent milestones.
static func on_item_dropped(item) -> bool:
	var mem := _memory()
	if mem.is_empty() or not (item is Dictionary) or item.has("gold"):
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
	_add_event(mem, "drop", imp, "掉落：%s【%s】" % [label, nm], {"area": area}, now)
	if kind == "rune":
		var rid := str(item.get("base", "")).replace("rune_", "")
		var ridx: int = ItemsDB.RUNE_ORDER.find("rune_" + rid)
		if ridx >= HIGH_RUNE_INDEX:
			_milestone(mem, "first_high_rune", "第一次见到高级符文：%s" % nm, 3, area, now)
	if rar == "unique":
		_milestone(mem, "first_unique", "第一次见到暗金掉落：%s" % nm, 4, area, now)
	elif rar == "set":
		_milestone(mem, "first_set", "第一次见到套装掉落：%s" % nm, 3, area, now)
	return true


static func on_level_up(level: int) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	_add_event(mem, "levelup", 2, "升到了 %d 级" % level, {"area": _area_name()}, _now())
	return true


static func on_hired() -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	var who := str(Game.character.get("name", "冒险者"))
	var area := _area_name()
	return _milestone(mem, "hired", "在%s被%s雇佣，成为同伴" % [area if area != "" else "旅途上", who], 4, area, _now())


static func on_met_npc(actor) -> bool:
	var mem := _memory()
	if mem.is_empty() or actor == null:
		return false
	var nid := str(_field(actor, "npc_id", ""))
	if nid == "":
		nid = str(_field(actor, "id", ""))
	if nid == "":
		return false
	var nm := str(_field(actor, "display_name", ""))
	if nm == "":
		nm = nid
	return _milestone(mem, "npc_" + nid, "第一次见到：%s" % nm, 3, _area_name(), _now())


static func on_enter_area(area_id: String, area) -> bool:
	var mem := _memory()
	if mem.is_empty() or not (area is Dictionary):
		return false
	var area_nm := str(area.get("name", area_id))
	var act := int(area.get("act", 1))
	var an := str(WorldDB.ACT_NAMES.get(act, "第%d幕" % act))
	var now := _now()
	var changed := _milestone(mem, "act_%d" % act, "第一次踏入%s（%s）" % [an, area_nm], 4, area_nm, now)
	if str(area.get("kind", "")) == "town":
		if _milestone(mem, "town_" + area_id, "第一次来到%s" % area_nm, 3, area_nm, now):
			changed = true
	return changed


static func on_waypoint_found(area_id: String, area_name: String) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	return _milestone(mem, "wp_" + area_id, "点亮了小站：%s" % area_name, 2, area_name, _now())


static func on_quest_started(qid: String, qname: String) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	_add_event(mem, "quest", 2, "接下任务：%s" % qname, {"area": _area_name(), "quest": qid}, _now())
	return true


static func on_quest_objective_ready(qid: String, qname: String) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	_add_event(mem, "quest", 3, "任务目标完成：%s（可以回去复命了）" % qname, {"area": _area_name(), "quest": qid}, _now())
	return true


static func on_quest_finished(qid: String, qname: String) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	var area := _area_name()
	var now := _now()
	_add_event(mem, "quest", 4, "完成任务：%s" % qname, {"area": area, "quest": qid}, now)
	_milestone(mem, "quest_" + qid, "完成任务：%s" % qname, 4, area, now)
	return true


static func on_player_low_hp(ratio: float) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	_add_event(mem, "low_hp", 3, "你只剩 %d%% 生命，差点倒下" % int(round(ratio * 100.0)), {"area": _area_name()}, _now())
	return true


static func on_player_died(killer = null) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	var area := _area_name()
	var now := _now()
	var kname := ""
	if killer != null:
		kname = str(_field(killer, "display_name", ""))
	var base_txt := ("你被%s打倒了" % kname) if kname != "" else "你倒下了"
	var events: Array = mem["events"]
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "player_death":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > DEATH_MERGE_WINDOW:
			break
		var cnt := int(ev.get("count", 1)) + 1
		ev["count"] = cnt
		ev["ts"] = now
		ev["text"] = "%s（这一战第 %d 次）" % [base_txt, cnt]
		return true
	_add_event(mem, "player_death", 4, base_txt, {"area": area, "count": 1}, now)
	return true


static func on_player_revived() -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	_add_event(mem, "player_revive", 2, "你又站了起来，重新出发", {"area": _area_name()}, _now())
	return true


static func on_merc_downed(killer = null) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	var area := _area_name()
	var now := _now()
	var kname := ""
	if killer != null:
		kname = str(_field(killer, "display_name", ""))
	var base_txt := ("我被打倒了（%s）" % kname) if kname != "" else "我被打倒了"
	var events: Array = mem["events"]
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "merc_downed":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > DEATH_MERGE_WINDOW:
			break
		var cnt := int(ev.get("count", 1)) + 1
		ev["count"] = cnt
		ev["ts"] = now
		ev["text"] = "%s（这一战第 %d 次）" % [base_txt, cnt]
		return true
	_add_event(mem, "merc_downed", 4, base_txt, {"area": area, "count": 1}, now)
	return true


static func on_merc_revived(cost: int) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	_add_event(mem, "merc_revive", 4, "你花了 %d 金币把我复活了" % cost, {"area": _area_name()}, _now())
	return true


static func on_merc_potion(potion_name: String, healed: int, hp_pct: int) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	var area := _area_name()
	var now := _now()
	var base_txt := "我喝下了你背包里的「%s」，恢复了 %d 点生命（当时 %d%% 生命）" % [potion_name, healed, hp_pct]
	var events: Array = mem["events"]
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if not (ev is Dictionary) or str(ev.get("kind", "")) != "self_potion":
			continue
		if str(ev.get("area", "")) != area:
			continue
		if now - float(ev.get("ts", 0.0)) > POTION_MERGE_WINDOW:
			break
		var cnt := int(ev.get("count", 1)) + 1
		ev["count"] = cnt
		ev["ts"] = now
		ev["text"] = base_txt + ("（这已经是第 %d 次了）" % cnt if cnt > 1 else "")
		return true
	_add_event(mem, "self_potion", 2, base_txt, {"area": area, "count": 1}, now)
	return true


static func on_runeword_formed(target, rw) -> bool:
	var mem := _memory()
	if mem.is_empty() or not (rw is Dictionary):
		return false
	var rwid := str(rw.get("id", ""))
	var rwdef = rw.get("rw", {})
	var rwname := str(rwdef.get("name", "符文之语")) if rwdef is Dictionary else "符文之语"
	var base_nm := ItemGen.display_name(target) if target is Dictionary else ""
	var area := _area_name()
	var now := _now()
	_add_event(mem, "runeword", 4, "合成了符文之语：%s（%s）" % [rwname, base_nm], {"area": area}, now)
	if rwid != "":
		_milestone(mem, "runeword_" + rwid, "第一次合成符文之语：%s" % rwname, 4, area, now)
	return true


static func on_player_equipped(item) -> bool:
	var mem := _memory()
	if mem.is_empty() or not (item is Dictionary):
		return false
	var b := ItemGen.base_of(item)
	if str(b.get("kind", "")) != "weapon" or str(item.get("rarity", "normal")) != "unique":
		return false
	var nm := ItemGen.display_name(item)
	return _milestone(mem, "first_unique_weapon", "你换上了第一件暗金武器：%s" % nm, 4, _area_name(), _now())


## Agent tool remember_this: the mercenary can deliberately store a personal
## fact/promise/joke the player shared. Kept as a decaying note (importance 2-4).
static func remember_note(text: String, importance: int = 3) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	var t := text.strip_edges().replace("\n", " ").replace("\r", " ").replace("\t", " ").substr(0, 200)
	if t == "":
		return false
	var now := _now()
	var area := _area_name()
	var imp := clampi(importance, 2, 4)
	var events: Array = mem["events"]
	for i in range(events.size() - 1, -1, -1):
		var ev = events[i]
		if ev is Dictionary and str(ev.get("kind", "")) == "note" and str(ev.get("text", "")) == t:
			if now - float(ev.get("ts", 0.0)) <= 300.0:
				ev["ts"] = now
				return true
	var recent_notes := 0
	for ev2 in events:
		if ev2 is Dictionary and str(ev2.get("kind", "")) == "note" and now - float(ev2.get("ts", 0.0)) < 86400.0:
			recent_notes += 1
	if recent_notes >= NOTE_DAILY_CAP:
		return false
	_add_event(mem, "note", imp, t, {"area": area}, now)
	return true


static func _format_age(age: float) -> String:
	if age < 60.0:
		return "刚刚"
	if age < 3600.0:
		return "%d 分钟前" % int(age / 60.0)
	if age < 86400.0:
		return "%d 小时前" % int(age / 3600.0)
	return "%d 天前" % int(age / 86400.0)


static func _format_event(ev: Dictionary, now: float) -> String:
	var age: float = maxf(0.0, now - float(ev.get("ts", now)))
	var parts := PackedStringArray([_format_age(age)])
	var area := str(ev.get("area", ""))
	if area != "":
		parts.append(area)
	var txt := str(ev.get("text", ""))
	if str(ev.get("kind", "")) == "note":
		txt = "记下的事：" + txt
	parts.append(txt)
	return "- " + " · ".join(parts)


static func _format_milestone(m) -> String:
	if not (m is Dictionary):
		return ""
	var txt := str(m.get("text", ""))
	var area := str(m.get("area", ""))
	if area != "":
		txt += "（%s）" % area
	return "- " + txt


## Returns the memory block for the system prompt. Milestones (permanent)
## render first, then decayed events, within line/character budgets.
static func render_context(max_chars: int = MAX_RENDER_CHARS) -> String:
	var mem := _memory()
	if mem.is_empty():
		return ""
	var now := _now()
	var events: Array = mem["events"]
	_prune(events, now)
	var evs: Array = []
	for ev in events:
		if ev is Dictionary and decay_strength(ev, now) >= RENDER_BELOW:
			evs.append(ev)
	evs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := decay_strength(a, now)
		var sb := decay_strength(b, now)
		if is_equal_approx(sa, sb):
			return float(a.get("ts", 0.0)) > float(b.get("ts", 0.0))
		return sa > sb
	)
	if evs.size() > MAX_RENDERED_EVENTS:
		evs = evs.slice(0, MAX_RENDERED_EVENTS)
	var ms_all: Dictionary = mem["milestones"]
	var ms: Array = []
	for k in ms_all.keys():
		var m = ms_all[k]
		if m is Dictionary:
			ms.append(m)
	ms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := int(a.get("importance", 3))
		var ib := int(b.get("importance", 3))
		if ia != ib:
			return ia > ib
		return float(a.get("ts", 0.0)) > float(b.get("ts", 0.0))
	)
	if ms.size() > MAX_RENDERED_MILESTONES:
		ms = ms.slice(0, MAX_RENDERED_MILESTONES)
	var lines := PackedStringArray()
	var used := 0
	if not ms.is_empty():
		lines.append("【一直记得的事】")
		used += 8
		for m in ms:
			var line := _format_milestone(m)
			if line == "":
				continue
			if used + line.length() + 1 > max_chars and lines.size() > 1:
				break
			lines.append(line)
			used += line.length() + 1
	if not evs.is_empty():
		lines.append("【最近记得的事】")
		used += 8
		for ev in evs:
			var line2 := _format_event(ev, now)
			if line2 == "":
				continue
			if used + line2.length() + 1 > max_chars and lines.size() > 1:
				break
			lines.append(line2)
			used += line2.length() + 1
	return "\n".join(lines)


## Test/debug helper: JSON-safe copies of stored events/milestones.
static func snapshot() -> Array:
	var mem := _memory()
	if mem.is_empty():
		return []
	return (mem["events"] as Array).duplicate(true)


static func snapshot_milestones() -> Dictionary:
	var mem := _memory()
	if mem.is_empty():
		return {}
	return (mem["milestones"] as Dictionary).duplicate(true)
