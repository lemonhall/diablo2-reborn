class_name MercOrders
extends RefCounted
## Tactical orders for the hired mercenary. Stored in Game.character["mercenary"]["order"]
## (JSON-safe) so the order survives respawns and saves; consumed by AllyAI.

const MODES := ["follow", "defend", "attack", "hold", "focus", "regroup", "clear"]
const MODE_TEXT := {
	"follow": "自由跟随",
	"defend": "贴身保护你",
	"attack": "主动进攻",
	"hold": "原地固守",
	"focus": "集火目标",
	"regroup": "撤回你身边（暂不攻击）",
	"clear": "全图清理（带队扫图并自动拾取）",
}


static func default_order() -> Dictionary:
	return {"mode": "follow", "pick": "auto", "target_id": -1, "anchor": [0.0, 0.0, 0.0], "until": 0.0, "rev": 0, "pick_name": ""}


static func current() -> Dictionary:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary):
		return default_order()
	var order = merc.get("order", null)
	if not (order is Dictionary):
		order = default_order()
		merc["order"] = order
	else:
		var def := default_order()
		for k in def.keys():
			if not order.has(k):
				order[k] = def[k]
	var until := float(order.get("until", 0.0))
	if until > 0.0 and Time.get_unix_time_from_system() >= until:
		order["mode"] = "follow"
		order["pick"] = "auto"
		order["target_id"] = -1
		order["until"] = 0.0
		order["pick_name"] = ""
		order["rev"] = int(order.get("rev", 0)) + 1
		Game.message.emit(str(merc.get("name", "佣兵")) + "：时间到了，恢复自由行动。")
	return order


static func describe(order: Dictionary) -> String:
	var mode := str(order.get("mode", "follow"))
	var base := str(MODE_TEXT.get(mode, mode))
	if mode == "focus":
		var pn := str(order.get("pick_name", ""))
		if pn != "":
			base += "（%s）" % pn
	var until := float(order.get("until", 0.0))
	if until > 0.0:
		var remain := maxf(0.0, until - Time.get_unix_time_from_system())
		base += " · 剩余 %d 秒" % int(ceil(remain))
	return base


static func _merc_actor() -> Actor:
	if Game.world == null:
		return null
	for a in Game.world.actors:
		if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
			return a
	return null


static func _pick_focus(world: World3DGame, a: Actor, hero: Actor, pick: String) -> Actor:
	var cands: Array = []
	for e in world.actors:
		if e == null or not is_instance_valid(e) or e.is_dead or e.team != 2:
			continue
		if e.has_meta("dummy"):
			continue
		if hero != null and e.dist_to(hero.position) > 24.0 and e.dist_to(a.position) > 24.0:
			continue
		cands.append(e)
	if cands.is_empty():
		return null
	if pick == "hero_target" and hero != null and hero.target is Actor and cands.has(hero.target):
		return hero.target
	if pick == "strongest":
		var bs: Actor = null
		var bhp := -1.0
		for e2 in cands:
			if float(e2.max_hp) > bhp:
				bhp = float(e2.max_hp)
				bs = e2
		return bs
	if pick == "ranged":
		var br: Actor = null
		var brd := 1e9
		for e3 in cands:
			var rng: bool = bool(e3.is_ranged)
			if not rng and e3.type_def is Dictionary:
				rng = str(e3.type_def.get("kind", "")) in ["ranged", "caster"]
			if rng:
				var d0: float = e3.dist_to(a.position)
				if d0 < brd:
					brd = d0
					br = e3
		if br != null:
			return br
	# nearest (default)
	var bn: Actor = null
	var bnd := 1e9
	for e4 in cands:
		var d: float = e4.dist_to(a.position)
		if d < bnd:
			bnd = d
			bn = e4
	return bn


static func set_order(mode: String, pick: String = "auto", duration: float = 0.0) -> Dictionary:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		return {"ok": false, "message": "还没有雇佣佣兵"}
	if not (mode in MODES):
		return {"ok": false, "message": "未知战术指令：" + mode}
	var actor := _merc_actor()
	if actor == null:
		return {"ok": false, "message": "佣兵现在不在战场上"}
	var prev := current()
	var order: Dictionary = {"mode": mode, "pick": pick, "target_id": -1, "anchor": [0.0, 0.0, 0.0], "until": 0.0, "rev": int(prev.get("rev", 0)) + 1, "pick_name": ""}
	var hero: Actor = Game.world.hero if Game.world != null else null
	if mode == "hold":
		var p: Vector3 = actor.position
		order["anchor"] = [p.x, p.y, p.z]
	elif mode == "focus":
		if Game.world == null:
			return {"ok": false, "message": "佣兵现在不在战场上"}
		var tgt := _pick_focus(Game.world, actor, hero, pick)
		if tgt == null:
			return {"ok": false, "message": "附近没有可集火的目标"}
		order["target_id"] = tgt.get_instance_id()
		order["pick"] = pick
		var dn := str(tgt.display_name)
		order["pick_name"] = dn if dn != "" else str(tgt.id)
	if duration > 0.0:
		order["until"] = Time.get_unix_time_from_system() + clampf(duration, 1.0, 600.0)
	merc["order"] = order
	var nm := str(merc.get("name", "佣兵"))
	var line := "明白，" + describe(order) + "。"
	Game.message.emit("%s：%s" % [nm, line])
	return {"ok": true, "order": mode, "message": line, "target": str(order.get("pick_name", ""))}


static func release_focus() -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary):
		return
	var order := current()
	if str(order.get("mode", "")) != "focus":
		return
	order["mode"] = "follow"
	order["pick"] = "auto"
	order["target_id"] = -1
	order["until"] = 0.0
	order["pick_name"] = ""
	order["rev"] = int(order.get("rev", 0)) + 1
	merc["order"] = order
	Game.message.emit(str(merc.get("name", "佣兵")) + "：目标解决了，继续跟着你。")


## Complete the full-map clearing order and return to following the player.
static func finish_clear(reason: String = "") -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary):
		return
	var order := current()
	if str(order.get("mode", "")) != "clear":
		return
	order["mode"] = "follow"
	order["pick"] = "auto"
	order["target_id"] = -1
	order["until"] = 0.0
	order["pick_name"] = ""
	order["rev"] = int(order.get("rev", 0)) + 1
	merc["order"] = order
	var line := reason.strip_edges()
	if line != "":
		Game.message.emit("%s：%s" % [str(merc.get("name", "佣兵")), line])


static func on_area_change() -> void:
	# hold / focus anchors and targets don't survive changing maps; fall back to follow
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary):
		return
	var order := current()
	if str(order.get("mode", "follow")) in ["hold", "focus", "regroup", "clear"]:
		order["mode"] = "follow"
		order["pick"] = "auto"
		order["target_id"] = -1
		order["until"] = 0.0
		order["pick_name"] = ""
		order["rev"] = int(order.get("rev", 0)) + 1
		merc["order"] = order
