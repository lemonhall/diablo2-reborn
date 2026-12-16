class_name AllyAI
## AI for mercenaries and summoned allies.


static func update(world: World3DGame, a: Actor, delta: float) -> void:
	if a.ally_expire > 0.0:
		a.ally_expire -= delta
		if a.ally_expire <= 0.0:
			world._fx_nova_visual(a.position, 1.2, Color(0.6, 0.5, 0.9), "magic")
			world.actors.erase(a)
			a.queue_free()
			return
	var hero: Actor = world.hero
	if hero == null or hero.is_dead:
		a.path.clear()
		return
	if a.ally_kind == "merc":
		_update_merc(world, a, hero, delta)
		return
	# Full-map clear: the mercenary is the field commander, and every summon
	# follows / attacks with it instead of staying near the player.
	var clear_leader: Actor = _clear_leader(world)
	# target selection
	a.retarget_t -= delta
	if a.retarget_t <= 0.0 or a.target == null or not is_instance_valid(a.target) or a.target.is_dead:
		a.retarget_t = 0.5
		var best: Actor = null
		if clear_leader != null:
			if clear_leader.target is Actor and _target_allowed(a, clear_leader.target, hero, "clear", Vector3.ZERO):
				best = clear_leader.target
			else:
				best = _nearest_enemy_to(world, clear_leader.position)
		else:
			var bd := 13.0
			for e in world.actors:
				if e == null or not is_instance_valid(e) or e.is_dead or e.team != 2:
					continue
				if e.has_meta("dummy"):
					continue
				var d: float = e.dist_to(hero.position)
				if d < bd and e.dist_to(a.position) < 16.0:
					bd = d
					best = e
		a.target = best
	if a.target != null and not is_instance_valid(a.target):
		a.target = null
	var tgt: Actor = a.target
	if tgt != null and is_instance_valid(tgt) and not tgt.is_dead:
		var dist: float = a.dist_to(tgt.position)
		if a.is_ranged:
			var ideal: float = minf(a.attack_range * 0.82, 8.5)
			if dist > ideal:
				a.repath_t -= delta
				if a.repath_t <= 0.0 or a.path.is_empty():
					a.repath_t = 0.4
					world._move_actor_to(a, tgt.position, true)
			else:
				a.path.clear()
				a.face_point(tgt.position)
				if a.attack_cd <= 0.0 and a.can_act():
					_ally_attack(world, a, tgt)
		else:
			if dist > 2.0:
				a.repath_t -= delta
				if a.repath_t <= 0.0 or a.path.is_empty():
					a.repath_t = 0.35
					world._move_actor_to(a, tgt.position, true)
			else:
				a.path.clear()
				a.face_point(tgt.position)
				if a.attack_cd <= 0.0 and a.can_act():
					_ally_attack(world, a, tgt)
	else:
		# follow the hero (or the mercenary while a full-map clear is active)
		var follow_goal: Vector3 = clear_leader.position if clear_leader != null else hero.position
		var dh: float = a.dist_to(follow_goal)
		if dh > a.follow_dist + 0.6:
			a.repath_t -= delta
			if a.repath_t <= 0.0 or a.path.is_empty():
				a.repath_t = 0.45
				world._move_actor_to(a, follow_goal, true)
		elif dh < 1.6:
			a.path.clear()


