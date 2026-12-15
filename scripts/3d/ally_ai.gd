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
	# target selection
	a.retarget_t -= delta
	if a.retarget_t <= 0.0 or a.target == null or not is_instance_valid(a.target) or a.target.is_dead:
		a.retarget_t = 0.5
		var best: Actor = null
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
		# follow the hero
		var dh: float = a.dist_to(hero.position)
		if dh > a.follow_dist + 0.6:
			a.repath_t -= delta
			if a.repath_t <= 0.0 or a.path.is_empty():
				a.repath_t = 0.45
				world._move_actor_to(a, hero.position, true)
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
