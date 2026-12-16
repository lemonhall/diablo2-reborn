class_name MercTrader
extends RefCounted
## Mercenary junk-selling helper. Sells only clearly low-value spare equipment
## from the player's inventory for the same price the vendor dialog pays.
##
## "Low value" policy (deliberately conservative):
##   - inventory only (never equipped / belt / stash / merc gear)
##   - equipment kinds only: weapon, armor, helm, shield, gloves, boots, belt,
##     ring, amulet (potions, scrolls, charms, jewels, runes, gems, essences,
##     tokens, quest items etc. are never sold)
##   - rarity normal or magic only; rare / set / unique / crafted / runeword
##     are kept
##   - identified; no sockets; nothing socketed; not ethereal; no custom name
##   - sell value <= 80 + player level * 10 (capped at 1500)

const JUNK_BASE := 80
const JUNK_PER_LEVEL := 10
const JUNK_CAP := 1500
const EQUIP_KINDS := ["weapon", "armor", "helm", "shield", "gloves", "boots", "belt", "ring", "amulet"]
const JUNK_RARITIES := ["normal", "magic"]


static func sell_threshold() -> int:
	var lvl: int = int(Game.character.get("level", 1)) if Game.has_character else 1
	return clampi(JUNK_BASE + maxi(0, lvl) * JUNK_PER_LEVEL, JUNK_BASE, JUNK_CAP)


static func is_junk(item) -> bool:
	if not (item is Dictionary):
		return false
	var b: Dictionary = ItemGen.base_of(item)
	if not (str(b.get("kind", "")) in EQUIP_KINDS):
		return false
	if not (str(item.get("rarity", "normal")) in JUNK_RARITIES):
		return false
	if not bool(item.get("identified", true)):
		return false
	if item.has("runeword") or str(item.get("custom_name", "")) != "":
		return false
	if bool(item.get("ethereal", false)) or int(item.get("sockets", 0)) > 0:
		return false
	if item.get("socketed") is Array and not (item["socketed"] as Array).is_empty():
		return false
	if str(item.get("base", "")) == "scroll_resistance":
		return false
	return ItemGen.sell_value(item) <= sell_threshold()


## Sell qualifying low-value equipment from the player's inventory.
## Returns: {ok, count, gold, sold: [names], threshold, message}.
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
	var sold_names: Array = []
	var total := 0
	for it in inv.duplicate():
		if not is_junk(it):
			continue
		var sp: int = ItemGen.sell_value(it)
		inv.erase(it)
		total += sp
		var nm := ItemGen.display_name(it)
		if nm != "":
			sold_names.append(nm)
	if total > 0:
		Game.gold_add(total)
		Game.inventory_changed.emit()
	var merc_name := str(merc.get("name", "佣兵"))
	var line := ""
	if sold_names.is_empty():
		line = "背包里没有我能卖的便宜货；值钱的、带孔的、没鉴定的我都留着。"
	else:
		line = "我挑售价不高于 %d 金的普通/魔法装备卖了：%d 件，换回 %d 金币。稀有以上的、带孔的、没鉴定的我都留着。" % [threshold, sold_names.size(), total]
	Game.message.emit("%s：%s" % [merc_name, line])
	return {"ok": true, "count": sold_names.size(), "gold": total, "sold": sold_names, "threshold": threshold, "message": line}