static func _ally_attack(world: World3DGame, a: Actor, tgt: Actor) -> void:
	var mtype: String = str(a.get_meta("merc_type", "")) if a.has_meta("merc_type") else ""
	var md: Dictionary = MercsDB.TYPES.get(mtype, {})
	var style: String = str(md.get("style", "")) if not md.is_empty() else ("bow" if a.is_ranged else "melee")
	if style == "":
		style = "bow" if a.is_ranged else "melee"
	var el: String = str(md.get("element", ""))
	var fx: String = str(md.get("proj", "arrow")) if style in ["bow", "caster"] else ""
	var dmg: Dictionary = {}
	if el != "" and style == "caster":
		dmg[el] = [a.dmg[0], a.dmg[1]]
	elif el != "" and style == "bow":
		var pct: float = clampf(float(md.get("phys_pct", 0.6)), 0.0, 1.0)
		dmg["phys"] = [a.dmg[0] * pct, a.dmg[1] * pct]
		dmg[el] = [a.dmg[0] * (1.0 - pct), a.dmg[1] * (1.0 - pct)]
	else:
		dmg["phys"] = [a.dmg[0], a.dmg[1]]
	a.attack_cd = a.attack_cd_base * a.attack_interval_mult() * randf_range(0.9, 1.1)
	var anim: String = "bow" if style == "bow" else ("cast" if style == "caster" else "melee")
	a.model.play_action("attack", minf(0.4, a.attack_cd_base * 0.7), anim)
	if a.is_ranged:
		var fromv: Vector3 = a.position + Vector3(0, a.height * 0.62, 0)
		var opts: Dictionary = {"attack": style == "bow", "crit": 5.0}
		if style == "caster":
			opts["auto_hit"] = true
		if el == "cold":
			opts["chill"] = 30.0
			opts["chill_dur"] = 2.0
		if el == "poison":
			opts["poison_dur"] = 2.5
		var snd: String = "arrow"
		if fx == "fireball":
			snd = "cast_fire"
		elif fx == "ice_orb":
			snd = "cast_ice"
		elif fx == "lightning_bolt":
			snd = "cast_light"
		Audio.sfx(snd, 0.1, -12.0)
		world._schedule(0.12, func():
			if a == null or not is_instance_valid(a) or a.is_dead:
				return
			if tgt != null and is_instance_valid(tgt) and not tgt.is_dead:
				world._spawn_projectile(a, fx, fromv, tgt, dmg, opts, null, 0.0, 0, 0.0, false, a.proj_speed)
		)
	else:
		Audio.sfx("swing%d" % randi_range(1, 3), 0.1, -12.0)
		var slow: float = float(a.get_meta("slow_hit", 0.0)) if a.has_meta("slow_hit") else 0.0
		world._schedule(0.15, func():
			if a == null or not is_instance_valid(a) or a.is_dead:
				return
			if tgt == null or not is_instance_valid(tgt) or tgt.is_dead:
				return
			if a.dist_to(tgt.position) > 3.0:
				return
			var opts2: Dictionary = {"attack": true, "crit": 5.0}
			if slow > 0.0:
				opts2["slow"] = slow
				opts2["slow_dur"] = 2.5
			world._apply_damage(a, tgt, dmg, opts2)
		)


# ===========================================================================
# mercenary tactical orders (MercOrders)
# ===========================================================================
static func _order_anchor(order: Dictionary) -> Vector3:
	var arr = order.get("anchor", null)
	if arr is Array and arr.size() >= 3:
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3.ZERO


static func _clear_leader(world: World3DGame) -> Actor:
	if str(MercOrders.current().get("mode", "")) != "clear":
		return null
	for a in world.actors:
		if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
			return a
	return null


static func _nearest_enemy_to(world: World3DGame, pos: Vector3) -> Actor:
	var best: Actor = null
	var bd := 1e9
	for e in world.actors:
		if e == null or not is_instance_valid(e) or e.is_dead or e.team != 2 or e.has_meta("dummy"):
			continue
		var d: float = e.dist_to(pos)
		if d < bd:
			bd = d
			best = e
	return best


