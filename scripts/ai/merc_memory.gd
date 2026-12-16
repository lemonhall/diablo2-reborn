class_name MercMemory
extends RefCounted
## The mercenary's "text eyes": gameplay events are written into her memory
## silently, and injected into the system prompt on her next chat turn. Recording
## an event never calls the LLM and never triggers a reply.
##
## Events decay with an Ebbinghaus-style curve. Importance controls stability:
##   1 trivial (normal kill batches)  -> half-life 8 minutes
##   2 notable (rare drops, level-up) -> half-life 45 minutes
##   3 important (elite/set/level)    -> half-life 12 hours
##   4 almost permanent (boss/unique/runeword/quest) -> half-life 30 days
## Stored per character in Game.character["mercenary"]["memory"] so it saves with
## the game and starts clean for a newly hired mercenary.

const HALF_LIFE := {1: 480.0, 2: 2700.0, 3: 43200.0, 4: 2592000.0}
const PRUNE_BELOW := 0.05
const RENDER_BELOW := 0.12
const MAX_EVENTS := 80
const MAX_RENDERED := 14
const MAX_RENDER_CHARS := 1400
const KILL_MERGE_WINDOW := 45.0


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
		mem = {"events": []}
		merc["memory"] = mem
	if not (mem.get("events") is Array):
		mem["events"] = []
	return mem


static func clear() -> void:
	var mem := _memory()
	if not mem.is_empty():
		mem["events"] = []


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
	var ev: Dictionary = {"kind": kind, "importance": clampi(importance, 1, 4), "ts": ts, "text": text.substr(0, 160)}
	for k in extra.keys():
		ev[k] = extra[k]
	var events: Array = mem["events"]
	events.append(ev)
	_prune(events, ts)


## Normal kills are grouped into one rolling memory (45 s / same area); elites,
## champions and bosses get their own important memory. No LLM call happens here.
static func on_monster_killed(actor) -> bool:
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
		_add_event(mem, "kill_elite", 4 if is_boss else 3, txt, {"area": area}, now)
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
## player dropping something from the inventory).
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
	_add_event(mem, "drop", imp, "掉落：%s【%s】" % [label, nm], {"area": _area_name()}, _now())
	return true


static func on_level_up(level: int) -> bool:
	var mem := _memory()
	if mem.is_empty():
		return false
	_add_event(mem, "levelup", 2, "升到了 %d 级" % level, {"area": _area_name()}, _now())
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
	parts.append(str(ev.get("text", "")))
	return "- " + " · ".join(parts)


## Returns the memory block for the system prompt. Weak/forgotten events are
## hidden (then pruned), strong ones are included newest/strongest first within
## the line and character budget.
static func render_context(max_lines: int = MAX_RENDERED, max_chars: int = MAX_RENDER_CHARS) -> String:
	var mem := _memory()
	if mem.is_empty():
		return ""
	var events: Array = mem["events"]
	if events.is_empty():
		return ""
	var now := _now()
	_prune(events, now)
	var weighted: Array = []
	for ev in events:
		if not (ev is Dictionary):
			continue
		var s := decay_strength(ev, now)
		if s >= RENDER_BELOW:
			weighted.append({"ev": ev, "s": s})
	weighted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if is_equal_approx(float(a["s"]), float(b["s"])):
			return float(a["ev"].get("ts", 0.0)) > float(b["ev"].get("ts", 0.0))
		return float(a["s"]) > float(b["s"])
	)
	var lines := PackedStringArray()
	var used := 0
	for w in weighted:
		if lines.size() >= max_lines:
			break
		var line := _format_event(w["ev"], now)
		if line == "":
			continue
		if used + line.length() + 1 > max_chars and lines.size() > 0:
			break
		lines.append(line)
		used += line.length() + 1
	return "\n".join(lines)


## Test/debug helper: a JSON-safe copy of all stored events.
static func snapshot() -> Array:
	var mem := _memory()
	if mem.is_empty():
		return []
	return (mem["events"] as Array).duplicate(true)
