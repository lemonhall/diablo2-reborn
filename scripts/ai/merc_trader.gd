class_name MercTrader
extends RefCounted
## Mercenary junk-selling helper. Sells low-value spare equipment from the
## player's inventory for the same price the vendor dialog pays.
##
## Policy (v2 — more useful, still keeps the actually valuable stuff):
##   - inventory only (never equipped / belt / stash / merc gear)
##   - equipment kinds only; never quest items, charms, jewels, runes, gems,
##     essences, tokens, potions, scrolls or tomes
##   - unidentified equipment is first identified with the player's identify
##     scrolls / tome charges (one charge per item; stops when they run out)
##   - normal / magic / rare: sell when sell_value <= 200 + level*30 (cap 3000)
##     including empty-socketed and ethereal pieces; keep anything with actual
##     socketed contents, runeword, custom name, or unidentified (no scrolls)
##   - unique / set: keep the single best copy of each item name (highest
##     item_value); sell every duplicate
##   - crafted items are kept (along with unique/set best copies)

const JUNK_BASE := 200
const JUNK_PER_LEVEL := 30
const JUNK_CAP := 3000
const EQUIP_KINDS := ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]


static func sell_threshold() -> int:
	var lvl: int = int(Game.character.get("level", 1)) if Game.has_character else 1
	return clampi(JUNK_BASE + maxi(0, lvl) * JUNK_PER_LEVEL, JUNK_BASE, JUNK_CAP)


static func _equipment_kind(item) -> String:
	if not (item is Dictionary):
		return ""
	var b: Dictionary = ItemGen.base_of(item)
	var k := str(b.get("kind", ""))
	return k if k in EQUIP_KINDS else ""


static func _eligible(item) -> bool:
	if _equipment_kind(item) == "":
		return false
	if not bool(item.get("identified", true)):
		return false
	if item.has("runeword") or str(item.get("custom_name", "")) != "":
		return false
	if item.get("socketed") is Array and not (item["socketed"] as Array).is_empty():
		return false
	if str(item.get("base", "")) == "scroll_resistance":
		return false
	return true


static func _valuable_key(item: Dictionary) -> String:
	return "%s|%s|%s" % [str(item.get("rarity", "")), str(item.get("base", "")), str(item.get("name", ""))]


## Use the player's identify scrolls / tome charges to reveal unidentified
## equipment before deciding what is junk. Returns the number identified.
static func _identify_equipment(inv: Array) -> int:
	var unidentified: Array = []
	for it0 in inv:
		if it0 is Dictionary and _equipment_kind(it0) != "" and not bool(it0.get("identified", true)):
			unidentified.append(it0)
	if unidentified.is_empty():
		return 0
	var count := 0
	for src in inv.duplicate():
		if unidentified.is_empty():
			break
		if not (src is Dictionary):
			continue
		var sb: Dictionary = ItemGen.base_of(src)
		if str(sb.get("effect", "")) != "identify":
			continue
		if not (str(sb.get("kind", "")) in ["scroll", "tome"]):
			continue
		while not unidentified.is_empty() and int(src.get("qty", 1)) > 0:
			var target: Dictionary = unidentified.pop_front()
			target["identified"] = true
			count += 1
			src["qty"] = int(src.get("qty", 1)) - 1
			if int(src["qty"]) <= 0:
				inv.erase(src)
				break
	return count


## Sell qualifying low-value equipment from the player's inventory.
## Returns: {ok, count, gold, sold: [names], threshold, identified, message}.
static func sell_junk() -> Dictionary:
	if not Game.has_character:
		return {"ok": false, "message": "现在没有角色。", "count": 0, "gold": 0}
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		return {"ok": false, "message": "还没有雇佣佣兵", "count": 0, "gold": 0}
	if not bool(merc.get("alive", true)):
		return {"ok": false, "message": "佣兵现在不在战场上，没法帮你跑腿卖东西。", "count": 0, "gold": 0}
	var threshold := sell_threshold()
	var inv: Array = Game.character["inv"]
	var identified_count := _identify_equipment(inv)

	# Best unique/set copy per item name stays; other copies are duplicates/junk.
	var best_by_key: Dictionary = {}
	for it0 in inv:
		if not (it0 is Dictionary) or not (str(it0.get("rarity", "normal")) in ["unique", "set"]):
			continue
		var k0 := _valuable_key(it0)
		var cur = best_by_key.get(k0, null)
		if cur == null or ItemGen.item_value(it0) > ItemGen.item_value(cur):
			best_by_key[k0] = it0

	var sold_names: Array = []
	var total := 0
	for it in inv.duplicate():
		if not _eligible(it):
			continue
		var rar := str(it.get("rarity", "normal"))
		if rar in ["unique", "set"]:
			var best = best_by_key.get(_valuable_key(it), null)
			if best == null or is_same(it, best):
				continue  # keep the best copy of every unique/set name
		elif rar in ["normal", "magic", "rare"]:
			if ItemGen.sell_value(it) > threshold:
				continue
		else:
			continue  # crafted keeps its value; other rarities untouched
		var sp: int = ItemGen.sell_value(it)
		inv.erase(it)
		total += sp
		var nm := ItemGen.display_name(it)
		if nm != "":
			sold_names.append(nm)

	if total > 0:
		Game.gold_add(total)
		Game.inventory_changed.emit()
	elif identified_count > 0:
		Game.inventory_changed.emit()

	var merc_name := str(merc.get("name", "佣兵"))
	var line := ""
	if sold_names.is_empty():
		line = "背包里没有我能卖的便宜货；值钱的、还没鉴定的我都留着。"
		if identified_count > 0:
			line += "（刚用鉴定书页看了 %d 件，里面没挑出该卖的。）" % identified_count
	else:
		line = "这轮清了 %d 件低价值/重复装备，换回 %d 金币。普通、魔法、稀有售价不超过 %d 金的卖；带镶嵌的、符文之语、没鉴定出来的和值钱的留着，暗金/套装每种只留最好的一件。" % [sold_names.size(), total, threshold]
		if identified_count > 0:
			line += "顺手用掉了一些鉴定书页看了 %d 件未鉴定的。" % identified_count
	Game.message.emit("%s：%s" % [merc_name, line])
	return {"ok": true, "count": sold_names.size(), "gold": total, "sold": sold_names, "threshold": threshold, "identified": identified_count, "message": line}