static func _target_allowed(a: Actor, tgt, hero: Actor, mode: String, anchor: Vector3) -> bool:
	if tgt == null or not (tgt is Actor) or not is_instance_valid(tgt) or tgt.is_dead or tgt.team != 2:
		return false
	if tgt.has_meta("dummy"):
		return false
	match mode:
		"hold":
			return tgt.dist_to(anchor) < 8.0 and tgt.dist_to(a.position) < 15.0
		"defend":
			return tgt.dist_to(hero.position) < 6.5 and tgt.dist_to(a.position) < 14.0
		"attack":
			return tgt.dist_to(hero.position) < 22.0 and tgt.dist_to(a.position) < 20.0
		"focus":
			return true
		"clear":
			return true
		_:
			return tgt.dist_to(hero.position) < 13.0 and tgt.dist_to(a.position) < 16.0


static func _pick_merc_target(world: World3DGame, a: Actor, hero: Actor, mode: String, anchor: Vector3, pick: String) -> Actor:
	var best: Actor = null
	if mode == "focus":
		return _pick_merc_focus(world, a, hero, pick)
	if mode == "defend":
		if hero.target is Actor and _target_allowed(a, hero.target, hero, mode, anchor):
			return hero.target
		var bd := 6.5
		for e in world.actors:
			if not _target_allowed(a, e, hero, mode, anchor):
				continue
			var d: float = e.dist_to(hero.position)
			if d < bd:
				bd = d
				best = e
		return best
	if mode == "hold":
		var bd2 := 8.0
		for e2 in world.actors:
			if not _target_allowed(a, e2, hero, mode, anchor):
				continue
			var d2: float = e2.dist_to(anchor)
			if d2 < bd2:
				bd2 = d2
				best = e2
		return best
	if mode == "attack":
		if hero.target is Actor and _target_allowed(a, hero.target, hero, mode, anchor):
			return hero.target
		var bd3 := 20.0
		for e3 in world.actors:
			if not _target_allowed(a, e3, hero, mode, anchor):
				continue
			var d3: float = e3.dist_to(a.position)
			if d3 < bd3:
				bd3 = d3
				best = e3
		return best
	if mode == "clear":
		return _nearest_enemy_to(world, a.position)
	# follow
	var bd4 := 13.0
	for e4 in world.actors:
		if not _target_allowed(a, e4, hero, mode, anchor):
			continue
		var d4: float = e4.dist_to(hero.position)
		if d4 < bd4:
			bd4 = d4
			best = e4
	return best


static func _pick_merc_focus(world: World3DGame, a: Actor, hero: Actor, pick: String) -> Actor:
	var cands: Array = []
	for e in world.actors:
		if e == null or not is_instance_valid(e) or e.is_dead or e.team != 2 or e.has_meta("dummy"):
			continue
		if e.dist_to(hero.position) > 24.0 and e.dist_to(a.position) > 24.0:
			continue
		cands.append(e)
	if cands.is_empty():
		return null
	if pick == "hero_target" and hero.target is Actor and cands.has(hero.target):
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
	var bn: Actor = null
	var bnd := 1e9
	for e4 in cands:
		var dd: float = e4.dist_to(a.position)
		if dd < bnd:
			bnd = dd
			bn = e4
	return bn


static func _update_merc(world: World3DGame, a: Actor, hero: Actor, delta: float) -> void:
	var order: Dictionary = MercOrders.current()
	var mode: String = str(order.get("mode", "follow"))
	var rev: int = int(order.get("rev", 0))
	if int(a.get_meta("order_rev", -1)) != rev:
		a.set_meta("order_rev", rev)
		a.target = null
		a.retarget_t = 0.0
		a.repath_t = 0.0
		a.path.clear()
	var anchor: Vector3 = _order_anchor(order)
	var focus_actor: Actor = null
	if mode == "focus":
		var tid := int(order.get("target_id", -1))
		if tid != -1:
			var fo = instance_from_id(tid)
			if fo != null and fo is Actor and is_instance_valid(fo) and not fo.is_dead and fo.team == 2:
				focus_actor = fo
		if focus_actor == null:
			MercOrders.release_focus()
			mode = "follow"
			a.target = null
			a.retarget_t = 0.0
	a.retarget_t -= delta
	if mode == "focus" and focus_actor != null:
		a.target = focus_actor
	elif a.retarget_t <= 0.0 or a.target == null or not is_instance_valid(a.target) or a.target.is_dead or not _target_allowed(a, a.target, hero, mode, anchor):
		a.retarget_t = 0.45
		a.target = _pick_merc_target(world, a, hero, mode, anchor, str(order.get("pick", "auto")))
	if a.target != null and (not is_instance_valid(a.target) or a.target.is_dead):
		a.target = null
	var tgt: Actor = a.target
	if mode == "clear" and (tgt == null or not is_instance_valid(tgt) or tgt.is_dead):
		if _update_merc_clear_loot(world, a, delta):
			return
		var leftover: bool = world._has_remaining_loot()
		MercOrders.finish_clear("全图清干净了，背包里装不下的掉落留在原地。" if leftover else "全图清干净了，掉落也收好了。")
		return
	if mode == "regroup":
		a.target = null
		tgt = null
		a.path.clear()
		if a.dist_to(hero.position) > 2.2:
			a.repath_t -= delta
			if a.repath_t <= 0.0 or a.path.is_empty():
				a.repath_t = 0.35
				world._move_actor_to(a, hero.position, true)
		return
	if tgt != null and is_instance_valid(tgt) and not tgt.is_dead:
		var dist: float = a.dist_to(tgt.position)
		if a.is_ranged:
			var ideal: float = minf(a.attack_range * 0.82, 8.5)
			if dist > ideal:
				a.repath_t -= delta
				if a.repath_t <= 0.0 or a.path.is_empty():
					a.repath_t = 0.4
					world._move_actor_to(a, tgt.position, true)
			else:
				a.path.clear()
				a.face_point(tgt.position)
				if a.attack_cd <= 0.0 and a.can_act():
					_ally_attack(world, a, tgt)
		else:
			if dist > 2.0:
				a.repath_t -= delta
				if a.repath_t <= 0.0 or a.path.is_empty():
					a.repath_t = 0.35
					world._move_actor_to(a, tgt.position, true)
			else:
				a.path.clear()
				a.face_point(tgt.position)
				if a.attack_cd <= 0.0 and a.can_act():
					_ally_attack(world, a, tgt)
		return
	# no target: move back to the order's home position
	var goal: Vector3 = hero.position
	var stop_dist: float = a.follow_dist
	if mode == "hold":
		goal = anchor
		stop_dist = 1.4
	elif mode == "defend":
		goal = hero.position
		stop_dist = 2.0
	var d_home: float = a.dist_to(goal)
	if d_home > stop_dist + 0.6:
		a.repath_t -= delta
		if a.repath_t <= 0.0 or a.path.is_empty():
			a.repath_t = 0.45
			world._move_actor_to(a, goal, true)
	elif d_home < 1.4:
		a.path.clear()


## While the clear order has no enemies left, the mercenary visits remaining
## ground loot and lets nearby allies auto-pick it. Returns true while it still
## has a loot destination to handle.
static func _update_merc_clear_loot(world: World3DGame, a: Actor, delta: float) -> bool:
	var best: Dictionary = {}
	var bd := 1e9
	for it in world.world_items:
		if not (it is Dictionary) or bool(it.get("auto_loot_blocked", false)):
			continue
		var p = it.get("pos", null)
		if not (p is Vector3):
			continue
		var d: float = Vector2(float(p.x) - a.position.x, float(p.z) - a.position.z).length()
		if d < bd:
			bd = d
			best = it
	if best.is_empty():
		return false
	if bd <= 1.8:
		a.path.clear()
		world._auto_pickup_entry(best)
		return true
	a.repath_t -= delta
	if a.repath_t <= 0.0 or a.path.is_empty():
		a.repath_t = 0.35
		world._move_actor_to(a, best["pos"], true)
	return true
